#Requires -Version 5.1
<#
  win_opt.ps1  v2.0
  Windows 激活 / 更新控制工具（PowerShell 版，与 win_opt.bat 功能一致）

  ------------------------------------------------------------------
  编码说明（与 bat 版的差异所在）：
    本文件保存为 UTF-8 with BOM。
      * PowerShell 5.1 见到 BOM 会强制按 UTF-8 解析脚本；
      * PowerShell 7.x 默认即 UTF-8；
      * 因此中文文本不受系统 ANSI 代码页影响，无需 chcp 探测与切换。
    控制台输出走 Unicode 通道（Write-Host），不经代码页转换；
    中文能否正确显示仅取决于控制台字体（Win10+ 默认字体已含中日韩字形）。
    注意：不要在本脚本内执行 chcp 65001，否则 cscript/slmgr 的
    ANSI 输出会被按 UTF-8 解读而出现乱码。

  维护须知：
    所有界面文本集中在 Get-StringsZH / Get-StringsEN 两个哈希表，
    键名必须严格一致；界面函数只通过 $Msg.<Key> 取词，禁止内联中文。
  ------------------------------------------------------------------
#>

$ErrorActionPreference = 'Continue'

# ============================================================
#  常量
# ============================================================
$script:AppVersion = 'v2.0'
$script:UXKEY      = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$script:POLKEY     = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$script:LEGAKEY    = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings'
$script:CFGKEY     = 'HKLM:\SOFTWARE\WinOpt\UpdateDelay'
$script:OfficeUrl  = 'https://www.officetool.plus/zh-cn/'
$script:Massgrave  = 'https://massgrave.dev/'
$script:HeuUrl     = 'https://github.com/zbezj/HEU_KMS_Activator'

# ============================================================
#  文本资源
# ============================================================
function Get-StringsZH {
    @{
        App            = 'Windows 激活与更新控制工具 ' + $script:AppVersion
        Sep            = ('=' * 60)
        Sep2           = ('-' * 60)
        BadChoice      = '输入无效，请重新选择。'
        Back           = '按任意键返回...'
        Wait           = '正在写入注册表，请稍候...'
        AdminWarn1     = '[权限不足] 本工具需要写入 HKLM 注册表，必须提升权限。'
        AdminWarn2     = '是否以管理员身份重新启动？（Y 重启 / 其他键退出）'
        AdminRelaunch  = '正在请求管理员权限...'

        CodeLine1      = '脚本编码: UTF-8 (BOM)    控制台代码页: {0}'
        CodeLine2      = '无需切换代码页，中文由系统字体渲染。'
        LangQ          = '请选择界面语言'
        OptEn          = '[1] English'
        OptZh          = '[2] 简体中文'
        LangTip        = '若中文显示为方框或乱码，请按 1 使用英文界面。'

        MainTitle      = '系统激活与更新控制程序'
        Main1          = '1. 激活 Windows 和 Office'
        Main2          = '2. Windows 更新控制'
        Main3          = '3. 退出程序'
        SysLabel       = '当前系统:'
        BuildLabel     = '内部版本:'
        Sel13          = '请输入选择 1-3'
        Sel14          = '请输入选择 1-4'
        Sel15          = '请输入选择 1-5'
        Sel12          = '请输入选择 1-2'
        SelYN          = 'Y 确认 / N 取消'

        ActTitle       = 'Windows 和 Office 激活'
        ActWarn1       = '警告: 选项 1-3 需要联网，并会打开第三方站点。'
        ActWarn2       = '第三方资源存在合规与安全风险，建议优先使用正版授权。'
        Act1           = '1. 命令行激活（联网，massgrave.dev）'
        Act2           = '2. HEU 激活工具（支持离线）'
        Act3           = '3. 下载并安装 Office（推荐地址）'
        Act4           = '4. 查看激活状态'
        Act5           = '5. 返回主菜单'

        IrmTitle       = 'Windows 和 Office 激活脚本（联网）'
        Irm1           = '正在打开脚本下载地址，请确保网络连接正常...'

        HeuTitle       = 'HEU 激活工具（支持离线）'
        HeuOpen        = '正在打开项目主页...'
        Mirror1        = '备用地址 1:'
        Mirror2        = '备用地址 2:'
        Mirror3        = '备用地址 3:'
        Password       = '密码: '
        HeuNote1       = '蓝奏云链接经常失效，可将链接中的 lanzoup 依次替换为'
        HeuNote2       = 'lanzouh、lanzous、lanzousi、lanzoux、lanzouw、lanzouo 重试。'

        OffTitle       = 'Office 安装（推荐下载地址）'
        Off1           = '本工具不提供 Office 安装包，仅给出第三方下载站点:'
        Off2           = '推荐地址:'
        Off3           = '该站点为第三方平台，请自行核对版本与来源，注意甄别捆绑组件。'
        Off4           = '安装后可返回选项 4 查看激活状态。'

        StTitle        = '激活状态查询工具'
        St1            = '[1] Windows 激活状态'
        StPerm         = '永久激活状态:'
        StDetail       = '激活详细信息:'
        StIid          = '安装 ID:'
        St2            = '[2] Office 激活状态'
        StDetect       = '检测到 {0}...'
        StX86          = '32 位'
        StNoOff        = '未检测到 Office 或版本不受支持。'
        StNoOff2       = '可用菜单 3 获取 Office 安装地址。'
        St3            = '[3] 系统信息'
        StOs           = '操作系统版本:'
        StArch         = '系统类型:'
        StPid          = '产品 ID:'
        StWarn         = '注意: 激活密钥属于敏感数据，请妥善保管。'

        UpTitle        = 'Windows 更新控制'
        Up1            = '1. 设置延迟更新'
        Up2            = '2. 恢复 Windows 更新'
        Up3            = '3. 查看当前更新状态'
        Up4            = '4. 返回主菜单'
        UpHint         = '可设置 1 - 36500 天，一次写入即生效。'

        DlTitle        = '设置延迟更新'
        DlIn           = '延迟更新的天数（1-36500），直接回车取消'
        DlBad          = '输入无效，请输入纯数字。'
        DlRange        = '超出范围，请输入 1 - 36500。'
        DlFail         = '写入失败，请确认已以管理员身份运行。'

        OkTitle        = '操作完成'
        OkDays         = '延迟天数: {0} 天'
        OkResult       = '执行结果: 已生效'
        OkTip1         = '打开「设置 → Windows 更新」可查看暂停期。'
        OkTip2         = '如需提前恢复，请选择菜单 2。'

        RsTitle        = '恢复 Windows 更新'
        Rs1            = '正在清除全部延迟设置...'
        RsOk           = '已恢复 Windows 更新。'

        SsTitle        = '当前 Windows 更新状态'
        Ss1            = '[暂停设置]'
        Ss2            = '[策略延期与版本锁定]'
        NotConfigured  = '（未配置）'

        ExTitle        = '安全退出'
        Ex1            = '感谢使用 Windows 激活与更新控制工具。'
        Ex2            = '按任意键退出...'
    }
}

