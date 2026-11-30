# win_opt — Windows 激活与更新控制工具（中文文档）

> 英文文档见 [Readme_EN.md](Readme_EN.md)

## 1. 简介

`win_opt` 是一个面向个人技术人员的 Windows 维护小工具，提供两类能力：

1. **激活相关入口**：集中常用激活站点、HEU 工具下载页、Office 安装推荐地址，并可直接查询 Windows 与 Office 的激活状态。
2. **Windows 更新控制**：一次性把系统更新暂停 1–36500 天，或一键恢复，并查看当前暂停/延期策略的实际写入结果。

工具本身**不包含任何激活代码、密钥或授权绕过逻辑**，激活菜单只负责打开外部链接。更新控制部分通过写入本机注册表实现，不安装常驻进程或服务。

设计上有两个明确目标：

- **跨机器不乱码**：同一份脚本在任意语言版本的 Windows 10/11 上都能正确显示中文或自动降级为英文界面。
- **可维护**：全部界面文本集中在字符串表，逻辑与文案分离，便于二次修改。

## 2. 适用环境

| 项目 | 要求 |
|---|---|
| 操作系统 | Windows 10 / Windows 11（x64 或 x86） |
| 权限 | 管理员（所有写注册表的功能均需提权） |
| 批处理版依赖 | 仅系统自带组件：`chcp` `choice` `reg` `cscript` `powershell` |
| PowerShell 版依赖 | Windows PowerShell 5.1（系统内置）或 PowerShell 7.x |
| 网络 | 仅「激活入口」与「Office 下载」需要联网；更新控制功能全程离线 |

不支持：Windows 8.1 及更早版本、Windows Server 的更新策略行为与客户端不同，未做适配验证。

## 3. 文件清单

| 文件 | 类型 | 编码 | 说明 |
|---|---|---|---|
| `win_opt.bat` | 主程序 | GBK / CP936 | 批处理版，运行时自适应控制台代码页 |
| `win_opt.ps1` | 主程序 | **UTF-8 with BOM** | PowerShell 版，功能与批处理版一致 |
| `Readme.md` / `Readme_CN.md` / `Readme_EN.md` | 文档 | UTF-8 | 说明文档 |

项目仅保留两个**主程序**，任选其一即可，不需要同时使用，也没有额外的 `.bat` 启动器。

## 4. 快速开始

**批处理方式**：右键 `win_opt.bat` → 「以管理员身份运行」。

