Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# SystemActions - GUI 用的系统动作（激活 / 更新延迟），供 WinOpt 主界面调用。
# 与 WinOptTweak.ps1（命令行版）使用同一套注册表位置与 slmgr 参数，
# 只是这里不打印控制台文本，改为返回结构化结果由界面展示。
# ---------------------------------------------------------------------------

$script:UxKey     = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$script:PolKey    = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:LegacyKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings'
$script:OwnKey    = 'HKLM:\SOFTWARE\WinOpt'
$script:UpdateServices = @('wuauserv', 'UsoSvc', 'bits', 'WaaSMedicSvc')

function Test-SysAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $pr = New-Object Security.Principal.WindowsPrincipal($id)
        return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}

function Get-SysOsInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p = Get-ItemProperty -LiteralPath $cv -ErrorAction SilentlyContinue
    $edition = if ($p -and $p.EditionID) { [string]$p.EditionID } else { 'Unknown' }
    $build = if ($p -and $p.CurrentBuild) { [int]$p.CurrentBuild } else { 0 }
    $display = if ($p -and $p.DisplayVersion) { [string]$p.DisplayVersion } else { '' }
    return [PSCustomObject]@{
        Edition        = $edition
        BuildNumber    = $build
        DisplayVersion = $display
        IsHome         = ($edition -like '*Core*')
    }
}

function Invoke-SysProcess {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [string[]]$ArgumentList = @()
    )
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $FilePath
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        # slmgr.vbs 通过 cscript 输出到控制台代码页，按 OEM 页解码才不会乱码。
        try {
            $oem = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage
            if ($oem -gt 0) {
                $psi.StandardOutputEncoding = [System.Text.Encoding]::GetEncoding($oem)
                $psi.StandardErrorEncoding = [System.Text.Encoding]::GetEncoding($oem)
            }
        } catch { }
        $psi.Arguments = (($ArgumentList | ForEach-Object {
            if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
        }) -join ' ')
        $proc = New-Object Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()
        $out = $proc.StandardOutput.ReadToEnd()
        $err = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()
        return [PSCustomObject]@{
            ExitCode = $proc.ExitCode
            Output   = (($out + "`r`n" + $err).Trim())
        }
    } catch {
        return [PSCustomObject]@{ ExitCode = -1; Output = $_.Exception.Message }
    }
}

function Invoke-SysSlmgr {
    param([Parameter(Mandatory)][string[]]$Switches)
    $root = $env:SystemRoot
    $slmgr = Join-Path $root 'System32\slmgr.vbs'
    $cscript = Join-Path $root 'System32\cscript.exe'
    if (-not (Test-Path -LiteralPath $slmgr)) {
        return [PSCustomObject]@{ ExitCode = -1; Output = 'slmgr.vbs not found' }
    }
    if (-not (Test-Path -LiteralPath $cscript)) {
        return [PSCustomObject]@{ ExitCode = -1; Output = 'cscript.exe not found' }
    }
    $args = @('//nologo', $slmgr) + $Switches
    return (Invoke-SysProcess -FilePath $cscript -ArgumentList $args)
}

# ------------------------------------------------------------------ 激活状态
function Get-ActivationStatus {
    $dli = (Invoke-SysSlmgr -Switches @('/dli')).Output
    $xpr = (Invoke-SysSlmgr -Switches @('/xpr')).Output

    $status = ''
    $m = [regex]::Match($dli, '(?im)^\s*(?:License Status|许可证状态)\s*[:：]\s*(.+?)\s*$')
    if ($m.Success) { $status = $m.Groups[1].Value.Trim() }

    $partial = ''
    $m = [regex]::Match($dli, '(?im)^\s*(?:Partial Product Key|部分产品密钥)\s*[:：]\s*([A-Z0-9]{5})')
    if ($m.Success) { $partial = $m.Groups[1].Value }

    $permanent = ($xpr -match '(?i)permanently activated|永久激活') -and
                 ($xpr -notmatch '(?i)notification|通知')

    return [PSCustomObject]@{
        LicenseStatus = $status
        PartialKey    = $partial
        IsPermanent   = [bool]$permanent
        IsLicensed    = ($status -match '(?i)^\s*licensed|已授权|已激活')
        Raw           = $dli
    }
}

function Get-FirmwareOemKey {
    try {
        $svc = Get-CimInstance -ClassName SoftwareLicensingService -ErrorAction Stop
        $key = [string]$svc.OA3xOriginalProductKey
        if ($key -match '^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$') { return $key }
    } catch { }
    return ''
}

