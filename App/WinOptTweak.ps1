#Requires -Version 5.1
<#
    WinOptTweak - Windows 10/11 命令行优化脚本
    功能：
      1. 激活：使用系统自带命令完成 Windows 激活（数字许可证 / 零售密钥 / 企业批量许可 KMS）
      2. 延迟更新：暂停功能更新与质量更新，支持恢复
      3. Office：查询本机 Office 授权状态，并给出推荐安装/激活地址
    兼容：Windows 10 / 11 / Server 2016+（x64 与 ARM64）
    语言：默认跟随系统语言，可用 -Lang ZH / EN 强制指定
#>
param(
    [ValidateSet('ZH', 'EN')][string]$Lang = '',
    [switch]$Menu,
    [switch]$Status,
    [switch]$Activate,
    [switch]$OfficeStatus,
    [switch]$OpenOfficeSite,
    [switch]$Delay,
    [int]$DelayDays = 30,
    [switch]$Restore,
    [switch]$StopServices,
    [switch]$StartServices,
    [string]$ProductKey = '',
    [switch]$NoElevate
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------- 语言表
$script:Text = @{
    ZH = @{
        Title        = 'WinOptTweak - Windows 激活 / 更新暂停工具'
        Admin        = '需要管理员权限，正在尝试提权……'
        AdminFail    = '提权失败：请右键选择"以管理员身份运行"。'
        OsUnsupported = '当前系统不是 Windows 10 或更高版本（版本 {0}），脚本已退出。'
        Sec          = '========== {0} =========='
        MenuTitle    = '请选择功能：'
        MenuActivate = '1. 激活 Windows（命令方式）'
        MenuStatus   = '2. 查看激活 / 更新 / Office 状态'
        MenuOffice   = '3. 查看 Office 授权状态'
        MenuOfficeUrl= '4. 打开 Office 安装 / 激活推荐网站'
        MenuDelay    = '5. 延迟 Windows 更新（默认 30 天）'
        MenuRestore  = '6. 恢复 Windows 更新'
        MenuStop     = '7. 停止（禁用）Windows 更新服务'
        MenuStart    = '8. 启动 Windows 更新服务'
        MenuExit     = '0. 退出'
        Input        = '请输入选项：'
        Invalid      = '无效选项，请重新输入。'
        DaysInput    = '请输入延迟天数（1-36500）：'
        DaysInvalid  = '天数无效，请输入 1-36500 的整数。'
        Edition      = '系统版本：{0} (Build {1}) {2}'
        Activation   = '—— Windows 激活状态 ——'
        Permanently  = '计算机已永久激活'
        NotActivated = '计算机未激活'
        OemKeyFound  = '检测到固件内嵌 OEM 密钥：{0}'
        OemKeyNo     = '未检测到固件内嵌 OEM 密钥'
        KeyInstalled = '当前已安装的产品密钥（部分）：{0}'
        KeyNone      = '当前没有已安装的产品密钥'
        Digital      = '数字许可证状态：{0}'
        ActivatedTemporary = '已激活（非永久，需要定期续期）'
        OfficeState  = '—— Office 授权状态 ——'
        OfficeNone   = '未在本机检测到 Microsoft Office。'
        OfficeFound  = '检测到 {0}'
        OfficeSite   = '正在打开 Office 推荐地址：https://www.officetool.plus/zh-cn/'
        DelayDone    = '已暂停 Windows 更新 {0} 天（至 {1}）。'
        DelayFail    = '暂停更新失败：{0}'
        RestoreDone  = '已恢复 Windows 更新设置。'
        StopDone     = '已停止并禁用 Windows 更新相关服务。'
        StartDone    = '已启动 Windows 更新相关服务。'
        ApplyKey     = '正在写入产品密钥 {0} ……'
        KeyApplied   = '产品密钥写入成功。'
        AtoDone      = '已执行激活命令（slmgr /ato），结果：{0}'
        AtoFailed    = '激活命令未成功：{0}'
        DigitalOk    = '已通过数字许可证成功激活。'
        KmsHint      = '当前处于批量许可（KMS）模式，需要连接组织内部的 KMS 服务器或使用第三方 KMS 工具。'
        RmdirHint    = '提示：若之前使用过非官方 KMS 工具，可先执行"清理旧授权缓存"再尝试。'
        CleanCache   = '正在清理旧授权缓存（slmgr /deltree）……'
        CacheDone    = '授权缓存已清理。'
        Massgrave    = '正在打开：https://massgrave.dev/（微软官方认可的可安装数字许可证密钥页面）'
        Heu          = '正在打开：https://github.com/zbezj/HEU_KMS_Activator'
        ChooseSource = '请选择密钥来源：'
        SrcBuiltin   = '1. 使用本机固件内嵌 OEM 密钥 / 已安装密钥直接激活'
        SrcEnter     = '2. 输入我自己的零售密钥并激活'
        SrcMassgrave = '3. 打开微软认可的数字许可证页面（自取密钥）'
        SrcHeu       = '4. 打开 HEU KMS 工具（仅限企业批量许可授权场景）'
        SrcEnterKey  = '请输入 25 位产品密钥（可直接粘贴，回车确认）：'
        SrcInvalid   = '密钥格式不正确，应为 5 组 5 位字母数字。'
        NotAdmin     = '当前不是管理员权限，部分操作会被系统拒绝。'
        UpdateState  = '—— Windows 更新暂停状态 ——'
        ServiceState = '—— 更新服务状态 ——'
        RegKey       = '注册表项 {0}：{1}'
        Running      = '运行中'
        Stopped      = '已停止'
        ManualMode   = '手动'
        Disabled     = '已禁用'
        Unknown      = '未知'
        InstallSvc   = '当前服务：{0} = {1}'
        LocalPolicy  = '注意：部分组织策略（组策略 / MDM）会覆盖本脚本的设置，届时请以组织策略为准。'
        Done         = '操作完成。'
        Summary      = '—— 摘要 ——'
    }
    EN = @{
        Title        = 'WinOptTweak - Windows activation / update deferral'
        Admin        = 'Administrator rights are required, requesting elevation...'
        AdminFail    = 'Elevation failed: right-click and choose "Run as administrator".'
        OsUnsupported = 'This system is not Windows 10 or newer (version {0}). Exiting.'
        Sec          = '========== {0} =========='
        MenuTitle    = 'Select an action:'
        MenuActivate = '1. Activate Windows (command line)'
        MenuStatus   = '2. Show activation / update / Office status'
        MenuOffice   = '3. Show Office license status'
        MenuOfficeUrl= '4. Open the recommended Office install / activation site'
        MenuDelay    = '5. Defer Windows updates (30 days by default)'
        MenuRestore  = '6. Restore Windows Update'
        MenuStop     = '7. Stop (disable) Windows Update services'
        MenuStart    = '8. Start Windows Update services'
        MenuExit     = '0. Exit'
        Input        = 'Choice: '
        Invalid      = 'Invalid choice, please try again.'
        DaysInput    = 'Days to defer (1-36500): '
        DaysInvalid  = 'Invalid value, enter an integer between 1 and 36500.'
        Edition      = 'Edition: {0} (Build {1}) {2}'
        Activation   = '--- Windows activation status ---'
        Permanently  = 'The computer is permanently activated'
        NotActivated = 'The computer is not activated'
        OemKeyFound  = 'Firmware OEM key found: {0}'
        OemKeyNo     = 'No firmware OEM key detected'
        KeyInstalled = 'Installed product key (partial): {0}'
        KeyNone      = 'No product key is currently installed'
        Digital      = 'Digital license status: {0}'
        ActivatedTemporary = 'Activated (not permanent, needs periodic renewal)'
        OfficeState  = '--- Office license status ---'
        OfficeNone   = 'Microsoft Office was not found on this machine.'
        OfficeFound  = 'Detected {0}'
        OfficeSite   = 'Opening the recommended Office URL: https://www.officetool.plus/zh-cn/'
        DelayDone    = 'Windows updates are deferred for {0} days (until {1}).'
        DelayFail    = 'Could not defer updates: {0}'
        RestoreDone  = 'Windows Update settings have been restored.'
        StopDone     = 'Windows Update services have been stopped and disabled.'
        StartDone    = 'Windows Update services have been started.'
        ApplyKey     = 'Installing product key {0} ...'
        KeyApplied   = 'Product key installed.'
        AtoDone      = 'Activation command (slmgr /ato) finished: {0}'
        AtoFailed    = 'Activation command did not succeed: {0}'
        DigitalOk    = 'Activated successfully with the digital license.'
        KmsHint      = 'The machine is in volume-license (KMS) mode: connect it to your organization KMS server or use a third party KMS tool.'
        RmdirHint    = 'Tip: if a previous non official KMS tool was used, clear the old license cache first.'
        CleanCache   = 'Clearing the old license cache (slmgr /deltree) ...'
        CacheDone    = 'License cache cleared.'
        Massgrave    = 'Opening: https://massgrave.dev/ (Microsoft endorsed digital license keys)'
        Heu          = 'Opening: https://github.com/zbezj/HEU_KMS_Activator'
        ChooseSource = 'Choose where the key comes from:'
        SrcBuiltin   = '1. Activate with the firmware OEM key / the already installed key'
        SrcEnter     = '2. Type my own retail key and activate'
        SrcMassgrave = '3. Open the Microsoft endorsed digital license page and pick a key'
        SrcHeu       = '4. Open the HEU KMS tool (enterprise volume licensing scenarios only)'
        SrcEnterKey  = 'Enter the 25 character product key (paste is fine, press Enter): '
        SrcInvalid   = 'Invalid key format, expected five groups of five characters.'
        NotAdmin     = 'Not running as administrator, some operations will be rejected.'
        UpdateState  = '--- Windows update deferral state ---'
        ServiceState = '--- Update service state ---'
        RegKey       = 'Registry {0}: {1}'
        Running      = 'Running'
        Stopped      = 'Stopped'
        ManualMode   = 'Manual'
        Disabled     = 'Disabled'
        Unknown      = 'Unknown'
        InstallSvc   = 'Service: {0} = {1}'
        LocalPolicy  = 'Note: organisation policies (GPO / MDM) may override these settings.'
        Done         = 'Done.'
        Summary      = '--- Summary ---'
    }
}

if (-not $Lang) {
    try {
        $culture = (Get-Culture).Name
        $Lang = if ($culture -like 'zh*') { 'ZH' } else { 'EN' }
    } catch { $Lang = 'EN' }
}
$script:L = $script:Text[$Lang]

function T { param([string]$Key) return [string]$script:L[$Key] }
function Write-Head { param([string]$Text) Write-Host $Text -ForegroundColor Cyan }
function Write-Info { param([string]$Text) Write-Host $Text }
function Write-Warn { param([string]$Text) Write-Host $Text -ForegroundColor Yellow }
function Write-Err  { param([string]$Text) Write-Host $Text -ForegroundColor Red }
function Write-Ok   { param([string]$Text) Write-Host $Text -ForegroundColor Green }

# ---------------------------------------------------------------- 提权
function Test-IsAdmin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $pr = New-Object Security.Principal.WindowsPrincipal($id)
        return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}

