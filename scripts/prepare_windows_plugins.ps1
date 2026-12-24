param()
$ErrorActionPreference='Stop'

# وصلات NTFS محلية للإضافات الموجودة؛ لا تعديل لسجل Windows أو محتوى مخزن الحزم.
$taskRepositoryRoot=Split-Path -Parent $PSScriptRoot
$taskFlutterRoot=Join-Path $taskRepositoryRoot 'frontend\greencare'
$taskManifest=Get-Content -LiteralPath (Join-Path $taskFlutterRoot '.flutter-plugins-dependencies') -Raw | ConvertFrom-Json
$taskLinkRoot=[IO.Path]::GetFullPath((Join-Path $taskFlutterRoot 'windows\flutter\ephemeral\.plugin_symlinks'))
New-Item -ItemType Directory -Path $taskLinkRoot -Force | Out-Null
foreach($taskPlugin in $taskManifest.plugins.windows){
    if($taskPlugin.name -notmatch '^[a-z0-9_]+$'){throw 'Invalid plugin name'}
    $taskLinkPath=[IO.Path]::GetFullPath((Join-Path $taskLinkRoot $taskPlugin.name))
    if(-not $taskLinkPath.StartsWith($taskLinkRoot+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Plugin link escaped build directory'}
    $taskTarget=(Resolve-Path -LiteralPath $taskPlugin.path).Path
    if(Test-Path -LiteralPath $taskLinkPath){
        $taskExisting=Get-Item -LiteralPath $taskLinkPath -Force
        if(-not $taskExisting.LinkType){throw "Expected a build link for $($taskPlugin.name); preserving existing directory"}
        $taskResolved=(Resolve-Path -LiteralPath $taskExisting.Target[0]).Path
        if(-not $taskResolved.Equals($taskTarget,[StringComparison]::OrdinalIgnoreCase)){
            throw "Stale build link for $($taskPlugin.name); inspect before replacing"
        }
        continue
    }
    New-Item -ItemType Junction -Path $taskLinkPath -Target $taskTarget | Out-Null
    Write-Output "Prepared build link: $($taskPlugin.name)"
}
