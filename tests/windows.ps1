# PowerShell 7. Run only on the disposable Windows runner.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'This test requires an isolated Windows Actions runner'
}
$setup = Join-Path $env:ADT_ROOT 'Setup.cmd'
function Test-Install {
    param([string[]] $Components, [int] $Expected)
    & $setup @Components --yes
    if ($LASTEXITCODE) { throw "Setup failed for $Components" }
    $plugins = codex.cmd plugin list --marketplace android-development-tools --json | ConvertFrom-Json
    if ($LASTEXITCODE -or @($plugins.installed).Count -ne $Expected) { throw 'Incorrect plugin count' }
    foreach ($item in $plugins.installed) {
        if (!$item.enabled -or $item.version -ne '1.1.0-beta.1') { throw 'Unexpected plugin state' }
    }
}

$cache = Join-Path $env:CODEX_HOME 'plugins\cache\android-development-tools'
$preview = Join-Path $cache 'android-compose-preview\1.1.0-beta.1'
$hub = Join-Path $cache 'android-device-hub\1.1.0-beta.1'
$originalSdk = $env:ANDROID_HOME
$originalRoot = $env:ANDROID_SDK_ROOT
try {
    # The runner has an SDK. Check the independent preview path with an empty one.
    $env:ANDROID_HOME = Join-Path $env:RUNNER_TEMP '空 SDK'
    $env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
    New-Item -ItemType Directory -Path $env:ANDROID_HOME | Out-Null
    Test-Install -Components 'compose-preview' -Expected 1
    python tests/mcp_smoke.py --component compose-preview --plugin $preview
    if ($LASTEXITCODE) { throw 'Compose Preview protocol failure' }
    if (Test-Path "$env:ANDROID_HOME\platform-tools\adb.exe") { throw 'Preview unexpectedly installed ADB' }
    Test-Install -Components 'device-hub' -Expected 2
    if (!(Test-Path "$env:ANDROID_HOME\platform-tools\adb.exe")) { throw 'Device Hub did not install ADB' }
    & $setup --all --check
    if ($LASTEXITCODE) { throw 'Dependency check failed' }
} finally {
    $env:ANDROID_HOME = $originalSdk
    $env:ANDROID_SDK_ROOT = $originalRoot
}
Test-Install -Components '--all' -Expected 2
python tests/mcp_smoke.py --component device-hub --plugin $hub
if ($LASTEXITCODE) { throw 'Device Hub protocol failure' }
"PREVIEW_PLUGIN=$preview" >> $env:GITHUB_ENV
