#Requires -Version 5.1
param(
    [switch]$SkipIcon,
    [switch]$SkipExe
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$sourceRoot = Split-Path -Parent $PSCommandPath
$root = Split-Path -Parent $sourceRoot
$moduleRoot = Join-Path $root 'Modules'
$launcherSource = Join-Path $sourceRoot 'Launcher.cs'
$launcherManifest = Join-Path $sourceRoot 'Launcher.manifest'
$iconPath = Join-Path $root 'App\WinOpt.ico'
$exePath = Join-Path $root 'WinOpt.exe'
$visualsDll = Join-Path $moduleRoot 'WinOpt.Visuals.dll'

function Get-CompilerPath {
    $candidates = @(
        (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'),
        (Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe')
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    return ''
}

function New-WinOptIcon {
    param([Parameter(Mandatory)][string]$Path)

    Import-Module (Join-Path $moduleRoot 'Visuals.psm1') -Force -DisableNameChecking
    Initialize-Visuals

    $sizes = @(16, 24, 32, 48, 64, 128, 256)
    $frames = New-Object System.Collections.ArrayList
    $accent = [System.Drawing.ColorTranslator]::FromHtml('#2563EB')
    foreach ($size in $sizes) {
        $radius = [single]([Math]::Max(3.0, $size * 0.22))
        $bitmap = [WinOpt.Visuals.WinOptVisuals]::CreateIconTile('settings', [int]$size, [System.Drawing.Color]::White, $accent, $radius)
        $stream = New-Object System.IO.MemoryStream
        try {
            $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
            [void]$frames.Add($stream.ToArray())
        } finally {
            $stream.Dispose()
            $bitmap.Dispose()
        }
    }

    $file = [System.IO.File]::Create($Path)
    $writer = New-Object System.IO.BinaryWriter($file)
    try {
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]$sizes.Count)

        $offset = 6 + (16 * $sizes.Count)
        for ($i = 0; $i -lt $sizes.Count; $i++) {
            $dimension = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }
            $data = [byte[]]$frames[$i]
            $writer.Write([byte]$dimension)
            $writer.Write([byte]$dimension)
            $writer.Write([byte]0)
            $writer.Write([byte]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]32)
            $writer.Write([uint32]$data.Length)
            $writer.Write([uint32]$offset)
            $offset += $data.Length
        }

        foreach ($frame in $frames) {
            $writer.Write([byte[]]$frame)
        }
    } finally {
        $writer.Dispose()
        $file.Dispose()
    }

    return (Get-Item -LiteralPath $Path).Length
}

if (-not ($SkipIcon -and $SkipExe)) {
    $csc = Get-CompilerPath
    if ([string]::IsNullOrWhiteSpace($csc)) { throw 'csc.exe (.NET Framework 4.x) was not found.' }

    $visualSources = @('Visuals.Core.cs', 'Visuals.Icons.cs', 'Visuals.Controls.cs', 'Visuals.Simple.cs')
    $visualCompilerArgs = @(
        '/nologo',
        '/target:library',
        '/optimize+',
        '/reference:System.Drawing.dll',
        '/reference:System.Windows.Forms.dll',
        ('/out:"{0}"' -f $visualsDll)
    )
    $visualCompilerArgs += $visualSources | ForEach-Object { '"{0}"' -f (Join-Path $moduleRoot $_) }
    & $csc $visualCompilerArgs
    if ($LASTEXITCODE -ne 0) { throw ('Visuals compilation failed with exit code {0}.' -f $LASTEXITCODE) }
    Write-Host ('[dll ] {0} ({1:N0} bytes)' -f $visualsDll, (Get-Item -LiteralPath $visualsDll).Length)
}

if (-not $SkipIcon) {
    $iconBytes = New-WinOptIcon -Path $iconPath
    Write-Host ('[icon] {0} ({1:N0} bytes)' -f $iconPath, $iconBytes)
    if (-not (Test-Path -LiteralPath $iconPath) -or (Get-Item -LiteralPath $iconPath).Length -le 0) {
        throw 'Icon generation failed.'
    }
}

if (-not $SkipExe) {
    if (-not (Test-Path -LiteralPath $launcherSource)) { throw ('Launcher source not found: {0}' -f $launcherSource) }

    $compilerArgs = @(
        '/nologo',
        '/target:winexe',
        '/platform:anycpu',
        '/optimize+',
        ('/out:"{0}"' -f $exePath),
        ('/win32icon:"{0}"' -f $iconPath),
        ('/define:WINOPT_BUILD20261204')
    )
    if (Test-Path -LiteralPath $launcherManifest) {
        $compilerArgs += ('/win32manifest:"{0}"' -f $launcherManifest)
    }
    $compilerArgs += ('"{0}"' -f $launcherSource)
    & $csc $compilerArgs
    if ($LASTEXITCODE -ne 0) { throw ('csc failed with exit code {0}.' -f $LASTEXITCODE) }
    if (-not (Test-Path -LiteralPath $exePath)) { throw 'WinOpt.exe was not produced.' }
    Write-Host ('[exe ] {0} ({1:N0} bytes)' -f $exePath, (Get-Item -LiteralPath $exePath).Length)
}

Write-Host 'Build completed.'
