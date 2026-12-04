# WinOpt 工具箱

WinOpt 是面向 Windows 10 / 11 的目录驱动工具箱。界面沿用项目原有的风格：顶部品牌栏、左侧分类、中间四列卡片、底部状态栏。"硬件信息"分类不再显示工具卡片，而是直接显示本机硬件详情面板（电脑型号、系统信息、运行时间、处理器、内存、显卡、主板、BIOS、磁盘、分区、显示器、网络、声卡、电池），点击右上角刷新按钮可重新采集。

"系统相关"分类在工具卡片之前额外提供两组内容：

- **系统动作**：延迟 Windows 更新（天数可自定义 1–3650，默认 35 天）、恢复 Windows 更新、查看系统状态（激活状态 + 更新暂停剩余天数 + 更新服务状态）、激活 Windows（`/ato` 联网激活、`/ipk` 输入密钥、`/dlv` 查看密钥、`/deltree` 清理授权缓存）。延迟更新、恢复更新和激活需要管理员权限。
- **下载推荐**（双击用默认浏览器打开下载页，程序本身不内置任何安装包）：系统激活（HEU KMS Activator、MAS 脚本、微软 KMS 客户端密钥文档）、Office 下载（Office Tool Plus 及其官网、微软 Office 官网）、PE 维护盘（FirPE、微PE、优启通 EasyU、HotPE、Edgeless、Ventoy、Rufus）、系统镜像下载（MSDN 我告诉你、NEXT 我告诉你、HelloWindows、imsdn、UUP dump、微软官方下载）。

搜索框有内容时只显示匹配的工具卡片，两组附加内容自动隐藏。

程序使用 Windows 自带的 **PowerShell 5.1 + WinForms / .NET Framework**，不依赖 Python、Node.js 或第三方运行库。`WinOpt.exe` 是无控制台窗口的启动器。

## 快速开始

