# win_opt

Windows 激活与更新控制工具 · Windows Activation and Update Toolkit

中英双语命令行工具，用于查看/处理 Windows 与 Office 激活状态，并一次性写入「暂停更新」策略。
A bilingual command-line toolkit for checking Windows/Office activation and applying one-shot update-pause policies.

| 版本 / Edition | 语言 / Language |
|---|---|
| [中文文档](Readme_CN.md) | 简体中文 |
| [English Documentation](Readme_EN.md) | English |

---

## 快速开始 / Quick Start

```
批处理版：右键 win_opt.bat → 以管理员身份运行
PowerShell 版：在 PowerShell 中执行
    powershell -NoProfile -ExecutionPolicy Bypass -File "完整路径\win_opt.ps1"
```

首屏选择界面语言（1 English / 2 简体中文），随后按数字键进入功能菜单。所有涉及注册表写入的操作在启动时会检查管理员权限。

The first screen asks for the interface language. All registry writes require an elevated session; the PowerShell build offers an automatic elevation prompt.

---

## 文件说明 / Files

| 文件 | 说明 |
|---|---|
| `win_opt.bat` | 批处理版。GBK(936) 编码，运行时探测控制台代码页，失败则回落纯 ASCII 英文界面 |
| `win_opt.ps1` | PowerShell 版。UTF-8 **with BOM**，中文不受 ANSI 代码页影响 |

两个**主程序**功能一致，可任选其一，没有多余的启动器。批处理版对执行策略、脚本签名零依赖；PowerShell 版在管理员权限缺失时可直接自动提权重启。

---

## 功能 / Features

- **激活入口**：命令行激活站点、HEU 工具下载页、Office 安装推荐地址（https://www.officetool.plus/zh-cn/）、激活状态查询
- **更新控制**：将 Windows 更新暂停 1–36500 天、一键恢复、查看当前暂停/延期状态
- **状态查询**：`slmgr` 激活详情 + `ospp.vbs` Office 授权状态 + 系统与产品 ID

## 免责声明 / Disclaimer

- 本工具不包含任何激活代码、密钥或许可证绕过逻辑，激活相关菜单仅打开第三方站点链接；第三方资源的合规性与安全性由使用者自行判断并承担风险。建议优先使用正版授权。
- 「暂停更新」通过修改本机注册表实现，属于对系统更新的主动干预；在受管设备（域、Intune、MDM）上可能违反组织策略，请在授权范围内使用。

---

详细用法、注册表清单、故障排查与维护规范请见：
See the full documentation: [中文](Readme_CN.md) · [English](Readme_EN.md)
