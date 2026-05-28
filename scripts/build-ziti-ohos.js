#!/usr/bin/env node

const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

const ARCHES = ['arm64-v8a', 'x86_64'];
const repoRoot = path.resolve(__dirname, '..');
const scriptPath = path.join(repoRoot, 'scripts', 'build-ziti-sdk-c-ohos.ps1');

function usage() {
  console.log([
    'Usage: node scripts/build-ziti-ohos.js <arm64-v8a|x86_64|all> [PowerShell args...]',
    '',
    'Examples:',
    '  node scripts/build-ziti-ohos.js arm64-v8a',
    '  node scripts/build-ziti-ohos.js x86_64',
    '  node scripts/build-ziti-ohos.js all -Proxy http://127.0.0.1:7897',
  ].join('\n'));
}

function fail(message) {
  console.error(`[build-ziti-ohos] ${message}`);
  process.exit(1);
}

function commandExists(command) {
  const probe = process.platform === 'win32'
    ? spawnSync('where.exe', [command], { stdio: 'ignore' })
    : spawnSync('sh', ['-c', `command -v ${command}`], { stdio: 'ignore' });
  return probe.status === 0;
}

function findPowerShell() {
  const candidates = process.platform === 'win32'
    ? ['powershell.exe', 'pwsh.exe', 'pwsh']
    : ['pwsh'];

  for (const candidate of candidates) {
    if (commandExists(candidate)) {
      return candidate;
    }
  }
  return null;
}

function runForArch(powerShell, arch, extraArgs) {
  const args = [
    '-NoProfile',
  ];
  if (process.platform === 'win32') {
    args.push('-ExecutionPolicy', 'Bypass');
  }
  args.push('-File', scriptPath, '-Arch', arch, ...extraArgs);

  console.log(`[build-ziti-ohos] Building OpenZiti SDK for ${arch}`);
  const result = spawnSync(powerShell, args, {
    cwd: repoRoot,
    stdio: 'inherit',
    env: process.env,
  });

  if (result.status !== 0) {
    fail(`${arch} build failed with exit code ${result.status}`);
  }
}

const mode = process.argv[2];
if (!mode || mode === '-h' || mode === '--help') {
  usage();
  process.exit(mode ? 0 : 1);
}

if (!fs.existsSync(scriptPath)) {
  fail(`PowerShell build script not found: ${scriptPath}`);
}

const arches = mode === 'all' ? ARCHES : [mode];
if (arches.some((arch) => !ARCHES.includes(arch))) {
  usage();
  fail(`Unknown target: ${mode}`);
}

const powerShell = findPowerShell();
if (!powerShell) {
  fail(process.platform === 'win32'
    ? 'PowerShell was not found.'
    : 'PowerShell Core (pwsh) was not found. Install pwsh or use the committed prebuilt libziti.so files.');
}

const extraArgs = process.argv.slice(3);
for (const arch of arches) {
  runForArch(powerShell, arch, extraArgs);
}
