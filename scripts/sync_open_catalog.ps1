param(
    [Parameter(Mandatory = $true)][string]$SupabaseCli,
    [ValidateSet('beauty', 'food')][string]$Source = 'beauty',
    [ValidateRange(1, 3)][int]$Pages = 1
)
$ErrorActionPreference = 'Stop'
$catalogRoot = Split-Path -Parent $PSScriptRoot
$catalogTemp = Join-Path $catalogRoot 'supabase/.temp'
[System.IO.Directory]::CreateDirectory($catalogTemp) | Out-Null
$catalogHostName = if ($Source -eq 'beauty') { 'world.openbeautyfacts.org' } else { 'world.openfoodfacts.org' }
$catalogSlug = if ($Source -eq 'beauty') { 'open-beauty-facts' } else { 'open-food-facts' }
$catalogHeaders = @{ 'User-Agent' = 'GreenCare/0.1 (https://github.com/MTFOODA/Pharmacy-Suite)' }
$catalogRows = @()
for ($catalogPage = 1; $catalogPage -le $Pages; $catalogPage++) {
    # طلب صريح ومحدود؛ لا كشط للمواقع ولا ادعاء تسجيل دوائي من بيانات المجتمع.
    if ($catalogPage -gt 1) { Start-Sleep -Seconds 7 }
    $catalogUri = 'https://' + $catalogHostName + '/api/v2/search?countries_tags_en=egypt&page_size=100&page=' + $catalogPage + '&fields=code,product_name,product_name_en,product_name_ar,brands,categories_tags,countries_tags'
    try {
        $catalogResponse = Invoke-RestMethod -Uri $catalogUri -Headers $catalogHeaders -TimeoutSec 45
    } catch {
        # لا نطبع HTML الاستجابة ولا نحاول تجاوز بوابة الوصول لدى المصدر.
        throw ('Source request failed for ' + $catalogHostName + ': ' + $_.Exception.Message + '. No import from this request was performed.')
    }
    foreach ($catalogItem in $catalogResponse.products) {
        $catalogCode = [string]$catalogItem.code
        $catalogName = [string]$catalogItem.product_name_en
        if ([string]::IsNullOrWhiteSpace($catalogName)) { $catalogName = [string]$catalogItem.product_name }
        if ($catalogCode -notmatch '^[0-9]{8,14}$' -or [string]::IsNullOrWhiteSpace($catalogName) -or
            $catalogItem.countries_tags -notcontains 'en:egypt') { continue }
        $catalogTags = @($catalogItem.categories_tags)
        $catalogKind = 'other'
        if ($Source -eq 'beauty') {
            if ($catalogTags -match 'hair|shampoo|conditioner') { $catalogKind = 'haircare' }
            elseif ($catalogTags -match 'oral|tooth|dental') { $catalogKind = 'oral_care' }
            elseif ($catalogTags -match 'skin|face|body|cream|sun') { $catalogKind = 'skincare' }
            elseif ($catalogTags -match 'soap|deodorant|hygiene') { $catalogKind = 'personal_hygiene' }
        } elseif ($catalogTags -match 'sweetener|sugar-substitute') { $catalogKind = 'sweetener' }
        # لا صور أو أسعار أو أهلية صرف؛ لا نستنتج المنشأ من بادئة الباركود.
        $catalogRows += [pscustomobject]@{
            code = $catalogCode; name_en = $catalogName.Trim(); name_ar = $catalogItem.product_name_ar
            brand = $catalogItem.brands; product_kind = $catalogKind
            source_url = 'https://' + $catalogHostName + '/product/' + $catalogCode
            categories = $catalogTags
        }
    }
}
if ($catalogRows.Count -eq 0) { throw 'No named Egypt-tagged products returned; no database writes performed.' }
$catalogJson = ConvertTo-Json -InputObject @($catalogRows) -Depth 6 -Compress
[System.IO.File]::WriteAllText((Join-Path $catalogTemp ('open-' + $Source + '-catalog.json')), $catalogJson)
$catalogQuoted = $catalogJson.Replace("'", "''")
$catalogSql = @"
begin;
insert into greencare.global_products(provider_id,provider_product_id,name_en,name_ar,brand,
 product_kind,source_url,provider_categories,verification_status,egyptian_market_status,last_synced_at)
select provider.id,item.code,item.name_en,nullif(item.name_ar,''),nullif(item.brand,''),
 item.product_kind,item.source_url,array(select jsonb_array_elements_text(item.categories)),
 'unverified','unverified',now()
from jsonb_to_recordset('$catalogQuoted'::jsonb)
 as item(code text,name_en text,name_ar text,brand text,product_kind text,source_url text,categories jsonb)
join greencare.catalog_providers provider on provider.slug='$catalogSlug'
on conflict(provider_id,provider_product_id) do update set
 name_en=excluded.name_en,name_ar=excluded.name_ar,brand=excluded.brand,
 product_kind=excluded.product_kind,provider_categories=excluded.provider_categories,
 source_url=excluded.source_url,last_synced_at=excluded.last_synced_at,updated_at=now();
update greencare.catalog_providers set integration_status='active',last_reviewed_at=now()
where slug='$catalogSlug';
commit;
select count(*) as source_products from greencare.global_products p
join greencare.catalog_providers provider on provider.id=p.provider_id where provider.slug='$catalogSlug';
"@
$catalogSqlPath = Join-Path $catalogTemp ('sync-' + $Source + '.sql')
[System.IO.File]::WriteAllText($catalogSqlPath, $catalogSql, (New-Object System.Text.UTF8Encoding($false)))
& $SupabaseCli db query --remote=ughstqmynlougwlwsbgm --file $catalogSqlPath --yes
if ($LASTEXITCODE -ne 0) { throw 'Catalog import failed.' }
Write-Output ('Imported ' + $catalogRows.Count + ' attributed community records; all remain unverified references.')
