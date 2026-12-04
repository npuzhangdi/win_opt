Set-StrictMode -Version Latest

$script:HardwareCache = $null
$script:HardwareCacheTime = [DateTime]::MinValue

function Get-PropValue {
    param($Object, [string]$Name, $Default = '')
    if ($null -eq $Object) { return $Default }
    $p = $Object.PSObject.Properties[$Name]
    if ($null -ne $p) {
        $value = $p.Value
        if ($null -ne $value -and -not [string]::IsNullOrWhiteSpace([string]$value)) { return $value }
    }
    return $Default
}

function Get-CimSafe {
    param(
        [Parameter(Mandatory)][string]$ClassName,
        [string]$Namespace = 'root\cimv2'
    )
    try {
        return @(Get-CimInstance -ClassName $ClassName -Namespace $Namespace -ErrorAction Stop)
    } catch {
        try {
            return @(Get-WmiObject -Class $ClassName -Namespace $Namespace -ErrorAction Stop)
        } catch {
            return @()
        }
    }
}

function Format-Capacity {
    param($Bytes)
    if ($null -eq $Bytes) { return '-' }
    $number = 0.0
    try { $number = [double]$Bytes } catch { return [string]$Bytes }
    if ($number -le 0) { return '-' }
    $units = @('B', 'KB', 'MB', 'GB', 'TB', 'PB')
    $index = 0
    while ($number -ge 1024 -and $index -lt ($units.Count - 1)) {
        $number = $number / 1024
        $index++
    }
    if ($index -ge 3) { return ('{0:N1} {1}' -f $number, $units[$index]) }
    return ('{0:N0} {1}' -f $number, $units[$index])
}

function Format-HardwareDate {
    param($Value)
    if ($null -eq $Value) { return '-' }
    if ($Value -is [DateTime]) {
        if ($Value.Year -le 1900) { return '-' }
        return $Value.ToString('yyyy-MM-dd HH:mm')
    }
    $text = [string]$Value
    if ([string]::IsNullOrWhiteSpace($text)) { return '-' }
    try {
        return ([datetime]$text).ToString('yyyy-MM-dd HH:mm')
    } catch {
        if ($text.Length -ge 8) { return $text.Substring(0, 4) + '-' + $text.Substring(4, 2) + '-' + $text.Substring(6, 2) }
        return $text
    }
}

function Format-Uptime {
    param($LastBoot)
    if ($null -eq $LastBoot) { return '-' }
    try {
        $span = (Get-Date) - [datetime]$LastBoot
        if ($span.TotalSeconds -lt 0) { $span = [TimeSpan]::Zero }
        return ('{0}d {1:00}:{2:00}:{3:00}' -f $span.Days, $span.Hours, $span.Minutes, $span.Seconds)
    } catch {
        return '-'
    }
}

function Convert-MemoryType {
    param($Value)
    switch ([int]$Value) {
        20 { return 'DDR' }
        21 { return 'DDR2' }
        22 { return 'DDR2 FB-DIMM' }
        24 { return 'DDR3' }
        26 { return 'DDR4' }
        27 { return 'LPDDR' }
        28 { return 'LPDDR2' }
        29 { return 'LPDDR3' }
        30 { return 'LPDDR4' }
        34 { return 'DDR5' }
        35 { return 'LPDDR5' }
        default { if ($null -eq $Value) { return '-' } else { return ('Type {0}' -f $Value) } }
    }
}

function Convert-MemoryFormFactor {
    param($Value)
    switch ([int]$Value) {
        8 { return 'DIMM' }
        12 { return 'SODIMM' }
        13 { return 'SRIMM' }
        15 { return 'FB-DIMM' }
        default { if ($null -eq $Value -or [int]$Value -eq 0) { return '-' } else { return ('Form {0}' -f $Value) } }
    }
}

