Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'Common.psm1') -ErrorAction Stop -DisableNameChecking

# 分类目录一律使用英文小写、下划线连接；界面显示名称在此映射。
$script:CategoryOrder = @(
    'hardware_info', 'cpu_tools', 'motherboard_tools', 'memory_tools', 'gpu_tools',
    'disk_tools', 'display_tools', 'peripherals', 'system', 'other_tools'
)

$script:CategoryChineseMap = @{
    'hardware_info'     = '硬件信息'
    'cpu_tools'         = 'CPU工具'
    'motherboard_tools' = '主板工具'
    'memory_tools'      = '内存工具'
    'gpu_tools'         = '显卡工具'
    'disk_tools'        = '磁盘工具'
    'display_tools'     = '屏幕工具'
    'peripherals'       = '外设工具'
    'system'            = '系统相关'
    'other_tools'       = '其他工具'
}

$script:CategoryIconMap = @{
    'hardware_info'     = 'hardware'
    'cpu_tools'         = 'cpu'
    'motherboard_tools' = 'board'
    'memory_tools'      = 'memory'
    'gpu_tools'         = 'gpu'
    'disk_tools'        = 'disk'
    'display_tools'     = 'monitor'
    'peripherals'       = 'keyboard'
    'system'            = 'sliders'
    'other_tools'       = 'tool'
}

$script:CategoryAccentMap = @{
    'hardware_info'     = '#0284C7'
    'cpu_tools'         = '#4F46E5'
    'motherboard_tools' = '#0F766E'
    'memory_tools'      = '#7C3AED'
    'gpu_tools'         = '#DB2777'
    'disk_tools'        = '#D97706'
    'display_tools'     = '#059669'
    'peripherals'       = '#0891B2'
    'system'            = '#2563EB'
    'other_tools'       = '#475569'
}

$script:CategoryEnglishMap = @{
    'hardware_info'     = 'Hardware Info'
    'cpu_tools'         = 'CPU Tools'
    'motherboard_tools' = 'Motherboard Tools'
    'memory_tools'      = 'Memory Tools'
    'gpu_tools'         = 'GPU Tools'
    'disk_tools'        = 'Disk Tools'
    'display_tools'     = 'Display Tools'
    'peripherals'       = 'Peripherals'
    'system'            = 'System'
    'other_tools'       = 'Other Tools'
}

# 工具的显示名称（目录下已是英文，这里给卡片一个易读的名字）
$script:ToolDisplayNames = @{
    'aida64'='AIDA64'; 'battery_info_view'='BatteryInfoView'; 'hwinfo'='HWiNFO'; 'hwmonitor'='HWMonitor'
    'performance_ranking'='CPU/GPU天梯图'; 'speccy'='Speccy'; 'tu_latin_detector'='图拉丁硬件检测'
    'core_temp'='Core Temp'; 'cpuz'='CPU-Z'; 'iva'='IVA'; 'linx'='LinX'; 'prime95'='Prime95'
    'superpi'='Super PI'; 'throttlestop'='ThrottleStop'; 'wprime'='wPrime'; 'xiangqi_benchmark'='象棋跑分'
    'rw_everything'='RWEverything'; 'magic_ramdisk'='魔方内存盘'; 'memtest64'='MemTest64'
    'memtestpro'='MemTestPro'; 'thaiphoon'='Thaiphoon Burner'; 'tm5'='TM5'
    'amd_driver_download'='AMD显卡驱动下载'; 'ddu'='DDU'; 'dxva_checker'='DXVA Checker'; 'furmark'='FurMark'
    'gpu_test'='GpuTest'; 'gpuz'='GPU-Z'; 'msi_afterburner'='MSI Afterburner'
    'nvidia_driver_download'='NVIDIA显卡驱动下载'; 'nvidia_inspector'='NVIDIA Inspector'
    'nvidia_profile_inspector'='NVIDIA Profile Inspector'
    'assd_benchmark'='AS SSD Benchmark'; 'atto_disk_benchmark'='ATTO Disk Benchmark'
    'crystal_disk_info'='CrystalDiskInfo'; 'crystal_disk_mark'='CrystalDiskMark'
    'defraggler'='Defraggler'; 'diskfresh'='DiskFresh'; 'disk_genius'='DiskGenius'; 'finaldata'='FinalData'
    'flash_master'='FlashMaster'; 'h2testw'='H2testw'; 'hdtune'='HD Tune'; 'llf_tool'='LLF Tool'
    'magic_data_recovery'='魔方数据恢复'; 'mydisk_test'='MyDiskTest'; 'space_sniffer'='SpaceSniffer'
    'ssd_utils'='SSD Utils'; 'ssdz'='SSDZ'; 'txbench'='TxBENCH'; 'urw_test'='URWTest'
    'windirstat'='WinDirStat'; 'wiztree'='WizTree'
    'color_gamut_test'='屏幕色域检测'; 'online_display_test'='在线屏幕测试'; 'ufo_test'='UFO动态清晰度测试'
    'areson_mouse_test'='Areson鼠标测试'; 'keyboard_test'='键盘按键测试'; 'keytweak'='KeyTweak'
    'mouse_double_click_test'='鼠标双击测试'; 'mouse_rate'='鼠标回报率测试'
    'bluescreen_view'='BlueScreenView'; 'desktop_ok'='DesktopOK'; 'directx_repair'='DirectX修复'
    'dism_plus'='Dism++'; 'everything'='Everything'; 'geek_uninstaller'='Geek Uninstaller'
    'process_explorer'='Process Explorer'; 'rufus'='Rufus'; 'ultra_iso'='UltraISO'; 'ventoy'='Ventoy'
    'windbg'='WinDbg'; 'wtga'='WinToGo'; 'gifcam'='GifCam'; 'skin_editor'='皮肤编辑器'
}