function Request-Elevation {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )
    try {
        $argText = ''
        foreach ($a in $Arguments) {
            if ($a -match '[\s"]') { $argText += (' "' + ($a -replace '"', '\"') + '"') } else { $argText += ' ' + $a }
        }
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
        $psi.Arguments = ('-NoProfile -ExecutionPolicy Bypass -File "{0}"{1}' -f $ScriptPath, $argText)
        $psi.UseShellExecute = $true
        $psi.Verb = 'runas'
        [void][Diagnostics.Process]::Start($psi)
    } catch {
        Write-Err (T 'AdminFail')
    }
}

$script:SysRoot = $env:SystemRoot
$script:Slmgr = Join-Path $script:SysRoot 'System32\slmgr.vbs'
$script:Cscript = Join-Path $script:SysRoot 'System32\cscript.exe'
$script:UxKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$script:PolKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:LegacyKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings'
$script:OwnKey = 'HKLM:\SOFTWARE\WinOpt'
$script:UpdateServices = @('wuauserv', 'UsoSvc', 'bits', 'WaaSMedicSvc')

function Invoke-Exe {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [string[]]$Arguments = @()
    )
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $FilePath
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.Arguments = (($Arguments | ForEach-Object {
            if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
        }) -join ' ')
        $proc = New-Object Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()
        $out = $proc.StandardOutput.ReadToEnd()
        $err = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()
        $text = (($out + "`r`n" + $err).Trim())
        return [PSCustomObject]@{ ExitCode = $proc.ExitCode; Output = $text }
    } catch {
        return [PSCustomObject]@{ ExitCode = -1; Output = $_.Exception.Message }
    }
}

