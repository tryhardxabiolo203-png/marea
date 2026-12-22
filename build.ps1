<#
.SYNOPSIS
Builds MAREA from source into dist\MAREA.
.DESCRIPTION
Compiles marea.exe, marea-launcher.exe and the replacement shaders, then puts
together a folder that is ready to run. It contains no game files.
.PARAMETER Fast
Quicker link for test builds. The default build runs a little faster in game.
.PARAMETER Installer
Also makes dist\MAREA-Setup.exe. Needs NSIS (winget install -e --id NSIS.NSIS).
.PARAMETER Check
Only checks that the required tools are installed.
.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\build.ps1
#>
[CmdletBinding()]
param([switch]$Fast, [switch]$Installer, [switch]$Check)

$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$launcher = Join-Path $repo 'launcher'

function Find-App([string]$name) {
    $app = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { $app.Source }
}

# The newest DXC of the Windows SDK, unless DXC names another one.
function Find-Dxc {
    if ($env:DXC) { return Find-App $env:DXC }
    Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^\d+(\.\d+){3}$' -and (Test-Path "$($_.FullName)\x64\dxc.exe") } |
        Sort-Object { [version]$_.Name } | Select-Object -Last 1 | ForEach-Object { "$($_.FullName)\x64\dxc.exe" }
}

function Find-Makensis {
    if ($env:MAKENSIS) { return Find-App $env:MAKENSIS }
    $found = @("${env:ProgramFiles(x86)}\NSIS\makensis.exe", "$env:ProgramFiles\NSIS\makensis.exe") | Where-Object { Test-Path $_ }
    if ($found) { @($found)[0] } else { Find-App 'makensis' }
}

function Test-BuildTools {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) { return $false }
    [bool](& $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
}

# Native tools report failure by exit code only. Their stderr is progress, not an error.
function Invoke-Step([string]$title, [string]$directory, [scriptblock]$command) {
    Write-Host "`n==> $title" -ForegroundColor Cyan
    Push-Location -LiteralPath $directory
    $ErrorActionPreference = 'Continue'
    try { & $command } finally { Pop-Location }
    if ($LASTEXITCODE -ne 0) { throw "$title failed (exit code $LASTEXITCODE)." }
}

$dxc = Find-Dxc
$makensis = if ($Installer) { Find-Makensis }
$missing = @(
    if (-not (Find-App 'git')) { 'Git:  winget install -e --id Git.Git' }
    if (-not (Find-App 'cargo')) { 'Rust:  winget install -e --id Rustlang.Rustup' }
    if (-not (Find-App 'node')) { 'Node.js:  winget install -e --id OpenJS.NodeJS.LTS' }
    if (-not (Find-App 'pnpm')) { 'pnpm:  winget install -e --id pnpm.pnpm' }
    if (-not (Test-BuildTools)) { 'Visual Studio Build Tools (C++):  winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"' }
    if (-not $dxc) { 'Windows SDK (dxc.exe):  winget install -e --id Microsoft.WindowsSDK.10.0.26100' }
    if ($Installer -and -not $makensis) { 'NSIS:  winget install -e --id NSIS.NSIS' }
)
if ($missing) {
    Write-Host 'Missing tools. Install them, open a new PowerShell window and try again:' -ForegroundColor Yellow
    $missing | ForEach-Object { Write-Host "  $_" }
    exit 1
}
Write-Host "All tools found. Shader compiler: $dxc" -ForegroundColor Green
if ($Check) { exit 0 }

$dist = Join-Path $repo 'dist\MAREA'
$running = Get-Process marea, marea-launcher -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$dist\*" }
if ($running) { throw 'MAREA is open. Close it and try again.' }

