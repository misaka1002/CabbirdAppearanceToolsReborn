# Package the built plugin into:
#   dist\com.community.appearance-tools-<Version>.zip   (plugin-source ZIP, root = manifest.json/plugin.dll/...)
#   dist\AppearanceToolsReborn\                        (plain local-install folder, copy into Cabbird\plugins\)
#   dist\pluginmaster.json                             (third-party plugin source index for the host)
#
# Usage (from the project root or via build.cmd package):
#   powershell -ExecutionPolicy Bypass -File packaging\package.ps1
#   powershell -ExecutionPolicy Bypass -File packaging\package.ps1 -BuildDir .build\windows-vs2022
#   powershell -ExecutionPolicy Bypass -File packaging\package.ps1 -Repository OWNER/REPOSITORY -ToolsDir .temp\dependencies\tools
#
# Parameters:
#   -BuildDir    CMake build directory (default .build/windows-vs2022)
#   -Version     Plugin version, must equal plugin/manifest.json version (default 1.6.0)
#   -PackageName CMake package / local install folder name (default AppearanceToolsReborn)
#   -PluginId    Plugin id, must equal manifest id (default com.community.appearance-tools)
#   -Repository  GitHub OWNER/REPOSITORY used for release download URLs; defaults to $env:GITHUB_REPOSITORY.
#                When absent, pluginmaster.json keeps the OWNER/REPOSITORY placeholder (no hard failure).
#   -Tag         Release tag, must be "v$Version"; defaults to "v$Version". CI passes $env:GITHUB_REF_NAME on tags.
#   -ToolsDir    Directory containing cabbird-plugin.exe; when present the staged package is validated.