# 卡片副标题：一眼能看懂的简短功能说明
$script:ToolDescriptions = @{
    'aida64'='全面检测硬件性能与温度'; 'battery_info_view'='查看电池健康与电量信息'
    'hwinfo'='查看硬件传感器与运行状态'; 'hwmonitor'='监控温度电压与风扇转速'
    'performance_ranking'='查看CPU与GPU性能排行'; 'speccy'='查看电脑硬件详细配置'
    'tu_latin_detector'='一键检测整机硬件信息'
    'core_temp'='实时监测CPU温度'; 'cpuz'='查询CPU处理器相关信息'; 'iva'='查看CPU指令集信息'
    'linx'='CPU压力测试与稳定性检测'; 'prime95'='CPU烤机压力测试'; 'superpi'='CPU浮点运算性能测试'
    'throttlestop'='调节CPU频率与电压'; 'wprime'='CPU多线程性能测试'; 'xiangqi_benchmark'='象棋跑分测试CPU性能'
    'rw_everything'='读写主板与硬件寄存器'
    'magic_ramdisk'='将内存虚拟为磁盘'; 'memtest64'='检测内存稳定性'; 'memtestpro'='专业内存错误检测'
    'thaiphoon'='查看内存颗粒与时序'; 'tm5'='内存稳定性压力测试'
    'amd_driver_download'='下载AMD显卡驱动'; 'ddu'='彻底卸载显卡驱动'; 'dxva_checker'='查询显卡硬解能力'
    'furmark'='显卡烤机压力测试'; 'gpu_test'='显卡性能压力测试'; 'gpuz'='查询显卡核心信息'
    'msi_afterburner'='超频与监控显卡'; 'nvidia_driver_download'='下载NVIDIA显卡驱动'
    'nvidia_inspector'='查看NVIDIA显卡参数'; 'nvidia_profile_inspector'='调整NVIDIA显卡配置'
    'assd_benchmark'='测试固态硬盘性能'; 'atto_disk_benchmark'='测试磁盘读写速度'
    'crystal_disk_info'='查看硬盘健康与SMART信息'; 'crystal_disk_mark'='测试磁盘连续读写性能'
    'defraggler'='整理磁盘碎片'; 'diskfresh'='刷新磁盘数据提升寿命'; 'disk_genius'='磁盘分区与管理工具'
    'finaldata'='恢复丢失的磁盘文件'; 'flash_master'='U盘量产与修复工具'; 'h2testw'='检测U盘真实容量'
    'hdtune'='检测硬盘健康与速度'; 'llf_tool'='磁盘低级格式化工具'; 'magic_data_recovery'='恢复误删的磁盘数据'
    'mydisk_test'='检测U盘读写速度'; 'space_sniffer'='查找占用空间的大文件'; 'ssd_utils'='固态硬盘优化工具'
    'ssdz'='固态硬盘性能测试'; 'txbench'='固态硬盘性能测试'; 'urw_test'='U盘读写速度测试'
    'windirstat'='可视化查看磁盘占用'; 'wiztree'='快速查看磁盘空间占用'
    'color_gamut_test'='检测屏幕色域表现'; 'online_display_test'='在线测试屏幕显示效果'
    'ufo_test'='测试屏幕动态清晰度'
    'areson_mouse_test'='检测鼠标按键与回报率'; 'keyboard_test'='检测键盘按键是否正常'
    'keytweak'='重映射键盘按键'; 'mouse_double_click_test'='测试鼠标双击灵敏度'
    'mouse_rate'='测试鼠标回报率'
    'bluescreen_view'='查看蓝屏错误原因'; 'desktop_ok'='保存与恢复桌面图标位置'
    'directx_repair'='修复DirectX运行库'; 'dism_plus'='系统维护与优化工具'
    'everything'='极速搜索本地文件'; 'geek_uninstaller'='彻底卸载软件残留'
    'process_explorer'='查看与管理系统进程'; 'rufus'='制作U盘启动盘'
    'ultra_iso'='制作与刻录ISO镜像'; 'ventoy'='制作多系统启动U盘'; 'windbg'='分析系统蓝屏转储'
    'wtga'='制作Windows To Go系统'; 'gifcam'='录制屏幕为GIF动图'; 'skin_editor'='编辑WinOpt界面皮肤'
}