**PowerShell 方式**：打开 PowerShell 窗口（Win+R 输入 `powershell` 回车），执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\code\Projects\win_opt\win_opt.ps1"
```

把路径换成脚本实际所在位置；若路径含空格，引号必须保留。`-ExecutionPolicy Bypass` 只作用于本次进程，不会修改系统策略。

启动后流程：

```
首屏语言选择 → 管理员权限检查 → 主菜单
```

- 批处理版若检测到权限不足，会提示重新以管理员身份运行后退出。
- PowerShell 版在权限不足时可直接按 `Y` 自动提权重启，无需手动右键。

> `.ps1` 文件双击默认由记事本打开，这是 Windows 的文件关联行为。请按上面的命令行方式启动 PowerShell 版；项目不再提供 `.bat` 启动器。

## 5. 菜单结构

```
主菜单
├─ 1. 激活 Windows 和 Office
│   ├─ 1. 命令行激活（联网，massgrave.dev）
│   ├─ 2. HEU 激活工具（支持离线，含 3 个备用下载地址）
│   ├─ 3. 下载并安装 Office（推荐地址 officetool.plus）
│   ├─ 4. 查看激活状态（slmgr + ospp.vbs + 系统信息）
│   └─ 5. 返回主菜单
├─ 2. Windows 更新控制
│   ├─ 1. 设置延迟更新（1–36500 天）
│   ├─ 2. 恢复 Windows 更新（清除全部相关键并重启服务）
│   ├─ 3. 查看当前更新状态（只读）
│   └─ 4. 返回主菜单
└─ 3. 退出程序
```

菜单交互均为单键选择，回车确认；输入非法值时会在原页面提示并重新等待输入，不会退出。

## 6. 编码处理（本项目最关键的设计点）

单个脚本文件的中文字节是固定的，**不可能同时是 GBK 和 UTF-8**。因此两个版本采用了方向相反但都可靠的策略。

### 6.1 批处理版：运行时探测

文件本体保存为 GBK(936)，启动时：

1. 用 `chcp` 回读当前控制台代码页（以 `delims=:` 取第 2 段，不依赖提示语文字，兼容各语言系统）；
2. 执行 `chcp 936`，**再次回读**确认已落到 936；
3. 确认成功 → 使用中文界面，GBK 字节按 936 渲染；
4. 确认失败 → 还原原始代码页，切换到纯 ASCII 英文界面（不输出任何非 ASCII 字节，物理上不可能乱码）。

因此即使系统开启了「Beta: 使用 Unicode UTF-8 提供全球语言支持」（默认 ANSI 代码页变为 65001），也不受影响——936 仍可显式切换。

### 6.2 PowerShell 版：文件层面解决

`.ps1` 保存为 **UTF-8 with BOM**：

- Windows PowerShell 5.1 见到 BOM 会强制按 UTF-8 解析脚本，忽略 ANSI 代码页；
- PowerShell 7.x 默认即 UTF-8；
- 控制台输出经 `Write-Host` 走 Unicode 通道，不经代码页转换。

所以 PowerShell 版**不需要**任何代码页探测或切换。

> **硬约束：不要在 `.ps1` 内执行 `chcp 65001`。**
> `slmgr.vbs` 与 `ospp.vbs` 由 `cscript` 调用，其输出是 ANSI 字节；一旦把控制台切成 UTF-8，激活状态页会立刻变成乱码。

### 6.3 中文显示为方框时的处理

中文能否正确显示，最终取决于**控制台字体**（Win10+ 默认字体已含中日韩字形，绝大多数机器正常）。若出现方框：

1. 右键控制台标题栏 →「属性」→「字体」→ 选择「新宋体」或「MS Gothic」等含 CJK 字形的字体；
2. 或直接在首屏按 `1` 使用英文界面。

## 7. 技术实现

### 7.1 暂停更新的写入方式

不使用常驻进程或计划任务，而是**一次性写入绝对时间戳**：

- 起点 = 当前 UTC，终点 = 当前 UTC + N 天，格式 `yyyy-MM-ddTHH:mm:ssZ`；
- 同时把 `FlightSettingsMaxPauseDays` 提高到所需天数，使设置界面允许该时长。

最终生效的暂停天数夹取规则（与界面可选范围一致）：

| 值 | 取值规则 | 说明 |
|---|---|---|
| `FlightSettingsMaxPauseDays` | `min(max(N, 35), 3650)` | Windows 暂停最短 35 天，最长 3650 天 |
| `DeferFeatureUpdatesPeriodInDays` | `min(N, 365)` | 功能更新延期上限 365 天 |
| `DeferQualityUpdatesPeriodInDays` | `min(N, 30)` | 质量更新延期上限 30 天 |

暂停到期后系统会自动恢复更新，需要重新运行脚本设置。

### 7.2 写入的注册表位置

| 路径 | 值名 | 作用 |
|---|---|---|
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` | `PauseUpdatesStartTime`<br>`PauseUpdatesExpiryTime`<br>`PauseFeatureUpdatesStartTime` / `PauseFeatureUpdatesEndTime`<br>`PauseQualityUpdatesStartTime` / `PauseQualityUpdatesEndTime`<br>`FlightSettingsMaxPauseDays` | 设置界面读取的暂停起止时间与最大暂停天数 |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferFeatureUpdates` + `DeferFeatureUpdatesPeriodInDays`<br>`DeferQualityUpdates` + `DeferQualityUpdatesPeriodInDays`<br>`TargetReleaseVersion` + `TargetReleaseVersionInfo` | 官方延期策略；`TargetReleaseVersion` 锁定当前功能更新版本，防止大版本升级 |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings` | `PausedFeatureStatus` / `PausedQualityStatus` | 仅清理历史遗留值，不主动写入 |
| `HKLM\SOFTWARE\WinOpt\UpdateDelay` | — | 旧版脚本自建配置键，仅在恢复时清理 |

### 7.3 策略键的跳过条件

- 家庭版（`EditionID` 含 `Core`）→ 跳过全部策略键与版本锁定，仅保留暂停时间戳；
- 内部版本 < 14393 → 跳过策略键；
- 未取到 `DisplayVersion` → 跳过版本锁定。

### 7.4 服务处理

`Repair-UpdateServices` 只做一件事：把 `wuauserv`、`UsoSvc`、`bits`、`WaaSMedicSvc` 中 **Start 值为 4（禁用）** 的服务改回 3（手动），不覆盖用户其他改动。随后尝试启动 `wuauserv` 与 `bits`，并执行 `gpupdate /target:computer /force`。

## 8. 恢复 Windows 更新

**首选**：菜单 → `2` → `2`。该操作会清除上表列出的全部值、尝试删除 `HKLM\SOFTWARE\WinOpt`，并修复服务状态。

**手动方式**（管理员命令提示符）：

```bat
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseUpdatesStartTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseUpdatesExpiryTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseFeatureUpdatesStartTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseFeatureUpdatesEndTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseQualityUpdatesStartTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseQualityUpdatesEndTime /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v FlightSettingsMaxPauseDays /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseFeatureUpdates /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseQualityUpdates /f
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate" /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings" /v PausedFeatureStatus /f
reg delete "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings" /v PausedQualityStatus /f
```

或在「设置 → Windows 更新」中点击「继续更新」并重启。

## 9. 故障排查