function Convert-MonitorId {
    param($Value)
    if ($null -eq $Value) { return '' }
    $chars = New-Object System.Collections.Generic.List[char]
    foreach ($item in @($Value)) {
        $code = [int]$item
        if ($code -gt 0 -and $code -lt 65535) { [void]$chars.Add([char]$code) }
    }
    return (($chars -join '').Trim())
}

function Get-HardwareInfo {
    param([switch]$Force)

    if (-not $Force -and $null -ne $script:HardwareCache -and ((Get-Date) - $script:HardwareCacheTime).TotalSeconds -lt 60) {
        return $script:HardwareCache
    }

    $os = Get-CimSafe -ClassName 'Win32_OperatingSystem' | Select-Object -First 1
    $cs = Get-CimSafe -ClassName 'Win32_ComputerSystem' | Select-Object -First 1
    $csp = Get-CimSafe -ClassName 'Win32_ComputerSystemProduct' | Select-Object -First 1
    $bios = Get-CimSafe -ClassName 'Win32_BIOS' | Select-Object -First 1
    $boards = @(Get-CimSafe -ClassName 'Win32_BaseBoard')
    $processors = @(Get-CimSafe -ClassName 'Win32_Processor')
    $memoryModules = @(Get-CimSafe -ClassName 'Win32_PhysicalMemory')
    $gpus = @(Get-CimSafe -ClassName 'Win32_VideoController')
    $disks = @(Get-CimSafe -ClassName 'Win32_DiskDrive')
    $volumes = @(Get-CimSafe -ClassName 'Win32_LogicalDisk')
    $sounds = @(Get-CimSafe -ClassName 'Win32_SoundDevice')
    $batteries = @(Get-CimSafe -ClassName 'Win32_Battery')
    $monitors = @(Get-CimSafe -ClassName 'WmiMonitorID' -Namespace 'root\wmi')
    $tpm = Get-CimSafe -ClassName 'Win32_Tpm' -Namespace 'root\cimv2\security\microsofttpm' | Select-Object -First 1

    $lastBoot = Get-PropValue -Object $os -Name 'LastBootUpTime' -Default $null
    $installDate = Get-PropValue -Object $os -Name 'InstallDate' -Default $null
    $totalMemory = Get-PropValue -Object $cs -Name 'TotalPhysicalMemory' -Default 0

    $networkConfigs = @{}
    foreach ($cfg in @(Get-CimSafe -ClassName 'Win32_NetworkAdapterConfiguration')) {
        try { $networkConfigs[[int](Get-PropValue -Object $cfg -Name 'Index' -Default 0)] = $cfg } catch { }
    }

    $networkAdapters = New-Object System.Collections.ArrayList
    foreach ($adapter in @(Get-CimSafe -ClassName 'Win32_NetworkAdapter')) {
        if (-not [bool](Get-PropValue -Object $adapter -Name 'PhysicalAdapter' -Default $false)) { continue }
        if (-not [bool](Get-PropValue -Object $adapter -Name 'NetEnabled' -Default $false)) { continue }
        $index = [int](Get-PropValue -Object $adapter -Name 'Index' -Default -1)
        $cfg = $null
        if ($networkConfigs.ContainsKey($index)) { $cfg = $networkConfigs[$index] }
        $ip = @()
        $gateway = @()
        $dns = @()
        if ($null -ne $cfg) {
            $ip = @(Get-PropValue -Object $cfg -Name 'IPAddress' -Default @())
            $gateway = @(Get-PropValue -Object $cfg -Name 'DefaultIPGateway' -Default @())
            $dns = @(Get-PropValue -Object $cfg -Name 'DNSServerSearchOrder' -Default @())
        }
        [void]$networkAdapters.Add([PSCustomObject]@{
            Name        = [string](Get-PropValue -Object $adapter -Name 'Name')
            Description = [string](Get-PropValue -Object $adapter -Name 'Description')
            MAC         = [string](Get-PropValue -Object $adapter -Name 'MACAddress')
            Speed       = Format-Capacity -Bytes (Get-PropValue -Object $adapter -Name 'Speed' -Default 0)
            IP          = (@($ip | Where-Object { $_ }) -join ', ')
            Gateway     = (@($gateway | Where-Object { $_ }) -join ', ')
            DNS         = (@($dns | Where-Object { $_ }) -join ', ')
            DHCP        = if ($null -ne $cfg) { [bool](Get-PropValue -Object $cfg -Name 'DHCPEnabled' -Default $false) } else { $false }
        })
    }

    $cpuList = New-Object System.Collections.ArrayList
    foreach ($cpu in $processors) {
        [void]$cpuList.Add([PSCustomObject]@{
            Name        = ([string](Get-PropValue -Object $cpu -Name 'Name')).Trim()
            Manufacturer = [string](Get-PropValue -Object $cpu -Name 'Manufacturer')
            Cores       = [int](Get-PropValue -Object $cpu -Name 'NumberOfCores' -Default 0)
            Threads     = [int](Get-PropValue -Object $cpu -Name 'NumberOfLogicalProcessors' -Default 0)
            MaxClock    = [int](Get-PropValue -Object $cpu -Name 'MaxClockSpeed' -Default 0)
            Socket      = [string](Get-PropValue -Object $cpu -Name 'SocketDesignation')
            L2          = [int](Get-PropValue -Object $cpu -Name 'L2CacheSize' -Default 0)
            L3          = [int](Get-PropValue -Object $cpu -Name 'L3CacheSize' -Default 0)
            ProcessorId = [string](Get-PropValue -Object $cpu -Name 'ProcessorId')
        })
    }

    $boardList = New-Object System.Collections.ArrayList
    foreach ($board in $boards) {
        [void]$boardList.Add([PSCustomObject]@{
            Manufacturer = [string](Get-PropValue -Object $board -Name 'Manufacturer')
            Product      = [string](Get-PropValue -Object $board -Name 'Product')
            Version      = [string](Get-PropValue -Object $board -Name 'Version')
            Serial       = [string](Get-PropValue -Object $board -Name 'SerialNumber')
        })
    }

    $memoryList = New-Object System.Collections.ArrayList
    foreach ($mem in $memoryModules) {
        [void]$memoryList.Add([PSCustomObject]@{
            Slot       = [string](Get-PropValue -Object $mem -Name 'DeviceLocator')
            Bank       = [string](Get-PropValue -Object $mem -Name 'BankLabel')
            Capacity   = Format-Capacity -Bytes (Get-PropValue -Object $mem -Name 'Capacity' -Default 0)
            Speed      = [int](Get-PropValue -Object $mem -Name 'Speed' -Default 0)
            Configured = [int](Get-PropValue -Object $mem -Name 'ConfiguredClockSpeed' -Default 0)
            Manufacturer = [string](Get-PropValue -Object $mem -Name 'Manufacturer')
            PartNumber = ([string](Get-PropValue -Object $mem -Name 'PartNumber')).Trim()
            Serial     = ([string](Get-PropValue -Object $mem -Name 'SerialNumber')).Trim()
            MemoryType = Convert-MemoryType -Value (Get-PropValue -Object $mem -Name 'SMBIOSMemoryType' -Default 0)
            FormFactor = Convert-MemoryFormFactor -Value (Get-PropValue -Object $mem -Name 'FormFactor' -Default 0)
        })
    }

    $gpuList = New-Object System.Collections.ArrayList
    foreach ($gpu in $gpus) {
        $ram = Get-PropValue -Object $gpu -Name 'AdapterRAM' -Default 0
        try { if ([int64]$ram -lt 0) { $ram = [int64]$ram + 4294967296 } } catch { }
        $resolution = ''
        $cx = Get-PropValue -Object $gpu -Name 'CurrentHorizontalResolution' -Default 0
        $cy = Get-PropValue -Object $gpu -Name 'CurrentVerticalResolution' -Default 0
        if ([int]$cx -gt 0 -and [int]$cy -gt 0) {
            $resolution = '{0} x {1}' -f $cx, $cy
        } else {
            $mode = [string](Get-PropValue -Object $gpu -Name 'VideoModeDescription')
            if (-not [string]::IsNullOrWhiteSpace($mode)) { $resolution = ($mode -replace '\s+', ' ') }
        }
        [void]$gpuList.Add([PSCustomObject]@{
            Name          = [string](Get-PropValue -Object $gpu -Name 'Name')
            DriverVersion = [string](Get-PropValue -Object $gpu -Name 'DriverVersion')
            DriverDate    = Format-HardwareDate -Value (Get-PropValue -Object $gpu -Name 'DriverDate' -Default $null)
            Memory        = Format-Capacity -Bytes $ram
            Resolution    = $resolution
            Status        = [string](Get-PropValue -Object $gpu -Name 'Status')
        })
    }

    $monitorList = New-Object System.Collections.ArrayList
    foreach ($monitor in $monitors) {
        [void]$monitorList.Add([PSCustomObject]@{
            Name         = Convert-MonitorId -Value (Get-PropValue -Object $monitor -Name 'UserFriendlyName' -Default $null)
            Manufacturer = Convert-MonitorId -Value (Get-PropValue -Object $monitor -Name 'ManufacturerName' -Default $null)
            ProductCode  = Convert-MonitorId -Value (Get-PropValue -Object $monitor -Name 'ProductCodeID' -Default $null)
            Serial       = Convert-MonitorId -Value (Get-PropValue -Object $monitor -Name 'SerialNumberID' -Default $null)
            Year         = [int](Get-PropValue -Object $monitor -Name 'YearOfManufacture' -Default 0)
        })
    }

    $diskList = New-Object System.Collections.ArrayList
    foreach ($disk in $disks) {
        [void]$diskList.Add([PSCustomObject]@{
            Model       = [string](Get-PropValue -Object $disk -Name 'Model')
            Interface   = [string](Get-PropValue -Object $disk -Name 'InterfaceType')
            Media       = [string](Get-PropValue -Object $disk -Name 'MediaType')
            Size        = Format-Capacity -Bytes (Get-PropValue -Object $disk -Name 'Size' -Default 0)
            Serial      = ([string](Get-PropValue -Object $disk -Name 'SerialNumber')).Trim()
            Partitions  = [int](Get-PropValue -Object $disk -Name 'Partitions' -Default 0)
        })
    }

    $volumeList = New-Object System.Collections.ArrayList
    foreach ($volume in $volumes) {
        $driveType = [int](Get-PropValue -Object $volume -Name 'DriveType' -Default 0)
        if ($driveType -eq 5) { continue }
        [void]$volumeList.Add([PSCustomObject]@{
            Name       = [string](Get-PropValue -Object $volume -Name 'DeviceID')
            Label      = [string](Get-PropValue -Object $volume -Name 'VolumeName')
            FileSystem = [string](Get-PropValue -Object $volume -Name 'FileSystem')
            Size       = Format-Capacity -Bytes (Get-PropValue -Object $volume -Name 'Size' -Default 0)
            Free       = Format-Capacity -Bytes (Get-PropValue -Object $volume -Name 'FreeSpace' -Default 0)
        })
    }

    $soundList = New-Object System.Collections.ArrayList
    foreach ($sound in $sounds) {
        [void]$soundList.Add([PSCustomObject]@{
            Name   = [string](Get-PropValue -Object $sound -Name 'Name')
            Status = [string](Get-PropValue -Object $sound -Name 'Status')
        })
    }

    $batteryList = New-Object System.Collections.ArrayList
    foreach ($battery in $batteries) {
        [void]$batteryList.Add([PSCustomObject]@{
            Name      = [string](Get-PropValue -Object $battery -Name 'Name')
            Charge    = [int](Get-PropValue -Object $battery -Name 'EstimatedChargeRemaining' -Default 0)
            Status    = [int](Get-PropValue -Object $battery -Name 'BatteryStatus' -Default 0)
        })
    }

    $secureBoot = $null
    try { $secureBoot = [bool](Confirm-SecureBootUEFI -ErrorAction Stop) } catch { $secureBoot = $null }

    $info = [PSCustomObject]@{
        CollectedAt = Get-Date
        System = [PSCustomObject]@{
            ComputerName    = [string](Get-PropValue -Object $cs -Name 'Name' -Default $env:COMPUTERNAME)
            Manufacturer    = [string](Get-PropValue -Object $cs -Name 'Manufacturer')
            Model           = [string](Get-PropValue -Object $cs -Name 'Model')
            Serial          = [string](Get-PropValue -Object $bios -Name 'SerialNumber')
            UUID            = [string](Get-PropValue -Object $csp -Name 'UUID')
            Domain          = [string](Get-PropValue -Object $cs -Name 'Domain')
            UserName        = [string](Get-PropValue -Object $cs -Name 'UserName')
            SystemType      = [string](Get-PropValue -Object $cs -Name 'SystemType')
            OSName          = [string](Get-PropValue -Object $os -Name 'Caption')
            OSVersion       = [string](Get-PropValue -Object $os -Name 'Version')
            Build           = [string](Get-PropValue -Object $os -Name 'BuildNumber')
            Architecture    = [string](Get-PropValue -Object $os -Name 'OSArchitecture')
            InstallDate     = Format-HardwareDate -Value $installDate
            LastBoot        = Format-HardwareDate -Value $lastBoot
            Uptime          = Format-Uptime -LastBoot $lastBoot
            TimeZone        = [TimeZoneInfo]::Local.DisplayName
            ProductId       = [string](Get-PropValue -Object $os -Name 'SerialNumber')
            TotalMemory     = Format-Capacity -Bytes $totalMemory
            ManufacturerBIOS = [string](Get-PropValue -Object $bios -Name 'Manufacturer')
            BIOSVersion     = [string](Get-PropValue -Object $bios -Name 'SMBIOSBIOSVersion')
            BIOSDate        = Format-HardwareDate -Value (Get-PropValue -Object $bios -Name 'ReleaseDate' -Default $null)
            SecureBoot      = $secureBoot
        }
        CPUs = @($cpuList)
        Boards = @($boardList)
        Memory = [PSCustomObject]@{
            Total   = Format-Capacity -Bytes $totalMemory
            Modules = @($memoryList)
        }
        GPUs = @($gpuList)
        Monitors = @($monitorList)
        Disks = @($diskList)
        Volumes = @($volumeList)
        Network = @($networkAdapters)
        Audio = @($soundList)
        Batteries = @($batteryList)
        TPM = if ($null -ne $tpm) {
            [PSCustomObject]@{
                Present    = $true
                SpecVersion = [string](Get-PropValue -Object $tpm -Name 'SpecVersion')
                Enabled    = [bool](Get-PropValue -Object $tpm -Name 'IsEnabled_InitialValue' -Default $false)
                Activated  = [bool](Get-PropValue -Object $tpm -Name 'IsActivated_InitialValue' -Default $false)
                Manufacturer = [string](Get-PropValue -Object $tpm -Name 'ManufacturerIdTxt')
            }
        } else {
            [PSCustomObject]@{ Present = $false; SpecVersion = ''; Enabled = $false; Activated = $false; Manufacturer = '' }
        }
    }

    $script:HardwareCache = $info
    $script:HardwareCacheTime = Get-Date
    return $info
}

function Clear-HardwareCache {
    $script:HardwareCache = $null
    $script:HardwareCacheTime = [DateTime]::MinValue
}

Export-ModuleMember -Function Get-HardwareInfo, Clear-HardwareCache
