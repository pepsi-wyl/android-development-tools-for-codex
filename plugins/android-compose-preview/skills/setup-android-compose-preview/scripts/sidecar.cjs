// Keep setup output away from the MCP transport. Only the Google process owns stdout.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { spawn, spawnSync } = require('node:child_process');

function check(result, label) {
  if (result.error) throw result.error;
  if (result.status !== 0) {
    const detail = (result.stderr || '').toString().trim();
    throw new Error(label + ' 失败 (' + result.status + ')' + (detail ? '\n' + detail : ''));
  }
  return (result.stdout || '').toString().trim();
}

function launch(command, args) {
  const child = spawn(command, args, { stdio: 'inherit', windowsHide: true });
  child.once('error', e => { console.error(e.message); process.exitCode = 1; });
  child.once('exit', code => { process.exitCode = code ?? 1; });
  for (const signal of ['SIGTERM', 'SIGINT']) {
    process.once(signal, () => { if (child.exitCode === null) child.kill(signal); });
  }
}

function findCli() {
  const defaults = [path.join(os.homedir(), 'AppData', 'AndroidCLI'),
    path.join(process.env.ProgramFiles || 'C:\\Program Files', 'AndroidCLI'),
    ...(process.env.PATH || '').split(';')];
  const dirs = process.env.DEVICE_HUB_CLI_PATH?.split(';') || defaults;
  for (const dir of dirs) {
    const full = path.join(dir.replace(/^"|"$/g, ''), 'android.exe');
    if (path.isAbsolute(full) && fs.statSync(full, { throwIfNoEntry: false })?.isFile()) return full;
  }
}

function windowsCliSetup() {
  const dir = path.join(os.homedir(), 'AppData', 'AndroidCLI');
  const dest = path.join(dir, 'android.exe');
  if (process.env.DEVICE_HUB_CLI_PATH && !process.env.DEVICE_HUB_CLI_PATH.split(';')
      .some(d => path.resolve(d).toLowerCase() === dir.toLowerCase())) {
    throw new Error('DEVICE_HUB_CLI_PATH 未包含默认安装目录，请先修正路径。');
  }
  fs.mkdirSync(dir, { recursive: true });
  const tmp = fs.mkdtempSync(path.join(dir, 'install-'));
  const file = path.join(tmp, 'android.exe');
  const sys = path.join(process.env.SystemRoot, 'System32');
  try {
    console.error('从 Google 下载 Android CLI，目标目录 ' + dir);
    check(spawnSync(path.join(sys, 'curl.exe'), ['-q', '-fsSL', '--proto', '=https',
      '--proto-redir', '=https', '--retry', '2', '--max-time', '180',
      'https://dl.google.com/android/cli/latest/windows_x86_64/android.exe', '-o', file],
      { stdio: ['ignore', 2, 2] }), '下载 Android CLI');
    // A child launched by pwsh can inherit PSModulePath entries for another engine.
    // Bind both the module and the cmdlet to Windows PowerShell's own installation.
    const verify = "$ErrorActionPreference='Stop'; " +
      'Import-Module -Name "$PSHOME\\Modules\\Microsoft.PowerShell.Security\\Microsoft.PowerShell.Security.psd1"; ' +
      '$s=Microsoft.PowerShell.Security\\Get-AuthenticodeSignature -LiteralPath $env:ANDROID_TOOLS_DOWNLOAD; ' +
      "if ($s.Status -ne 'Valid' -or $s.SignerCertificate.GetNameInfo('SimpleName',$false) -ne 'Google LLC') " +
      "{throw 'Expected a valid Google LLC signature. Check the network or install Google.AndroidCLI with WinGet.'}";
    const psDir = path.join(sys, 'WindowsPowerShell', 'v1.0');
    const env = { ...process.env, ANDROID_TOOLS_DOWNLOAD: file };
    env.PSModulePath = path.join(psDir, 'Modules');
    check(spawnSync(path.join(psDir, 'powershell.exe'),
      ['-NoProfile', '-NonInteractive', '-Command', verify],
      {env, stdio:['ignore',2,2]}), '签名验证');
    fs.copyFileSync(file, dest, fs.constants.COPYFILE_EXCL);
  } finally {
    fs.rmSync(tmp, {recursive:true, force:true});
  }
  return dest;
}