function Invoke-ActivationCommand {
    param(
        [Parameter(Mandatory)][ValidateSet('ato', 'ipk', 'deltree', 'rearm', 'dlv')][string]$Mode,
        [string]$ProductKey = ''
    )
    switch ($Mode) {
        'ato'     { $r = Invoke-SysSlmgr -Switches @('/ato') }
        'deltree' { $r = Invoke-SysSlmgr -Switches @('/deltree') }
        'rearm'   { $r = Invoke-SysSlmgr -Switches @('/rearm') }
        'dlv'     { $r = Invoke-SysSlmgr -Switches @('/dlv') }
        'ipk' {
            if ([string]::IsNullOrWhiteSpace($ProductKey)) {
                return [PSCustomObject]@{ Ok = $false; Output = '未提供产品密钥。'; ExitCode = -1 }
            }
            $r = Invoke-SysSlmgr -Switches @('/ipk', $ProductKey.Trim().ToUpperInvariant())
        }
    }
    $ok = ($r.ExitCode -eq 0) -and ($r.Output -notmatch '(?i)error|错误|失败|invalid')
    return [PSCustomObject]@{ Ok = $ok; Output = $r.Output; ExitCode = $r.ExitCode }
}

function Test-ProductKeyFormat {
    param([string]$Key)
    if ([string]::IsNullOrWhiteSpace($Key)) { return $false }
    return ($Key.Trim() -match '^[A-Za-z0-9]{5}-[A-Za-z0-9]{5}-[A-Za-z0-9]{5}-[A-Za-z0-9]{5}-[A-Za-z0-9]{5}$')
}

# ------------------------------------------------------------------ 更新暂停
function Repair-UpdateServiceStart {
    foreach ($svc in $script:UpdateServices) {
        $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $svc
        if (-not (Test-Path -LiteralPath $key)) { continue }
        $start = (Get-ItemProperty -LiteralPath $key -Name 'Start' -ErrorAction SilentlyContinue).Start
        if ($null -ne $start -and [int]$start -eq 4) {
            Set-ItemProperty -LiteralPath $key -Name 'Start' -Value 3 -Type DWord -ErrorAction SilentlyContinue
        }
    }
}

function Start-UpdateServiceQuick {
    foreach ($svc in @('wuauserv', 'bits')) {
        try { Start-Service -Name $svc -ErrorAction Stop } catch { }
    }
}

function Clear-UpdatePauseKeys {
    $uxNames = @(
        'PauseUpdatesStartTime', 'PauseUpdatesExpiryTime',
        'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime',
        'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime',
        'FlightSettingsMaxPauseDays', 'PauseFeatureUpdates', 'PauseQualityUpdates')
    if (Test-Path -LiteralPath $script:UxKey) {
        foreach ($n in $uxNames) { Remove-ItemProperty -LiteralPath $script:UxKey -Name $n -ErrorAction SilentlyContinue }
    }
    if (Test-Path -LiteralPath $script:LegacyKey) {
        foreach ($n in @('PausedFeatureStatus', 'PausedQualityStatus')) {
            Remove-ItemProperty -LiteralPath $script:LegacyKey -Name $n -ErrorAction SilentlyContinue
        }
    }
    $polNames = @(
        'DeferFeatureUpdates', 'DeferFeatureUpdatesPeriodInDays',
        'DeferQualityUpdates', 'DeferQualityUpdatesPeriodInDays',
        'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesStartTime',
        'TargetReleaseVersion', 'TargetReleaseVersionInfo')
    if (Test-Path -LiteralPath $script:PolKey) {
        foreach ($n in $polNames) { Remove-ItemProperty -LiteralPath $script:PolKey -Name $n -ErrorAction SilentlyContinue }
    }
}