function Get-StringsEN {
    @{
        App            = 'Windows Activation and Update Toolkit ' + $script:AppVersion
        Sep            = ('=' * 60)
        Sep2           = ('-' * 60)
        BadChoice      = 'Invalid input, please try again.'
        Back           = 'Press any key to return...'
        Wait           = 'Writing registry values, please wait...'
        AdminWarn1     = '[Admin required] This tool writes to HKLM and needs elevation.'
        AdminWarn2     = 'Relaunch with administrator rights? (Y relaunch / any other key to exit)'
        AdminRelaunch  = 'Requesting administrator rights...'

        CodeLine1      = 'Script encoding: UTF-8 (BOM)    Console code page: {0}'
        CodeLine2      = 'No code page switch needed; Chinese is rendered by the system font.'
        LangQ          = 'Select interface language'
        OptEn          = '[1] English'
        OptZh          = '[2] Chinese (Simplified)'
        LangTip        = 'If Chinese text shows as boxes, press 1 for the English interface.'

        MainTitle      = 'System Activation and Update Toolkit'
        Main1          = '1. Activate Windows and Office'
        Main2          = '2. Windows Update control'
        Main3          = '3. Exit'
        SysLabel       = 'Current system:'
        BuildLabel     = 'Build:'
        Sel13          = 'Enter 1-3'
        Sel14          = 'Enter 1-4'
        Sel15          = 'Enter 1-5'
        Sel12          = 'Enter 1-2'
        SelYN          = 'Y confirm / N cancel'

        ActTitle       = 'Windows and Office Activation'
        ActWarn1       = 'Warning: options 1-3 need Internet access and open third-party sites.'
        ActWarn2       = 'Third-party sources carry compliance and security risks.'
        Act1           = '1. Command-line activation - online, massgrave.dev'
        Act2           = '2. HEU activator - supports offline use'
        Act3           = '3. Download and install Office - recommended source'
        Act4           = '4. Check activation status'
        Act5           = '5. Back to main menu'

        IrmTitle       = 'Windows and Office Activation Script - online'
        Irm1           = 'Opening the download page, make sure the network is available...'

        HeuTitle       = 'HEU Activator - supports offline use'
        HeuOpen        = 'Opening the project page...'
        Mirror1        = 'Mirror 1:'
        Mirror2        = 'Mirror 2:'
        Mirror3        = 'Mirror 3:'
        Password       = 'password: '
        HeuNote1       = 'The lanzoup link often expires; replace lanzoup in the URL with'
        HeuNote2       = 'lanzouh, lanzous, lanzousi, lanzoux, lanzouw or lanzouo and retry.'

        OffTitle       = 'Office Installation - Recommended Source'
        Off1           = 'No Office installer bundled; a third-party download site is provided:'
        Off2           = 'Recommended URL:'
        Off3           = 'Operated by a third party; verify the build and watch for bundles.'
        Off4           = 'After installation, use option 4 to check activation status.'

        StTitle        = 'Activation Status'
        St1            = '[1] Windows activation status'
        StPerm         = 'Permanent activation status:'
        StDetail       = 'Activation details:'
        StIid          = 'Installation ID:'
        St2            = '[2] Office activation status'
        StDetect       = 'Detected {0}...'
        StX86          = '32-bit'
        StNoOff        = 'Office not detected, or the version is not supported.'
        StNoOff2       = 'Use menu 3 to get an Office download link.'
        St3            = '[3] System information'
        StOs           = 'OS version:'
        StArch         = 'Architecture:'
        StPid          = 'Product ID:'
        StWarn         = 'Note: activation keys are sensitive data, keep them safe.'

        UpTitle        = 'Windows Update Control'
        Up1            = '1. Set update delay'
        Up2            = '2. Restore Windows Update'
        Up3            = '3. Show current update status'
        Up4            = '4. Back to main menu'
        UpHint         = 'Range 1 - 36500 days, one write takes effect immediately.'

        DlTitle        = 'Set Update Delay'
        DlIn           = 'Days to delay (1-36500), press Enter to cancel'
        DlBad          = 'Invalid input, digits only.'
        DlRange        = 'Out of range, enter 1 - 36500.'
        DlFail         = 'Write failed, make sure the script runs as administrator.'

        OkTitle        = 'Completed'
        OkDays         = 'Delay days: {0}'
        OkResult       = 'Result: applied'
        OkTip1         = 'Open Settings - Windows Update to check the pause period.'
        OkTip2         = 'Choose menu 2 to restore earlier.'

        RsTitle        = 'Restore Windows Update'
        Rs1            = 'Clearing all delay settings...'
        RsOk           = 'Windows Update has been restored.'

        SsTitle        = 'Current Windows Update Status'
        Ss1            = '[Pause settings]'
        Ss2            = '[Policy deferral and version pin]'
        NotConfigured  = '(not configured)'

        ExTitle        = 'Exit'
        Ex1            = 'Thanks for using the Windows Activation and Update Toolkit.'
        Ex2            = 'Press any key to exit...'
    }
}