function Invoke-Slmgr {
    param([Parameter(Mandatory)][string]$Switch)
    if (-not (Test-Path -LiteralPath $script:Slmgr)) {
        return [PSCustomObject]@{ ExitCode = -1; Output = 'slmgr.vbs not found' }
    }
    return (Invoke-Exe -FilePath $script:Cscript -Arguments @('//nologo', $script:Slmgr, $Switch))
}

# ---------------------------------------------------------------- 系统信息
function Get-OsInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p = Get-ItemProperty -LiteralPath $cv -ErrorAction SilentlyContinue
    $ver = [Environment]::OSVersion.Version
    $edition = 'Unknown'
    $build = '0'
    $display = ''
    if ($p) {
        if ($p.EditionID) { $edition = [string]$p.EditionID }
        if ($p.CurrentBuild) { $build = [string]$p.CurrentBuild }
        if ($p.DisplayVersion) { $display = [string]$p.DisplayVersion }
    }
    return [PSCustomObject]@{
        Edition        = $edition
        Build          = $build
        BuildNumber    = [int]$build
        DisplayVersion = $display
        Version        = $ver.ToString()
        IsHome         = ($edition -like '*Core*')
        IsWin10Plus    = ($ver.Major -ge 10 -and $ver.Build -ge 10240)
    }
}