[CmdletBinding()]
param(
    [string]$BuildDir = ".build/windows-vs2022",
    [string]$Version = "1.6.0",
    [string]$PackageName = "AppearanceToolsReborn",
    [string]$PluginId = "com.community.appearance-tools",
    [string]$Repository = $env:GITHUB_REPOSITORY,
    [string]$Tag,
    [string]$ToolsDir
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$pkgDir = Join-Path $root (Join-Path $BuildDir "packages/$PackageName")

# --- Read source manifest (metadata + authoritative version/id) ---
$srcManifestPath = Join-Path $root "plugin/manifest.json"
if (-not (Test-Path $srcManifestPath)) {
    throw "plugin/manifest.json not found at '$srcManifestPath'."
}
$srcJson = Get-Content -Raw -Encoding UTF8 $srcManifestPath | ConvertFrom-Json
$manifestVersion = [string]$srcJson.version
if ($manifestVersion -ne $Version) {
    throw "plugin/manifest.json version='$manifestVersion' but -Version='$Version' (update the parameter or manifest)."
}
if ([string]$srcJson.id -ne $PluginId) {
    throw "plugin/manifest.json id='$($srcJson.id)' but expected '$PluginId'."
}

$dll = Join-Path $pkgDir "plugin.dll"
$manifest = Join-Path $pkgDir "manifest.json"
if (-not (Test-Path $dll)) {
    throw "plugin.dll not found at '$dll'. Build the plugin first (run build.cmd)."
}
if (-not (Test-Path $manifest)) {
    throw "manifest.json not found at '$manifest'."
}

# Sanity check: staged manifest id/version must match the descriptor compiled into plugin.dll.
$json = Get-Content -Raw -Encoding UTF8 $manifest | ConvertFrom-Json
if ($json.id -ne $PluginId) {
    throw "staged manifest.id='$($json.id)' but expected '$PluginId'."
}
if ($json.version -ne $Version) {
    throw "staged manifest.version='$($json.version)' but expected '$Version'."
}

# --- Optional offline validation with cabbird-plugin.exe ---
if ($ToolsDir) {
    $validator = Join-Path $ToolsDir "cabbird-plugin.exe"
    if (Test-Path $validator) {
        Write-Host "Validating staged package with '$validator' ..."
        & $validator validate $pkgDir
        if ($LASTEXITCODE -ne 0) {
            throw "cabbird-plugin validate failed (exit code $LASTEXITCODE)."
        }
        Write-Host "Validation passed."
    } else {
        Write-Host "[SKIP] cabbird-plugin.exe not found under '$ToolsDir'; offline validation skipped." -ForegroundColor Yellow
    }
} else {
    Write-Host "[SKIP] -ToolsDir not provided; cabbird-plugin validate skipped." -ForegroundColor DarkGray
}

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null

# 1) Local-install folder (copy contents into Cabbird\plugins\AppearanceToolsReborn\).
$stage = Join-Path $dist $PackageName
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
Copy-Item -Recurse $pkgDir $stage

# 2) ZIP for a third-party plugin source. The ZIP root must directly contain
#    manifest.json, plugin.dll and locales/, profile/ (no wrapping folder).
$archiveName = "$PluginId-$Version.zip"
$zip = Join-Path $dist $archiveName
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path (Join-Path $pkgDir "*") -DestinationPath $zip -CompressionLevel Optimal

$hash = (Get-FileHash $zip -Algorithm SHA256).Hash

# 3) Generate dist/pluginmaster.json from packaging/pluginmaster.json template + manifest.
if (-not $Tag) { $Tag = "v$Version" }
if ($Tag -cne "v$Version") {
    throw "Tag '$Tag' must equal 'v$Version' (manifest version $Version); pass -Tag v$Version or fix the tag."
}

if ($Repository) {
    if ($Repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
        throw "Invalid -Repository '$Repository'; expected OWNER/REPOSITORY (e.g. octocat/my-plugin)."
    }
    $repoForUrls = $Repository
} else {
    $repoForUrls = "OWNER/REPOSITORY"
    Write-Host "[WARN] -Repository not provided (and GITHUB_REPOSITORY is unset); pluginmaster.json keeps the OWNER/REPOSITORY placeholder. Pass -Repository OWNER/REPOSITORY or let GitHub Actions inject GITHUB_REPOSITORY." -ForegroundColor Yellow
}

$templatePath = Join-Path $root "packaging/pluginmaster.json"
if (Test-Path $templatePath) {
    # ConvertFrom-Json enumerates a single-element JSON array and returns one
    # PSCustomObject instead of an array (both Windows PowerShell 5.1 and
    # PowerShell 7.x). Wrap the pipeline result in @(...) so the catalog is
    # always an array, and guard against an empty/null entry.
    $catalog = @(Get-Content -Raw -Encoding UTF8 $templatePath | ConvertFrom-Json)
    if ($catalog.Count -lt 1 -or $null -eq $catalog[0]) {
        throw "packaging/pluginmaster.json must be a JSON array with at least one entry."
    }
    $entry = $catalog[0]
} else {
    Write-Host "[WARN] packaging/pluginmaster.json not found; building a minimal catalog entry." -ForegroundColor Yellow
    $entry = [PSCustomObject]@{
        Name = $srcJson.name
        InternalName = $srcJson.id
        Version = $manifestVersion
        Author = $srcJson.author
        Punchline = ""
        Description = $srcJson.description
        Games = @($srcJson.games)
        ApiMajor = [int]$srcJson.api.major
        Tags = @()
        RepoUrl = ""
        IconUrl = ""
        DownloadLinkInstall = ""
        DownloadLinkUpdate = ""
        AcceptsFeedback = $true
    }
}

$downloadUrl = "https://github.com/$repoForUrls/releases/download/$Tag/$archiveName"
$entry.Name = [string]$srcJson.name
$entry.InternalName = [string]$srcJson.id
$entry.Version = $manifestVersion
$entry.Author = [string]$srcJson.author
$entry.Description = [string]$srcJson.description
$entry.Games = @($srcJson.games)
$entry.ApiMajor = [int]$srcJson.api.major
$entry.RepoUrl = "https://github.com/$repoForUrls"
$entry.DownloadLinkInstall = $downloadUrl
$entry.DownloadLinkUpdate = $downloadUrl

$catalogOut = @($entry)
$pmJson = ConvertTo-Json -InputObject $catalogOut -Depth 8
$pmPath = Join-Path $dist "pluginmaster.json"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($pmPath, $pmJson + "`n", $utf8NoBom)

Write-Host ""
Write-Host "Package folder : $stage"
Write-Host "Plugin ZIP     : $zip"
Write-Host "Source index   : $pmPath"
Write-Host "Download URL   : $downloadUrl"
Write-Host "SHA256         : $hash"
Write-Host ""
Write-Host "Local install  : copy '$stage' into <Cabbird>\plugins\ (then enable in the host)."
Write-Host "Plugin source  : host the ZIP at the release URL and publish dist\pluginmaster.json (see docs\第三方插件源发布与安装.md)."
