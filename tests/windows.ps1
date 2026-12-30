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
$launcher = Join-Path $env:ADT_ROOT 'plugins\android-device-hub\skills\setup-android-device-hub\scripts\sidecar.cjs'
$emptyCli = Join-Path $env:RUNNER_TEMP 'absent-cli'
$missingLog = Join-Path $env:RUNNER_TEMP 'missing-cli.log'
$env:DEVICE_HUB_CLI_PATH = $emptyCli
try {
    $stdout = node $launcher device-hub serve 2> $missingLog
    if ($LASTEXITCODE -eq 0 -or $stdout -or (Test-Path $emptyCli)) {
        throw 'Missing dependencies must fail without installation or protocol output'
    }
} finally {
    Remove-Item Env:DEVICE_HUB_CLI_PATH
}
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
    $adb = Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe'
    & $adb start-server
    if ($LASTEXITCODE) { throw 'ADB failed to start' }
    $list = & $adb devices -l
    if ($LASTEXITCODE -or ($list -join ' ') -notmatch 'List of devices attached') {
        throw 'ADB failed to enumerate devices'
    }
    Write-Host 'PASS · Windows ADB server and device enumeration'
} finally {
    $env:ANDROID_HOME = $originalSdk
    $env:ANDROID_SDK_ROOT = $originalRoot
}
Test-Install -Components '--all' -Expected 2
python tests/mcp_smoke.py --component device-hub --plugin $hub
if ($LASTEXITCODE) { throw 'Device Hub protocol failure' }
$env:RUST_LOG = 'warn,codex_rmcp_client=info'
python tests/codex_smoke.py
if ($LASTEXITCODE) { throw 'Codex did not discover the installed MCP tools' }
"PREVIEW_PLUGIN=$preview" >> $env:GITHUB_ENV