function Get-OemKey {
    # OA3xOriginalProductKey = the key embedded in the firmware (OEM). CIM is the reliable source.
    try {
        $svc = Get-CimInstance -ClassName SoftwareLicensingService -ErrorAction Stop
        $key = [string]$svc.OA3xOriginalProductKey
        if ($key -and $key -match '^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$') {
            return $key
        }
    } catch { }
    return ''
}

function Get-InstalledPartialKey {
    $out = (Invoke-Slmgr -Switch '/dli').Output
    $m = [regex]::Match($out, '(?i)partial product key\s*:\s*([A-Z0-9]{5})')
    if ($m.Success) { return $m.Groups[1].Value }
    return ''
}

function Get-ActivationState {
    $xpr = (Invoke-Slmgr -Switch '/xpr').Output
    $activated = ($xpr -match '(?i)activated')
    $permanent = ($xpr -match '(?i)permanently')
    return [PSCustomObject]@{
        Raw        = $xpr
        Activated  = $activated
        Permanent  = $permanent
        OemKey     = (Get-OemKey)
        Installed  = (Get-InstalledPartialKey)
    }
}

# ---------------------------------------------------------------- 激活
function Show-ActivationStatus {
    Write-Head (T 'Activation')
    $state = Get-ActivationState
    if ($state.Activated) {
        if ($state.Permanent) {
            Write-Ok (T 'Permanently')
        } else {
            Write-Ok ((T 'Digital') -f (T 'ActivatedTemporary'))
        }
    } else {
        Write-Warn (T 'NotActivated')
    }
    if ($state.OemKey) { Write-Info ((T 'OemKeyFound') -f $state.OemKey) }
    else { Write-Info (T 'OemKeyNo') }
    if ($state.Installed) { Write-Info ((T 'KeyInstalled') -f $state.Installed) }
    else { Write-Info (T 'KeyNone') }
    return $state
}

function Clear-LicenseCache {
    Write-Info (T 'CleanCache')
    [void](Invoke-Slmgr -Switch '/deltree')
    Write-Ok (T 'CacheDone')
}

function Install-ProductKey {
    param([Parameter(Mandatory)][string]$Key)
    Write-Info ((T 'ApplyKey') -f $Key)
    $r = Invoke-Slmgr -Switch ('/ipk ' + $Key)
    if ($r.ExitCode -eq 0 -and $r.Output -notmatch '(?i)error') {
        Write-Ok (T 'KeyApplied')
        return $true
    }
    Write-Err ((T 'AtoFailed') -f ($r.Output -replace '\s+', ' '))
    return $false
}