# Both programs carry the same ID: the launcher warns about a core from another build.
$commit = & git -C $repo rev-parse --short=12 HEAD 2>$null
if ($LASTEXITCODE -ne 0 -or -not $commit) { throw 'Get the source with git clone, not as a ZIP.' }
# Keep the folders of whoever builds this out of the programs.
$cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE '.cargo' }
$private = @("--remap-path-prefix=$repo=marea", "--remap-path-prefix=$cargoHome=cargo", '-Clink-arg=/PDBALTPATH:%_PDB%')
$separator = [string][char]31
$changed = @{
    VODKA_BUILD_ID = "$commit-$((Get-Date).ToUniversalTime().ToString('yyyyMMddHHmmss'))"
    DXC = $dxc
    RUSTFLAGS = $null
    CARGO_ENCODED_RUSTFLAGS = (@('-Ctarget-cpu=x86-64-v3') + $private) -join $separator
    CARGO_TARGET_DIR = $null
    MAREA_SHADER_PACK = $null
    CI = 'true'
}
if ($Fast) {
    $changed.CARGO_PROFILE_RELEASE_LTO = 'off'
    $changed.CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '16'
}
$previous = @{}
try {
    foreach ($name in $changed.Keys) {
        $previous[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $changed[$name])
    }

    Invoke-Step 'Launcher interface: dependencies' $launcher { pnpm install --frozen-lockfile }
    Invoke-Step 'Launcher interface: build' $launcher { pnpm run build }
    Invoke-Step 'Emulator and shaders (the longest step)' $repo { cargo build --release --locked -p larp }

    # Retired shaders are still compiled, but must not be shipped.
    $source = Get-Content -Raw (Join-Path $repo 'crates\larp-gpu\src\retired_shaders.rs')
    $retired = @([regex]::Matches($source, '"([0-9a-f]{16}\.(?:compute|pixel|vertex|mesh))"') | ForEach-Object { $_.Groups[1].Value })
    $built = Join-Path $repo 'target\shader-replace'
    $names = [string[]]@(
        Get-ChildItem (Join-Path $repo 'shaders\replace') -File |
            Where-Object { $_.Extension -in '.hlsl', '.views', '.interface', '.cbvs', '.srvs', '.tsrvs', '.tuavs' -and $_.BaseName -notin $retired } |
            ForEach-Object { if ($_.Extension -eq '.hlsl') { "$($_.BaseName).dxil" } else { $_.Name } }
        'nvidia-od/191ecaed66eea3b1.compute.dxil'
    )
    [Array]::Sort($names, [StringComparer]::Ordinal)

    # The launcher verifies this pack: name, NUL and SHA-256 of each file, in order.
    $pack = New-Object IO.MemoryStream
    $sha = [Security.Cryptography.SHA256]::Create()
    foreach ($name in $names) {
        $bytes = [Text.Encoding]::UTF8.GetBytes($name + "`0") + $sha.ComputeHash([IO.File]::ReadAllBytes((Join-Path $built $name)))
        $pack.Write($bytes, 0, $bytes.Length)
    }
    $env:MAREA_SHADER_PACK = [BitConverter]::ToString($sha.ComputeHash($pack.ToArray())).Replace('-', '').ToLowerInvariant()

    $env:CARGO_ENCODED_RUSTFLAGS = $private -join $separator
    Invoke-Step 'Launcher' (Join-Path $launcher 'src-tauri') { cargo build --release --locked --target-dir (Join-Path $repo 'target\launcher') }
} finally {
    foreach ($name in $previous.Keys) { [Environment]::SetEnvironmentVariable($name, $previous[$name]) }
}

Write-Host "`n==> Package" -ForegroundColor Cyan
# Only files made by this script are replaced: saves, cache and settings stay.
$shaders = Join-Path $dist 'shader-replace'
if (Test-Path -LiteralPath $shaders) { Remove-Item -LiteralPath $shaders -Recurse -Force }
New-Item -ItemType Directory -Force "$shaders\nvidia-od", "$dist\licenses", "$dist\scripts" | Out-Null
foreach ($name in $names) { Copy-Item -LiteralPath (Join-Path $built $name) (Join-Path $shaders $name) }
$files = [ordered]@{
    'marea.exe' = 'target\release\marea.exe'
    'marea-launcher.exe' = 'target\launcher\release\larp-launcher.exe'
    'LICENSE' = 'LICENSE'
    'README.md' = 'README.md'
    'CREDITS.md' = 'CREDITS.md'
    'scripts\get-runtimes.ps1' = 'scripts\get-runtimes.ps1'
    'licenses\Archivo-OFL.txt' = 'crates\larp-overlay\assets\OFL.txt'
    'licenses\D3D12MA-LICENSE.txt' = 'crates\larp-gpu\d3d12ma\LICENSE.txt'
    'licenses\D3D12MA-NOTICES.txt' = 'crates\larp-gpu\d3d12ma\NOTICES.txt'
    'licenses\NIS-LICENSE.txt' = 'crates\larp-gpu\src\nis\LICENSE.txt'
    'licenses\VI-Ultrawide-CREDITS.txt' = 'crates\larp-ultrawide\CREDITS.txt'
}
foreach ($name in $files.Keys) { Copy-Item -LiteralPath (Join-Path $repo $files[$name]) (Join-Path $dist $name) -Force }