$script:LaunchExtensions = @('.exe', '.bat', '.cmd', '.ps1', '.url', '.lnk')

function Get-CategoryDisplayName {
    param([string]$Name, [string]$Language = 'ZH')
    if ($Language -eq 'EN') {
        if ($script:CategoryEnglishMap.ContainsKey($Name)) { return [string]$script:CategoryEnglishMap[$Name] }
        return $Name
    }
    if ($script:CategoryChineseMap.ContainsKey($Name)) { return [string]$script:CategoryChineseMap[$Name] }
    return $Name
}

function Get-CategoryIconKey {
    param([string]$Name)
    if ($script:CategoryIconMap.ContainsKey($Name)) { return [string]$script:CategoryIconMap[$Name] }
    return 'folder'
}

function Get-CategoryAccent {
    param([string]$Name)
    if ($script:CategoryAccentMap.ContainsKey($Name)) { return [string]$script:CategoryAccentMap[$Name] }
    return '#2563EB'
}

function Get-ToolDisplayName {
    param([string]$FolderName)
    $folder = [string]$FolderName
    if ($script:ToolDisplayNames.ContainsKey($folder)) { return [string]$script:ToolDisplayNames[$folder] }
    $name = $folder
    $name = $name -replace '[_ ]?win64', ''
    $name = $name -replace '[_ ]?x64', ''
    $name = $name -replace '[_ ]?win32', ''
    $name = $name -replace '[_ ]?x86', ''
    $name = $name -replace '[_ ]?x32', ''
    $name = $name.Trim(' ', '_', '-')
    if ([string]::IsNullOrWhiteSpace($name)) { return $folder }
    return $name
}

function Get-ToolDescription {
    param([string]$FolderName)
    if ($script:ToolDescriptions.ContainsKey($FolderName)) { return [string]$script:ToolDescriptions[$FolderName] }
    return ''
}

function Test-Is64Name {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    if ($Name -match '(?i)arm64') { return $false }
    return ($Name -match '(?i)(x64|win64|[_ -]64(?:bit)?|64bit)')
}

function Test-Is32Name {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    return ($Name -match '(?i)(x86|x32|win32|[_ -]32bit|32bit)')
}

function Test-Is64File {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if ([IO.Path]::GetExtension($Path).ToLowerInvariant() -ne '.exe') { return $false }
    $fs = $null
    $br = $null
    try {
        $fs = [IO.File]::OpenRead($Path)
        $br = New-Object IO.BinaryReader($fs)
        if ($br.ReadUInt16() -ne 0x5A4D) { return $false }
        $fs.Position = 0x3C
        $offset = $br.ReadUInt32()
        $fs.Position = $offset
        if ($br.ReadUInt32() -ne 0x4550) { return $false }
        $machine = $br.ReadUInt16()
        return ($machine -eq 0x8664)
    } catch {
        return $false
    } finally {
        if ($null -ne $br) { $br.Dispose() }
        if ($null -ne $fs) { $fs.Dispose() }
    }
}