function Invoke-DigitalActivation {
    $r = Invoke-Slmgr -Switch '/ato'
    $flat = ($r.Output -replace '\s+', ' ')
    if ($r.ExitCode -eq 0 -and $flat -notmatch '(?i)(error|failed)') {
        Write-Ok ((T 'AtoDone') -f $flat)
        return $true
    }
    Write-Warn ((T 'AtoFailed') -f $flat)
    Write-Info (T 'KmsHint')
    return $false
}

function Invoke-ActivationMenu {
    Write-Head (T 'ChooseSource')
    Write-Info (T 'SrcBuiltin')
    Write-Info (T 'SrcEnter')
    Write-Info (T 'SrcMassgrave')
    Write-Info (T 'SrcHeu')
    $choice = Read-Host (T 'Input')
    switch ($choice.Trim()) {
        '1' {
            Write-Info (T 'RmdirHint')
            [void](Show-ActivationStatus)
            $clear = Read-Host ((T 'CleanCache') + ' [y/N] ')
            if ($clear -match '^(y|yes)$') { Clear-LicenseCache }
            [void](Invoke-DigitalActivation)
        }
        '2' {
            $key = ''
            while ($true) {
                $key = (Read-Host (T 'SrcEnterKey')).Trim().ToUpper()
                if ($key -match '^[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}-[A-Z0-9]{5}$') { break }
                Write-Err (T 'SrcInvalid')
            }
            if (Install-ProductKey -Key $key) { [void](Invoke-DigitalActivation) }
        }
        '3' {
            Write-Info (T 'Massgrave')
            Start-Process 'https://massgrave.dev/'
        }
        '4' {
            Write-Info (T 'Heu')
            Start-Process 'https://github.com/zbezj/HEU_KMS_Activator'
        }
        default { Write-Warn (T 'Invalid') }
    }
}

# ---------------------------------------------------------------- Office
function Get-OfficeOspp {
    $dirs = @()
    if ($env:ProgramFiles) { $dirs += $env:ProgramFiles }
    $pf86 = [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
    if ($pf86) { $dirs += $pf86 }
    foreach ($ver in @(16, 15, 14)) {
        foreach ($dir in $dirs) {
            foreach ($candidate in @(
                    (Join-Path $dir ('Microsoft Office\root\Office{0}\ospp.vbs' -f $ver)),
                    (Join-Path $dir ('Microsoft Office\Office{0}\ospp.vbs' -f $ver)))) {
                if (Test-Path -LiteralPath $candidate) {
                    return [PSCustomObject]@{ Path = $candidate; Version = ('Office ' + $ver) }
                }
            }
        }
    }
    return $null
}

function Show-OfficeStatus {
    Write-Head (T 'OfficeState')
    $ospp = Get-OfficeOspp
    if (-not $ospp) {
        Write-Warn (T 'OfficeNone')
        Write-Info (T 'OfficeSite')
        return $null
    }
    Write-Ok ((T 'OfficeFound') -f $ospp.Version)
    $r = Invoke-Exe -FilePath $script:Cscript -Arguments @('//nologo', $ospp.Path, '/dstatus')
    $lines = @($r.Output -split "`r?`n")
    $keep = @($lines | Where-Object { $_ -match '(?i)LICENSE STATUS|LICENSE NAME|LICENSE DESCRIPTION|Last 5|Product Key Channel' })
    if ($keep.Count -eq 0) { $keep = $lines }
    foreach ($line in $keep) { Write-Info $line }
    return $ospp
}

function Open-OfficeSite {
    Write-Info (T 'OfficeSite')
    try { Start-Process 'https://www.officetool.plus/zh-cn/' } catch { Write-Err $_.Exception.Message }
}

# ---------------------------------------------------------------- 更新
function Set-RegValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][object]$Value,
        [ValidateSet('String', 'DWord', 'ExpandString', 'MultiString')][string]$Type = 'String'
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        [void](New-Item -Path $Path -Force)
    }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -ErrorAction Stop
}

function Remove-RegValue {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string[]]$Names)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    foreach ($n in $Names) { Remove-ItemProperty -LiteralPath $Path -Name $n -ErrorAction SilentlyContinue }
}