# ============================================================
#  通用输出
# ============================================================
function Write-Sep {
    param([string]$Text)
    Write-Host $Text -ForegroundColor DarkCyan
}

function Show-Header {
    param([string]$Title)
    Write-Host ''
    Write-Sep $Msg.Sep
    Write-Host ('  ' + $Title) -ForegroundColor White
    Write-Sep $Msg.Sep
}

function Pause-Any {
    param([string]$Text)
    if (-not $Text) { $Text = $Msg.Back }
    Write-Host ''
    Write-Host ('  ' + $Text) -ForegroundColor DarkGray
    try { [void][Console]::ReadKey($true) } catch { try { Read-Host | Out-Null } catch { } }
}

function Read-Choice {
    param([string]$Prompt, [string[]]$Valid)
    for ($i = 0; $i -lt 20; $i++) {
        $raw = $null
        try { $raw = Read-Host -Prompt ('  ' + $Prompt) } catch { return $null }
        if ($null -eq $raw) { return $null }
        $raw = $raw.Trim()
        if ($Valid -contains $raw) { return $raw }
        Write-Host ('  ' + $Msg.BadChoice) -ForegroundColor Yellow
    }
    return $null
}

function Set-WindowTitle {
    param([string]$Title)
    try { $Host.UI.RawUI.WindowTitle = $Title } catch { }
}