# Portable: settings are kept beside the launcher.
if (-not (Test-Path "$dist\launcher-config.json")) { New-Item -ItemType File -Force "$dist\marea-portable.txt" | Out-Null }

Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.IO; using System.Runtime.InteropServices;
public static class MareaIcon {
    [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr BeginUpdateResourceW(string f, bool d);
    [DllImport("kernel32", SetLastError = true)] static extern bool UpdateResourceW(IntPtr h, IntPtr t, IntPtr n, ushort l, byte[] b, int s);
    [DllImport("kernel32", SetLastError = true)] static extern bool EndUpdateResourceW(IntPtr h, bool d);
    static void Check(bool ok) { if (!ok) throw new Win32Exception(Marshal.GetLastWin32Error()); }
    public static void Set(string exe, string ico) {
        byte[] d = File.ReadAllBytes(ico); int n = BitConverter.ToUInt16(d, 4);
        IntPtr h = BeginUpdateResourceW(exe, false); Check(h != IntPtr.Zero);
        byte[] g = new byte[6 + 14 * n]; Array.Copy(d, g, 6);
        for (int i = 0; i < n; i++) {
            int e = 6 + 16 * i, size = BitConverter.ToInt32(d, e + 8); byte[] image = new byte[size];
            Array.Copy(d, BitConverter.ToInt32(d, e + 12), image, 0, size);
            Check(UpdateResourceW(h, (IntPtr)3, (IntPtr)(i + 1), 0x409, image, size));
            Array.Copy(d, e, g, 6 + 14 * i, 12); g[6 + 14 * i + 12] = (byte)(i + 1);
        }
        Check(UpdateResourceW(h, (IntPtr)14, (IntPtr)1, 0x409, g, g.Length)); Check(EndUpdateResourceW(h, false));
    }
}
'@
[MareaIcon]::Set("$dist\marea.exe", (Join-Path $launcher 'src-tauri\icons\icon.ico'))

& "$dist\marea.exe" shader-key | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'marea.exe was built but does not start.' }

if ($Installer) {
    Write-Host "`n==> Installer" -ForegroundColor Cyan
    # Packs only the files listed here: dist\MAREA may hold saves and settings by now.
    $stage = Join-Path $repo 'target\installer'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    $packed = @($files.Keys) + @($names | ForEach-Object { 'shader-replace\' + $_.Replace('/', '\') })
    $delete = foreach ($name in $packed) {
        $target = Join-Path "$stage\files" $name
        New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
        Copy-Item -LiteralPath (Join-Path $dist $name) $target
        'Delete "$INSTDIR\' + $name + '"'
    }
    @($delete) + 'RMDir "$INSTDIR\shader-replace\nvidia-od"' | Set-Content -Encoding ascii "$stage\uninstall.nsh"
    $version = (Get-Content -Raw (Join-Path $launcher 'src-tauri\tauri.conf.json') | ConvertFrom-Json).version
    $setup = Join-Path $repo 'dist\MAREA-Setup.exe'
    Invoke-Step 'Pack the installer' $repo {
        & $makensis /V2 /INPUTCHARSET UTF8 "/DVERSION=$version" "/DPAYLOAD=$stage\files" "/DICON=$launcher\src-tauri\icons\icon.ico" "/DOUTFILE=$setup" "/DUNINSTALL_FILES=$stage\uninstall.nsh" 'scripts\marea-setup.nsi'
    }
    Write-Host "Installer: $setup"
}
Write-Host "`nDone. Open $dist\marea-launcher.exe" -ForegroundColor Green
