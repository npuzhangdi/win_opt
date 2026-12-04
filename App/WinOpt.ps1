#Requires -Version 5.1
param([switch]$SelfTest, [switch]$Preview)

<#
  WinOpt - Windows 10/11 工具箱
  目录驱动：tools/<分类>/<软件>/程序.exe
  界面沿用 mockup/ui-light.png 与 ui-dark.png 的布局。
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Any failure must be visible instead of a silent exit.
trap {
    $message = $_.Exception.Message
    try {
        $root = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
        $logDir = Join-Path $root 'Config\logs'
        if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
        $detail = @()
        $detail += ('[{0}] 启动失败' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
        $detail += "MESSAGE: $message"
        $detail += "TYPE: $($_.Exception.GetType().FullName)"
        $detail += "SCRIPTSTACK: $($_.ScriptStackTrace)"
        $detail += "INVOCATION: $($_.InvocationInfo.PositionMessage)"
        [IO.File]::AppendAllText((Join-Path $logDir 'crash.log'), (($detail -join "`r`n") + "`r`n`r`n"), (New-Object System.Text.UTF8Encoding($true)))
    } catch { }
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        [System.Windows.Forms.MessageBox]::Show(
            ("WinOpt 启动失败:`r`n`r`n{0}" -f $message),
            'WinOpt',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    } catch {
        Write-Error $message
    }
    break
}

$ScriptDir = Split-Path -Parent $PSCommandPath
$AppRoot = Split-Path -Parent $ScriptDir
$ModuleRoot = Join-Path $AppRoot 'Modules'

Import-Module (Join-Path $ModuleRoot 'Common.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'UI.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'Tools.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'Hardware.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'SystemActions.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $ModuleRoot 'Links.psm1') -Force -DisableNameChecking

Initialize-WinForms

# ---------- 基础 ----------
$script:UiScale = Get-UiScaleFactor
[WinOpt.Visuals.WinOptVisuals]::DpiScale = [single]$script:UiScale

function S {
    param([double]$Value)
    return [int][Math]::Round($Value * $script:UiScale)
}

function Col {
    param([string]$Hex)
    try { return [System.Drawing.ColorTranslator]::FromHtml($Hex) } catch { return [System.Drawing.Color]::White }
}

$script:Strings = @{
    ZH = @{
        AppTitle = 'WinOpt'; AppSubtitle = '系统工具箱 · Windows 10 / 11'
        AllTools = '全部工具'; SearchPlaceholder = '搜索工具…'
        HardwareTitle = '电脑信息'
        HwModel = '电脑型号'; HwSystem = '系统信息'; HwUptime = '运行时间'
        HwCpu = '处理器'; HwGpu = '显卡'; HwDisk = '磁盘'; HwMemory = '内存'
        HwMotherboard = '主板'; HwDisplay = '显示器'; HwNetwork = '网络'; HwStorage = '分区'
        HwBios = 'BIOS'; HwSystemType = '机型类型'; HwOs = '操作系统'; HwArch = '系统架构'
        HwBootTime = '开机时间'; HwInstallDate = '安装日期'; HwTotalMemory = '总内存'
        HwCores = '核心/线程'; HwClock = '主频'; HwSocket = '插槽'; HwCache = '缓存'
        HwDriver = '驱动版本'; HwResolution = '分辨率'; HwSize = '容量'; HwFree = '剩余空间'
        HwInterface = '接口'; HwMedia = '介质'; HwPartitions = '分区数'; HwSerial = '序列号'
        HwIp = 'IP 地址'; HwMac = 'MAC 地址'; HwGateway = '网关'; HwDns = 'DNS'
        HwType = '类型'; HwSpeed = '频率'; HwManufacturer = '制造商'; HwVersion = '版本'
        HwSecureBoot = '安全启动'; HwProductId = '产品 ID'; HwUuid = 'UUID'
        HwTpm = 'TPM'; HwAudio = '声卡'; HwBattery = '电池'; HwSlot = '插槽'
        HwScanning = '正在读取硬件信息…'
        Settings = '设置'; About = '关于 WinOpt'; Refresh = '重新扫描'
        ThemeTitle = '外观设置'; ThemeLight = '浅色'; ThemeDark = '深色'; ThemeAuto = '跟随系统'
        ThemeAccent = '强调色'; Language = '中/EN'; Exit = '退出'
        FontFamily = '显示字体'; FontSize = '字体大小'; Skin = '皮肤'
        SkinClassic = '经典'; SkinModern = '现代'; SkinFresh = '清新'; SkinWarm = '暖色'
        StatusReady = '就绪 · 双击工具卡片打开软件'
        AdminMode = '管理员'; NormalMode = '普通权限'
        OpenTools = '打开 tools 目录'; AboutText = "WinOpt 工具箱`r`n`r`n参考[图吧工具箱]软件而来的自用工具。`r`n分类与工具均从 tools 文件夹自动识别。`r`n同一软件只保留 x64 版本。"
        LaunchFail = '启动失败'

        # ---- 系统相关页：动作与下载推荐 ----
        SecActions = '系统动作'; SecTools = '系统相关工具'
        SecActivation = '系统激活'; SecOffice = 'Office 下载'
        SecPe = 'PE 维护盘'; SecIso = '系统镜像下载'
        BadgeCommand = '命令'; BadgeLink = '链接'
        ActDelayTitle = '延迟 Windows 更新'; ActDelayDesc = '暂停功能与质量更新，天数可自定义'
        ActRestoreTitle = '恢复 Windows 更新'; ActRestoreDesc = '清除暂停设置并重新启用更新服务'
        ActStatusTitle = '查看系统状态'; ActStatusDesc = '读取激活状态与更新暂停情况'
        ActActivateTitle = '激活 Windows'; ActActivateDesc = '调用系统自带 slmgr 命令完成激活'
        DelayDialogTitle = '延迟 Windows 更新'
        DelayPrompt = '请输入暂停天数（1-3650，常用 30 / 35 / 60）：'
        DelayInvalid = '请输入 1 到 3650 之间的整数。'
        DelayOk = '已暂停 Windows 更新 {0} 天（至 {1}）。'
        DelayFail = '暂停更新失败：{0}'
        DelayActive = '当前已暂停更新，剩余约 {0} 天（至 {1}）。'
        DelayInactive = '当前没有暂停更新。'
        ActPickTitle = '激活 Windows'
        ActPickPrompt = '请选择要执行的激活命令：'
        ActPickAto = '/ato  联网激活（已有密钥时最常用）'
        ActPickKey = '/ipk  输入产品密钥并激活'
        ActPickDlv = '/dlv  查看当前已安装的密钥'
        ActPickClean = '/deltree  清理旧授权缓存（激活失败时先清理）'
        ActKeyTitle = '输入产品密钥'
        ActKeyPrompt = '请输入 25 位产品密钥（5 组 5 位字符）：'
        ActKeyInvalid = '密钥格式不正确，应为 5 组 5 位字母或数字。'
        ActResultTitle = '激活命令结果'
        ActNeedAdmin = '该操作需要管理员权限。重启后，请再次选择该操作。'
        ActDone = '命令执行完成，输出如下：'
        StatusTitle = '系统状态'
        OpenLinkFail = '打开链接失败：{0}'
        OpenedLink = '已在浏览器中打开：{0}'
        StatusActivation = '—— Windows 激活 ——'
        StatusLicense = '许可证状态：{0}'
        StatusPartialKey = '部分产品密钥：{0}'
        StatusPermanent = '永久激活：{0}'
        StatusUpdatePause = '—— 更新暂停 ——'
        StatusServices = '—— 更新服务 ——'
        Yes = '是'; No = '否'; None = '无'
        SelectHint = '已选中：{0} · 双击执行'
        SelectHintLink = '已选中：{0} · 双击打开下载页面'
        MenuRun = '运行'; MenuRunAdmin = '以管理员身份运行'; MenuOpenFolder = '打开所在文件夹'
        MenuCopyPath = '复制程序路径'
        AdminRequired = '需要管理员权限'
        AdminPrompt = '“{0}”需要管理员权限才能运行。\r\n\r\n现在提升权限运行吗？'
        AdminDenied = '已取消：该工具需要管理员权限。'
        AdminRunning = '已以管理员身份启动：{0}'
        RunAnyway = '仍以当前权限运行'
        CopiedPath = '已复制路径：{0}'
        ActElevatePrompt = '要以管理员身份重新启动 WinOpt 吗？'
        ActElevating = '正在请求管理员权限…'
    }
    EN = @{
        AppTitle = 'WinOpt'; AppSubtitle = 'Toolbox for Windows 10 / 11'
        AllTools = 'All tools'; SearchPlaceholder = 'Search tools...'
        HardwareTitle = 'Computer Info'
        HwModel = 'Model'; HwSystem = 'System'; HwUptime = 'Uptime'
        HwCpu = 'Processor'; HwGpu = 'Graphics'; HwDisk = 'Disk'; HwMemory = 'Memory'
        HwMotherboard = 'Motherboard'; HwDisplay = 'Monitor'; HwNetwork = 'Network'; HwStorage = 'Volumes'
        HwBios = 'BIOS'; HwSystemType = 'System type'; HwOs = 'OS'; HwArch = 'Architecture'
        HwBootTime = 'Boot time'; HwInstallDate = 'Installed'; HwTotalMemory = 'Total memory'
        HwCores = 'Cores/Threads'; HwClock = 'Clock'; HwSocket = 'Socket'; HwCache = 'Cache'
        HwDriver = 'Driver'; HwResolution = 'Resolution'; HwSize = 'Size'; HwFree = 'Free'
        HwInterface = 'Interface'; HwMedia = 'Media'; HwPartitions = 'Partitions'; HwSerial = 'Serial'
        HwIp = 'IP address'; HwMac = 'MAC address'; HwGateway = 'Gateway'; HwDns = 'DNS'
        HwType = 'Type'; HwSpeed = 'Speed'; HwManufacturer = 'Vendor'; HwVersion = 'Version'
        HwSecureBoot = 'Secure Boot'; HwProductId = 'Product ID'; HwUuid = 'UUID'
        HwTpm = 'TPM'; HwAudio = 'Audio'; HwBattery = 'Battery'; HwSlot = 'Slot'
        HwScanning = 'Reading hardware information…'
        Settings = 'Settings'; About = 'About WinOpt'; Refresh = 'Rescan'
        ThemeTitle = 'Appearance'; ThemeLight = 'Light'; ThemeDark = 'Dark'; ThemeAuto = 'Follow system'
        ThemeAccent = 'Accent color'; Language = '中/EN'; Exit = 'Exit'
        FontFamily = 'Font'; FontSize = 'Font size'; Skin = 'Skin'
        SkinClassic = 'Classic'; SkinModern = 'Modern'; SkinFresh = 'Fresh'; SkinWarm = 'Warm'
        StatusReady = 'Ready · double-click a card to launch'
        AdminMode = 'Administrator'; NormalMode = 'Standard user'
        OpenTools = 'Open tools folder'; AboutText = "WinOpt Toolbox`r`n`r`nA personal toolbox inspired by Tubatoolbox (图吧工具箱).`r`nCategories and tools are detected from the tools folder.`r`nOnly x64 builds are kept."
        LaunchFail = 'Failed to launch'

        # ---- System page: actions and download links ----
        SecActions = 'System actions'; SecTools = 'System tools'
        SecActivation = 'Activation'; SecOffice = 'Office download'
        SecPe = 'PE rescue media'; SecIso = 'Windows ISO download'
        BadgeCommand = 'CMD'; BadgeLink = 'Link'
        ActDelayTitle = 'Defer Windows updates'; ActDelayDesc = 'Pause feature and quality updates for a custom number of days'
        ActRestoreTitle = 'Restore Windows Update'; ActRestoreDesc = 'Clear the pause settings and re-enable update services'
        ActStatusTitle = 'Show system status'; ActStatusDesc = 'Read the activation state and update pause state'
        ActActivateTitle = 'Activate Windows'; ActActivateDesc = 'Run the built-in slmgr command to activate'
        DelayDialogTitle = 'Defer Windows updates'
        DelayPrompt = 'Days to pause (1-3650, common values 30 / 35 / 60):'
        DelayInvalid = 'Enter an integer between 1 and 3650.'
        DelayOk = 'Windows updates paused for {0} days (until {1}).'
        DelayFail = 'Could not pause updates: {0}'
        DelayActive = 'Updates are paused, about {0} days left (until {1}).'
        DelayInactive = 'Updates are not paused.'
        ActPickTitle = 'Activate Windows'
        ActPickPrompt = 'Choose the activation command to run:'
        ActPickAto = '/ato  Activate online (most common when a key is installed)'
        ActPickKey = '/ipk  Install a product key and activate'
        ActPickDlv = '/dlv  Show the currently installed key'
        ActPickClean = '/deltree  Clear the old license cache (use first when activation fails)'
        ActKeyTitle = 'Product key'
        ActKeyPrompt = 'Enter the 25 character product key (five groups of five):'
        ActKeyInvalid = 'Invalid key format, expected five groups of five characters.'
        ActResultTitle = 'Activation result'
        ActNeedAdmin = 'This action needs administrator rights. Select it again after restarting.'
        ActDone = 'Command finished, output below:'
        StatusTitle = 'System status'
        OpenLinkFail = 'Could not open the link: {0}'
        OpenedLink = 'Opened in the browser: {0}'
        StatusActivation = '--- Windows activation ---'
        StatusLicense = 'License status: {0}'
        StatusPartialKey = 'Partial product key: {0}'
        StatusPermanent = 'Permanently activated: {0}'
        StatusUpdatePause = '--- Update pause ---'
        StatusServices = '--- Update services ---'
        Yes = 'Yes'; No = 'No'; None = 'None'
        SelectHint = 'Selected: {0} · double-click to run'
        SelectHintLink = 'Selected: {0} · double-click to open the download page'
        MenuRun = 'Run'; MenuRunAdmin = 'Run as administrator'; MenuOpenFolder = 'Open containing folder'
        MenuCopyPath = 'Copy program path'
        AdminRequired = 'Administrator required'
        AdminPrompt = '"{0}" needs administrator rights to run.\r\n\r\nRun it elevated now?'
        AdminDenied = 'Cancelled: this tool requires administrator rights.'
        AdminRunning = 'Started as administrator: {0}'
        RunAnyway = 'Run with current rights'
        CopiedPath = 'Path copied: {0}'
        ActElevatePrompt = 'Restart WinOpt with administrator rights?'
        ActElevating = 'Requesting administrator rights...'
    }
}

function T {
    param([string]$Key)
    if ($script:Strings[$script:Lang].ContainsKey($Key)) { return [string]$script:Strings[$script:Lang][$Key] }
    return $Key
}

# ---------- 主题与设置 ----------
$script:ThemeLight = [ordered]@{
    Background = '#FFFFFF'; Surface = '#F6F7F9'; Card = '#FFFFFF'; Border = '#E4E7EC'
    Text = '#111827'; Muted = '#667085'; Faint = '#98A2B3'; Accent = '#2563EB'
    AccentSoft = '#EAF1FD'; Badge = '#F1F3F7'; Negative = '#DC2626'
}
$script:ThemeDark = [ordered]@{
    Background = '#0F1216'; Surface = '#141920'; Card = '#191F27'; Border = '#2A313C'
    Text = '#E7EAF0'; Muted = '#98A2B3'; Faint = '#6B7280'; Accent = '#3B82F6'
    AccentSoft = '#1D2A45'; Badge = '#222932'; Negative = '#F43F5E'
}
$script:Accents = @('#2563EB', '#10B981', '#8B5CF6', '#F59E0B', '#F43F5E', '#14B8A6')

function Get-Settings {
    $path = Get-ConfigPath -Name 'settings.json'
    $defaults = [PSCustomObject]@{
        Language = 'ZH'; ThemeMode = 'Light'; ThemeAccent = '#2563EB'
        FontFamily = ''; FontSize = 9; Skin = 'modern'; LogLevel = 'INFO'; FirstRun = $true
    }
    $s = Read-JsonFile -Path $path -Default $defaults
    if ($null -eq $s) { return $defaults }
    foreach ($prop in @('Language', 'ThemeMode', 'ThemeAccent', 'FontFamily', 'FontSize', 'Skin')) {
        if (-not ($s.PSObject.Properties.Name -contains $prop)) {
            $s | Add-Member -NotePropertyName $prop -NotePropertyValue $defaults.$prop -Force
        }
    }
    return $s
}

function Save-Settings {
    param($Settings)
    Write-JsonFile -Path (Get-ConfigPath -Name 'settings.json') -Object $Settings
}

function Get-EffectiveThemeMode {
    param($Settings)
    $mode = [string]$Settings.ThemeMode
    if ($mode -eq 'Auto') {
        try {
            $p = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'AppsUseLightTheme' -ErrorAction SilentlyContinue
            if ($null -ne $p) {
                if ([int]$p.AppsUseLightTheme -eq 0) { return 'Dark' }
                return 'Light'
            }
        } catch { }
        $hour = (Get-Date).Hour
        if ($hour -ge 19 -or $hour -lt 7) { return 'Dark' }
        return 'Light'
    }
    if ($mode -eq 'Dark') { return 'Dark' }
    return 'Light'
}

$script:Settings = Get-Settings
$script:Lang = if ([string]$script:Settings.Language -eq 'EN') { 'EN' } else { 'ZH' }
$script:ThemeMode = Get-EffectiveThemeMode -Settings $script:Settings
$script:BaseTheme = if ($script:ThemeMode -eq 'Dark') { $script:ThemeDark } else { $script:ThemeLight }
$script:Theme = [ordered]@{}
foreach ($key in $script:BaseTheme.Keys) { $script:Theme[$key] = $script:BaseTheme[$key] }
$script:Theme['Accent'] = [string]$script:Settings.ThemeAccent

# 可选皮肤：为浅/深两套主题提供不同的底色、卡片和边框。
$script:Skins = @{
    modern  = @{ Light = @{}; Dark = @{} }
    classic = @{ Light = @{ Background = '#F3F4F6'; Surface = '#EDEFF2'; Card = '#FFFFFF'; Border = '#C9CED6' }; Dark = @{ Background = '#090B0E'; Surface = '#101317'; Card = '#151A21'; Border = '#262D37' } }
    fresh   = @{ Light = @{ Background = '#F3FBF8'; Surface = '#EAF7F1'; Card = '#FFFFFF'; Border = '#CDE9DD' }; Dark = @{ Background = '#0A1411'; Surface = '#101E19'; Card = '#16251F'; Border = '#214537' } }
    warm    = @{ Light = @{ Background = '#FFF9F4'; Surface = '#FEF0E5'; Card = '#FFFFFF'; Border = '#F0D9C6' }; Dark = @{ Background = '#17100C'; Surface = '#201710'; Card = '#291D14'; Border = '#423023' } }
}
if (-not $script:Skins.ContainsKey([string]$script:Settings.Skin)) { $script:Settings.Skin = 'modern' }

$script:FontScale = [single]([double]$script:Settings.FontSize / 9.0)
if ($script:FontScale -lt 0.7 -or $script:FontScale -gt 1.8) { $script:FontScale = 1.0 }

function Get-UiFontSized {
    param([single]$Size = 9, [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular)
    $family = [string]$script:Settings.FontFamily
    if ([string]::IsNullOrWhiteSpace($family)) { $family = (Get-UiFont).FontFamily.Name }
    $pt = [single]($Size * $script:FontScale)
    try { return New-Object System.Drawing.Font($family, $pt, $Style) } catch { return Get-UiFont }
}

function Register-ThemeLabel {
    param($Label, [single]$Size = 9, [string]$Role = 'Muted', [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular)
    $Label.Font = Get-UiFontSized -Size $Size -Style $Style
    $Label.ForeColor = Col $script:Theme[$Role]
    $Label | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue $Role -Force
    $Label | Add-Member -NotePropertyName 'BaseFontSize' -NotePropertyValue $Size -Force
    $Label | Add-Member -NotePropertyName 'FontStyleValue' -NotePropertyValue $Style -Force
    $script:ThemeableLabels += $Label
    return $Label
}

function Apply-Fonts {
    foreach ($lbl in $script:ThemeableLabels) {
        if ($null -eq $lbl) { continue }
        if ($lbl.PSObject.Properties.Name -contains 'BaseFontSize') {
            $style = if ($lbl.PSObject.Properties.Name -contains 'FontStyleValue') { [System.Drawing.FontStyle]$lbl.FontStyleValue } else { [System.Drawing.FontStyle]::Regular }
            try { $lbl.Font = Get-UiFontSized -Size ([single]$lbl.BaseFontSize) -Style $style } catch { }
        }
    }
    $formFont = Get-UiFontSized -Size 9
    if ($null -ne $script:MainForm) { $script:MainForm.Font = $formFont }
    if ($null -ne $script:SearchBox) { try { $script:SearchBox.Font = Get-UiFontSized -Size 10 } catch { } }
    foreach ($item in $script:NavItems.Values) {
        $item.FontScale = $script:FontScale
        $item.Invalidate()
    }
    foreach ($card in @($script:ToolFlow.Controls)) {
        if ($card -is [WinOpt.Visuals.SimpleCard]) {
            $card.FontScale = $script:FontScale
            $card.Font = Get-UiFontSized -Size 9
            $card.Invalidate()
        }
    }
    foreach ($lbl in @($script:SectionLabels)) {
        if ($null -eq $lbl) { continue }
        try { $lbl.Font = Get-UiFontSized -Size 10.5 -Style ([System.Drawing.FontStyle]::Bold) } catch { }
    }
    if ($null -ne $script:SettingsItem) { $script:SettingsItem.FontScale = $script:FontScale; $script:SettingsItem.Invalidate() }
    if ($null -ne $script:AboutItem) { $script:AboutItem.FontScale = $script:FontScale; $script:AboutItem.Invalidate() }
}

$script:Catalog = @()
$script:Categories = @()
$script:CurrentCategory = 'All'
$script:NavItems = @{}
$script:IconCache = @{}
$script:MainForm = $null
$script:ToolFlow = $null
$script:CenterHeaderPanel = $null
$script:NavFlow = $null
$script:SearchBox = $null
$script:SearchPanel = $null
$script:StatusLabel = $null
$script:HintLabel = $null
$script:ThemePopover = $null
$script:ThemeButton = $null
$script:MaxButton = $null
$script:SettingsItem = $null
$script:AboutItem = $null
$script:ThemeRows = @()
$script:AccentSwatches = @()
$script:ThemeableLabels = @()
$script:SectionLabels = @()
$script:IconButtons = @()
$script:ThemeButtons = @()
$script:HardwareInfo = $null
$script:HardwareScan = $null
$script:HardwareScanTime = [DateTime]::MinValue

$info = Get-SystemInfo
if (-not $info.IsWindows10Plus) {
    [void][System.Windows.Forms.MessageBox]::Show('WinOpt requires Windows 10 or later.', 'WinOpt', [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
    exit 1
}
if (-not $SelfTest -and -not $Preview) {
    try {
        [WinOpt.Visuals.Native]::SetAppUserModelId('WinOpt.Toolbox')
        Add-Log -Message 'AUMID set'
    } catch {
        Add-Log -Message ('AUMID failed: ' + $_.Exception.Message)
    }
}

# ---------- 通用控件 ----------
function New-SimpleIconButton {
    param([string]$IconKey, [int]$Width = 32, [int]$Height = 32, [int]$IconOffsetX = 0)
    $btn = [WinOpt.Visuals.WinOptPanel]::new()
    $btn.Width = $Width
    $btn.Height = $Height
    $btn | Add-Member -NotePropertyName 'IconKey' -NotePropertyValue $IconKey -Force
    $btn | Add-Member -NotePropertyName 'IconOffsetX' -NotePropertyValue $IconOffsetX -Force
    $btn | Add-Member -NotePropertyName 'ButtonForeColor' -NotePropertyValue $script:Theme['Muted'] -Force
    $btn | Add-Member -NotePropertyName 'ButtonHoverColor' -NotePropertyValue $script:Theme['AccentSoft'] -Force
    $btn | Add-Member -NotePropertyName 'ButtonBackColor' -NotePropertyValue $script:Theme['Surface'] -Force
    $btn | Add-Member -NotePropertyName 'ButtonHover' -NotePropertyValue $false -Force
    $btn.BackColor = Col $script:Theme['Surface']
    $btn.Add_Paint({
        param($s, $e)
        $g = $e.Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        if ([bool]$s.ButtonHover) {
            [WinOpt.Visuals.WinOptVisuals]::FillRounded($g, [System.Drawing.RectangleF]::new(0.5, 0.5, $s.Width - 1, $s.Height - 1), 7, (Col $s.ButtonHoverColor))
        }
        $side = [Math]::Min(22, $s.Height - 10)
        $offset = 0
        if ($null -ne $s.IconOffsetX) { $offset = [int]$s.IconOffsetX }
        [WinOpt.Visuals.WinOptVisuals]::DrawIcon($g, $s.IconKey, [System.Drawing.RectangleF]::new((($s.Width - $side) / 2) + $offset, ($s.Height - $side) / 2, $side, $side), (Col $s.ButtonForeColor), 1.5)
    })
    $btn.Add_MouseEnter({ param($s, $e) $s.ButtonHover = $true; $s.Invalidate() })
    $btn.Add_MouseLeave({ param($s, $e) $s.ButtonHover = $false; $s.Invalidate() })
    $script:IconButtons += $btn
    return $btn
}

function New-SimpleSwatch {
    param([string]$Hex, [int]$Size = 18)
    $sw = [WinOpt.Visuals.WinOptPanel]::new()
    $sw.Width = $Size
    $sw.Height = $Size
    $sw.BackColor = [System.Drawing.Color]::Transparent
    $sw | Add-Member -NotePropertyName 'SwatchHex' -NotePropertyValue $Hex -Force
    $sw | Add-Member -NotePropertyName 'SwatchSelected' -NotePropertyValue $false -Force
    $sw.Add_Paint({
        param($s, $e)
        $g = $e.Graphics
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $rect = [System.Drawing.RectangleF]::new(2, 2, $s.Width - 4, $s.Height - 4)
        $brush = New-Object System.Drawing.SolidBrush((Col $s.SwatchHex))
        $g.FillEllipse($brush, $rect)
        $brush.Dispose()
        if ([bool]$s.SwatchSelected) {
            $pen = New-Object System.Drawing.Pen((Col $script:Theme['Text']), 1.5)
            $g.DrawEllipse($pen, [System.Drawing.RectangleF]::new(0, 0, $s.Width - 1, $s.Height - 1))
            $pen.Dispose()
        }
    })
    return $sw
}

function Set-FormRegion {
    param($Form)
    try {
        $path = [WinOpt.Visuals.WinOptVisuals]::RoundedRect([System.Drawing.RectangleF]::new(0, 0, [float]$Form.Width, [float]$Form.Height), [float](S 14))
        $region = New-Object System.Drawing.Region($path)
        $Form.Region = $region
        $path.Dispose()
    } catch { }
}

function Get-ToolIconBitmap {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    if ($script:IconCache.ContainsKey($Path)) { return $script:IconCache[$Path] }
    $bitmap = $null
    try {
        $ext = [IO.Path]::GetExtension($Path).ToLowerInvariant()
        if ($ext -eq '.exe' -or $ext -eq '.lnk') {
            $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($Path)
            if ($null -ne $icon) {
                $bitmap = $icon.ToBitmap()
                $icon.Dispose()
            }
        }
    } catch { $bitmap = $null }
    $script:IconCache[$Path] = $bitmap
    return $bitmap
}

function Set-Status {
    param([string]$Text)
    if ($null -ne $script:StatusLabel) { $script:StatusLabel.Text = $Text }
}

# ---------- 扫描与视图 ----------
function Reload-Catalog {
    $script:Catalog = @(Get-ToolCatalog)
    $script:Categories = @(Get-Categories -Catalog $script:Catalog)
    $script:IconCache = @{}
}

function Rebuild-Navigation {
    if ($null -eq $script:NavFlow) { return }
    $script:NavFlow.Controls.Clear()
    $script:NavItems = @{}
    foreach ($cat in $script:Categories) {
        $item = [WinOpt.Visuals.SimpleNavItem]::new((Get-UiFontSized -Size 9))
        $item.UiScale = [single]$script:UiScale
        $item.FontScale = [single]$script:FontScale
        $item.TextValue = if ($script:Lang -eq 'EN') { [string]$cat.NameEn } else { [string]$cat.Name }
        $item.IconKey = [string]$cat.Icon
        $item.Count = [int]$cat.Count
        $item.Width = S 190
        $item.Height = S 34
        $item.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 2)
        $item.IsActive = ([string]$cat.Key -eq $script:CurrentCategory)
        Apply-NavColors -Item $item
        $key = [string]$cat.Key
        $item.Add_Click({ param($s, $e) Set-Category -Key $key }.GetNewClosure())
        [void]$script:NavFlow.Controls.Add($item)
        $script:NavItems[$key] = $item
    }
}

function Apply-NavColors {
    param($Item)
    $item.AccentColor = $script:Theme['Accent']
    $item.ActiveBackColor = $script:Theme['AccentSoft']
    $item.ActiveTextColor = $script:Theme['Accent']
    $item.TextColor = $script:Theme['Text']
    $item.MutedColor = $script:Theme['Faint']
    $item.HoverBackColor = if ($script:ThemeMode -eq 'Dark') { '#222932' } else { '#F1F3F7' }
    $item.Invalidate()
}

function Set-Category {
    param([string]$Key)
    $script:CurrentCategory = $Key
    foreach ($k in $script:NavItems.Keys) {
        $script:NavItems[$k].IsActive = ($k -eq $Key)
        $script:NavItems[$k].Invalidate()
    }
    Update-ToolView
}

function Update-ToolView {
    if ($null -eq $script:ToolFlow) { return }
    $script:ToolFlow.Controls.Clear()
    $script:SectionLabels = @()
    $script:ToolFlow.FlowDirection = 'LeftToRight'
    $script:ToolFlow.WrapContents = $true

    if ($script:CurrentCategory -eq 'hardware_info') {
        $script:ToolFlow.FlowDirection = 'TopDown'
        $script:ToolFlow.WrapContents = $false
        Update-HardwareView
        return
    }

    $term = ''
    if ($null -ne $script:SearchBox) { $term = [string]$script:SearchBox.Text }
    $filtered = @($script:Catalog | Where-Object {
        $catOk = ($script:CurrentCategory -eq 'All') -or ([string]$_.Category -eq $script:CurrentCategory)
        $textOk = if ([string]::IsNullOrWhiteSpace($term)) { $true } else {
            ([string]$_.Name).IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or
            ([string]$_.Description).IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or
            ([string]$_.Command).IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -ge 0
        }
        $catOk -and $textOk
    })

    $gap = S 16
    $cardH = S 122
    $scrollReserve = [int][System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth
    $avail = [Math]::Max((S 300), $script:ToolFlow.ClientSize.Width - $scrollReserve - (S 8))
    $cols = 4
    if ($avail -lt (S 880)) { $cols = 3 }
    if ($avail -lt (S 640)) { $cols = 2 }
    if ($avail -lt (S 420)) { $cols = 1 }
    $cardW = [int][Math]::Floor(($avail - $gap * $cols) / $cols)

    # 系统相关页：动作 + 官方下载链接（原生不含安装包，双击跳转浏览器）
    $showSystemExtras = ($script:CurrentCategory -eq 'system') -and
        [string]::IsNullOrWhiteSpace($term)

    if ($showSystemExtras) {
        Add-SectionHeader -Text (T 'SecActions') -Width $avail
        foreach ($action in Get-SystemActionCards) {
            Add-SystemCard -Definition $action -Width $cardW -Height $cardH -Gap $gap
        }
        if ($filtered.Count -gt 0) {
            Add-SectionHeader -Text (T 'SecTools') -Width $avail
        }
    }

    foreach ($tool in $filtered) {
        $card = [WinOpt.Visuals.SimpleCard]::new((Get-UiFontSized -Size 9))
        $card.UiScale = [single]$script:UiScale
        $card.FontScale = [single]$script:FontScale
        $card.Title = [string]$tool.Name
        $card.SubTitle = [string]$tool.Description
        $card.CategoryText = Get-CategoryDisplayName -Name ([string]$tool.Category) -Language $script:Lang
        $card.BadgeText = if ($tool.Is64) { 'x64' } else { '' }
        $card.IconKey = Get-CategoryIconKey -Name ([string]$tool.Category)
        $card.ToolIcon = Get-ToolIconBitmap -Path ([string]$tool.IconPath)
        $card.Width = $cardW
        $card.Height = $cardH
        $card.Margin = New-Object System.Windows.Forms.Padding(0, 0, $gap, $gap)
        $card.Tag = $tool
        Apply-CardColors -Card $card
        $card.Add_Click({
            param($s, $e)
            foreach ($other in $script:ToolFlow.Controls) {
                if ($other -is [WinOpt.Visuals.SimpleCard]) {
                    $other.IsActive = $false
                    $other.Invalidate()
                }
            }
            $s.IsActive = $true
            $s.Invalidate()
            Set-Status ("已选中：{0} · 双击打开" -f $s.Title)
        })
        $card.Add_DoubleClick({
            param($s, $e)
            $t = $s.Tag
            if ($null -eq $t) { return }
            Invoke-ToolCardDefault -Tool $t
        }.GetNewClosure())
        $card.Add_MouseDown({
            param($s, $e)
            if ($e.Button -ne [System.Windows.Forms.MouseButtons]::Right) { return }
            $t = $s.Tag
            if ($null -eq $t) { return }
            Show-ToolContextMenu -Card $s -Tool $t
        }.GetNewClosure())
        [void]$script:ToolFlow.Controls.Add($card)
    }

    # 系统相关页：官方下载推荐（原生不含安装包，双击跳转浏览器）
    if ($showSystemExtras) {
        foreach ($group in @('activation', 'office', 'pe', 'iso')) {
            $links = @(Get-LinkCatalog -Group $group)
            if ($links.Count -eq 0) { continue }
            Add-SectionHeader -Text (Get-LinkGroupTitle -Group $group -Language $script:Lang) -Width $avail
            foreach ($link in $links) {
                Add-SystemCard -Definition (ConvertTo-LinkCard -Link $link) -Width $cardW -Height $cardH -Gap $gap
            }
        }
    }

    $script:ToolFlow.AutoScrollPosition = New-Object System.Drawing.Point(0, 0)
    $script:ToolFlow.Invalidate()
}

function Apply-CardColors {
    param($Card)
    $Card.BackColor2 = Col $script:Theme['Card']
    $Card.BorderColor = Col $script:Theme['Border']
    $Card.TextColor = Col $script:Theme['Text']
    $Card.MutedColor = Col $script:Theme['Muted']
    $Card.FaintColor = Col $script:Theme['Faint']
    $Card.IconBackColor = Col $script:Theme['Badge']
    $Card.IconForeColor = Col $script:Theme['Accent']
    $Card.BadgeBackColor = Col $script:Theme['Badge']
    $Card.AccentColor = Col $script:Theme['Accent']
    $Card.Invalidate()
}

# ---------- 工具卡片右键菜单 ----------
function New-ContextMenuItem {
    param([string]$Text, [scriptblock]$Action, [bool]$Bold = $false)
    $item = New-Object System.Windows.Forms.ToolStripMenuItem
    $item.Text = $Text
    $item.ForeColor = Col $script:Theme['Text']
    $item.BackColor = Col $script:Theme['Card']
    if ($Bold) { $item.Font = Get-UiFontSized -Size 9 -Style ([System.Drawing.FontStyle]::Bold) } else { $item.Font = Get-UiFontSized -Size 9 }
    $item.Add_Click($Action)
    return $item
}

function Show-ToolContextMenu {
    param($Card, $Tool)
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $menu.RenderMode = [System.Windows.Forms.ToolStripRenderMode]::System
    $menu.BackColor = Col $script:Theme['Card']
    $menu.ForeColor = Col $script:Theme['Text']
    $menu.ShowImageMargin = $false

    $needsAdmin = Test-ToolNeedsAdmin -Path ([string]$Tool.Command)

    [void]$menu.Items.Add((New-ContextMenuItem -Text (T 'MenuRun') -Bold $true -Action ({
        param($s, $e)
        $m = Invoke-ToolEntry -Tool $Tool
        Set-Status $m
    }.GetNewClosure())))

    [void]$menu.Items.Add((New-ContextMenuItem -Text (T 'MenuRunAdmin') -Action ({
        param($s, $e)
        if (-not (Test-IsAdmin)) {
            $m = Invoke-ToolEntry -Tool $Tool -Elevated
            Set-Status ((T 'AdminRunning') -f $Tool.Name)
        } else {
            $m = Invoke-ToolEntry -Tool $Tool
            Set-Status $m
        }
    }.GetNewClosure())))

    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))

    [void]$menu.Items.Add((New-ContextMenuItem -Text (T 'MenuOpenFolder') -Action ({
        param($s, $e)
        Set-Status (Open-ToolFolder -Tool $Tool)
    }.GetNewClosure())))

    [void]$menu.Items.Add((New-ContextMenuItem -Text (T 'MenuCopyPath') -Action ({
        param($s, $e)
        try {
            [System.Windows.Forms.Clipboard]::SetText([string]$Tool.Command)
            Set-Status ((T 'CopiedPath') -f $Tool.Command)
        } catch { }
    }.GetNewClosure())))

    if ($needsAdmin -and -not (Test-IsAdmin)) {
        $menu.Items[0].Text = (T 'MenuRun') + ' *'
    }

    try { $menu.Show($Card, (New-Object System.Drawing.Point(8, 8))) } catch { }
}

# 双击工具卡片：默认按当前权限启动；若程序自身声明必须提权且当前不是管理员，
# 先问一句再提权，避免用户以为双击没反应。
function Invoke-ToolCardDefault {
    param($Tool)
    if ($null -eq $Tool) { return }
    $needsAdmin = Test-ToolNeedsAdmin -Path ([string]$Tool.Command)
    $isAdmin = Test-IsAdmin

    if ($needsAdmin -and -not $isAdmin) {
        $prompt = (T 'AdminPrompt') -f $Tool.Name
        if (Show-ConfirmDialog -Text $prompt -Title (T 'AdminRequired') -Owner $script:MainForm) {
            $message = Invoke-ToolEntry -Tool $Tool -Elevated
            Set-Status ((T 'AdminRunning') -f $Tool.Name)
            if ($message -like '找不到*' -or $message -like '启动失败*') {
                [void][System.Windows.Forms.MessageBox]::Show($script:MainForm, $message, (T 'LaunchFail'), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
            }
            return
        }
        Set-Status (T 'AdminDenied')
        return
    }

    $message = Invoke-ToolEntry -Tool $Tool
    Set-Status $message
    if ($message -like '找不到*' -or $message -like '启动失败*') {
        [void][System.Windows.Forms.MessageBox]::Show($script:MainForm, $message, (T 'LaunchFail'), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
    }
}

# ---------- 系统相关页：动作卡片与下载链接卡片 ----------
function Add-SectionHeader {
    param([string]$Text, [int]$Width)
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $Text
    $lbl.AutoSize = $false
    $lbl.Height = S 30
    $lbl.Width = $Width
    $lbl.TextAlign = 'MiddleLeft'
    $lbl.Margin = New-Object System.Windows.Forms.Padding(0, (S 10), 0, (S 6))
    $lbl.Font = Get-UiFontSized -Size 10.5 -Style ([System.Drawing.FontStyle]::Bold)
    $lbl.ForeColor = Col $script:Theme['Muted']
    # 每次重建视图都会清空该列表，避免主题/字号刷新时遍历到已释放的标签。
    $script:SectionLabels += $lbl
    [void]$script:ToolFlow.Controls.Add($lbl)
}

function Get-SystemActionCards {
    return @(
        [PSCustomObject]@{
            Kind = 'action'; Key = 'delay'; Icon = 'clock'; Badge = (T 'BadgeCommand')
            Title = (T 'ActDelayTitle'); Desc = (T 'ActDelayDesc'); Category = ''
        }
        [PSCustomObject]@{
            Kind = 'action'; Key = 'restore'; Icon = 'restorewin'; Badge = (T 'BadgeCommand')
            Title = (T 'ActRestoreTitle'); Desc = (T 'ActRestoreDesc'); Category = ''
        }
        [PSCustomObject]@{
            Kind = 'action'; Key = 'status'; Icon = 'status'; Badge = (T 'BadgeCommand')
            Title = (T 'ActStatusTitle'); Desc = (T 'ActStatusDesc'); Category = ''
        }
        [PSCustomObject]@{
            Kind = 'action'; Key = 'activate'; Icon = 'key'; Badge = (T 'BadgeCommand')
            Title = (T 'ActActivateTitle'); Desc = (T 'ActActivateDesc'); Category = ''
        }
    )
}

function ConvertTo-LinkCard {
    param($Link)
    $isEn = ($script:Lang -eq 'EN')
    $linkHost = ''
    try { $linkHost = ([Uri][string]$Link.Url).Host } catch { $linkHost = '' }
    return [PSCustomObject]@{
        Kind     = 'link'
        Key      = [string]$Link.Key
        Icon     = [string]$Link.Icon
        Badge    = (T 'BadgeLink')
        Title    = if ($isEn) { [string]$Link.NameEn } else { [string]$Link.Name }
        Desc     = if ($isEn) { [string]$Link.DescEn } else { [string]$Link.Desc }
        Category = if ($linkHost) { $linkHost } else { Get-LinkGroupTitle -Group ([string]$Link.Group) -Language $script:Lang }
        Url      = [string]$Link.Url
    }
}

function Add-SystemCard {
    param($Definition, [int]$Width, [int]$Height, [int]$Gap)
    if ($null -eq $Definition) { return }
    $card = [WinOpt.Visuals.SimpleCard]::new((Get-UiFontSized -Size 9))
    $card.UiScale = [single]$script:UiScale
    $card.FontScale = [single]$script:FontScale
    $card.Title = [string]$Definition.Title
    $card.SubTitle = [string]$Definition.Desc
    $card.CategoryText = [string]$Definition.Category
    $card.BadgeText = [string]$Definition.Badge
    $card.IconKey = [string]$Definition.Icon
    $card.Width = $Width
    $card.Height = $Height
    $card.Margin = New-Object System.Windows.Forms.Padding(0, 0, $Gap, $Gap)
    $card.Tag = $Definition
    Apply-CardColors -Card $card

    $card.Add_Click({
        param($s, $e)
        foreach ($other in $script:ToolFlow.Controls) {
            if ($other -is [WinOpt.Visuals.SimpleCard]) {
                $other.IsActive = $false
                $other.Invalidate()
            }
        }
        $s.IsActive = $true
        $s.Invalidate()
        $d = $s.Tag
        $isLink = ($null -ne $d) -and ($d.PSObject.Properties.Name -contains 'Kind') -and ([string]$d.Kind -eq 'link')
        if ($isLink) {
            Set-Status ((T 'SelectHintLink') -f $s.Title)
        } else {
            Set-Status ((T 'SelectHint') -f $s.Title)
        }
    }.GetNewClosure())

    $card.Add_DoubleClick({
        param($s, $e)
        $d = $s.Tag
        if ($null -eq $d) { return }
        $isLink = ($d.PSObject.Properties.Name -contains 'Kind') -and ([string]$d.Kind -eq 'link')
        if ($isLink) {
            Invoke-LinkCard -Definition $d
        } else {
            Invoke-SystemActionCard -Key ([string]$d.Key)
        }
    }.GetNewClosure())

    [void]$script:ToolFlow.Controls.Add($card)
}

function Invoke-LinkCard {
    param($Definition)
    $url = [string]$Definition.Url
    if ([string]::IsNullOrWhiteSpace($url)) { return }
    $r = Open-LinkUrl -Url $url
    if ($r.Ok) {
        Set-Status ((T 'OpenedLink') -f $url)
    } else {
        Set-Status ((T 'OpenLinkFail') -f $r.Message)
        Show-ErrorDialog -Text ((T 'OpenLinkFail') -f $r.Message) -Title (T 'AppTitle') -Owner $script:MainForm
    }
}

function Test-SystemActionAdmin {
    if (Test-SysAdmin) { return $true }
    $prompt = (T 'ActNeedAdmin') + "`r`n`r`n" + (T 'ActElevatePrompt')
    if (Show-ConfirmDialog -Text $prompt -Title (T 'AdminRequired') -Owner $script:MainForm) {
        Set-Status (T 'ActElevating')
        try {
            Request-Admin -ScriptPath $PSCommandPath
            $script:MainForm.Close()
        } catch {
            Show-ErrorDialog -Text $_.Exception.Message -Title (T 'AdminRequired') -Owner $script:MainForm
        }
    }
    return $false
}

function Invoke-SystemActionCard {
    param([string]$Key)
    switch ($Key) {
        'delay' { Invoke-DelayAction }
        'restore' { Invoke-RestoreAction }
        'status' { Invoke-StatusAction }
        'activate' { Invoke-ActivateAction }
    }
}

function Invoke-DelayAction {
    if (-not (Test-SystemActionAdmin)) { return }
    $invalid = T 'DelayInvalid'
    $validate = {
        param($v)
        $n = 0
        if (-not [int]::TryParse([string]$v, [ref]$n)) { return $invalid }
        if ($n -lt 1 -or $n -gt 3650) { return $invalid }
        return ''
    }.GetNewClosure()
    $answer = Show-TextDialog -Title (T 'DelayDialogTitle') -Prompt (T 'DelayPrompt') -Default '35' -Validate $validate -Owner $script:MainForm
    if ($null -eq $answer) { return }
    $days = 0
    if (-not [int]::TryParse([string]$answer, [ref]$days)) { return }
    $days = [Math]::Min([Math]::Max($days, 1), 3650)

    $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try { $r = Set-UpdatePause -Days $days } finally { $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default }

    if ($r.Ok) {
        $until = ''
        try { $until = ([DateTime]::Parse($r.Until)).ToLocalTime().ToString('yyyy-MM-dd HH:mm') } catch { $until = [string]$r.Until }
        $msg = (T 'DelayOk') -f $r.Days, $until
        Set-Status $msg
        Show-InfoDialog -Text $msg -Title (T 'DelayDialogTitle') -Icon 'Information' -Owner $script:MainForm
    } else {
        $msg = (T 'DelayFail') -f $r.Message
        Set-Status $msg
        Show-ErrorDialog -Text $msg -Title (T 'DelayDialogTitle') -Owner $script:MainForm
    }
}

function Invoke-RestoreAction {
    if (-not (Test-SystemActionAdmin)) { return }
    if (-not (Show-ConfirmDialog -Text (T 'ActRestoreDesc') -Title (T 'ActRestoreTitle') -Owner $script:MainForm)) { return }
    $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try { $r = Clear-UpdatePause } finally { $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default }
    if ($r.Ok) {
        Set-Status (T 'ActRestoreTitle')
        Show-InfoDialog -Text (T 'ActRestoreDesc') -Title (T 'ActRestoreTitle') -Icon 'Information' -Owner $script:MainForm
    } else {
        Show-ErrorDialog -Text $r.Message -Title (T 'ActRestoreTitle') -Owner $script:MainForm
    }
}

function Invoke-StatusAction {
    $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try {
        $act = Get-ActivationStatus
        $pause = Get-UpdatePauseState
    } catch {
        $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default
        Show-ErrorDialog -Text $_.Exception.Message -Title (T 'StatusTitle') -Owner $script:MainForm
        return
    }
    $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default

    $yes = T 'Yes'; $no = T 'No'; $none = T 'None'
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add((T 'StatusActivation'))
    $lic = if ([string]::IsNullOrWhiteSpace($act.LicenseStatus)) { $none } else { $act.LicenseStatus }
    [void]$lines.Add(((T 'StatusLicense') -f $lic))
    [void]$lines.Add(((T 'StatusPartialKey') -f $(if ($act.PartialKey) { $act.PartialKey } else { $none })))
    [void]$lines.Add(((T 'StatusPermanent') -f $(if ($act.IsPermanent) { $yes } else { $no })))
    [void]$lines.Add('')
    [void]$lines.Add((T 'StatusUpdatePause'))
    if ($pause.IsPaused) {
        [void]$lines.Add(((T 'DelayActive') -f $pause.RemainingDays, $pause.ExpiryText))
    } else {
        [void]$lines.Add((T 'DelayInactive'))
    }
    [void]$lines.Add('')
    [void]$lines.Add((T 'StatusServices'))
    foreach ($svc in @($pause.Services)) {
        [void]$lines.Add(('{0}: {1}' -f $svc.Name, $svc.Status))
    }
    if ($pause.MaxPauseDays -gt 0) {
        [void]$lines.Add('')
        [void]$lines.Add(('FlightSettingsMaxPauseDays: {0}' -f $pause.MaxPauseDays))
    }
    Show-OutputDialog -Title (T 'StatusTitle') -Text (@($lines) -join "`r`n") -Owner $script:MainForm
}

function Invoke-ActivateAction {
    if (-not (Test-SystemActionAdmin)) { return }
    $items = @(
        [PSCustomObject]@{ Text = (T 'ActPickAto'); Mode = 'ato' }
        [PSCustomObject]@{ Text = (T 'ActPickKey'); Mode = 'ipk' }
        [PSCustomObject]@{ Text = (T 'ActPickDlv'); Mode = 'dlv' }
        [PSCustomObject]@{ Text = (T 'ActPickClean'); Mode = 'deltree' }
    )
    $pick = Show-ChoiceListDialog -Title (T 'ActPickTitle') -Prompt (T 'ActPickPrompt') -Items $items -DisplayMember 'Text' -Owner $script:MainForm
    if ($null -eq $pick) { return }

    $key = ''
    if ([string]$pick.Mode -eq 'ipk') {
        $invalid = T 'ActKeyInvalid'
        $validate = {
            param($v)
            if (-not (Test-ProductKeyFormat -Key $v)) { return $invalid }
            return ''
        }.GetNewClosure()
        $key = Show-TextDialog -Title (T 'ActKeyTitle') -Prompt (T 'ActKeyPrompt') -Default '' -Validate $validate -Owner $script:MainForm
        if ([string]::IsNullOrWhiteSpace($key)) { return }
    }

    $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try { $r = Invoke-ActivationCommand -Mode ([string]$pick.Mode) -ProductKey $key } finally { $script:MainForm.Cursor = [System.Windows.Forms.Cursors]::Default }

    $body = if ([string]::IsNullOrWhiteSpace($r.Output)) { (T 'ActDone') } else { $r.Output }
    Set-Status $(if ($r.Ok) { (T 'ActDone') } else { (T 'ActResultTitle') })
    Show-OutputDialog -Title (T 'ActResultTitle') -Text $body -Owner $script:MainForm
}

# ---------- 硬件信息面板 ----------
function Apply-InfoCardColors {
    param($Card)
    $Card.AccentColor = Col $script:Theme['Accent']
    $Card.FillColor = Col $script:Theme['Card']
    $Card.BorderColor = Col $script:Theme['Border']
    $Card.TitleColor = Col $script:Theme['Text']
    $Card.KeyColor = Col $script:Theme['Muted']
    $Card.ValueColor = Col $script:Theme['Text']
    $Card.DividerColor = Col $script:Theme['Border']
    $Card.Invalidate()
}

function Add-InfoCard {
    param(
        [string]$Title,
        [string]$IconKey,
        [object[]]$Rows,
        [int]$Width
    )
    $card = [WinOpt.Visuals.WinOptInfoCard]::new((Get-UiFontSized -Size 9))
    $card.Title = $Title
    $card.IconKey = $IconKey
    $card.AccentColor = Col $script:Theme['Accent']
    $card.FillColor = Col $script:Theme['Card']
    $card.BorderColor = Col $script:Theme['Border']
    $card.TitleColor = Col $script:Theme['Text']
    $card.KeyColor = Col $script:Theme['Muted']
    $card.ValueColor = Col $script:Theme['Text']
    $card.DividerColor = Col $script:Theme['Border']
    foreach ($row in @($Rows)) {
        $card.AddRow([string]$row.Key, [string]$row.Value)
    }
    $card.Width = $Width
    $card.Height = $card.GetPreferredHeight($Width)
    $card.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, (S 12))
    [void]$script:ToolFlow.Controls.Add($card)
    return $card
}

function Get-HardwareRows {
    param($Info)
    $sys = $Info.System
    $rows = New-Object System.Collections.ArrayList
    [void]$rows.Add(@{ Key = (T 'HwManufacturer'); Value = [string]$sys.Manufacturer })
    [void]$rows.Add(@{ Key = (T 'HwModel'); Value = [string]$sys.Model })
    [void]$rows.Add(@{ Key = (T 'HwSystemType'); Value = [string]$sys.SystemType })
    [void]$rows.Add(@{ Key = (T 'HwSerial'); Value = [string]$sys.Serial })
    [void]$rows.Add(@{ Key = (T 'HwUuid'); Value = [string]$sys.UUID })
    [void]$rows.Add(@{ Key = (T 'HwProductId'); Value = [string]$sys.ProductId })
    return @($rows)
}

function Close-HardwareScan {
    $scan = $script:HardwareScan
    if ($null -eq $scan) { return }
    $script:HardwareScan = $null
    $scan.Timer.Dispose()
    try {
        if (-not $scan.Worker.HasExited) { $scan.Worker.Kill() }
    } catch {
        if ($_.Exception.GetBaseException() -isnot [InvalidOperationException]) {
            Add-Log -Level WARN -Message ('Could not stop hardware scan: ' + $_.Exception.Message)
        }
    } finally {
        $scan.Worker.Dispose()
    }
}

function Complete-HardwareScan {
    $scan = $script:HardwareScan
    if ($null -eq $scan -or -not $scan.Worker.HasExited -or -not $scan.Output.IsCompleted -or -not $scan.Errors.IsCompleted) { return }

    try {
        if ($scan.Worker.ExitCode -ne 0) {
            throw ('Process exited with code {0}. {1}' -f $scan.Worker.ExitCode, $scan.Errors.Result.Trim())
        }
        $script:HardwareInfo = [System.Management.Automation.PSSerializer]::Deserialize($scan.Output.Result)
    } catch {
        Add-Log -Level WARN -Message ('Hardware scan failed: ' + $_.Exception.Message)
    } finally {
        $script:HardwareScanTime = Get-Date
        Close-HardwareScan
    }
    if ($script:CurrentCategory -eq 'hardware_info') { Update-ToolView }
}

function Start-HardwareScan {
    if ($null -ne $script:HardwareScan) { return }

    $command = @'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
Import-Module (Join-Path (Get-Location).Path 'Hardware.psm1')
[Console]::Write([System.Management.Automation.PSSerializer]::Serialize((Get-HardwareInfo), 6))
'@
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = Get-InterpreterPath
    $startInfo.Arguments = '-NoProfile -ExecutionPolicy Bypass -EncodedCommand ' +
        [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $startInfo.WorkingDirectory = $ModuleRoot
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.StandardOutputEncoding = [Text.Encoding]::UTF8
    $startInfo.StandardErrorEncoding = [Text.Encoding]::UTF8

    $worker = [System.Diagnostics.Process]::new()
    $worker.StartInfo = $startInfo
    $timer = [System.Windows.Forms.Timer]::new()
    $timer.Interval = 150
    $timer.Add_Tick({ Complete-HardwareScan })
    $script:HardwareScan = @{ Worker = $worker; Timer = $timer }
    try {
        [void]$worker.Start()
        $script:HardwareScan.Output = $worker.StandardOutput.ReadToEndAsync()
        $script:HardwareScan.Errors = $worker.StandardError.ReadToEndAsync()
        $timer.Start()
    } catch {
        $script:HardwareScanTime = Get-Date
        Close-HardwareScan
        Add-Log -Level WARN -Message ('Could not start hardware scan: ' + $_.Exception.Message)
    }
}

function Update-HardwareView {
    if ($null -eq $script:ToolFlow) { return }
    $scrollReserve = [int][System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth
    $avail = [Math]::Max((S 320), $script:ToolFlow.ClientSize.Width - $scrollReserve - (S 8))
    $width = [int][Math]::Floor($avail)

    $script:ToolFlow.FlowDirection = 'TopDown'
    $script:ToolFlow.WrapContents = $false

    if ($script:MainForm.Visible -and ((Get-Date) - $script:HardwareScanTime).TotalSeconds -ge 60) {
        Start-HardwareScan
    }
    $info = $script:HardwareInfo
    if ($null -eq $info) {
        $value = if ($null -ne $script:HardwareScan -or $script:HardwareScanTime -eq [DateTime]::MinValue) { T 'HwScanning' } else { '-' }
        [void](Add-InfoCard -Title (T 'HardwareTitle') -IconKey 'hardware' -Width $width -Rows @(
            @{ Key = (T 'HwSystem'); Value = $value }
        ))
        return
    }

    $sys = $info.System

    [void](Add-InfoCard -Title (T 'HwModel') -IconKey 'hardware' -Width $width -Rows (Get-HardwareRows -Info $info))

    $secureBoot = if ($null -eq $sys.SecureBoot) { '-' } elseif ([bool]$sys.SecureBoot) { 'On' } else { 'Off' }
    $tpm = $info.TPM
    $tpmText = if ([bool]$tpm.Present) {
        '{0} ({1})' -f $tpm.SpecVersion, $(if ([bool]$tpm.Enabled) { 'Enabled' } else { 'Disabled' })
    } else { '-' }
    $systemRows = @(
        @{ Key = (T 'HwOs'); Value = ('{0} ({1})' -f $sys.OSName, $sys.Build) }
        @{ Key = (T 'HwArch'); Value = [string]$sys.Architecture }
        @{ Key = (T 'HwInstallDate'); Value = [string]$sys.InstallDate }
        @{ Key = (T 'HwBootTime'); Value = [string]$sys.LastBoot }
        @{ Key = (T 'HwUptime'); Value = [string]$sys.Uptime }
        @{ Key = (T 'HwTotalMemory'); Value = [string]$sys.TotalMemory }
        @{ Key = (T 'HwSecureBoot'); Value = $secureBoot }
        @{ Key = (T 'HwTpm'); Value = $tpmText }
    )
    [void](Add-InfoCard -Title (T 'HwSystem') -IconKey 'windows' -Width $width -Rows $systemRows)

    $cpuIndex = 0
    foreach ($cpu in @($info.CPUs)) {
        $cpuIndex++
        $cache = @()
        if ([int]$cpu.L3 -gt 0) { $cache += ('L3 {0} KB' -f $cpu.L3) }
        if ([int]$cpu.L2 -gt 0) { $cache += ('L2 {0} KB' -f $cpu.L2) }
        $cpuRows = @(
            @{ Key = (T 'HwManufacturer'); Value = [string]$cpu.Manufacturer }
            @{ Key = (T 'HwCores'); Value = ('{0} / {1}' -f $cpu.Cores, $cpu.Threads) }
            @{ Key = (T 'HwClock'); Value = ('{0} MHz' -f $cpu.MaxClock) }
            @{ Key = (T 'HwSocket'); Value = [string]$cpu.Socket }
            @{ Key = (T 'HwCache'); Value = $(if ($cache.Count -gt 0) { ($cache -join ' · ') } else { '-' }) }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwCpu'), $cpuIndex) -IconKey 'cpu' -Width $width -Rows $cpuRows)
    }

    $memoryRows = New-Object System.Collections.ArrayList
    [void]$memoryRows.Add(@{ Key = (T 'HwTotalMemory'); Value = [string]$info.Memory.Total })
    $slotIndex = 0
    foreach ($mem in @($info.Memory.Modules)) {
        $slotIndex++
        $speed = [int]$mem.Speed
        if ($speed -le 0) { $speed = [int]$mem.Configured }
        [void]$memoryRows.Add(@{
            Key = ('{0} {1}' -f (T 'HwSlot'), $slotIndex)
            Value = ('{0} · {1}{2} · {3} MHz · {4}' -f $mem.Capacity, $mem.MemoryType, $(if ($mem.FormFactor) { " / $($mem.FormFactor)" } else { '' }), $speed, $mem.Manufacturer)
        })
    }
    [void](Add-InfoCard -Title (T 'HwMemory') -IconKey 'memory' -Width $width -Rows @($memoryRows))

    $gpuIndex = 0
    foreach ($gpu in @($info.GPUs)) {
        $gpuIndex++
        $gpuRows = @(
            @{ Key = (T 'HwManufacturer'); Value = [string]$gpu.Name }
            @{ Key = (T 'HwDriver'); Value = [string]$gpu.DriverVersion }
            @{ Key = (T 'HwSize'); Value = [string]$gpu.Memory }
            @{ Key = (T 'HwResolution'); Value = [string]$gpu.Resolution }
            @{ Key = (T 'HwType'); Value = [string]$gpu.Status }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwGpu'), $gpuIndex) -IconKey 'gpu' -Width $width -Rows $gpuRows)
    }

    $boardIndex = 0
    foreach ($board in @($info.Boards)) {
        $boardIndex++
        $boardRows = @(
            @{ Key = (T 'HwManufacturer'); Value = [string]$board.Manufacturer }
            @{ Key = (T 'HwModel'); Value = [string]$board.Product }
            @{ Key = (T 'HwVersion'); Value = [string]$board.Version }
            @{ Key = (T 'HwSerial'); Value = [string]$board.Serial }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwMotherboard'), $boardIndex) -IconKey 'board' -Width $width -Rows $boardRows)
    }

    $biosRows = @(
        @{ Key = (T 'HwManufacturer'); Value = [string]$sys.ManufacturerBIOS }
        @{ Key = (T 'HwVersion'); Value = [string]$sys.BIOSVersion }
        @{ Key = (T 'HwType'); Value = [string]$sys.BIOSDate }
    )
    [void](Add-InfoCard -Title (T 'HwBios') -IconKey 'settings' -Width $width -Rows $biosRows)

    $diskIndex = 0
    foreach ($disk in @($info.Disks)) {
        $diskIndex++
        $diskRows = @(
            @{ Key = (T 'HwModel'); Value = [string]$disk.Model }
            @{ Key = (T 'HwInterface'); Value = [string]$disk.Interface }
            @{ Key = (T 'HwMedia'); Value = [string]$disk.Media }
            @{ Key = (T 'HwSize'); Value = [string]$disk.Size }
            @{ Key = (T 'HwPartitions'); Value = [string]$disk.Partitions }
            @{ Key = (T 'HwSerial'); Value = [string]$disk.Serial }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwDisk'), $diskIndex) -IconKey 'disk' -Width $width -Rows $diskRows)
    }

    $volumeRows = New-Object System.Collections.ArrayList
    foreach ($vol in @($info.Volumes)) {
        [void]$volumeRows.Add(@{
            Key = ('{0} {1}' -f (T 'HwType'), $vol.Name)
            Value = ('{0} · {1} · {2} / {3}' -f $vol.FileSystem, $vol.Size, $vol.Free, $vol.Label)
        })
    }
    if (@($volumeRows).Count -gt 0) {
        [void](Add-InfoCard -Title (T 'HwStorage') -IconKey 'disk' -Width $width -Rows @($volumeRows))
    }

    $monitorIndex = 0
    foreach ($mon in @($info.Monitors)) {
        $monitorIndex++
        $monRows = @(
            @{ Key = (T 'HwManufacturer'); Value = [string]$mon.Manufacturer }
            @{ Key = (T 'HwModel'); Value = [string]$mon.Name }
            @{ Key = (T 'HwType'); Value = [string]$mon.ProductCode }
            @{ Key = (T 'HwSerial'); Value = [string]$mon.Serial }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwDisplay'), $monitorIndex) -IconKey 'monitor' -Width $width -Rows $monRows)
    }

    $netIndex = 0
    foreach ($net in @($info.Network)) {
        $netIndex++
        $netRows = @(
            @{ Key = (T 'HwType'); Value = [string]$net.Description }
            @{ Key = (T 'HwIp'); Value = [string]$net.IP }
            @{ Key = (T 'HwMac'); Value = [string]$net.MAC }
            @{ Key = (T 'HwGateway'); Value = [string]$net.Gateway }
            @{ Key = (T 'HwDns'); Value = [string]$net.DNS }
            @{ Key = (T 'HwSpeed'); Value = [string]$net.Speed }
        )
        [void](Add-InfoCard -Title ('{0} {1}' -f (T 'HwNetwork'), $netIndex) -IconKey 'network' -Width $width -Rows $netRows)
    }

    $audioRows = New-Object System.Collections.ArrayList
    $audioIndex = 0
    foreach ($snd in @($info.Audio)) {
        $audioIndex++
        [void]$audioRows.Add(@{ Key = ('{0} {1}' -f (T 'HwAudio'), $audioIndex); Value = ('{0} · {1}' -f $snd.Name, $snd.Status) })
    }
    if (@($audioRows).Count -gt 0) {
        [void](Add-InfoCard -Title (T 'HwAudio') -IconKey 'activity' -Width $width -Rows @($audioRows))
    }

    $batteryRows = New-Object System.Collections.ArrayList
    $batteryIndex = 0
    foreach ($bat in @($info.Batteries)) {
        $batteryIndex++
        [void]$batteryRows.Add(@{ Key = ('{0} {1}' -f (T 'HwBattery'), $batteryIndex); Value = ('{0} · {1}% · {2}' -f $bat.Name, $bat.Charge, $bat.Status) })
    }
    if (@($batteryRows).Count -gt 0) {
        [void](Add-InfoCard -Title (T 'HwBattery') -IconKey 'battery' -Width $width -Rows @($batteryRows))
    }
}

# ---------- 主题切换 ----------
function Apply-Theme {
    $script:ThemeMode = Get-EffectiveThemeMode -Settings $script:Settings
    $base = if ($script:ThemeMode -eq 'Dark') { $script:ThemeDark } else { $script:ThemeLight }
    $script:Theme = [ordered]@{}
    foreach ($key in $base.Keys) { $script:Theme[$key] = $base[$key] }
    $skin = if ($script:Skins.ContainsKey([string]$script:Settings.Skin)) { $script:Skins[[string]$script:Settings.Skin] } else { $script:Skins['modern'] }
    $skinVars = if ($script:ThemeMode -eq 'Dark') { $skin.Dark } else { $skin.Light }
    foreach ($key in $skinVars.Keys) { $script:Theme[$key] = [string]$skinVars[$key] }
    $script:Theme['Accent'] = [string]$script:Settings.ThemeAccent

    [WinOpt.Visuals.WinOptVisuals]::SkinTextColor = Col $script:Theme['Text']
    [WinOpt.Visuals.WinOptVisuals]::SkinMutedColor = Col $script:Theme['Muted']
    [WinOpt.Visuals.WinOptVisuals]::SkinSurfaceColor = Col $script:Theme['Surface']
    [WinOpt.Visuals.WinOptVisuals]::SkinBorderColor = Col $script:Theme['Border']

    if ($null -ne $script:MainForm) {
        $script:MainForm.BackColor = Col $script:Theme['Background']
        Set-FormRegion -Form $script:MainForm
    }
    foreach ($name in @('HeaderPanel', 'SidebarPanel', 'CenterPanel', 'FooterPanel', 'ThemePopover')) {
        $var = Get-Variable -Name $name -Scope Script -ErrorAction SilentlyContinue
        if ($null -ne $var -and $null -ne $var.Value) {
            # 中部内容区用 Background，与 Build-MainWindow 里的初始值保持一致；
            # 其余面板用 Surface / Card。此前中部被误设成 Card，深色下会留下白底。
            $role = if ($name -eq 'HeaderPanel' -or $name -eq 'SidebarPanel' -or $name -eq 'FooterPanel') { 'Surface' } elseif ($name -eq 'CenterPanel') { 'Background' } else { 'Card' }
            $var.Value.BackColor = Col $script:Theme[$role]
            $var.Value.Invalidate()
        }
    }
    if ($null -ne $script:CenterHeaderPanel) {
        $script:CenterHeaderPanel.BackColor = Col $script:Theme['Background']
        $script:CenterHeaderPanel.Invalidate()
    }
    if ($null -ne $script:ToolFlow) {
        $script:ToolFlow.BackColor = Col $script:Theme['Background']
        $script:ToolFlow.Invalidate()
    }
    foreach ($lbl in $script:ThemeableLabels) {
        if ($null -ne $lbl -and $lbl.PSObject.Properties.Name -contains 'ThemeRole') {
            $lbl.ForeColor = Col $script:Theme[$lbl.ThemeRole]
            if ($lbl.PSObject.Properties.Name -contains 'BaseFontSize' -and $null -ne $script:MainForm) {
                $style = if ($lbl.PSObject.Properties.Name -contains 'FontStyleValue') { [System.Drawing.FontStyle]$lbl.FontStyleValue } else { [System.Drawing.FontStyle]::Regular }
                try { $lbl.Font = Get-UiFontSized -Size ([single]$lbl.BaseFontSize) -Style $style } catch { }
            }
            $lbl.Invalidate()
        }
    }
    foreach ($btn in $script:IconButtons) {
        if ($null -eq $btn) { continue }
        $btn.ButtonForeColor = $script:Theme['Muted']
        $btn.ButtonHoverColor = $script:Theme['AccentSoft']
        $btn.ButtonBackColor = $script:Theme['Surface']
        $btn.BackColor = Col $script:Theme['Surface']
        $btn.Invalidate()
    }
    foreach ($item in $script:NavItems.Values) { Apply-NavColors -Item $item }
    if ($null -ne $script:ToolFlow) {
        foreach ($card in $script:ToolFlow.Controls) {
            if ($card -is [WinOpt.Visuals.SimpleCard]) {
                Apply-CardColors -Card $card
            } elseif ($card -is [WinOpt.Visuals.WinOptInfoCard]) {
                Apply-InfoCardColors -Card $card
            }
        }
    }
    foreach ($lbl in @($script:SectionLabels)) {
        if ($null -eq $lbl) { continue }
        $lbl.ForeColor = Col $script:Theme['Muted']
        $lbl.Invalidate()
    }
    if ($null -ne $script:SearchBox) {
        $script:SearchBox.BackColor = Col $script:Theme['Card']
        $script:SearchBox.ForeColor = Col $script:Theme['Text']
    }
    if ($null -ne $script:SearchPanel) { $script:SearchPanel.BackColor = Col $script:Theme['Card']; $script:SearchPanel.Invalidate() }
    if ($null -ne $script:ThemeButton) {
        $script:ThemeButton.IconKey = 'settings'
        $script:ThemeButton.Invalidate()
    }
    foreach ($row in $script:ThemeRows) {
        $row.IsSelected = ([string]$row.ModeValue -eq [string]$script:Settings.ThemeMode)
        $row.Invalidate()
    }
    foreach ($sw in $script:AccentSwatches) {
        $sw.SwatchSelected = ([string]$sw.SwatchHex -eq [string]$script:Settings.ThemeAccent)
        $sw.Invalidate()
    }
}

function Set-ThemeMode {
    param([string]$Mode)
    $s = Get-Settings
    $s.ThemeMode = $Mode
    Save-Settings -Settings $s
    $script:Settings = $s
    Apply-Theme
}

function Set-ThemeAccent {
    param([string]$Hex)
    $s = Get-Settings
    $s.ThemeAccent = $Hex
    Save-Settings -Settings $s
    $script:Settings = $s
    Apply-Theme
}

function Set-Skin {
    param([string]$Name)
    if (-not $script:Skins.ContainsKey($Name)) { return }
    $s = Get-Settings
    $s.Skin = $Name
    Save-Settings -Settings $s
    $script:Settings = $s
    Apply-Theme
}

function Set-FontSize {
    param([int]$Pt)
    if ($Pt -lt 8 -or $Pt -gt 16) { return }
    $s = Get-Settings
    $s.FontSize = $Pt
    Save-Settings -Settings $s
    $script:Settings = $s
    $script:FontScale = [single]($Pt / 9.0)
    Apply-Fonts
    Apply-Theme
    if ($null -ne $script:MainForm) { $script:MainForm.Refresh() }
}

function Set-FontFamily {
    param([string]$Family)
    $s = Get-Settings
    $s.FontFamily = $Family
    Save-Settings -Settings $s
    $script:Settings = $s
    Apply-Fonts
    Apply-Theme
    if ($null -ne $script:MainForm) { $script:MainForm.Refresh() }
}

function Show-FontDialog {
    $families = @(Get-FontFamilies | Where-Object { $_ -match 'YaHei|Segoe|Microsoft|SimHei|Arial|Calibri' })
    if ($families.Count -eq 0) { $families = @((Get-UiFont).FontFamily.Name) }
    $fontItems = @($families | ForEach-Object { [PSCustomObject]@{ Name = $_ } })
    $chosenFont = Show-ChoiceListDialog -Title (T 'FontFamily') -Prompt (T 'FontFamily') -Items $fontItems -DisplayMember 'Name' -Owner $script:MainForm
    if ($null -ne $chosenFont) { Set-FontFamily -Family ([string]$chosenFont.Name) }

    $sizes = @(8, 9, 10, 11, 12, 14, 16)
    $sizeItems = @($sizes | ForEach-Object { [PSCustomObject]@{ Name = "$_ pt" } })
    $chosenSize = Show-ChoiceListDialog -Title (T 'FontSize') -Prompt (T 'FontSize') -Items $sizeItems -DisplayMember 'Name' -Owner $script:MainForm
    if ($null -ne $chosenSize) {
        $text = [string]$chosenSize.Name
        $pt = 0
        if ([int]::TryParse(($text -replace '[^0-9]', ''), [ref]$pt)) { Set-FontSize -Pt $pt }
    }
}

function Show-SkinDialog {
    $skinItems = @(
        [PSCustomObject]@{ Name = 'modern'; Label = (T 'SkinModern') }
        [PSCustomObject]@{ Name = 'classic'; Label = (T 'SkinClassic') }
        [PSCustomObject]@{ Name = 'fresh'; Label = (T 'SkinFresh') }
        [PSCustomObject]@{ Name = 'warm'; Label = (T 'SkinWarm') }
    )
    $skinLabels = @($skinItems | ForEach-Object { [PSCustomObject]@{ Name = $_.Label } })
    $chosenSkin = Show-ChoiceListDialog -Title (T 'Skin') -Prompt (T 'Skin') -Items $skinLabels -DisplayMember 'Name' -Owner $script:MainForm
    if ($null -ne $chosenSkin) {
        $matched = @($skinItems | Where-Object { $_.Label -eq [string]$chosenSkin.Name } | Select-Object -First 1)
        if ($matched.Count -gt 0) { Set-Skin -Name ([string]$matched[0].Name) }
    }
}

function Set-SkinAndFont {
    Show-FontDialog
    Show-SkinDialog
}

# ---------- 主窗口 ----------
function Build-MainWindow {
    $form = [WinOpt.Visuals.WinOptShellForm]::new()
    $work = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $targetW = [int][Math]::Min((1280 * $script:UiScale), ($work.Width - 40))
    $targetH = [int][Math]::Min((820 * $script:UiScale), ($work.Height - 40))
    $targetW = [Math]::Max(720, $targetW)
    $targetH = [Math]::Max(480, $targetH)
    $form.Text = 'WinOpt'
    $form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
    $form.StartPosition = 'Manual'
    $form.Font = Get-UiFontSized -Size 9
    $form.BackColor = Col $script:Theme['Background']
    $form.ResizeBorder = S 8
    $form.MinimumSize = New-Object System.Drawing.Size([Math]::Min((S 900), $targetW), [Math]::Min((S 560), $targetH))
    $form.Size = New-Object System.Drawing.Size($targetW, $targetH)
    $form.Location = New-Object System.Drawing.Point([int](($work.Width - $targetW) / 2), [int](($work.Height - $targetH) / 2))
    try { $form.MaximizedBounds = $work } catch { }
    $ico = Join-Path $ScriptDir 'WinOpt.ico'
    if (Test-Path -LiteralPath $ico) { try { $form.Icon = New-Object System.Drawing.Icon($ico) } catch { } }
    if ($null -eq $form.Icon) { try { $form.Icon = [System.Drawing.SystemIcons]::Application } catch { } }
    # 无边框窗体光设置 Form.Icon 不够：任务栏仍会显示宿主 powershell.exe 的图标，
    # 必须在窗口句柄存在后显式 WM_SETICON。句柄在本函数里已经创建，直接调用即可。
    $iconFile = $ico
    try {
        [void]$form.Handle
        [WinOpt.Visuals.Native]::ApplyWindowIcon($form, $iconFile)
    } catch { }
    $script:MainForm = $form
    Set-FormRegion -Form $form

    $drag = {
        param($s, $e)
        if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) { [WinOpt.Visuals.Native]::DragWindow($script:MainForm.Handle) }
    }
    $toggleMax = {
        if ($script:MainForm.WindowState -eq [System.Windows.Forms.FormWindowState]::Maximized) {
            $script:MainForm.WindowState = [System.Windows.Forms.FormWindowState]::Normal
        } else {
            $script:MainForm.WindowState = [System.Windows.Forms.FormWindowState]::Maximized
        }
    }

    # 顶栏
    $header = [WinOpt.Visuals.WinOptPanel]::new()
    $header.Dock = 'Top'
    $header.Height = S 56
    $header.BackColor = Col $script:Theme['Surface']
    $header.Add_Paint({
        param($s, $e)
        $pen = New-Object System.Drawing.Pen((Col $script:Theme['Border']), 1)
        $e.Graphics.DrawLine($pen, 0, $s.Height - 1, $s.Width, $s.Height - 1)
        $pen.Dispose()
    })
    $header.Add_MouseDown($drag)
    $header.Add_DoubleClick($toggleMax)
    $form.Controls.Add($header)
    $script:HeaderPanel = $header

    $logoSize = S 28
    $logoBmp = [WinOpt.Visuals.WinOptVisuals]::CreateIconTile('grid', $logoSize, [System.Drawing.Color]::White, (Col $script:Theme['Accent']), [float](S 8))
    $logo = New-Object System.Windows.Forms.PictureBox
    $logo.Image = $logoBmp
    $logo.Size = New-Object System.Drawing.Size($logoSize, $logoSize)
    $logo.Location = New-Object System.Drawing.Point((S 18), (S 14))
    $logo.SizeMode = 'Zoom'
    $logo.BackColor = Col $script:Theme['Surface']
    $logo.Add_MouseDown($drag)
    $header.Controls.Add($logo)

    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = T 'AppTitle'
    $titleLabel.SetBounds((S 54), (S 8), (S 180), (S 22))
    $titleLabel.Font = Get-UiFontSized -Size 14 -Style ([System.Drawing.FontStyle]::Bold)
    $titleLabel.ForeColor = Col $script:Theme['Text']
    $titleLabel | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Text' -Force
    $titleLabel | Add-Member -NotePropertyName 'BaseFontSize' -NotePropertyValue 14 -Force
    $titleLabel | Add-Member -NotePropertyName 'FontStyleValue' -NotePropertyValue ([System.Drawing.FontStyle]::Bold) -Force
    $script:ThemeableLabels += $titleLabel
    $titleLabel.Add_MouseDown($drag)
    $header.Controls.Add($titleLabel)

    $subLabel = New-Object System.Windows.Forms.Label
    $subLabel.Text = T 'AppSubtitle'
    $subLabel.SetBounds((S 54), (S 30), (S 300), (S 18))
    $subLabel.Font = Get-UiFontSized -Size 9
    $subLabel.ForeColor = Col $script:Theme['Muted']
    $subLabel | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Muted' -Force
    $script:ThemeableLabels += $subLabel
    $subLabel.Add_MouseDown($drag)
    $header.Controls.Add($subLabel)

    $themeBtn = New-SimpleIconButton -IconKey 'settings' -Width (S 44) -Height (S 44)
    $themeBtn.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - (S 268)), (S 6))
    $themeBtn.Anchor = 'Top,Right'
    $themeBtn.Add_Click({ Show-ThemePopover })
    $header.Controls.Add($themeBtn)
    $script:ThemeButton = $themeBtn

    $langBtn = New-SimpleIconButton -IconKey 'globe' -Width (S 84) -Height (S 40) -IconOffsetX (S -22)
    $langBtn.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - (S 216)), (S 8))
    $langBtn.Anchor = 'Top,Right'
    $langBtn | Add-Member -NotePropertyName 'IconKey' -NotePropertyValue 'globe' -Force
    $langLabel = New-Object System.Windows.Forms.Label
    $langLabel.Text = T 'Language'
    $langLabel.Dock = 'None'
    $langLabel.Location = New-Object System.Drawing.Point((S 34), 0)
    $langLabel.Size = New-Object System.Drawing.Size((S 48), (S 40))
    $langLabel.TextAlign = 'MiddleCenter'
    $langLabel.Font = Get-UiFontSized -Size 9
    $langLabel.ForeColor = Col $script:Theme['Muted']
    $langLabel | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Muted' -Force
    $langLabel | Add-Member -NotePropertyName 'BaseFontSize' -NotePropertyValue 10 -Force
    $langLabel | Add-Member -NotePropertyName 'FontStyleValue' -NotePropertyValue ([System.Drawing.FontStyle]::Regular) -Force
    $script:ThemeableLabels += $langLabel
    $langLabel.BackColor = [System.Drawing.Color]::Transparent
    $langLabel.Add_Click({ Switch-Language })
    $langBtn.Controls.Add($langLabel)
    $header.Controls.Add($langBtn)

    $minBtn = New-SimpleIconButton -IconKey 'minimize' -Width (S 40) -Height (S 36)
    $minBtn.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - (S 120)), (S 10))
    $minBtn.Anchor = 'Top,Right'
    $minBtn.Add_Click({ $script:MainForm.WindowState = [System.Windows.Forms.FormWindowState]::Minimized })
    $header.Controls.Add($minBtn)

    $maxBtn = New-SimpleIconButton -IconKey 'maximize' -Width (S 40) -Height (S 36)
    $maxBtn.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - (S 80)), (S 10))
    $maxBtn.Anchor = 'Top,Right'
    $maxBtn.Add_Click($toggleMax)
    $header.Controls.Add($maxBtn)
    $script:MaxButton = $maxBtn

    $closeBtn = New-SimpleIconButton -IconKey 'close' -Width (S 40) -Height (S 36)
    $closeBtn.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - (S 40)), (S 10))
    $closeBtn.Anchor = 'Top,Right'
    $closeBtn.ButtonForeColor = $script:Theme['Negative']
    $closeBtn.Invalidate()
    $closeBtn.Add_Click({ $script:MainForm.Close() })
    $header.Controls.Add($closeBtn)

    # 状态栏
    $footer = [WinOpt.Visuals.WinOptPanel]::new()
    $footer.Dock = 'Bottom'
    $footer.Height = S 32
    $footer.BackColor = Col $script:Theme['Surface']
    $footer.Add_Paint({
        param($s, $e)
        $pen = New-Object System.Drawing.Pen((Col $script:Theme['Border']), 1)
        $e.Graphics.DrawLine($pen, 0, 0, $s.Width, 0)
        $pen.Dispose()
    })
    $form.Controls.Add($footer)
    $script:FooterPanel = $footer

    $status = New-Object System.Windows.Forms.Label
    $status.Dock = 'Left'
    $status.Width = S 520
    $status.TextAlign = 'MiddleLeft'
    $adminText = if (Test-IsAdmin) { T 'AdminMode' } else { T 'NormalMode' }
    $status.Text = "$(T 'StatusReady') · $adminText"
    $status.Font = Get-UiFontSized -Size 9
    $status.ForeColor = Col $script:Theme['Muted']
    $status | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Muted' -Force
    $script:ThemeableLabels += $status
    $footer.Controls.Add($status)
    $script:StatusLabel = $status

    $hintLabel = New-Object System.Windows.Forms.Label
    $hintLabel.Dock = 'Right'
    $hintLabel.Width = S 260
    $hintLabel.TextAlign = 'MiddleRight'
    $hintLabel.Font = Get-UiFontSized -Size 9
    $hintLabel.ForeColor = Col $script:Theme['Faint']
    $hintLabel | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Faint' -Force
    $script:ThemeableLabels += $hintLabel
    $footer.Controls.Add($hintLabel)
    $script:HintLabel = $hintLabel

    # 主体
    $body = [WinOpt.Visuals.WinOptPanel]::new()
    $body.Dock = 'Fill'
    $body.BackColor = Col $script:Theme['Background']
    $form.Controls.Add($body)

    $sidebar = [WinOpt.Visuals.WinOptPanel]::new()
    $sidebar.Dock = 'Left'
    $sidebar.Width = S 216
    $sidebar.BackColor = Col $script:Theme['Surface']
    $sidebar.Padding = New-Object System.Windows.Forms.Padding((S 10), (S 12), (S 10), (S 10))
    $sidebar.Add_Paint({
        param($s, $e)
        $pen = New-Object System.Drawing.Pen((Col $script:Theme['Border']), 1)
        $e.Graphics.DrawLine($pen, $s.Width - 1, 0, $s.Width - 1, $s.Height)
        $pen.Dispose()
    })
    $body.Controls.Add($sidebar)
    $script:SidebarPanel = $sidebar

    $sideBottom = [WinOpt.Visuals.WinOptPanel]::new()
    $sideBottom.Dock = 'Bottom'
    $sideBottom.Height = S 86
    $sideBottom.BackColor = Col $script:Theme['Surface']
    $sidebar.Controls.Add($sideBottom)

    $settingsItem = [WinOpt.Visuals.SimpleNavItem]::new((Get-UiFontSized -Size 9))
    $settingsItem.UiScale = [single]$script:UiScale
    $settingsItem.FontScale = [single]$script:FontScale
    $settingsItem.TextValue = T 'Settings'
    $settingsItem.IconKey = 'settings'
    $settingsItem.Count = 0
    $settingsItem.Dock = 'Top'
    $settingsItem.Height = S 32
    Apply-NavColors -Item $settingsItem
    $settingsItem.Add_Click({ Show-ThemePopover })
    $sideBottom.Controls.Add($settingsItem)
    $script:SettingsItem = $settingsItem

    $aboutItem = [WinOpt.Visuals.SimpleNavItem]::new((Get-UiFontSized -Size 9))
    $aboutItem.UiScale = [single]$script:UiScale
    $aboutItem.FontScale = [single]$script:FontScale
    $aboutItem.UiScale = [single]$script:UiScale
    $aboutItem.TextValue = T 'About'
    $aboutItem.IconKey = 'info'
    $aboutItem.Count = 0
    $aboutItem.Dock = 'Top'
    $aboutItem.Height = S 32
    Apply-NavColors -Item $aboutItem
    $aboutItem.Add_Click({
        [void][System.Windows.Forms.MessageBox]::Show($script:MainForm, (T 'AboutText'), (T 'About'), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
    })
    $sideBottom.Controls.Add($aboutItem)
    $script:AboutItem = $aboutItem

    $navFlow = [WinOpt.Visuals.WinOptFlowPanel]::new()
    $navFlow.Dock = 'Fill'
    $navFlow.FlowDirection = 'TopDown'
    $navFlow.WrapContents = $false
    $navFlow.AutoScroll = $true
    $navFlow.BackColor = Col $script:Theme['Surface']
    $navFlow.Padding = New-Object System.Windows.Forms.Padding(0, (S 4), 0, 0)
    $sidebar.Controls.Add($navFlow)
    $sidebar.Controls.SetChildIndex($navFlow, 0)
    $script:NavFlow = $navFlow

    $center = [WinOpt.Visuals.WinOptPanel]::new()
    $center.Dock = 'Fill'
    $center.BackColor = Col $script:Theme['Background']
    $center.Padding = New-Object System.Windows.Forms.Padding((S 18), (S 12), (S 18), (S 12))
    $body.Controls.Add($center)
    $body.Controls.SetChildIndex($center, 0)
    $script:CenterPanel = $center

    $centerHeader = [WinOpt.Visuals.WinOptPanel]::new()
    $centerHeader.Dock = 'Top'
    $centerHeader.Height = S 44
    $centerHeader.BackColor = Col $script:Theme['Background']
    $center.Controls.Add($centerHeader)
    $script:CenterHeaderPanel = $centerHeader

    $searchW = S 270
    $searchPanel = [WinOpt.Visuals.WinOptPanel]::new()
    $searchPanel.Width = $searchW
    $searchPanel.Height = S 34
    $searchPanel.Location = New-Object System.Drawing.Point(($center.ClientSize.Width - $searchW - (S 4)), (S 5))
    $searchPanel.Anchor = 'Top,Right'
    $searchPanel.BackColor = Col $script:Theme['Card']
    $searchPanel.Add_Paint({
        param($s, $e)
        [WinOpt.Visuals.WinOptVisuals]::FillRounded($e.Graphics, [System.Drawing.RectangleF]::new(0.5, 0.5, $s.Width - 1, $s.Height - 1), [float](S 16), (Col $script:Theme['Card']))
        [WinOpt.Visuals.WinOptVisuals]::DrawRounded($e.Graphics, [System.Drawing.RectangleF]::new(0.5, 0.5, $s.Width - 1, $s.Height - 1), [float](S 16), (Col $script:Theme['Border']), 1)
        [WinOpt.Visuals.WinOptVisuals]::DrawIcon($e.Graphics, 'search', [System.Drawing.RectangleF]::new((S 11), (S 9), (S 16), (S 16)), (Col $script:Theme['Faint']), 1.5)
    })
    $centerHeader.Controls.Add($searchPanel)
    $script:SearchPanel = $searchPanel

    $search = New-Object System.Windows.Forms.TextBox
    $search.BorderStyle = 'None'
    $search.Location = New-Object System.Drawing.Point((S 34), (S 6))
    $search.Width = $searchW - (S 46)
    $search.Height = S 22
    $search.Font = Get-UiFontSized -Size 10
    $search.BackColor = Col $script:Theme['Card']
    $search.ForeColor = Col $script:Theme['Text']
    $search.Add_TextChanged({ Update-ToolView })
    $search.Add_HandleCreated({ param($s, $e) [WinOpt.Visuals.Native]::SetCueBanner($s, (T 'SearchPlaceholder')) })
    $searchPanel.Controls.Add($search)
    $script:SearchBox = $search

    $refreshBtn = New-SimpleIconButton -IconKey 'refresh' -Width (S 34) -Height (S 34)
    $refreshBtn.Location = New-Object System.Drawing.Point(($center.ClientSize.Width - $searchW - (S 46)), (S 5))
    $refreshBtn.Anchor = 'Top,Right'
    $refreshBtn.Add_Click({
        $script:HardwareScanTime = [DateTime]::MinValue
        Update-ToolView
        Set-Status (T 'StatusReady')
    })
    $centerHeader.Controls.Add($refreshBtn)

    $flow = [WinOpt.Visuals.WinOptFlowPanel]::new()
    $flow.Dock = 'Fill'
    $flow.AutoScroll = $true
    $flow.WrapContents = $true
    $flow.FlowDirection = 'LeftToRight'
    $flow.BackColor = Col $script:Theme['Background']
    $flow.Padding = New-Object System.Windows.Forms.Padding((S 2), (S 4), (S 2), (S 4))
    $center.Controls.Add($flow)
    $center.Controls.SetChildIndex($flow, 0)
    $center.Controls.SetChildIndex($centerHeader, 1)
    $script:ToolFlow = $flow

    # 主题弹层
    $pop = [WinOpt.Visuals.WinOptPanel]::new()
    $pop.Width = S 272
    $pop.Height = S 340
    $pop.BackColor = Col $script:Theme['Card']
    $pop.Visible = $false
    $pop.Add_Paint({
        param($s, $e)
        [WinOpt.Visuals.WinOptVisuals]::DrawRounded($e.Graphics, [System.Drawing.RectangleF]::new(0.5, 0.5, $s.Width - 1, $s.Height - 1), [float](S 12), (Col $script:Theme['Border']), 1)
    })
    $form.Controls.Add($pop)
    $form.Controls.SetChildIndex($body, 0)
    $form.Controls.SetChildIndex($footer, 1)
    $form.Controls.SetChildIndex($header, 2)
    $form.Controls.SetChildIndex($pop, 3)
    $script:ThemePopover = $pop

    $popTitle = New-Object System.Windows.Forms.Label
    $popTitle.Text = T 'ThemeTitle'
    $popTitle.SetBounds((S 16), (S 12), (S 200), (S 18))
    $popTitle.Font = Get-UiFontSized -Size 9.5
    $popTitle | Add-Member -NotePropertyName 'BaseFontSize' -NotePropertyValue 9.5 -Force
    $popTitle | Add-Member -NotePropertyName 'FontStyleValue' -NotePropertyValue ([System.Drawing.FontStyle]::Regular) -Force
    $popTitle.ForeColor = Col $script:Theme['Faint']
    $popTitle | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Faint' -Force
    $script:ThemeableLabels += $popTitle
    $pop.Controls.Add($popTitle)

    $modes = @(
        @{ Mode = 'Light'; Label = (T 'ThemeLight'); Icon = 'sun' },
        @{ Mode = 'Dark'; Label = (T 'ThemeDark'); Icon = 'moon' },
        @{ Mode = 'Auto'; Label = (T 'ThemeAuto'); Icon = 'monitor' }
    )
    for ($i = 0; $i -lt $modes.Count; $i++) {
        $m = $modes[$i]
        $row = [WinOpt.Visuals.WinOptPanel]::new()
        $row.Width = S 248
        $row.Height = S 30
        $row.Location = New-Object System.Drawing.Point((S 12), ((S 36) + $i * (S 32)))
        $row.BackColor = [System.Drawing.Color]::Transparent
        $row | Add-Member -NotePropertyName 'ModeValue' -NotePropertyValue $m.Mode -Force
        $row | Add-Member -NotePropertyName 'IsSelected' -NotePropertyValue ([string]$script:Settings.ThemeMode -eq $m.Mode) -Force
        $row.Add_Paint({
            param($s, $e)
            if ([bool]$s.IsSelected) {
                [WinOpt.Visuals.WinOptVisuals]::FillRounded($e.Graphics, [System.Drawing.RectangleF]::new(0, 0, $s.Width, $s.Height), [float](S 7), (Col $script:Theme['AccentSoft']))
            }
            $fg = if ([bool]$s.IsSelected) { $script:Theme['Accent'] } else { $script:Theme['Muted'] }
            [WinOpt.Visuals.WinOptVisuals]::DrawIcon($e.Graphics, $s.IconValue, [System.Drawing.RectangleF]::new((S 8), (S 7), (S 16), (S 16)), (Col $fg), 1.5)
            $font = New-Object System.Drawing.Font((Get-UiFont).FontFamily, 9.5)
            $brush = New-Object System.Drawing.SolidBrush((Col $fg))
            $e.Graphics.DrawString($s.LabelValue, $font, $brush, (S 32), (S 7))
            $brush.Dispose(); $font.Dispose()
            if ([bool]$s.IsSelected) {
                $b = New-Object System.Drawing.SolidBrush((Col $script:Theme['Accent']))
                $e.Graphics.FillEllipse($b, (S 222), (S 10), (S 10), (S 10))
                $b.Dispose()
            }
        })
        $row | Add-Member -NotePropertyName 'IconValue' -NotePropertyValue $m.Icon -Force
        $row | Add-Member -NotePropertyName 'LabelValue' -NotePropertyValue $m.Label -Force
        $modeValue = $m.Mode
        $row.Add_Click({ param($s, $e) Set-ThemeMode -Mode $modeValue }.GetNewClosure())
        $pop.Controls.Add($row)
        $script:ThemeRows += $row
    }

    $sep = [WinOpt.Visuals.WinOptPanel]::new()
    $sep.Dock = 'Top'
    $sep.Height = 1
    $sep.Top = S 136
    $sep.Width = S 236
    $sep.Left = S 12
    $sep.BackColor = Col $script:Theme['Border']
    $pop.Controls.Add($sep)

    $accentLabel = New-Object System.Windows.Forms.Label
    $accentLabel.Text = T 'ThemeAccent'
    $accentLabel.SetBounds((S 16), (S 148), (S 200), (S 18))
    $accentLabel.Font = Get-UiFontSized -Size 9.5
    $accentLabel | Add-Member -NotePropertyName 'BaseFontSize' -NotePropertyValue 9.5 -Force
    $accentLabel | Add-Member -NotePropertyName 'FontStyleValue' -NotePropertyValue ([System.Drawing.FontStyle]::Regular) -Force
    $accentLabel.ForeColor = Col $script:Theme['Faint']
    $accentLabel | Add-Member -NotePropertyName 'ThemeRole' -NotePropertyValue 'Faint' -Force
    $script:ThemeableLabels += $accentLabel
    $pop.Controls.Add($accentLabel)

    for ($i = 0; $i -lt $script:Accents.Count; $i++) {
        $hex = $script:Accents[$i]
        $sw = New-SimpleSwatch -Hex $hex -Size (S 20)
        $sw.Location = New-Object System.Drawing.Point(((S 16) + $i * (S 38)), (S 176))
        $sw.SwatchSelected = ($hex -eq [string]$script:Settings.ThemeAccent)
        $hexValue = $hex
        $sw.Add_Click({ param($s, $e) Set-ThemeAccent -Hex $hexValue }.GetNewClosure())
        $pop.Controls.Add($sw)
        $script:AccentSwatches += $sw
    }

    $extraSep = [WinOpt.Visuals.WinOptPanel]::new()
    $extraSep.Dock = 'Top'
    $extraSep.Height = 1
    $extraSep.Top = S 210
    $extraSep.Width = S 248
    $extraSep.Left = S 12
    $extraSep.BackColor = Col $script:Theme['Border']
    $pop.Controls.Add($extraSep)

    $extraItems = @(
        @{ Text = (T 'FontFamily'); Action = { Show-FontDialog } }
        @{ Text = (T 'Skin'); Action = { Show-SkinDialog } }
    )
    for ($i = 0; $i -lt $extraItems.Count; $i++) {
        $row = [WinOpt.Visuals.WinOptPanel]::new()
        $row.Width = S 248
        $row.Height = S 30
        $row.Location = New-Object System.Drawing.Point((S 12), ((S 220) + $i * (S 34)))
        $row.BackColor = [System.Drawing.Color]::Transparent
        $row | Add-Member -NotePropertyName 'LabelValue' -NotePropertyValue ([string]$extraItems[$i].Text) -Force
        $row.Add_Paint({
            param($s, $e)
            $fg = Col $script:Theme['Text']
            $font = Get-UiFontSized -Size 9.5
            $brush = New-Object System.Drawing.SolidBrush($fg)
            $e.Graphics.DrawString([string]$s.LabelValue, $font, $brush, (S 12), (S 6))
            $brush.Dispose(); $font.Dispose()
        })
        $action = $extraItems[$i].Action
        $row.Add_Click({ param($s, $e) & $action }.GetNewClosure())
        $pop.Controls.Add($row)
    }

    $form.Add_Resize({
        Set-FormRegion -Form $script:MainForm
        if ($null -ne $script:ThemePopover) {
            $script:ThemePopover.Location = New-Object System.Drawing.Point(($script:MainForm.ClientSize.Width - (S 280)), (S 52))
        }
        if ($null -ne $script:MaxButton) {
            $script:MaxButton.IconKey = if ($script:MainForm.WindowState -eq [System.Windows.Forms.FormWindowState]::Maximized) { 'restorewin' } else { 'maximize' }
            $script:MaxButton.Invalidate()
        }
        Update-ToolView
    })
    $form.Add_Shown({
        $defer = [System.Action]{ Update-ToolView }
        [void]$script:MainForm.BeginInvoke($defer)
    })
    $form.Add_Click({ param($s, $e) Close-ThemePopover })
    $header.Add_Click({ param($s, $e) Close-ThemePopover })

    Reload-Catalog
    Rebuild-Navigation
    $firstCategory = 'hardware_info'
    if (@($script:Categories).Count -gt 0) { $firstCategory = [string]$script:Categories[0].Key }
    Set-Category -Key $firstCategory
    $script:HintLabel.Text = ("{0} 个工具 · 双击打开" -f $script:Catalog.Count)
    Apply-Theme
    return $form
}

function Show-ThemePopover {
    if ($null -eq $script:ThemePopover -or $null -eq $script:MainForm) { return }
    $script:ThemePopover.Location = New-Object System.Drawing.Point(($script:MainForm.ClientSize.Width - (S 280)), (S 52))
    $script:ThemePopover.Visible = -not $script:ThemePopover.Visible
    if ($script:ThemePopover.Visible) {
        $script:PopoverShownAt = [DateTime]::UtcNow
        $script:ThemePopover.BringToFront()
    }
}

function Close-ThemePopover {
    if ($null -eq $script:ThemePopover) { return }
    if (-not $script:ThemePopover.Visible) { return }
    if ($null -ne $script:PopoverShownAt) {
        $elapsed = ([DateTime]::UtcNow - $script:PopoverShownAt).TotalMilliseconds
        if ($elapsed -lt 400) { return }
    }
    $script:ThemePopover.Visible = $false
}

function Switch-Language {
    $newLang = if ($script:Lang -eq 'ZH') { 'EN' } else { 'ZH' }
    $s = Get-Settings
    $s.Language = $newLang
    Save-Settings -Settings $s
    $script:Settings = $s
    $script:Lang = $newLang
    $script:Categories = @(Get-Categories -Catalog $script:Catalog)
    Rebuild-Navigation
    Update-ToolView
    Set-Status (T 'StatusReady')
}

if ($SelfTest) {
    try { $script:HardwareInfo = Get-HardwareInfo } catch { }
    $script:HardwareScanTime = Get-Date
}
$form = Build-MainWindow

if ($SelfTest) {
    try {
        $form.CreateControl()
        $form.PerformLayout()
        Write-Host ("Form: {0}x{1}" -f $form.Width, $form.Height)
        Write-Host ("Categories: {0}" -f $script:NavItems.Count)
        Write-Host ("Nav: {0}" -f (($script:NavItems.Keys) -join ', '))
        Write-Host ("Tools: {0}" -f $script:Catalog.Count)
        Write-Host ("Cards: {0}" -f $script:ToolFlow.Controls.Count)
        $titles = @($script:ToolFlow.Controls | Where-Object { $_ -is [WinOpt.Visuals.WinOptInfoCard] } | ForEach-Object { $_.Title })
        Write-Host ("Card titles: {0}" -f ($titles -join ' | '))
        Write-Host ("Theme: {0} / {1}" -f $script:ThemeMode, $script:Theme['Accent'])
        $savedMode = [string]$script:Settings.ThemeMode
        $script:Settings.ThemeMode = 'Dark'
        Apply-Theme
        Write-Host ("Dark theme ok: {0} / {1}" -f $script:ThemeMode, $script:Theme['Accent'])
        $script:Settings.ThemeMode = $savedMode
        Apply-Theme

        # 系统相关页：动作卡片 + 下载链接卡片
        $savedCat = $script:CurrentCategory
        Set-Category -Key 'system'
        $sysCards = @($script:ToolFlow.Controls | Where-Object { $_ -is [WinOpt.Visuals.SimpleCard] })
        $sysActions = @($sysCards | Where-Object {
            $null -ne $_.Tag -and ($_.Tag.PSObject.Properties.Name -contains 'Kind') -and [string]$_.Tag.Kind -eq 'action'
        })
        $sysLinks = @($sysCards | Where-Object {
            $null -ne $_.Tag -and ($_.Tag.PSObject.Properties.Name -contains 'Kind') -and [string]$_.Tag.Kind -eq 'link'
        })
        $sysHeaders = @($script:SectionLabels | Where-Object { $null -ne $_ })
        $linkTotal = @(Get-LinkCatalog).Count
        $linkGroups = (@('activation', 'office', 'pe', 'iso') | ForEach-Object { '{0}={1}' -f $_, @(Get-LinkCatalog -Group $_).Count }) -join ', '
        Write-Host ("System actions: {0}" -f $sysActions.Count)
        Write-Host ("System links: {0} / catalog {1} ({2})" -f $sysLinks.Count, $linkTotal, $linkGroups)
        Write-Host ("Section headers: {0}" -f $sysHeaders.Count)
        $badLinks = @($sysLinks | Where-Object { [string]::IsNullOrWhiteSpace([string]$_.Tag.Url) })
        Write-Host ("Links without URL: {0}" -f $badLinks.Count)
        $sysActionKeys = ($sysActions | ForEach-Object { [string]$_.Tag.Key }) -join ', '
        Write-Host ("Action keys: {0}" -f $sysActionKeys)
        $script:CurrentCategory = $savedCat
        Set-Category -Key $savedCat

        Write-Host ("Restored category cards: {0}" -f $script:ToolFlow.Controls.Count)
    } finally {
        $form.Dispose()
    }
    exit 0
}

Add-Log -Message 'WinOpt started'
try {
    [System.Windows.Forms.Application]::Run($form)
} finally {
    Close-HardwareScan
}

