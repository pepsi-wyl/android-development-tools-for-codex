'use strict';
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { createInterface } = require('node:readline/promises');
const root = path.resolve(__dirname, '..');
const marketplace = 'android-development-tools';
const components = ['device-hub', 'compose-preview'];

function run(exe, args, env = process.env) {
  const result = spawnSync(exe, args, { cwd: root, stdio: 'inherit', env });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error('命令执行失败，退出码 ' + result.status);
}

// Use PowerShell only to resolve the native CLI or npm's codex.cmd shim.
// The project root is passed as the working directory, never as command text.
function codex(action, name = '') {
  const ps = path.join(process.env.SystemRoot, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');
  const command = "$ErrorActionPreference='Stop'; " +
    "$app=Get-Command codex.exe,codex.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1; " +
    "if (!$app) { throw 'Codex CLI not found. Run this from a terminal with codex.exe or codex.cmd on PATH.' }; " +
    "if ($env:ADT_ACTION -eq 'check') { & $app.Source --version } " +
    "elseif ($env:ADT_ACTION -eq 'register') { & $app.Source plugin marketplace add . } " +
    "else { & $app.Source plugin add $env:ADT_PLUGIN }; exit $LASTEXITCODE";
  run(ps, ['-NoProfile', '-NonInteractive', '-Command', command], {
    ...process.env, ADT_ACTION: action, ADT_PLUGIN: name
  });
}

async function ask(prompt) {
  if (!process.stdin.isTTY) throw new Error('请交互运行 Setup.cmd，或明确指定组件和 --yes。');
  const reader = createInterface({ input: process.stdin, output: process.stdout });
  try { return (await reader.question(prompt)).trim(); }
  finally { reader.close(); }
}

async function main(args) {
  if (args.includes('--help')) {
    console.log('Setup.cmd [device-hub] [compose-preview] [--all] [--check] [--yes]');
    return;
  }
  if (process.platform !== 'win32' || process.arch !== 'x64') throw new Error('需要 Windows x64 和 64 位 Node.js。');
  if (Number(process.versions.node.split('.')[0]) < 22) throw new Error('请安装 Node.js 22 或更新版本。');
  const confirmed = args.includes('--yes');
  const checkOnly = args.includes('--check');
  if (!args.length) {
    console.log('Android Development Tools for Codex\n1  Android Device Hub\n2  Android Compose Preview\n3  全部\n0  退出');
    const choice = await ask('请选择 1、2 或 3，也可输入 1,2 [0] ');
    if (!choice || choice === '0') return;
    args = choice.split(/[,\s，]+/);
  }
  const selected = new Set();
  for (const arg of args) {
    if (['--check', '--yes'].includes(arg)) continue;
    if (['3', '--all', 'all'].includes(arg)) components.forEach(c => selected.add(c));
    else if (['1','device-hub'].includes(arg)) selected.add(components[0]);
    else if (['2','compose-preview'].includes(arg)) selected.add(components[1]);
    else throw new Error('未知组件或选项 ' + arg);
  }
  if (!selected.size) throw new Error('请指定 device-hub、compose-preview 或 --all。');
  const first = [...selected][0];
  const script = path.join(root, 'plugins', 'android-' + first, 'skills', 'setup-android-' + first, 'scripts', 'sidecar.cjs');
  const target = selected.size > 1 ? 'all' : first;
  if (checkOnly) return run(process.execPath, [script, target, 'doctor']);
  console.log('选装组件 · ' + [...selected].join(' + ') + '\n本地插件源 · ' + root);
  console.log('将复用现有环境，从 Google 补齐缺少的 Android CLI 和 Sidecars。');
  if (selected.has('device-hub')) console.log('投屏还会按需安装 Platform Tools (ADB)。');
  if (selected.has('compose-preview')) console.log('首次预览可能下载渲染引擎和构建依赖。');
  console.log('Android SDK 条款 https://developer.android.com/studio/terms');
  if (!confirmed && !/^y(es)?$/i.test(await ask('继续安装？[y/N] '))) return;
  codex('check');
  run(process.execPath, [script, target, 'setup', '--yes']);
  codex('register');
  for (const component of selected) codex('add', 'android-' + component + '@' + marketplace);
  console.log('安装完成。按 Ctrl+N 新建本地会话，从右侧「＋」打开插件。');
}

main(process.argv.slice(2)).catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