function Set-UpdatePause {
    param([Parameter(Mandatory)][ValidateRange(1, 3650)][int]$Days)
    try {
        $info = Get-SysOsInfo
        $maxPause = [Math]::Min([Math]::Max($Days, 35), 3650)
        $deferFeat = [Math]::Min($Days, 365)
        $deferQual = [Math]::Min($Days, 30)

        Clear-UpdatePauseKeys

        $utc = [DateTime]::UtcNow
        $fmt = 'yyyy-MM-ddTHH:mm:ssZ'
        $start = $utc.ToString($fmt)
        $end = $utc.AddDays($Days).ToString($fmt)

        if (-not (Test-Path -LiteralPath $script:UxKey)) { [void](New-Item -Path $script:UxKey -Force) }
        foreach ($n in @('PauseUpdatesStartTime', 'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesStartTime')) {
            Set-ItemProperty -LiteralPath $script:UxKey -Name $n -Value $start -Type String -ErrorAction Stop
        }
        foreach ($n in @('PauseUpdatesExpiryTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesEndTime')) {
            Set-ItemProperty -LiteralPath $script:UxKey -Name $n -Value $end -Type String -ErrorAction Stop
        }
        Set-ItemProperty -LiteralPath $script:UxKey -Name 'FlightSettingsMaxPauseDays' -Value $maxPause -Type DWord -ErrorAction Stop

        if (-not $info.IsHome -and $info.BuildNumber -ge 14393) {
            if (-not (Test-Path -LiteralPath $script:PolKey)) { [void](New-Item -Path $script:PolKey -Force) }
            Set-ItemProperty -LiteralPath $script:PolKey -Name 'DeferFeatureUpdates' -Value 1 -Type DWord -ErrorAction SilentlyContinue
            Set-ItemProperty -LiteralPath $script:PolKey -Name 'DeferFeatureUpdatesPeriodInDays' -Value $deferFeat -Type DWord -ErrorAction SilentlyContinue
            Set-ItemProperty -LiteralPath $script:PolKey -Name 'DeferQualityUpdates' -Value 1 -Type DWord -ErrorAction SilentlyContinue
            Set-ItemProperty -LiteralPath $script:PolKey -Name 'DeferQualityUpdatesPeriodInDays' -Value $deferQual -Type DWord -ErrorAction SilentlyContinue
            if (-not [string]::IsNullOrWhiteSpace($info.DisplayVersion)) {
                Set-ItemProperty -LiteralPath $script:PolKey -Name 'TargetReleaseVersion' -Value 1 -Type DWord -ErrorAction SilentlyContinue
                Set-ItemProperty -LiteralPath $script:PolKey -Name 'TargetReleaseVersionInfo' -Value $info.DisplayVersion -Type String -ErrorAction SilentlyContinue
            }
        }

        Repair-UpdateServiceStart
        Start-UpdateServiceQuick

        return [PSCustomObject]@{
            Ok      = $true
            Days    = $Days
            Until   = $end
            Message = ''
        }
    } catch {
        return [PSCustomObject]@{ Ok = $false; Days = $Days; Until = ''; Message = $_.Exception.Message }
    }
}

function Clear-UpdatePause {
    try {
        Clear-UpdatePauseKeys
        if (Test-Path -LiteralPath $script:OwnKey) {
            Remove-Item -LiteralPath $script:OwnKey -Recurse -Force -ErrorAction SilentlyContinue
        }
        Repair-UpdateServiceStart
        Start-UpdateServiceQuick
        return [PSCustomObject]@{ Ok = $true; Message = '' }
    } catch {
        return [PSCustomObject]@{ Ok = $false; Message = $_.Exception.Message }
    }
}

function Get-UpdatePauseState {
    $result = [PSCustomObject]@{
        IsPaused      = $false
        ExpiryText    = ''
        RemainingDays = 0
        MaxPauseDays  = 0
        Services      = @()
    }
    try {
        if (Test-Path -LiteralPath $script:UxKey) {
            $p = Get-ItemProperty -LiteralPath $script:UxKey -ErrorAction SilentlyContinue
            if ($p) {
                $expiry = ''
                foreach ($n in @('PauseUpdatesExpiryTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesEndTime')) {
                    if ($p.PSObject.Properties.Name -contains $n -and $p.$n) {
                        $expiry = [string]$p.$n
                        break
                    }
                }
                if ($expiry) {
                    $dt = [DateTime]::MinValue
                    if ([DateTime]::TryParse($expiry, [ref]$dt)) {
                        $local = $dt.ToLocalTime()
                        $result.ExpiryText = $local.ToString('yyyy-MM-dd HH:mm')
                        $days = [int][Math]::Ceiling(($local - (Get-Date)).TotalDays)
                        $result.RemainingDays = [Math]::Max(0, $days)
                        $result.IsPaused = ($result.RemainingDays -gt 0)
                    }
                }
                if ($p.PSObject.Properties.Name -contains 'FlightSettingsMaxPauseDays' -and $p.FlightSettingsMaxPauseDays) {
                    $result.MaxPauseDays = [int]$p.FlightSettingsMaxPauseDays
                }
            }
        }
        $svcStates = New-Object System.Collections.ArrayList
        foreach ($svc in $script:UpdateServices) {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($null -eq $s) { continue }
            [void]$svcStates.Add([PSCustomObject]@{ Name = $svc; Status = [string]$s.Status })
        }
        $result.Services = @($svcStates)
    } catch { }
    return $result
}

Export-ModuleMember -Function @(
    'Test-SysAdmin', 'Get-SysOsInfo', 'Invoke-SysProcess', 'Invoke-SysSlmgr',
    'Get-ActivationStatus', 'Get-FirmwareOemKey', 'Invoke-ActivationCommand', 'Test-ProductKeyFormat',
    'Set-UpdatePause', 'Clear-UpdatePause', 'Get-UpdatePauseState', 'Repair-UpdateServiceStart'
)
