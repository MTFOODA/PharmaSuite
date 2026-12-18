param(
    [switch]$Verify
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$migrationDirectory = Join-Path $repositoryRoot 'supabase\migrations'
$artifactPath = Join-Path $repositoryRoot 'database\database_full_migration.sql'
$migrationFiles = @(Get-ChildItem -LiteralPath $migrationDirectory -Filter '*.sql' -File |
    Sort-Object Name)

if ($migrationFiles.Count -eq 0) {
    throw 'No Supabase SQL migrations were found.'
}

$sections = foreach ($migration in $migrationFiles) {
    "-- Source: supabase/migrations/$($migration.Name)`r`n"
    [System.IO.File]::ReadAllText($migration.FullName).TrimEnd()
    "`r`n"
}
$content = ($sections -join "`r`n").TrimEnd() + "`r`n"

if ($Verify) {
    if (-not (Test-Path -LiteralPath $artifactPath)) {
        throw 'The combined SQL migration artifact is missing.'
    }
    $current = [System.IO.File]::ReadAllText($artifactPath)
    if ($current -cne $content) {
        throw 'database/database_full_migration.sql is out of sync with Supabase migrations.'
    }
    Write-Output 'Combined SQL migration artifact is synchronized.'
    exit 0
}

$encoding = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($artifactPath, $content, $encoding)
Write-Output "Synchronized $($migrationFiles.Count) Supabase migration(s)."
