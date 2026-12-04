Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Links - 原生不含任何安装包，只提供官方/推荐下载页地址。
# 界面里显示为卡片，双击后用默认浏览器跳转到下载页面。
# 说明：地址统一放在这里，方便日后维护；全部为官方站点或长期维护的镜像站。
# ---------------------------------------------------------------------------

$script:LinkCatalog = @(
    # ---------------------------------------------------------------- 系统激活
    [PSCustomObject]@{
        Key = 'act_heu'; Group = 'activation'; Icon = 'key'
        Name = 'HEU KMS Activator'; NameEn = 'HEU KMS Activator'
        Desc = 'KMS 激活工具 · 开源地址（GitHub）'; DescEn = 'KMS activation tool (GitHub releases)'
        Url = 'https://github.com/zbezj/HEU_KMS_Activator'
    }
    [PSCustomObject]@{
        Key = 'act_massgrave'; Group = 'activation'; Icon = 'shieldcheck'
        Name = 'MAS 激活脚本'; NameEn = 'MAS activation script'
        Desc = '微软认可的开源激活脚本 · 支持 HWID'; DescEn = 'Open source activation script, HWID supported'
        Url = 'https://massgrave.dev/'
    }
    [PSCustomObject]@{
        Key = 'act_msdocs'; Group = 'activation'; Icon = 'windows'
        Name = 'KMS 客户端密钥'; NameEn = 'KMS client keys'
        Desc = '微软官方文档：各版本 KMS 密钥'; DescEn = 'Microsoft docs: KMS client keys per edition'
        Url = 'https://learn.microsoft.com/zh-cn/windows-server/activation/kms-client-activation-keys'
    }

    # ---------------------------------------------------------------- Office
    [PSCustomObject]@{
        Key = 'office_otp'; Group = 'office'; Icon = 'office'
        Name = 'Office Tool Plus'; NameEn = 'Office Tool Plus'
        Desc = 'Office 部署与激活首选工具 · 推荐地址'; DescEn = 'Recommended Office deploy and activation tool'
        Url = 'https://www.officetool.plus/zh-cn/'
    }
    [PSCustomObject]@{
        Key = 'office_otp_site'; Group = 'office'; Icon = 'download'
        Name = 'Office Tool Plus 官网'; NameEn = 'Office Tool Plus official site'
        Desc = '官方下载与新手教程'; DescEn = 'Official download and getting started guide'
        Url = 'https://otp.landian.vip/zh-cn/'
    }
    [PSCustomObject]@{
        Key = 'office_ms'; Group = 'office'; Icon = 'windows'
        Name = '微软 Office 官网'; NameEn = 'Microsoft Office official'
        Desc = '微软官方正版 Office 购买与下载'; DescEn = 'Official Microsoft Office purchase and download'
        Url = 'https://www.microsoft.com/zh-cn/microsoft-365'
    }

    # ---------------------------------------------------------------- PE 维护盘
    [PSCustomObject]@{
        Key = 'pe_firpe'; Group = 'pe'; Icon = 'usb'
        Name = 'FirPE'; NameEn = 'FirPE'
        Desc = '纯净 WinPE · 装机维护常用'; DescEn = 'Clean WinPE for installation and repair'
        Url = 'https://firpe.cn/'
    }
    [PSCustomObject]@{
        Key = 'pe_wepe'; Group = 'pe'; Icon = 'usb'
        Name = '微PE工具箱'; NameEn = 'WePE Toolbox'
        Desc = '口碑纯净 PE · 无广告无捆绑'; DescEn = 'Clean PE with no ads or bundled software'
        Url = 'https://www.wepe.com.cn/'
    }
    [PSCustomObject]@{
        Key = 'pe_easyu'; Group = 'pe'; Icon = 'usb'
        Name = '优启通 EasyU'; NameEn = 'EasyU'
        Desc = 'IT天空出品 · 兼容性强的 PE'; DescEn = 'EasyU PE from IT Sky'
        Url = 'https://www.upe.net/'
    }
    [PSCustomObject]@{
        Key = 'pe_hotpe'; Group = 'pe'; Icon = 'usb'
        Name = 'HotPE'; NameEn = 'HotPE'
        Desc = '开源 Win11PE · 驱动齐全'; DescEn = 'Open source Win11 PE with full drivers'
        Url = 'https://www.hotpe.top/'
    }
    [PSCustomObject]@{
        Key = 'pe_edgeless'; Group = 'pe'; Icon = 'usb'
        Name = 'Edgeless'; NameEn = 'Edgeless'
        Desc = '可定制插件式 PE'; DescEn = 'Customisable plugin based PE'
        Url = 'https://home.edgeless.top/'
    }
    [PSCustomObject]@{
        Key = 'pe_ventoy'; Group = 'pe'; Icon = 'disk'
        Name = 'Ventoy'; NameEn = 'Ventoy'
        Desc = '一个 U 盘放多个 ISO 镜像'; DescEn = 'Boot multiple ISO files from one USB drive'
        Url = 'https://www.ventoy.net/cn/index.html'
    }
    [PSCustomObject]@{
        Key = 'pe_rufus'; Group = 'pe'; Icon = 'disk'
        Name = 'Rufus'; NameEn = 'Rufus'
        Desc = '轻量 U 盘启动盘制作工具'; DescEn = 'Lightweight USB boot media creator'
        Url = 'https://rufus.ie/zh/'
    }

    # ---------------------------------------------------------------- 系统镜像
    [PSCustomObject]@{
        Key = 'iso_msdn'; Group = 'iso'; Icon = 'windows'
        Name = 'MSDN 我告诉你'; NameEn = 'MSDN, I tell you'
        Desc = '老牌原版镜像站 · 需迅雷下载'; DescEn = 'Long running original ISO mirror (ed2k)'
        Url = 'https://msdn.itellyou.cn/'
    }
    [PSCustomObject]@{
        Key = 'iso_next'; Group = 'iso'; Icon = 'windows'
        Name = 'NEXT 我告诉你'; NameEn = 'NEXT, I tell you'
        Desc = 'MSDN 新版站 · 支持 BT 与 ed2k'; DescEn = 'New MSDN site with BT and ed2k'
        Url = 'https://next.itellyou.cn/'
    }
    [PSCustomObject]@{
        Key = 'iso_hello'; Group = 'iso'; Icon = 'windows'
        Name = 'HelloWindows'; NameEn = 'HelloWindows'
        Desc = '原版镜像仓库 · 更新及时'; DescEn = 'Original ISO repository, frequently updated'
        Url = 'https://hellowindows.cn/'
    }
    [PSCustomObject]@{
        Key = 'iso_imsdn'; Group = 'iso'; Icon = 'windows'
        Name = 'imsdn 镜像站'; NameEn = 'imsdn mirror'
        Desc = '原版镜像 · 附带校验码'; DescEn = 'Original ISOs with checksums'
        Url = 'https://www.imsdn.cn/'
    }
    [PSCustomObject]@{
        Key = 'iso_uup'; Group = 'iso'; Icon = 'windows'
        Name = 'UUP dump'; NameEn = 'UUP dump'
        Desc = '自动合成任意版本原版 ISO'; DescEn = 'Build any Windows version into an ISO'
        Url = 'https://uupdump.net/'
    }
    [PSCustomObject]@{
        Key = 'iso_ms'; Group = 'iso'; Icon = 'download'
        Name = '微软官方下载'; NameEn = 'Microsoft official download'
        Desc = 'Win10 / Win11 官方镜像与工具'; DescEn = 'Official Windows 10 / 11 images and tools'
        Url = 'https://www.microsoft.com/zh-cn/software-download/'
    }
)