function Clear-UpdateLegacyKeys {
    Remove-RegValue -Path $script:UxKey -Names @(
        'PauseUpdatesStartTime', 'PauseUpdatesExpiryTime',
        'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime',
        'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime',
        'FlightSettingsMaxPauseDays', 'PauseFeatureUpdates', 'PauseQualityUpdates')
    Remove-RegValue -Path $script:LegacyKey -Names @('PausedFeatureStatus', 'PausedQualityStatus')
    Remove-RegValue -Path $script:PolKey -Names @(
        'DeferFeatureUpdates', 'DeferFeatureUpdatesPeriodInDays',
        'DeferQualityUpdates', 'DeferQualityUpdatesPeriodInDays',
        'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesStartTime',
        'TargetReleaseVersion', 'TargetReleaseVersionInfo')
}

function Repair-UpdateServices {
    foreach ($svc in $script:UpdateServices) {
        $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $svc
        if (-not (Test-Path -LiteralPath $key)) { continue }
        $start = (Get-ItemProperty -LiteralPath $key -Name 'Start' -ErrorAction SilentlyContinue).Start
        if ($null -ne $start -and [int]$start -eq 4) {
            Set-ItemProperty -LiteralPath $key -Name 'Start' -Value 3 -Type DWord -ErrorAction SilentlyContinue
        }
    }
}

function Start-UpdateServices {
    foreach ($svc in @('wuauserv', 'bits')) {
        try { Start-Service -Name $svc -ErrorAction Stop } catch { }
    }
    try {
        $gp = Join-Path $script:SysRoot 'System32\gpupdate.exe'
        if (Test-Path -LiteralPath $gp) {
            [void](Invoke-Exe -FilePath $gp -Arguments @('/target:computer', '/force', '/wait:20'))
        }
    } catch { }
}

function Set-UpdateDeferral {
    param([Parameter(Mandatory)][ValidateRange(1, 36500)][int]$Days)
    try {
        $info = Get-OsInfo
        $maxPause = [Math]::Min([Math]::Max($Days, 35), 3650)
        $deferFeat = [Math]::Min($Days, 365)
        $deferQual = [Math]::Min($Days, 30)

        Clear-UpdateLegacyKeys
        $utc = [DateTime]::UtcNow
        $fmt = 'yyyy-MM-ddTHH:mm:ssZ'
        $start = $utc.ToString($fmt)
        $end = $utc.AddDays($Days).ToString($fmt)

        foreach ($n in @('PauseUpdatesStartTime', 'PauseFeatureUpdatesStartTime', 'PauseQualityUpdatesStartTime')) {
            Set-RegValue -Path $script:UxKey -Name $n -Value $start -Type String
        }
        foreach ($n in @('PauseUpdatesExpiryTime', 'PauseFeatureUpdatesEndTime', 'PauseQualityUpdatesEndTime')) {
            Set-RegValue -Path $script:UxKey -Name $n -Value $end -Type String
        }
        Set-RegValue -Path $script:UxKey -Name 'FlightSettingsMaxPauseDays' -Value $maxPause -Type DWord

        if (-not $info.IsHome -and $info.BuildNumber -ge 14393) {
            Set-RegValue -Path $script:PolKey -Name 'DeferFeatureUpdates' -Value 1 -Type DWord
            Set-RegValue -Path $script:PolKey -Name 'DeferFeatureUpdatesPeriodInDays' -Value $deferFeat -Type DWord
            Set-RegValue -Path $script:PolKey -Name 'DeferQualityUpdates' -Value 1 -Type DWord
            Set-RegValue -Path $script:PolKey -Name 'DeferQualityUpdatesPeriodInDays' -Value $deferQual -Type DWord
        }
        if (-not $info.IsHome -and -not [string]::IsNullOrWhiteSpace($info.DisplayVersion)) {
            Set-RegValue -Path $script:PolKey -Name 'TargetReleaseVersion' -Value 1 -Type DWord
            Set-RegValue -Path $script:PolKey -Name 'TargetReleaseVersionInfo' -Value $info.DisplayVersion -Type String
        }
        Repair-UpdateServices
        Start-UpdateServices
        Write-Ok ((T 'DelayDone') -f $Days, $end)
        Write-Info (T 'LocalPolicy')
        return $true
    } catch {
        Write-Err ((T 'DelayFail') -f $_.Exception.Message)
        return $false
    }
}