function Get-LaunchEntries {
    param([Parameter(Mandatory)][string]$ToolDirectory, [Parameter(Mandatory)][string]$ToolName)

    if (-not (Test-Path -LiteralPath $ToolDirectory)) { return @() }
    $all = @(Get-ChildItem -LiteralPath $ToolDirectory -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $script:LaunchExtensions -contains $_.Extension.ToLowerInvariant() } |
        Where-Object { $_.Name -notmatch '(?i)^(卸载|unins|uninstall)' })

    $root = @($all | Where-Object { $_.DirectoryName -eq $ToolDirectory })
    $pool = @(if ($root.Count -gt 0) { $root } else { $all })
    if ($pool.Count -eq 0) { return @() }

    $display = Get-ToolDisplayName -FolderName $ToolName
    $displayLower = $display.ToLowerInvariant()

    $entries = @()
    foreach ($file in $pool) {
        $lower = $file.Name.ToLowerInvariant()
        $base = [IO.Path]::GetFileNameWithoutExtension($file.Name).ToLowerInvariant()
        $isRoot = ($file.DirectoryName -eq $ToolDirectory)
        $score = 0
        if ($isRoot) { $score += 50 }
        if ($lower -eq 'start.bat' -or $lower -eq 'start.cmd') { $score += 80 }
        if ($base -eq $displayLower -or $base -replace '[_ -]', '' -eq ($displayLower -replace '[_ -]', '')) { $score += 60 }
        if ((Test-Is64Name -Name $file.Name) -and -not (Test-Is32Name -Name $file.Name)) { $score += 200 } else {
            if (Test-Is32Name -Name $file.Name) { $score -= 150 }
            if ($file.Name -match '(?i)arm64') { $score -= 100 }
        }
        switch ($file.Extension.ToLowerInvariant()) {
            '.exe' { $score += 40 }
            '.bat' { $score += 30 }
            '.cmd' { $score += 30 }
            '.ps1' { $score += 20 }
            '.url' { $score += 15 }
            '.lnk' { $score += 10 }
        }
        if ($lower -match 'setup|install|update|unins|readme|说明|help') { $score -= 60 }
        $rel = $file.FullName.Substring($ToolDirectory.Length).TrimStart('\', '/')
        $entries += [PSCustomObject]@{
            Path       = $file.FullName
            Name       = $file.Name
            Extension  = $file.Extension.ToLowerInvariant()
            Relative   = $rel
            IsRoot     = $isRoot
            Is64       = (Test-Is64File -Path $file.FullName)
            Score      = $score
        }
    }
    return @($entries | Sort-Object @{ Expression = { $_.Score }; Descending = $true }, @{ Expression = { $_.Relative.Length }; Ascending = $true })
}

function Get-Description {
    param([string]$ToolDirectory, [string]$EntryName, [string]$FolderName)
    $descFile = Join-Path $ToolDirectory 'description.txt'
    if (Test-Path -LiteralPath $descFile) {
        try {
            $text = [IO.File]::ReadAllLines($descFile, [Text.Encoding]::UTF8)
            foreach ($line in $text) {
                if (-not [string]::IsNullOrWhiteSpace($line) -and -not $line.TrimStart().StartsWith('#')) {
                    return $line.Trim()
                }
            }
        } catch { }
    }
    if (-not [string]::IsNullOrWhiteSpace($FolderName)) {
        $mapped = Get-ToolDescription -FolderName $FolderName
        if (-not [string]::IsNullOrWhiteSpace($mapped)) { return $mapped }
    }
    return ('启动 {0}' -f $EntryName)
}

function New-ToolObject {
    param(
        [string]$Id,
        [string]$Name,
        [string]$Description,
        [string]$Category,
        [string]$Command,
        [string]$WorkingDirectory,
        [bool]$Is64,
        [string]$IconPath,
        [object[]]$Entries
    )
    return [PSCustomObject]@{
        Id               = $Id
        Name             = $Name
        Description      = $Description
        Category         = $Category
        Command          = $Command
        Directory        = $WorkingDirectory
        WorkingDirectory = $WorkingDirectory
        Is64             = $Is64
        IconPath         = $IconPath
        Entries          = @($Entries)
    }
}

