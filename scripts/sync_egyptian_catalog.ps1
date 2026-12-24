param([Parameter(Mandatory=$true)][string]$SupabaseCli,
      [ValidateRange(1,30000)][int]$MaxRecords=1000)
$ErrorActionPreference='Stop'
$catalogRoot=Split-Path -Parent $PSScriptRoot
$catalogTemp=Join-Path $catalogRoot 'supabase/.temp'
[System.IO.Directory]::CreateDirectory($catalogTemp) | Out-Null
$catalogCommit=Invoke-RestMethod -Uri 'https://api.github.com/repos/mahmoudfalous/eg-drugs/commits/main' -Headers @{'User-Agent'='GreenCare'}
$catalogSha=[string]$catalogCommit.sha
if($catalogSha -notmatch '^[a-f0-9]{40}$'){throw 'Invalid source revision'}
$catalogPath=Join-Path $catalogTemp 'egyptian-community.json'
$catalogSource='https://raw.githubusercontent.com/mahmoudfalous/eg-drugs/'+$catalogSha+'/data/eg_drugs.json'
Invoke-WebRequest -UseBasicParsing -Uri $catalogSource -OutFile $catalogPath -TimeoutSec 60
$catalogItems=[System.IO.File]::ReadAllText($catalogPath) | ConvertFrom-Json
$catalogRows=@($catalogItems | Where-Object { $_.id -and -not [string]::IsNullOrWhiteSpace($_.name) } | Select-Object -First $MaxRecords | ForEach-Object {
 # لا نشتق القوة أو العبوة أو المنشأ من الاسم، ولا نحول السعر المدعى إلى سعر رسمي.
 [pscustomobject]@{id=[string]$_.id;name_en=$_.name;name_ar=$_.arabic;
  source_url=('https://eg-drugs-api.mahmoudfalous.workers.dev/v1/drugs/'+$_.id);
  claims=@{active=$_.active;company=$_.company;price=$_.price;oldprice=$_.oldprice;
   barcode=$_.barcode;units=$_.units;category=$_.description;currency='EGP';
   source_revision=$catalogSha;verification='unverified';license='CC BY 4.0'}}
})
if($catalogRows.Count -eq 0){throw 'No usable source records'}
for($catalogOffset=0;$catalogOffset -lt $catalogRows.Count;$catalogOffset+=500){
 $catalogBatch=@($catalogRows | Select-Object -Skip $catalogOffset -First 500)
 $catalogJson=(ConvertTo-Json -InputObject $catalogBatch -Depth 6 -Compress).Replace("'","''")
 $catalogSql=@"
begin;
insert into greencare.global_products(provider_id,provider_product_id,name_en,name_ar,product_kind,
 source_url,source_claims,last_synced_at)
select provider.id,item.id,item.name_en,item.name_ar,'medicine',item.source_url,item.claims,now()
from jsonb_to_recordset('$catalogJson'::jsonb) as item(id text,name_en text,name_ar text,source_url text,claims jsonb)
join greencare.catalog_providers provider on provider.slug='eg-drugs-community'
on conflict(provider_id,provider_product_id) do update set
 name_en=excluded.name_en,name_ar=excluded.name_ar,source_url=excluded.source_url,
 source_claims=excluded.source_claims,last_synced_at=excluded.last_synced_at,updated_at=now()
where greencare.global_products.verification_status in ('unverified','pending');
commit;
select count(*) as imported_candidates from greencare.global_products p join greencare.catalog_providers v on v.id=p.provider_id where v.slug='eg-drugs-community';
"@
 $catalogSqlPath=Join-Path $catalogTemp 'sync-egyptian-community.sql'
 [System.IO.File]::WriteAllText($catalogSqlPath,$catalogSql,(New-Object System.Text.UTF8Encoding($false)))
 & $SupabaseCli db query --remote=ughstqmynlougwlwsbgm --file $catalogSqlPath --yes
 if($LASTEXITCODE -ne 0){throw 'Candidate import failed; completed batches remain attributable and can be retried'}
}
Write-Output ('Source revision '+$catalogSha+'; synchronized '+$catalogRows.Count+' unverified candidates. No pharmacy prices or stock changed.')