function Restore-WindowsUpdate {
    try {
        Clear-UpdateLegacyKeys
        if (Test-Path -LiteralPath $script:OwnKey) {
            Remove-Item -LiteralPath $script:OwnKey -Recurse -Force -ErrorAction SilentlyContinue
        }
        Repair-UpdateServices
        Start-UpdateServices
        Write-Ok (T 'RestoreDone')
        Write-Info (T 'LocalPolicy')
        return $true
    } catch {
        Write-Err ((T 'DelayFail') -f $_.Exception.Message)
        return $false
    }
}

function Stop-UpdateServices {
    try {
        foreach ($svc in $script:UpdateServices) {
            try { Stop-Service -Name $svc -Force -ErrorAction Stop } catch { }
            $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $svc
            if (Test-Path -LiteralPath $key) {
                Set-ItemProperty -LiteralPath $key -Name 'Start' -Value 4 -Type DWord -ErrorAction SilentlyContinue
            }
        }
        Write-Ok (T 'StopDone')
        return $true
    } catch {
        Write-Err ((T 'DelayFail') -f $_.Exception.Message)
        return $false
    }
}

function Start-UpdateServicesManual {
    try {
        foreach ($svc in $script:UpdateServices) {
            $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $svc
            if (Test-Path -LiteralPath $key) {
                Set-ItemProperty -LiteralPath $key -Name 'Start' -Value 3 -Type DWord -ErrorAction SilentlyContinue
            }
        }
        Start-UpdateServices
        Write-Ok (T 'StartDone')
        return $true
    } catch {
        Write-Err ((T 'DelayFail') -f $_.Exception.Message)
        return $false
    }
}

function Get-UpdateState {
    $result = @()
    foreach ($pair in @(@($script:UxKey, @('*Pause*', 'FlightSettingsMaxPauseDays')), @($script:PolKey, @('*Defer*', 'TargetReleaseVersion*')))) {
        $path = $pair[0]
        $patterns = $pair[1]
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $p = Get-ItemProperty -LiteralPath $path -ErrorAction SilentlyContinue
        if (-not $p) { continue }
        foreach ($prop in $p.PSObject.Properties) {
            if ($prop.Name -like 'PS*') { continue }
            foreach ($pat in $patterns) {
                if ($prop.Name -like $pat) {
                    $result += ('{0} = {1}' -f $prop.Name, $prop.Value)
                    break
                }
            }
        }
    }
    return $result
}

function Get-ServiceStateText {
    param([string]$Name)
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $svc) { return (T 'Unknown') }
    $state = $svc.Status.ToString()
    $text = switch ($state) {
        'Running' { T 'Running' }
        'Stopped' { T 'Stopped' }
        default   { $state }
    }
    $startMode = '?'
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $Name
    if (Test-Path -LiteralPath $key) {
        $start = (Get-ItemProperty -LiteralPath $key -Name 'Start' -ErrorAction SilentlyContinue).Start
        if ($null -ne $start) {
            $startMode = switch ([int]$start) {
                0 { T 'Disabled' }
                2 { T 'ManualMode' }
                3 { T 'ManualMode' }
                4 { T 'Disabled' }
                default { [string]$start }
            }
        }
    }
    return ('{0} / {1}' -f $text, $startMode)
}

function Show-UpdateStatus {
    Write-Head (T 'UpdateState')
    $values = Get-UpdateState
    if ($values.Count -eq 0) {
        Write-Info (T 'Unknown')
    } else {
        foreach ($v in $values) { Write-Info $v }
    }
    Write-Head (T 'ServiceState')
    foreach ($svc in $script:UpdateServices) {
        Write-Info ((T 'InstallSvc') -f $svc, (Get-ServiceStateText -Name $svc))
    }
}

function Show-Status {
    $info = Get-OsInfo
    Write-Head (T 'Summary')
    Write-Info ((T 'Edition') -f $info.Edition, $info.Build, $info.DisplayVersion)
    [void](Show-ActivationStatus)
    Write-Host ''
    Show-UpdateStatus
    Write-Host ''
    [void](Show-OfficeStatus)
}