# ============================================================
#  系统信息
# ============================================================
function Get-SystemInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p  = Get-ItemProperty -Path $cv -ErrorAction SilentlyContinue
    $edition = 'Unknown'; $build = '0'; $disp = ''
    if ($p) {
        if ($p.EditionID)      { $edition = [string]$p.EditionID }
        if ($p.CurrentBuild)   { $build   = [string]$p.CurrentBuild }
        if ($p.DisplayVersion) { $disp    = [string]$p.DisplayVersion }
    }
    [PSCustomObject]@{
        Edition        = $edition
        Build          = [int]$build
        DisplayVersion = $disp
        IsHome         = ($edition -like '*Core*')
        ProductId      = if ($p -and $p.ProductId) { [string]$p.ProductId } else { '' }
    }
}

function Test-Admin {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $pr = New-Object Security.Principal.WindowsPrincipal($id)
        return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}

# ============================================================
#  注册表工具
# ============================================================
function Test-RegKey {
    param([string]$Path)
    return (Test-Path -LiteralPath $Path)
}

function Set-RegValue {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'String')
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force -ErrorAction SilentlyContinue | Out-Null
    }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Type -ErrorAction Stop
}

function Remove-RegValue {
    param([string]$Path, [string[]]$Names)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    foreach ($n in $Names) {
        Remove-ItemProperty -LiteralPath $Path -Name $n -ErrorAction SilentlyContinue
    }
}

function Clear-LegacyKeys {
    Remove-RegValue -Path $script:UXKEY -Names @(
        'PauseUpdatesStartTime','PauseUpdatesExpiryTime',
        'PauseFeatureUpdatesStartTime','PauseFeatureUpdatesEndTime',
        'PauseQualityUpdatesStartTime','PauseQualityUpdatesEndTime',
        'FlightSettingsMaxPauseDays','PauseFeatureUpdates','PauseQualityUpdates')
    Remove-RegValue -Path $script:LEGAKEY -Names @('PausedFeatureStatus','PausedQualityStatus')
    Remove-RegValue -Path $script:POLKEY -Names @(
        'DeferFeatureUpdates','DeferFeatureUpdatesPeriodInDays',
        'DeferQualityUpdates','DeferQualityUpdatesPeriodInDays',
        'PauseFeatureUpdatesStartTime','PauseQualityUpdatesStartTime',
        'TargetReleaseVersion','TargetReleaseVersionInfo')
}

function Repair-UpdateServices {
    # 仅把被禁用的更新相关服务改回「手动」，不覆盖用户其他改动
    foreach ($svc in @('wuauserv','UsoSvc','bits','WaaSMedicSvc')) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $svc
        if (-not (Test-Path -LiteralPath $k)) { continue }
        $start = (Get-ItemProperty -LiteralPath $k -Name 'Start' -ErrorAction SilentlyContinue).Start
        if ($null -ne $start -and [int]$start -eq 4) {
            Set-ItemProperty -LiteralPath $k -Name 'Start' -Value 3 -Type DWord -ErrorAction SilentlyContinue
        }
    }
}

function Start-UpdateServices {
    foreach ($svc in @('wuauserv','bits')) {
        try { Start-Service -Name $svc -ErrorAction Stop } catch { }
    }
    try { & gpupdate.exe /target:computer /force /wait:20 2>&1 | Out-Null } catch { }
}

# ============================================================
#  一、激活与 Office 安装
# ============================================================
function Send-OfficeInstall {
    Clear-Host
    Show-Header $Msg.OffTitle
    Write-Host ''
    Write-Host ('  ' + $Msg.Off1) -ForegroundColor Gray
    Write-Host ''
    Write-Host ('  ' + $Msg.Off2) -ForegroundColor White
    Write-Host ('  ' + $script:OfficeUrl) -ForegroundColor Green
    Write-Host ''
    Write-Host ('  ' + $Msg.Off3) -ForegroundColor Yellow
    Write-Host ('  ' + $Msg.Off4) -ForegroundColor Gray
    Pause-Any
    try { Start-Process $script:OfficeUrl } catch {
        Write-Host ('  ' + $script:OfficeUrl) -ForegroundColor Green
    }
}

function Send-OnlineActivation {
    Clear-Host
    Show-Header $Msg.IrmTitle
    Write-Host ''
    Write-Host ('  ' + $Msg.Irm1) -ForegroundColor Gray
    Write-Host ''
    try { Start-Process $script:Massgrave } catch { }
    Pause-Any
}