function Get-LinkCatalog {
    param([string]$Group = '')
    if ([string]::IsNullOrWhiteSpace($Group)) { return @($script:LinkCatalog) }
    return @($script:LinkCatalog | Where-Object { [string]$_.Group -eq $Group })
}

function Get-LinkGroupTitle {
    param([string]$Group, [string]$Language = 'ZH')
    $map = @{
        activation = @('系统激活', 'Activation')
        office     = @('Office 下载', 'Office')
        pe         = @('PE 维护盘', 'PE tools')
        iso        = @('系统镜像下载', 'Windows ISO')
    }
    if (-not $map.ContainsKey($Group)) { return $Group }
    $pair = $map[$Group]
    if ($Language -eq 'EN') { return [string]$pair[1] }
    return [string]$pair[0]
}

function Open-LinkUrl {
    param([Parameter(Mandatory)][string]$Url)
    try {
        # Start-Process 默认走 shell 关联，可避免被当作本地文件解析。
        Start-Process -FilePath $Url
        return [PSCustomObject]@{ Ok = $true; Message = '' }
    } catch {
        return [PSCustomObject]@{ Ok = $false; Message = $_.Exception.Message }
    }
}

Export-ModuleMember -Function @('Get-LinkCatalog', 'Get-LinkGroupTitle', 'Open-LinkUrl')