# ---------------------------------------------------------------- 菜单
function Show-Menu {
    while ($true) {
        Write-Host ''
        Write-Head (T 'MenuTitle')
        Write-Info (T 'MenuActivate')
        Write-Info (T 'MenuStatus')
        Write-Info (T 'MenuOffice')
        Write-Info (T 'MenuOfficeUrl')
        Write-Info (T 'MenuDelay')
        Write-Info (T 'MenuRestore')
        Write-Info (T 'MenuStop')
        Write-Info (T 'MenuStart')
        Write-Info (T 'MenuExit')
        $choice = (Read-Host (T 'Input')).Trim()
        switch ($choice) {
            '1' { Invoke-ActivationMenu }
            '2' { Show-Status }
            '3' { [void](Show-OfficeStatus) }
            '4' { Open-OfficeSite }
            '5' {
                $days = 30
                $raw = (Read-Host (T 'DaysInput')).Trim()
                if ($raw) {
                    $n = 0
                    if ([int]::TryParse($raw, [ref]$n) -and $n -ge 1 -and $n -le 36500) { $days = $n } else { Write-Err (T 'DaysInvalid') }
                }
                [void](Set-UpdateDeferral -Days $days)
            }
            '6' { [void](Restore-WindowsUpdate) }
            '7' { [void](Stop-UpdateServices) }
            '8' { [void](Start-UpdateServicesManual) }
            '0' { return }
            default { Write-Warn (T 'Invalid') }
        }
    }
}

# ---------------------------------------------------------------- 主流程
$info = Get-OsInfo
if (-not $info.IsWin10Plus) {
    Write-Err ((T 'OsUnsupported') -f $info.Version)
    exit 1
}

Write-Host ''
Write-Head (T 'Title')
Write-Info ((T 'Edition') -f $info.Edition, $info.Build, $info.DisplayVersion)

$anyAction = $Status -or $Activate -or $OfficeStatus -or $OpenOfficeSite -or $Delay -or $Restore -or $StopServices -or $StartServices
$needsAdmin = $Activate -or $Delay -or $Restore -or $StopServices -or $StartServices

if (-not (Test-IsAdmin)) {
    Write-Warn (T 'NotAdmin')
    if ($needsAdmin) {
        if ($NoElevate) {
            Write-Info (T 'AdminFail')
        } else {
            Write-Info (T 'Admin')
            $pass = @()
            if ($Status) { $pass += '-Status' }
            if ($Activate) { $pass += '-Activate' }
            if ($OfficeStatus) { $pass += '-OfficeStatus' }
            if ($OpenOfficeSite) { $pass += '-OpenOfficeSite' }
            if ($Delay) { $pass += '-Delay'; $pass += '-DelayDays'; $pass += [string]$DelayDays }
            if ($Restore) { $pass += '-Restore' }
            if ($StopServices) { $pass += '-StopServices' }
            if ($StartServices) { $pass += '-StartServices' }
            if ($ProductKey) { $pass += '-ProductKey'; $pass += $ProductKey }
            if ($Lang) { $pass += '-Lang'; $pass += $Lang }
            Request-Elevation -ScriptPath $PSCommandPath -Arguments $pass
            exit 0
        }
    }
}

if ($anyAction) {
    if ($Status) { Show-Status }
    if ($Activate) {
        if ($ProductKey) {
            if (Install-ProductKey -Key $ProductKey.Trim().ToUpper()) { [void](Invoke-DigitalActivation) }
        } else {
            Invoke-ActivationMenu
        }
    }
    if ($OfficeStatus) { [void](Show-OfficeStatus) }
    if ($OpenOfficeSite) { Open-OfficeSite }
    if ($Delay) { [void](Set-UpdateDeferral -Days $DelayDays) }
    if ($Restore) { [void](Restore-WindowsUpdate) }
    if ($StopServices) { [void](Stop-UpdateServices) }
    if ($StartServices) { [void](Start-UpdateServicesManual) }
    Write-Host ''
    Write-Info (T 'Done')
    exit 0
}

Show-Menu
exit 0
