Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:AppRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$script:ConfigRoot = Join-Path $script:AppRoot 'Config'
$script:LogRoot = Join-Path $script:ConfigRoot 'logs'

function Get-AppRoot { return $script:AppRoot }
function Get-ConfigRoot { return $script:ConfigRoot }

function Get-ConfigPath {
    param([Parameter(Mandatory)][string]$Name)
    return (Join-Path $script:ConfigRoot $Name)
}

function Ensure-Directory {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        [void](New-Item -ItemType Directory -Path $Path -Force)
    }
}

function Read-JsonFile {
    param(
        [Parameter(Mandatory)][string]$Path,
        [object]$Default = $null
    )
    try {
        if (-not (Test-Path -LiteralPath $Path)) {
            if ($null -ne $Default) {
                Write-JsonFile -Path $Path -Object $Default
            }
            return $Default
        }
        $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
        if ([string]::IsNullOrWhiteSpace($text)) { return $Default }
        return ($text | ConvertFrom-Json)
    } catch {
        Add-Log -Message ("读取配置失败: {0} -> {1}" -f $Path, $_.Exception.Message) -Level 'WARN'
        return $Default
    }
}

function Write-JsonFile {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][object]$Object
    )
    Ensure-Directory -Path (Split-Path -Parent $Path)
    $json = ConvertTo-Json -InputObject $Object -Depth 12
    [IO.File]::WriteAllText($Path, $json, (New-Object System.Text.UTF8Encoding -ArgumentList $false))
}

function Add-Log {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('INFO','WARN','ERROR')][string]$Level = 'INFO'
    )
    try {
        Ensure-Directory -Path $script:LogRoot
        $file = Join-Path $script:LogRoot ('winopt-{0:yyyyMMdd}.log' -f (Get-Date))
        $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
        [IO.File]::AppendAllText($file, $line + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding -ArgumentList $false))
    } catch { }
}

function Test-IsAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $pr = New-Object Security.Principal.WindowsPrincipal($id)
        return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}

function Get-InterpreterPath {
    $sys = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if (Test-Path -LiteralPath $sys) { return $sys }
    $cmd = Get-Command pwsh.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $sys
}

function Get-LauncherPath {
    $exe = Join-Path $script:AppRoot 'WinOpt.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    return ''
}

function Get-HiddenScriptArguments {
    param([Parameter(Mandatory)][string]$ScriptPath)
    return @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-WindowStyle', 'Hidden',
        '-File', ('"{0}"' -f $ScriptPath)
    )
}

function Start-WinOptApp {
    param([string]$ScriptPath = '')
    $launcher = Get-LauncherPath
    if (-not [string]::IsNullOrWhiteSpace($launcher)) {
        Start-Process -FilePath $launcher -WorkingDirectory $script:AppRoot
        return
    }
    if ([string]::IsNullOrWhiteSpace($ScriptPath)) {
        $ScriptPath = Join-Path (Join-Path $script:AppRoot 'App') 'WinOpt.ps1'
    }
    $exe = Get-InterpreterPath
    Start-Process -FilePath $exe -ArgumentList (Get-HiddenScriptArguments -ScriptPath $ScriptPath) -WorkingDirectory $script:AppRoot -WindowStyle Hidden
}

function Request-Admin {
    param([Parameter(Mandatory)][string]$ScriptPath)
    $launcher = Get-LauncherPath
    if (-not [string]::IsNullOrWhiteSpace($launcher)) {
        Start-Process -FilePath $launcher -Verb RunAs -WorkingDirectory $script:AppRoot
        return
    }
    $exe = Get-InterpreterPath
    $argList = Get-HiddenScriptArguments -ScriptPath $ScriptPath
    $wd = Split-Path -Parent $ScriptPath
    Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList -WorkingDirectory $wd -WindowStyle Hidden
}

function Get-SystemInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p = Get-ItemProperty -LiteralPath $cv -ErrorAction SilentlyContinue
    $edition = if ($p -and $p.EditionID) { [string]$p.EditionID } else { 'Unknown' }
    $build = if ($p -and $p.CurrentBuild) { [string]$p.CurrentBuild } else { '0' }
    $display = if ($p -and $p.DisplayVersion) { [string]$p.DisplayVersion } else { '' }
    $productId = if ($p -and $p.ProductId) { [string]$p.ProductId } else { '' }
    $ver = [Environment]::OSVersion.Version
    [PSCustomObject]@{
        Edition        = $edition
        Build          = $build
        BuildNumber    = [int]$build
        DisplayVersion = $display
        ProductId      = $productId
        IsHome         = ($edition -like '*Core*')
        OSVersion      = $ver.ToString()
        Architecture   = $env:PROCESSOR_ARCHITECTURE
        IsWindows10Plus = ($ver.Major -ge 10)
    }
}

function Get-RegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [object]$Default = $null
    )
    $p = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $p) { return $Default }
    return $p.$Name
}

function Set-RegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][object]$Value,
        [ValidateSet('String','DWord','ExpandString','MultiString')][string]$Type = 'String'
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        [void](New-Item -Path $Path -Force)
    }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -ErrorAction Stop
}

function Remove-RegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string[]]$Names
    )
    if (-not (Test-Path -LiteralPath $Path)) { return }
    foreach ($n in $Names) {
        Remove-ItemProperty -LiteralPath $Path -Name $n -ErrorAction SilentlyContinue
    }
}

function Remove-RegKey {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath $Path) {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function New-Result {
    param(
        [bool]$Ok,
        [string]$Message,
        [string]$Detail = ''
    )
    [PSCustomObject]@{ Ok = $Ok; Message = $Message; Detail = $Detail }
}

function ConvertTo-CommandLineArg {
    param([string]$Value)
    if ($null -eq $Value) { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }
    return ('"{0}"' -f ($Value -replace '"', '\"'))
}

function Invoke-Captured {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [string]$WorkingDirectory = ''
    )
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $FilePath
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        if (-not [string]::IsNullOrWhiteSpace($WorkingDirectory)) { $psi.WorkingDirectory = $WorkingDirectory }
        $psi.Arguments = (($ArgumentList | ForEach-Object { ConvertTo-CommandLineArg $_ }) -join ' ')
        $proc = New-Object Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()
        $proc.WaitForExit()
        $out = $outTask.Result
        $err = $errTask.Result
        return (New-Result -Ok ($proc.ExitCode -eq 0) -Message ('ExitCode={0}' -f $proc.ExitCode) -Detail (($out + $err).Trim()))
    } catch {
        return (New-Result -Ok $false -Message $_.Exception.Message -Detail '')
    }
}

function Open-Link {
    param([Parameter(Mandatory)][string]$Url)
    try {
        Start-Process $Url
        return (New-Result -Ok $true -Message ('已打开链接: {0}' -f $Url))
    } catch {
        return (New-Result -Ok $false -Message $_.Exception.Message)
    }
}

Export-ModuleMember -Function @(
    'Get-AppRoot','Get-ConfigRoot','Get-ConfigPath','Ensure-Directory',
    'Read-JsonFile','Write-JsonFile','Add-Log','Test-IsAdmin','Get-InterpreterPath',
    'Get-LauncherPath','Get-HiddenScriptArguments','Start-WinOptApp','Request-Admin',
    'Get-SystemInfo','Get-RegValue','Set-RegValue','Remove-RegValue',
    'Remove-RegKey','New-Result','Invoke-Captured','Open-Link'
)