1. 双击 `WinOpt.exe`，在 Windows 用户账户控制（UAC）提示中确认后，即可以管理员权限打开。
   - 下载的副本如果显示「打开文件 - 安全警告」，确认来源可信后，可在 `WinOpt.exe` 的右键「属性」中勾选「解除锁定」（如果有该选项），然后点击「应用」。[Microsoft 文件解除锁定说明](https://learn.microsoft.com/zh-cn/powershell/module/microsoft.powershell.utility/unblock-file?view=powershell-5.1)
2. 主窗口打开后会在后台读取硬件信息，读取期间可切换分类和使用工具。单击卡片选中，双击卡片启动对应程序。右键卡片还有「运行 / 以管理员身份运行 / 打开所在文件夹 / 复制程序路径」。硬件信息面板可点击右上角刷新按钮更新数据。
3. 右上角设置图标可切换外观、强调色、显示字体和皮肤；`中 / EN` 切换语言。

自检命令：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\App\WinOpt.ps1 -SelfTest
```

自检会打印分类数、分类键、工具数、卡片数与卡片标题、当前主题，以及"系统相关"页的动作卡片数、链接卡片数与分组数量、分组标题数、缺失地址的链接数，不会显示窗口。

另外提供命令行脚本 `App\WinOptTweak.ps1`（也可双击 `App\WinOptTweak.bat` 进入菜单），只用系统自带命令完成：
- 查询/激活 Windows（`/xpr`、`/dli`、`/ipk`、`/ato`，自动读取固件 OEM 密钥；内置 KMS38 / 数字许可证选项的说明）；
- 查询/延迟 Windows 更新（最多 3650 天，可暂停功能与质量更新、隐藏更新服务、随时恢复）；
- 一键打开 Office 下载/激活地址 https://www.officetool.plus/zh-cn/ 。
运行 `powershell -File .\App\WinOptTweak.ps1 -Menu` 查看菜单，或用 `-Status`、`-Activate`、`-Delay -DelayDays 35`、`-Restore`、`-OfficeStatus` 等参数。

界面里的"系统动作"和上面这个命令行脚本调用的是同一套实现（`Modules/SystemActions.psm1`），注册表位置与 `slmgr.vbs` 参数完全一致；`Modules/Links.psm1` 存放全部下载推荐地址，改地址只需要改这一个文件。

## 目录约定

分类和工具完全来自 `tools` 文件夹，不需要修改代码：

```text
tools/
├─ cpu_tools/
│  ├─ cpuz/
│  │  ├─ cpuz_x64.exe
│  │  ├─ description.txt   （可选：卡片说明，取第一行）
│  │  └─ icon.ico          （可选：卡片图标）
│  └─ iva/
│     └─ iva.bat
├─ disk_tools/
│  └─ crystal_disk_info/
│     └─ DiskInfo64.exe
└─ ...
```

规则：

- `tools/<分类>/<软件>/` 中的一级子目录是英文分类，二级子目录是一个软件；左侧按 `硬件信息 / CPU工具 / 主板工具 / 内存工具 / 显卡工具 / 磁盘工具 / 屏幕工具 / 外设工具 / 系统相关 / 其他工具` 的固定顺序显示对应中文分类名（没有"全部工具"）。
- 启动时自动扫描；新增软件后重新打开 WinOpt 即可出现。`硬件信息`（`tools/hardware_info/`）不再放工具，改为直接显示本机硬件详情面板；原来这里的第三方检测软件已移动到 `tools/other_tools/`。
- 支持 `.exe`、`.bat`、`.cmd`、`.ps1`、`.url`、`.lnk`；优先选择目录根部的 x64 可执行文件，其次 `start.bat` / `start.cmd`，再退回到其他启动项。
- 同一软件如果同时存在 x86 / ARM64 与 x64，**只保留 x64**。已清理的文件清单见 `Config/x64-cleanup.log`。
- 通过 PE 文件头判断架构，不依赖文件名。只有 x86 版本的软件仍可正常启动。
- 卡片图标从可执行文件提取；也可用软件目录下的 `icon.ico` 覆盖。

## 主题与语言

`Config/settings.json`：

```json
{
  "Language": "ZH",
  "ThemeMode": "Light",
  "ThemeAccent": "#2563EB",
  "FontFamily": "",
  "FontSize": 9,
  "Skin": "modern"
}
```

- `ThemeMode`：`Light`、`Dark`、`Auto`（跟随系统浅色/深色模式）。
- `ThemeAccent`：6 种预设强调色之一，点击设置弹层中的色块即可切换。
- `FontFamily`：界面字体名称，留空使用系统默认；`FontSize`：界面字号（8–16pt）。
- `Skin`：`modern`、`classic`、`fresh`、`warm` 四种皮肤之一。
- 设置即时生效并写回配置文件。软件默认版本为 2026.12.04，界面中不显示版本号。

## 项目结构

```text
WinOpt.exe                 图形界面启动器（无控制台窗口）
App/
├─ WinOpt.ps1              主界面与事件分发
├─ WinOpt.ico              应用图标
├─ WinOptTweak.ps1         命令行版：激活 / 延迟更新 / Office 链接
└─ WinOptTweak.bat         WinOptTweak.ps1 的双击入口
Source/
├─ Launcher.cs             启动器源码
├─ Launcher.manifest       启动器清单（requireAdministrator）
└─ Build.ps1               图标、界面 DLL 与 EXE 构建脚本
Config/
├─ settings.json           语言、主题、强调色、字体、皮肤
└─ logs/                   运行日志
Modules/
├─ Common.psm1             路径、配置、日志、提权、系统信息
├─ Hardware.psm1           硬件信息采集（硬件信息面板使用）
├─ SystemActions.psm1      界面用系统动作（激活 / 更新暂停），无控制台输出
├─ Links.psm1              下载推荐地址目录（激活 / Office / PE / 镜像）
├─ UI.psm1                 WinForms 初始化与通用对话框
├─ Visuals.psm1            C# 视觉组件加载入口
├─ WinOpt.Visuals.dll       Windows PowerShell 5.1 使用的预编译界面控件
├─ Visuals.Core.cs         无边框窗口、圆角绘制
├─ Visuals.Icons.cs        内置矢量图标
├─ Visuals.Controls.cs     硬件信息卡片控件（WinOptInfoCard）
├─ Visuals.Simple.cs       新版卡片与导航控件
└─ Tools.psm1              tools 目录扫描、架构识别、启动
tools/                     便携式软件目录（用户可自由增删）
```

### 各文件能否删除

`WinOpt.exe` 是图形界面的入口，负责调用包含界面逻辑的 `App\WinOpt.ps1`。

| 文件 | 用途 | 删除后果 |
|---|---|---|
| `App\WinOpt.ps1` | 主程序（界面、硬件面板、工具卡片） | **不能删**，删了启动器会提示找不到脚本 |
| `App\WinOpt.ico` | 窗口与任务栏图标 | 可删，会退回系统默认图标 |
| `App\WinOptTweak.ps1` | 命令行版：激活 / 延迟更新 / Office 状态 | 可删，只影响命令行功能，图形界面里的"系统动作"不受影响 |
| `App\WinOptTweak.bat` | 上面脚本的双击入口 | 可删，仅少了双击入口 |
| `Source\Launcher.cs` | 启动器源码 | 可删，仅当不再重新编译 EXE |
| `Source\Launcher.manifest` | 声明启动权限和 Windows 兼容性 | 可删，仅当不再重新编译 EXE |
| `Source\Build.ps1` | 生成图标、界面 DLL 与 EXE | 可删，仅当不再构建发行文件 |
| `Modules\WinOpt.Visuals.dll` | 预编译界面控件 | **发行版需保留**。启动时直接加载 DLL |
| `Modules\*` | 主程序的功能模块与 C# 控件 | **不能删**，删了主程序无法启动 |
| `Config\*` | 设置与日志 | 可删，会自动重建（设置恢复默认） |
| `tools\*` | 便携软件目录 | 可删，卡片会相应减少 |

简而言之：**发行版只需 `WinOpt.exe` + `App\` + `Modules\` + `Config\` + `tools\`**；`Source\` 是开发用的源码目录，打包分发时可以整个去掉。

`Modules/SystemActions.psm1` 导出：`Test-SysAdmin`、`Get-SysOsInfo`、`Get-ActivationStatus`、`Get-FirmwareOemKey`、`Invoke-ActivationCommand`、`Test-ProductKeyFormat`、`Set-UpdatePause`、`Clear-UpdatePause`、`Get-UpdatePauseState`、`Repair-UpdateServiceStart`。
`Modules/Links.psm1` 导出：`Get-LinkCatalog`、`Get-LinkGroupTitle`、`Open-LinkUrl`。

已清理的旧版遗留内容：`List/`（旧工具列表数据库）、`mockup/`（UI 设计图）、`skin/`（旧预设皮肤）、`_acl_reports/`（权限诊断报告）、`reorganize_tools.ps1`（一次性迁移脚本），以及 `Modules/` 下的 `Activation.psm1`、`I18n.psm1`、`Update.psm1`、`SystemSettings.psm1`、`Skin.psm1`（均未被当前脚本加载）。系统激活、延迟更新、Office 安装链接等功能已整合到独立的 `WinOptTweak.ps1` 中。

## 重新构建启动器

在 Windows PowerShell 5.1 中运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Source\Build.ps1
```

脚本会生成 `Modules\WinOpt.Visuals.dll`、多尺寸 `App\WinOpt.ico` 和根目录的 `WinOpt.exe`。使用 `-SkipIcon` 可复用现有图标。发布时应一并包含界面 DLL，Windows PowerShell 5.1 会直接加载它。

## 兼容性说明

- 目标平台：Windows 10 及以上的 x64 系统。
- 路径全部基于 `WinOpt.exe` 所在目录，不写死本机路径。
- 支持系统缩放 100% / 125% / 150% / 200%；窗口尺寸会根据屏幕工作区自动收敛。
- 启动器通过 `Launcher.manifest` 中的 `requireAdministrator` 请求管理员权限，供硬件检测和系统动作使用。
- 任务栏图标：启动时设置进程级 AppUserModelID（`WinOpt.Toolbox`），并在窗口句柄创建后显式发送 `WM_SETICON`。否则无边框窗体在 `powershell.exe` 宿主下会显示 PowerShell 的终端图标。
- "延迟 Windows 更新"在 Windows 10 / 11 家庭版上只写入暂停键值（家庭版没有组策略延迟项），专业版及以上同时写入组策略延迟天数；"恢复 Windows 更新"会清除全部相关键值并把被禁用的更新服务启动类型改回手动。
- 下载推荐只提供官方或长期维护的站点地址，程序不内置、不分发任何安装包；实际下载与安装由用户自行在浏览器中完成。