function Get-ToolCatalog {
    $root = Join-Path (Get-AppRoot) 'tools'
    if (-not (Test-Path -LiteralPath $root)) { return @() }

    $result = New-Object System.Collections.ArrayList
    $categoryDirs = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue |
        Sort-Object @{ Expression = { $idx = [Array]::IndexOf($script:CategoryOrder, $_.Name); if ($idx -ge 0) { $idx } else { 999 } } }, Name)

    foreach ($categoryDir in $categoryDirs) {
        $categoryName = $categoryDir.Name
        $toolDirs = @(Get-ChildItem -LiteralPath $categoryDir.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name)

        foreach ($toolDir in $toolDirs) {
            $entries = @(Get-LaunchEntries -ToolDirectory $toolDir.FullName -ToolName $toolDir.Name)
            if ($entries.Count -eq 0) { continue }
            $primary = $entries[0]
            $iconPath = $primary.Path
            $customIcon = Join-Path $toolDir.FullName 'icon.ico'
            if (Test-Path -LiteralPath $customIcon) { $iconPath = $customIcon }
            $id = 'tool-' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($categoryName + '/' + $toolDir.Name))).TrimEnd('=').Replace('+', '-').Replace('/', '_')
            [void]$result.Add((New-ToolObject -Id $id -Name (Get-ToolDisplayName -FolderName $toolDir.Name) `
                -Description (Get-Description -ToolDirectory $toolDir.FullName -EntryName $primary.Name -FolderName $toolDir.Name) `
                -Category $categoryName -Command $primary.Path -WorkingDirectory $toolDir.FullName `
                -Is64 ([bool]$primary.Is64) -IconPath $iconPath -Entries $entries))
        }

        $directFiles = @(Get-ChildItem -LiteralPath $categoryDir.FullName -File -ErrorAction SilentlyContinue |
            Where-Object { $script:LaunchExtensions -contains $_.Extension.ToLowerInvariant() })
        foreach ($file in $directFiles) {
            $base = [IO.Path]::GetFileNameWithoutExtension($file.Name)
            $entry = [PSCustomObject]@{
                Path = $file.FullName; Name = $file.Name; Extension = $file.Extension.ToLowerInvariant()
                Relative = $file.Name; IsRoot = $true; Is64 = (Test-Is64File -Path $file.FullName); Score = 100
            }
            $id = 'tool-' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($categoryName + '/' + $file.Name))).TrimEnd('=').Replace('+', '-').Replace('/', '_')
            [void]$result.Add((New-ToolObject -Id $id -Name (Get-ToolDisplayName -FolderName $base) `
                -Description (Get-Description -ToolDirectory $categoryDir.FullName -EntryName $file.Name -FolderName $base) `
                -Category $categoryName -Command $file.FullName -WorkingDirectory $categoryDir.FullName `
                -Is64 ([bool]$entry.Is64) -IconPath $file.FullName -Entries @($entry)))
        }
    }
    return @($result)
}

function Get-Categories {
    param([object[]]$Catalog)
    $list = New-Object System.Collections.ArrayList
    $names = @($Catalog | ForEach-Object { [string]$_.Category } | Sort-Object -Unique)
    $root = Join-Path (Get-AppRoot) 'tools'
    if (Test-Path -LiteralPath $root) {
        foreach ($dir in @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
            if ($names -notcontains $dir.Name) { $names += $dir.Name }
        }
    }
    $ordered = @()
    foreach ($name in $script:CategoryOrder) { if ($names -contains $name) { $ordered += $name } }
    foreach ($name in $names) { if ($ordered -notcontains $name) { $ordered += $name } }
    foreach ($name in $ordered) {
        [void]$list.Add([PSCustomObject]@{
            Key = $name
            Name = Get-CategoryDisplayName -Name $name -Language 'ZH'
            NameEn = Get-CategoryDisplayName -Name $name -Language 'EN'
            Count = if ($name -eq 'hardware_info') { 0 } else { @($Catalog | Where-Object { $_.Category -eq $name }).Count }
            Icon = Get-CategoryIconKey -Name $name
            Accent = Get-CategoryAccent -Name $name
            Order = $( $idx = [Array]::IndexOf($script:CategoryOrder, $name); if ($idx -ge 0) { $idx } else { 999 } )
        })
    }
    return @($list)
}