| 现象 | 原因 | 处理 |
|---|---|---|
| 批处理版首屏中文为乱码 | 控制台字体不含 CJK 字形，或 936 未生效 | 查看首屏「控制台代码页检测」行；按 `1` 用英文界面；或按 6.3 换字体 |
| PowerShell 版中文全是乱码 | 文件 BOM 被编辑器去除，PS 5.1 按 GBK 解析 | 重新以 UTF-8 with BOM 保存，见 10.2 |
| PowerShell 版报语法错误且提示乱码文字 | 同上（BOM 丢失） | 同上 |
| 提示「以管理员身份运行」后退出 | 未提权 | 右键运行，或 PS 版按 `Y` 自动提权 |
| 写入失败 / 拒绝访问 | UAC 未提升，或安全软件拦截注册表写入 | 提权后重试；检查安全软件日志 |
| 设置后更新仍在推送 | 设备受组策略/Intune 管理，或有 `UseWUServer` 指向 WSUS | 脚本无法覆盖受管策略，请联系管理员 |
| 家庭版策略部分未生效 | 家庭版不支持 `DeferFeatureUpdates` 等策略键 | 属预期行为，暂停时间戳仍然生效 |
| `slmgr -xpr` 弹出对话框 | `slmgr` 的固有行为 | 正常现象，关闭窗口即可 |
| 首次运行被 SmartScreen 拦截 | 脚本下载自网络，带「来自其他计算机」标记 | 右键文件 →「属性」→ 勾选「解除锁定」 |
| 双击 `.ps1` 打开记事本 | Windows 文件关联 | 用 `powershell -NoProfile -ExecutionPolicy Bypass -File "完整路径\win_opt.ps1"` 启动 |

## 10. 维护与二次开发

### 10.1 文案修改（批处理版）

所有界面文本位于 `:load_zh` 与 `:load_en` 两个字符串表，均使用 `S_` 前缀；界面行只允许写 `echo !S_xxx!`，**不得**在 `echo` 中直接写中文字面量（GBK 尾字节落在 0x40–0x7E 区间时，会在括号块内被解析器误判）。

修改流程（务必走转换，不要直接用编辑器改写 GBK 文件）：

```bash
iconv -f GBK -t UTF-8 win_opt.bat > src.utf8     # 导出
# 编辑 src.utf8
iconv -f UTF-8 -t GBK src.utf8 | sed 's/$/\r/' > win_opt.bat   # 回写
```

> 用 `sed` 等工具**直接**对 GBK 文件做替换会破坏多字节序列，导致整文件损坏。

### 10.2 文案修改（PowerShell 版）

**必须**保持 UTF-8 with BOM 与 CRLF。文本位于 `Get-StringsZH` / `Get-StringsEN` 两个哈希表，键名必须严格一一对应；界面函数只通过 `$Msg.<Key>` 取词。

修改后自检：

```powershell
$p = '.\win_opt.ps1'
$t = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8)
[IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($true)))
$errs = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $p), [ref]$null, [ref]$errs)
if ($errs.Count) { $errs | ForEach-Object { $_.Message } } else { 'PARSE OK' }
```

### 10.3 版式约定

- 分隔线固定 60 列，单行显示宽度不超过 74 列（中文按 2 列计），以适配 80 列控制台；
- 主菜单项之间空一行，子菜单项连续排列；
- 新增菜单项需同步更新 `Read-Choice` 的 `-Valid` 数组、`switch` 分支以及两个字符串表。

## 11. 验证状态

| 项目 | 状态 |
|---|---|
| 批处理版语法与流程（中文/英文双路径） | 已实跑通过 |
| PowerShell 版 `Parser::ParseFile` 语法校验 | 通过（PARSE OK） |
| PowerShell 版菜单导航、输入校验分支 | 已实跑通过 |
| 字符串宽度与键集合一致性 | 已静态校验通过（两表键数一致、无缺失/冗余） |
| 注册表写入与恢复 | **未实机验证**（开发环境沙箱拦截注册表写入） |
| 激活状态页（`slmgr` / `ospp.vbs`） | **未实机验证**（`slmgr -xpr` 会弹窗，测试中回避） |

首次在目标机器使用时，建议按此顺序验证：查看状态 → 设置 35 天 → 再次查看状态 → 恢复 → 再次查看状态，确认键值写入与清除均符合预期。

## 12. 免责声明

- 本工具不包含、不内置、不下载任何激活代码、密钥或许可证绕过逻辑。激活菜单仅打开第三方站点链接，第三方资源的合规性与安全性由使用者自行判断并承担全部风险，建议优先购买正版授权。
- 「暂停更新」通过修改本机注册表实现对系统更新的干预，可能导致安全补丁延迟安装。在域、Intune、MDM 等受管设备上，此类修改可能违反组织策略。
- 作者不对因使用本工具造成的系统状态变化、数据损失或合规问题承担责任。使用前请确认你拥有对目标设备的完全处置权限。