function windows(component, mode, confirmed) {
  if (process.arch !== 'x64' || /arm/i.test(process.env.PROCESSOR_ARCHITEW6432 || process.env.PROCESSOR_ARCHITECTURE || '')) {
    throw new Error('目前仅测试原生 Windows x64。');
  }
  const install = mode === 'setup' && confirmed;
  const guidance = '请运行 Setup.cmd，或在 Codex 中请求检查并设置对应的 Android 插件。';
  let cli = findCli();
  if (!cli && install) cli = windowsCliSetup();
  if (!cli) throw new Error('缺少 Google Android CLI。' + guidance);
  const run = (...args) => check(spawnSync(cli, ['--no-metrics', ...args],
    {stdio:['ignore','pipe','pipe'], windowsHide:true, encoding:'utf8', timeout:60000}), args.join(' '));
  const prepare = (...args) => check(spawnSync(cli, ['--no-metrics', ...args],
    {stdio:['inherit',2,2], windowsHide:true}), args.join(' '));
  if (install) prepare('--version');
  const help = run('sidecar','mcp','--help');
  const selected = component === 'all' ? ['device-hub', 'compose-preview'] : [component];
  for (const moduleName of selected) {
    if (!help.includes(moduleName)) throw new Error('当前 CLI 不支持 ' + moduleName + '，请升级 Android CLI。');
  }
  const hasSidecars = () => run('packs','list').split(/\r?\n/).some(x => x.trim() === 'sidecars');
  const missing = [];
  if (!hasSidecars()) {
    if (install) prepare('packs','fetch','sidecars');
    if (!install || !hasSidecars()) missing.push('Sidecars');
  }
  if (component !== 'compose-preview') {
    const sdk = run('info','sdk');
    if (!path.isAbsolute(sdk) || /[\r\n]/.test(sdk)) throw new Error('无效的 SDK 路径，请检查 ANDROID_HOME。');
    const adb = path.join(sdk, 'platform-tools', 'adb.exe');
    if (!fs.existsSync(adb) && install) prepare('sdk','install','platform-tools');
    if (!fs.existsSync(adb)) missing.push('Platform Tools (adb.exe)');
    else check(spawnSync(adb,['version'],{stdio:['ignore','ignore','pipe'],windowsHide:true}), 'ADB');
  }
  if (missing.length) throw new Error('缺少 ' + missing.join('、') + '。' + guidance);
  if (mode === 'serve') launch(cli,['--no-metrics','sidecar','mcp',component]);
  else console.error('已就绪 · ' + selected.join(' + ') + '\nAndroid CLI · ' + cli);
}

try {
  const args = process.argv.slice(2);
  const [component, mode = 'doctor', flag] = args;
  if (!['device-hub','compose-preview','all'].includes(component) ||
      !['serve','doctor','setup'].includes(mode) || (component==='all' && mode==='serve') ||
      args.length > 3 || (flag !== undefined && !(mode==='setup' && flag==='--yes'))) {
    throw new Error('参数无效。请使用 device-hub 或 compose-preview 和 doctor、setup 或 serve。');
  }
  if (process.platform === 'darwin') {
    launch('/bin/zsh', ['-f', path.join(__dirname,'sidecar.zsh'), ...args]);
  } else if (process.platform === 'win32') {
    if (mode === 'setup' && flag !== '--yes') throw new Error('请通过 Setup.cmd 确认安装。');
    windows(component, mode, flag === '--yes');
  } else throw new Error('请使用 macOS 或原生 Windows x64 会话。');
} catch (err) {
  console.error('Android Development Tools · ' + err.message);
  process.exitCode = 1;
}