function Invoke-ToolEntry {
    param(
        [Parameter(Mandatory)]$Tool,
        [switch]$Elevated
    )
    $command = [string]$Tool.Command
    if ([string]::IsNullOrWhiteSpace($command)) { return '找不到启动程序。' }
    if (-not (Test-Path -LiteralPath $command)) { return ('找不到程序: {0}' -f $command) }
    try {
        $ext = [IO.Path]::GetExtension($command).ToLowerInvariant()
        if ($ext -eq '.url') {
            $text = [IO.File]::ReadAllText($command, [Text.Encoding]::UTF8)
            $match = [regex]::Match($text, '(?m)^URL=(.+)$')
            if ($match.Success) {
                Start-Process -FilePath $match.Groups[1].Value.Trim()
            } else {
                Start-Process -FilePath $command
            }
            return ('已打开: {0}' -f $Tool.Name)
        }
        $args = @{}
        if ($ext -eq '.ps1') {
            $args.FilePath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            $args.ArgumentList = '-NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $command
        } else {
            $args.FilePath = $command
        }
        $wd = [string]$Tool.WorkingDirectory
        if (-not [string]::IsNullOrWhiteSpace($wd) -and (Test-Path -LiteralPath $wd)) { $args.WorkingDirectory = $wd }
        # 只有用户明确要求时才提权；普通工具用当前（普通）权限启动，
        # 需要管理员的程序会因为自身清单要求而自动弹出 UAC。
        if ($Elevated) { $args.Verb = 'RunAs' }
        Start-Process @args
        return ('已启动: {0}' -f $Tool.Name)
    } catch {
        return $_.Exception.Message
    }
}

function Open-ToolFolder {
    param([Parameter(Mandatory)]$Tool)
    try {
        $path = [string]$Tool.Directory
        if ([string]::IsNullOrWhiteSpace($path) -or -not (Test-Path -LiteralPath $path)) {
            $path = Split-Path -Parent ([string]$Tool.Command)
        }
        if ([string]::IsNullOrWhiteSpace($path) -or -not (Test-Path -LiteralPath $path)) {
            return '找不到所在目录。'
        }
        Start-Process -FilePath 'explorer.exe' -ArgumentList ('"{0}"' -f $path)
        return ('已打开目录: {0}' -f $path)
    } catch {
        return $_.Exception.Message
    }
}

# 判断可执行文件是否在自身清单里声明了 requireAdministrator：
# 这类程序即使以普通权限启动，Windows 也会自动弹 UAC，无需我们处理。
function Test-ToolNeedsAdmin {
    param([Parameter(Mandatory)][string]$Path)
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return $false }
        $ext = [IO.Path]::GetExtension($Path).ToLowerInvariant()
        if ($ext -ne '.exe' -and $ext -ne '.com') { return $false }
        $bytes = [IO.File]::ReadAllBytes($Path)
        if ($bytes.Length -lt 64) { return $false }
        # 清单是明文嵌入的 XML，直接在字节流里找特征串即可，无需完整解析 PE。
        $text = [Text.Encoding]::UTF8.GetString($bytes)
        if ($text -match 'requestedExecutionLevel[^>]*level\s*=\s*"requireAdministrator"') { return $true }
        $ascii = [Text.Encoding]::ASCII.GetString($bytes)
        if ($ascii -match 'requestedExecutionLevel[^>]*level\s*=\s*"requireAdministrator"') { return $true }
        return $false
    } catch {
        return $false
    }
}

Export-ModuleMember -Function @(
    'Get-ToolCatalog', 'Get-Categories', 'Invoke-ToolEntry', 'Open-ToolFolder',
    'Test-ToolNeedsAdmin',
    'Get-CategoryDisplayName',
    'Get-CategoryIconKey', 'Get-CategoryAccent', 'Get-ToolDisplayName', 'Get-ToolDescription',
    'Test-Is64Name', 'Get-LaunchEntries'
)