function Send-HeuDownload {
    Clear-Host
    Show-Header $Msg.HeuTitle
    Write-Host ''
    Write-Host ('  ' + $Msg.HeuOpen) -ForegroundColor Gray
    try { Start-Process $script:HeuUrl } catch { }
    Write-Host ''
    Write-Host ('  ' + $Msg.Mirror1) -ForegroundColor White
    Write-Host '  https://wwi.lanzoup.com/b05gumbe   ' -NoNewline
    Write-Host ($Msg.Password + '9xum') -ForegroundColor Yellow
    Write-Host ('  ' + $Msg.Mirror2) -ForegroundColor White
    Write-Host '  https://pan.baidu.com/s/14U3zIG4tG6ZdMBrHaPaLzw?pwd=c65c'
    Write-Host ('  ' + $Msg.Mirror3) -ForegroundColor White
    Write-Host ('  ' + $script:HeuUrl + '/releases')
    Write-Host ''
    Write-Host ('  ' + $Msg.HeuNote1) -ForegroundColor DarkGray
    Write-Host ('  ' + $Msg.HeuNote2) -ForegroundColor DarkGray
    Pause-Any
}

function Invoke-Slmgr {
    param([string]$Switch)
    $slmgr = Join-Path $env:SystemRoot 'system32\slmgr.vbs'
    if (-not (Test-Path -LiteralPath $slmgr)) {
        Write-Host '  slmgr.vbs not found' -ForegroundColor Red
        return
    }
    try { & cscript.exe //nologo $slmgr $Switch 2>&1 | ForEach-Object { Write-Host ('  ' + $_) } }
    catch { Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Red }
}

function Get-OfficeOsppPath {
    $result = New-Object System.Collections.ArrayList
    $dirs = @()
    if ($env:ProgramFiles) { $dirs += $env:ProgramFiles }
    $pf86 = ${env:ProgramFiles(x86)}
    if ($pf86) { $dirs += $pf86 }
    foreach ($v in @(16,15,14)) {
        foreach ($d in $dirs) {
            $c = Join-Path $d ('Microsoft Office\Office' + $v + '\ospp.vbs')
            if (Test-Path -LiteralPath $c) {
                [void]$result.Add([PSCustomObject]@{ Path = $c; Version = ('Office' + $v); Is32 = ($d -eq $pf86) })
            }
        }
    }
    if ($result.Count -gt 0) { return $result[0] }
    return $null
}

function Show-ActivationStatus {
    Clear-Host
    Set-WindowTitle $Msg.StTitle
    Show-Header $Msg.StTitle

    Write-Host ''
    Write-Host ('  ' + $Msg.St1) -ForegroundColor Cyan
    Write-Sep $Msg.Sep2
    Write-Host ('  ' + $Msg.StPerm) -ForegroundColor Gray
    Invoke-Slmgr -Switch '-xpr'
    Write-Host ''
    Write-Host ('  ' + $Msg.StDetail) -ForegroundColor Gray
    Invoke-Slmgr -Switch '-dli'
    Write-Host ''
    Write-Host ('  ' + $Msg.StIid) -ForegroundColor Gray
    Invoke-Slmgr -Switch '/dti'

    Write-Host ''
    Write-Host ('  ' + $Msg.St2) -ForegroundColor Cyan
    Write-Sep $Msg.Sep2
    $ospp = Get-OfficeOsppPath
    if ($ospp) {
        $ver = $ospp.Version
        if ($ospp.Is32) { $ver = $ver + ' ' + $Msg.StX86 }
        Write-Host ('  ' + ($Msg.StDetect -f $ver)) -ForegroundColor Gray
        Write-Host ''
        try {
            $lines = & cscript.exe //nologo $ospp.Path /dstatus 2>&1
            $hit = $lines | Select-String -Pattern 'LICENSE STATUS','Last 5','Product Key Channel'
            if ($hit) { $hit | ForEach-Object { Write-Host ('  ' + $_.Line) } }
            else { $lines | ForEach-Object { Write-Host ('  ' + $_) } }
        } catch {
            Write-Host ('  ' + $Msg.StNoOff) -ForegroundColor Yellow
        }
    } else {
        Write-Host ('  ' + $Msg.StNoOff) -ForegroundColor Yellow
        Write-Host ('  ' + $Msg.StNoOff2) -ForegroundColor Gray
    }

    Write-Host ''
    Write-Host ('  ' + $Msg.St3) -ForegroundColor Cyan
    Write-Sep $Msg.Sep2
    Write-Host ('  ' + $Msg.StOs) -ForegroundColor Gray
    Write-Host ('  ' + [Environment]::OSVersion.VersionString)
    Write-Host ''
    Write-Host ('  ' + $Msg.StArch) -ForegroundColor Gray
    Write-Host ('  ' + $env:PROCESSOR_ARCHITECTURE)
    Write-Host ''
    Write-Host ('  ' + $Msg.StPid) -ForegroundColor Gray
    Write-Host ('  ' + $script:Info.ProductId)

    Write-Host ''
    Write-Sep $Msg.Sep
    Write-Host ('  ' + $Msg.StWarn) -ForegroundColor Yellow
    Write-Sep $Msg.Sep
    Pause-Any
    Set-WindowTitle $Msg.App
}

function Show-ActivateMenu {
    while ($true) {
        Clear-Host
        Set-WindowTitle $Msg.ActTitle
        Show-Header $Msg.ActTitle
        Write-Host ''
        Write-Host ('  ' + $Msg.ActWarn1) -ForegroundColor Yellow
        Write-Host ('  ' + $Msg.ActWarn2) -ForegroundColor Yellow
        Write-Host ''
        Write-Host ('    ' + $Msg.Act1) -ForegroundColor White
        Write-Host ('    ' + $Msg.Act2) -ForegroundColor White
        Write-Host ('    ' + $Msg.Act3) -ForegroundColor White
        Write-Host ('    ' + $Msg.Act4) -ForegroundColor White
        Write-Host ('    ' + $Msg.Act5) -ForegroundColor White
        Write-Host ''
        Write-Sep $Msg.Sep

        $c = Read-Choice -Prompt $Msg.Sel15 -Valid @('1','2','3','4','5')
        if (-not $c) { return }
        switch ($c) {
            '1' { Send-OnlineActivation }
            '2' { Send-HeuDownload }
            '3' { Send-OfficeInstall }
            '4' { Show-ActivationStatus }
            '5' { return }
        }
    }
}

# ============================================================
#  二、Windows 更新控制
# ============================================================
function Set-UpdateDelay {
    Clear-Host
    Set-WindowTitle $Msg.DlTitle
    Show-Header $Msg.DlTitle

    $days = 0
    while ($true) {
        Write-Host ''
        $raw = $null
        try { $raw = Read-Host -Prompt ('  ' + $Msg.DlIn) } catch { return }
        if ($null -eq $raw) { return }
        $raw = $raw.Trim()
        if ($raw -eq '') { return }
        if ($raw -notmatch '^[1-9][0-9]*$') {
            Write-Host ('  ' + $Msg.DlBad) -ForegroundColor Yellow
            continue
        }
        $days = [int]$raw
        if ($days -gt 36500) {
            Write-Host ('  ' + $Msg.DlRange) -ForegroundColor Yellow
            continue
        }
        break
    }

    $ok = Read-Choice -Prompt ($Msg.SelYN + '  [ ' + $days + ' ]') -Valid @('Y','y','N','n')
    if (-not $ok) { return }
    if ($ok -eq 'N' -or $ok -eq 'n') { return }

    # 写入目标截止日 = 当前 UTC + N 天，无后台常驻进程
    $maxPause  = [Math]::Min([Math]::Max($days, 35), 3650)
    $deferFeat = [Math]::Min($days, 365)
    $deferQual = [Math]::Min($days, 30)

    Write-Host ''
    Write-Host ('  ' + $Msg.Wait) -ForegroundColor Gray

    Clear-LegacyKeys
    $utc  = [DateTime]::UtcNow
    $fmt  = 'yyyy-MM-ddTHH:mm:ssZ'
    $start = $utc.ToString($fmt)
    $end   = $utc.AddDays($days).ToString($fmt)

    $failed = $false
    try {
        foreach ($n in @('PauseUpdatesStartTime','PauseFeatureUpdatesStartTime','PauseQualityUpdatesStartTime')) {
            Set-RegValue -Path $script:UXKEY -Name $n -Value $start -Type String
        }
        foreach ($n in @('PauseUpdatesExpiryTime','PauseFeatureUpdatesEndTime','PauseQualityUpdatesEndTime')) {
            Set-RegValue -Path $script:UXKEY -Name $n -Value $end -Type String
        }
        Set-RegValue -Path $script:UXKEY -Name 'FlightSettingsMaxPauseDays' -Value $maxPause -Type DWord
    } catch {
        $failed = $true
    }

    if ($failed) {
        Write-Host ''
        Write-Host ('  ' + $Msg.DlFail) -ForegroundColor Red
        Pause-Any
        return
    }

    # 官方延期策略（家庭版 / 低版本不支持时自动跳过）
    if (-not $script:Info.IsHome -and $script:Info.Build -ge 14393) {
        try {
            Set-RegValue -Path $script:POLKEY -Name 'DeferFeatureUpdates' -Value 1 -Type DWord
            Set-RegValue -Path $script:POLKEY -Name 'DeferFeatureUpdatesPeriodInDays' -Value $deferFeat -Type DWord
            Set-RegValue -Path $script:POLKEY -Name 'DeferQualityUpdates' -Value 1 -Type DWord
            Set-RegValue -Path $script:POLKEY -Name 'DeferQualityUpdatesPeriodInDays' -Value $deferQual -Type DWord
        } catch { }
    }

    # 锁定当前功能更新版本
    if (-not $script:Info.IsHome -and $script:Info.DisplayVersion) {
        try {
            Set-RegValue -Path $script:POLKEY -Name 'TargetReleaseVersion' -Value 1 -Type DWord
            Set-RegValue -Path $script:POLKEY -Name 'TargetReleaseVersionInfo' -Value $script:Info.DisplayVersion -Type String
        } catch { }
    }

    Repair-UpdateServices
    Start-UpdateServices

    Clear-Host
    Show-Header $Msg.OkTitle
    Write-Host ''
    Write-Host ('  ' + ($Msg.OkDays -f $days)) -ForegroundColor Green
    Write-Host ('  ' + $Msg.OkResult) -ForegroundColor Green
    Write-Host ''
    Write-Host ('  ' + $Msg.OkTip1) -ForegroundColor Gray
    Write-Host ('  ' + $Msg.OkTip2) -ForegroundColor Gray
    Write-Host ''
    Write-Sep $Msg.Sep
    Pause-Any
}

function Invoke-RestoreUpdate {
    Clear-Host
    Set-WindowTitle $Msg.RsTitle
    Show-Header $Msg.RsTitle
    Write-Host ''
    Write-Host ('  ' + $Msg.Rs1) -ForegroundColor Gray

    Clear-LegacyKeys
    Remove-Item -LiteralPath $script:CFGKEY -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath 'HKLM:\SOFTWARE\WinOpt' -Recurse -Force -ErrorAction SilentlyContinue
    Repair-UpdateServices
    Start-UpdateServices

    Write-Host ''
    Write-Host ('  ' + $Msg.RsOk) -ForegroundColor Green
    Pause-Any
}

function Show-UpdateStatus {
    Clear-Host
    Set-WindowTitle $Msg.SsTitle
    Show-Header $Msg.SsTitle

    Write-Host ''
    Write-Host ('  ' + $Msg.Ss1) -ForegroundColor Cyan
    Write-Host ('  ' + $script:UXKEY) -ForegroundColor DarkGray
    $u = Get-ItemProperty -LiteralPath $script:UXKEY -ErrorAction SilentlyContinue
    $shown = $false
    if ($u) {
        $names = $u.PSObject.Properties.Name | Where-Object { $_ -like '*Pause*' }
        foreach ($n in $names) {
            Write-Host ('    {0} = {1}' -f $n, $u.$n)
            $shown = $true
        }
    }
    if (-not $shown) { Write-Host ('    ' + $Msg.NotConfigured) -ForegroundColor DarkGray }

    Write-Host ''
    Write-Host ('  ' + $Msg.Ss2) -ForegroundColor Cyan
    Write-Host ('  ' + $script:POLKEY) -ForegroundColor DarkGray
    $p = Get-ItemProperty -LiteralPath $script:POLKEY -ErrorAction SilentlyContinue
    $shown = $false
    if ($p) {
        $names = $p.PSObject.Properties.Name | Where-Object { $_ -like '*Defer*' -or $_ -like 'TargetReleaseVersion*' }
        foreach ($n in $names) {
            Write-Host ('    {0} = {1}' -f $n, $p.$n)
            $shown = $true
        }
    }
    if (-not $shown) { Write-Host ('    ' + $Msg.NotConfigured) -ForegroundColor DarkGray }

    Pause-Any
}

function Show-UpdateMenu {
    while ($true) {
        Clear-Host
        Set-WindowTitle $Msg.UpTitle
        Show-Header $Msg.UpTitle
        Write-Host ''
        Write-Host ('    ' + $Msg.Up1) -ForegroundColor White
        Write-Host ('    ' + $Msg.Up2) -ForegroundColor White
        Write-Host ('    ' + $Msg.Up3) -ForegroundColor White
        Write-Host ('    ' + $Msg.Up4) -ForegroundColor White
        Write-Host ''
        Write-Sep $Msg.Sep2
        Write-Host ('    ' + $Msg.UpHint) -ForegroundColor Gray
        Write-Sep $Msg.Sep

        $c = Read-Choice -Prompt $Msg.Sel14 -Valid @('1','2','3','4')
        if (-not $c) { return }
        switch ($c) {
            '1' { Set-UpdateDelay }
            '2' { Invoke-RestoreUpdate }
            '3' { Show-UpdateStatus }
            '4' { return }
        }
    }
}

# ============================================================
#  语言选择（首屏）
# ============================================================
function Select-Language {
    $cp = ''
    try { $cp = [string](chcp) } catch { }
    if ($cp -match '(\d+)') { $cp = $Matches[1] } else { $cp = 'unknown' }

    while ($true) {
        Clear-Host
        $zh = Get-StringsZH
        $en = Get-StringsEN
        Write-Host ''
        Write-Sep $zh.Sep
        Write-Host ('  ' + $zh.App) -ForegroundColor White
        Write-Sep $zh.Sep
        Write-Host ''
        Write-Host ('  ' + ($zh.CodeLine1 -f $cp)) -ForegroundColor DarkGray
        Write-Host ('  ' + $zh.CodeLine2) -ForegroundColor DarkGray
        Write-Host ''
        Write-Host ('  ' + $zh.LangQ + ' / ' + $en.LangQ) -ForegroundColor Cyan
        Write-Host ''
        Write-Host ('    ' + $en.OptEn) -ForegroundColor White
        Write-Host ('    ' + $zh.OptZh) -ForegroundColor White
        Write-Host ''
        Write-Host ('  ' + $zh.LangTip) -ForegroundColor Yellow
        Write-Host ('  ' + $en.LangTip) -ForegroundColor DarkGray
        Write-Host ''
        Write-Sep $zh.Sep

        $c = Read-Choice -Prompt '1-2' -Valid @('1','2')
        if (-not $c) { return $null }
        if ($c -eq '2') { return $zh }
        return $en
    }
}

# ============================================================
#  主流程
# ============================================================
function Start-MainMenu {
    while ($true) {
        Clear-Host
        Set-WindowTitle $Msg.App
        Show-Header $Msg.MainTitle
        Write-Host ''
        Write-Host ('    ' + $Msg.Main1) -ForegroundColor White
        Write-Host ''
        Write-Host ('    ' + $Msg.Main2) -ForegroundColor White
        Write-Host ''
        Write-Host ('    ' + $Msg.Main3) -ForegroundColor White
        Write-Host ''
        Write-Sep $Msg.Sep2
        Write-Host ('    {0} {1}    {2} {3}' -f $Msg.SysLabel, $script:Info.Edition, $Msg.BuildLabel, $script:Info.Build) -ForegroundColor Gray
        Write-Sep $Msg.Sep

        $c = Read-Choice -Prompt $Msg.Sel13 -Valid @('1','2','3')
        if (-not $c) { return }
        switch ($c) {
            '1' { Show-ActivateMenu }
            '2' { Show-UpdateMenu }
            '3' { return }
        }
    }
}

$script:Info = Get-SystemInfo
$Msg = Select-Language
if ($null -eq $Msg) { exit 1 }

# 管理员权限检查（自提升）
if (-not (Test-Admin)) {
    Clear-Host
    Set-WindowTitle $Msg.App
    Write-Host ''
    Write-Sep $Msg.Sep
    Write-Host ('  ' + $Msg.AdminWarn1) -ForegroundColor Yellow
    Write-Host ('  ' + $Msg.AdminWarn2) -ForegroundColor Yellow
    Write-Sep $Msg.Sep
    $ans = $null
    try { $ans = Read-Host } catch { }
    if ($ans -and $ans.Trim() -match '^[Yy]') {
        Write-Host ('  ' + $Msg.AdminRelaunch) -ForegroundColor Gray
        $argList = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$PSCommandPath)
        try {
            Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
            exit 0
        } catch {
            Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Red
        }
    }
    exit 1
}

Start-MainMenu

# ============================================================
#  退出
# ============================================================
Clear-Host
Set-WindowTitle $Msg.ExTitle
Show-Header $Msg.ExTitle
Write-Host ''
Write-Host ('  ' + $Msg.Ex1) -ForegroundColor Gray
Write-Host ''
Write-Host ('  ' + $Msg.Ex2) -ForegroundColor DarkGray
try { [void][Console]::ReadKey($true) } catch { }
exit 0
