@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================
::  win_opt.bat  v2.0
::  Windows 激活 / 更新控制工具（中英双语，控制台编码自适应）
:: ------------------------------------------------------------
::  编码策略（本文件保存为 ANSI / GBK 936）：
::    [1] 启动先读取当前控制台代码页（chcp 回读）
::    [2] 尝试切换 936 并再次回读确认
::    [3] 确认成功 -> 中文界面（GBK 字节按 936 渲染，不乱码）
::    [4] 确认失败 -> 纯 ASCII 英文界面（不输出任何非 ASCII 字节）
::  故无论系统语言、区域设置、是否开启「UTF-8 全局」选项，
::  在 Windows 10 / 11 上都不会出现乱码。
:: ------------------------------------------------------------
::  维护须知：
::  所有中文文本只允许出现在 :load_zh 段内的 set 语句里，
::  界面输出统一使用 !S_xxx! 变量，禁止在 echo 中写中文字面量。
:: ============================================================

:: ------------------------------------------------------------
::  注册表键路径
:: ------------------------------------------------------------
set "UXKEY=HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
set "POLKEY=HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate"
set "LEGAKEY=HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings"
set "CFGKEY=HKLM\SOFTWARE\WinOpt\UpdateDelay"
set "OFFICE_URL=https://www.officetool.plus/zh-cn/"

:: ------------------------------------------------------------
::  系统版本检测（只读，先于权限检查）
:: ------------------------------------------------------------
set "BUILD=0"
for /f "tokens=3" %%V in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v CurrentBuild 2^>nul ^| findstr /i "CurrentBuild"') do set "BUILD=%%V"
set "EDITION=Unknown"
for /f "tokens=3" %%V in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v EditionID 2^>nul ^| findstr /i "EditionID"') do set "EDITION=%%V"
set "ISHOME=0"
echo(!EDITION!| findstr /i "Core" >nul && set "ISHOME=1"
set "DISPVER="
for /f "tokens=3" %%V in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v DisplayVersion 2^>nul ^| findstr /i "DisplayVersion"') do set "DISPVER=%%V"

:: ============================================================
::  第一步：控制台代码页探测与切换
::  说明：chcp 输出随系统语言变化，故用 delims=: 取第 2 段，
::        再以 findstr 判断是否已落到 936，不依赖提示语文字。
:: ============================================================
set "ORIGCP="
for /f "tokens=2 delims=:" %%A in ('chcp 2^>nul') do set "ORIGCP=%%A"
if defined ORIGCP set "ORIGCP=%ORIGCP: =%"

chcp 936 >nul 2>&1
set "NOWCP="
for /f "tokens=2 delims=:" %%A in ('chcp 2^>nul') do set "NOWCP=%%A"
if defined NOWCP set "NOWCP=%NOWCP: =%"

set "CPOK=0"
if defined NOWCP echo %NOWCP%| findstr /r "^936" >nul 2>&1 && set "CPOK=1"

:: 切换失败则还原原始代码页，避免影响后续命令输出
if "%CPOK%"=="0" if defined ORIGCP chcp %ORIGCP% >nul 2>&1

:: 预加载字符串表：能显示中文则先载中文表（语言菜单本身需要中文）
set "LANGSRC=EN"
if "%CPOK%"=="1" set "LANGSRC=ZH"
if "%LANGSRC%"=="ZH" (call :load_zh) else (call :load_en)

:: ============================================================
::  第二步：语言选择（首屏）
:: ============================================================
:lang_menu
cls
title !S_APP!
echo.
echo !S_SEP!
echo          !S_APP!
echo !S_SEP!
echo.
echo   !S_CPLINE!
echo.
echo   !S_LANG_Q!
echo.
echo     !S_OPT_EN!
echo     !S_OPT_ZH!
echo.
echo   !S_LANG_TIP!
echo.
echo !S_SEP!
if "%CPOK%"=="1" goto lang_pick
echo.
echo   Press any key to continue with English interface...
pause >nul
set "LANG=EN"
if "%LANGSRC%"=="ZH" call :load_en
goto lang_done

:lang_pick
choice /c 12 /n /m "Select 1-2: "
if errorlevel 2 goto lang_zh
set "LANG=EN"
if "%LANGSRC%"=="ZH" call :load_en
goto lang_done

:lang_zh
set "LANG=ZH"
goto lang_done

:: ============================================================
::  第三步：管理员权限检查（net session 兼容 Win10/11 全版本）
:: ============================================================
:lang_done
cls
net session >nul 2>&1
if errorlevel 1 (
    echo.
    echo   !S_NOADMIN!
    echo   !S_NOADMIN2!
    echo.
    pause
    endlocal
    exit /b 1
)

:: ============================================================
::  主菜单
:: ============================================================
:main
cls
title !S_APP!
echo !S_SEP!
echo          !S_MAIN_T!
echo !S_SEP!
echo.
echo     !S_MAIN_1!
echo.
echo     !S_MAIN_2!
echo.
echo     !S_MAIN_3!
echo.
echo !S_SEP2!
echo     !S_SYS! !EDITION!    !S_BUILD! !BUILD!
echo !S_SEP!
choice /c 123 /n /m "!S_SEL13!"
if errorlevel 3 goto exit
if errorlevel 2 goto update_menu
goto activate_menu

:: ============================================================
::  一、激活与 Office 安装
:: ============================================================
:activate_menu
cls
echo !S_SEP!
echo          !S_ACT_T!
echo !S_SEP!
echo.
echo   !S_ACT_W1!
echo   !S_ACT_W2!
echo.
echo     !S_ACT_1!
echo     !S_ACT_2!
echo     !S_ACT_3!
echo     !S_ACT_4!
echo     !S_ACT_5!
echo.
echo !S_SEP!
choice /c 12345 /n /m "!S_SEL15!"
if errorlevel 5 goto main
if errorlevel 4 goto windows_states
if errorlevel 3 goto office_dl
if errorlevel 2 goto heu
goto irm

:: ---------- 命令行激活（联网） ----------
:irm
cls
echo !S_SEP!
echo          !S_IRM_T!
echo !S_SEP!
echo.
echo   !S_IRM_1!
echo.
start "" "https://massgrave.dev/"
echo   !S_BACK!
pause >nul
goto activate_menu

:: ---------- HEU 激活（离线） ----------
:heu
cls
echo !S_SEP!
echo          !S_HEU_T!
echo !S_SEP!
echo.
echo   !S_HEU_OPEN!
start "" "https://github.com/zbezj/HEU_KMS_Activator"
echo.
echo   !S_HEU_M1!
echo   https://wwi.lanzoup.com/b05gumbe   !S_HEU_PW!9xum
echo   !S_HEU_M2!
echo   https://pan.baidu.com/s/14U3zIG4tG6ZdMBrHaPaLzw?pwd=c65c
echo   !S_HEU_M3!
echo   https://github.com/zbezj/HEU_KMS_Activator/releases
echo.
echo   !S_HEU_NOTE1!
echo   !S_HEU_NOTE2!
echo.
echo   !S_BACK!
pause >nul
goto activate_menu

:: ---------- Office 安装（推荐下载地址） ----------
:office_dl
cls
echo !S_SEP!
echo          !S_OFF_T!
echo !S_SEP!
echo.
echo   !S_OFF_1!
echo.
echo   !S_OFF_2!
echo   !OFFICE_URL!
echo.
echo   !S_OFF_3!
echo   !S_OFF_4!
echo.
echo   !S_BACK!
pause >nul
start "" "%OFFICE_URL%"
goto activate_menu

:: ---------- 激活状态查询 ----------
:windows_states
cls
title !S_ST_T
echo !S_SEP!
echo          !S_ST_T!
echo !S_SEP!
echo.
echo !S_ST_1!
echo !S_SEP2!
echo   !S_ST_PERM!
cscript //nologo "%SYSTEMROOT%\system32\slmgr.vbs" -xpr
echo.
echo   !S_ST_DETAIL!
cscript //nologo "%SYSTEMROOT%\system32\slmgr.vbs" -dli
echo.
echo   !S_ST_IID!
cscript //nologo "%SYSTEMROOT%\system32\slmgr.vbs" /dti
echo.
echo !S_ST_2!
echo !S_SEP2!
set "office_path="
set "office_ver="
for %%v in (16 15 14) do (
    if not defined office_path (
        if exist "%ProgramFiles%\Microsoft Office\Office%%v\ospp.vbs" (
            set "office_path=%ProgramFiles%\Microsoft Office\Office%%v\ospp.vbs"
            set "office_ver=Office%%v"
        ) else if exist "%ProgramFiles(x86)%\Microsoft Office\Office%%v\ospp.vbs" (
            set "office_path=%ProgramFiles(x86)%\Microsoft Office\Office%%v\ospp.vbs"
            set "office_ver=Office%%v !S_ST_X86!"
        )
    )
)
if defined office_path (
    echo   !S_ST_DETECT!!office_ver!...
    echo.
    cscript //nologo "!office_path!" /dstatus | findstr /i /c:"LICENSE STATUS" /c:"Last 5" /c:"Product Key Channel"
) else (
    echo   !S_ST_NOOFF!
    echo   !S_ST_NOOFF2!
)
echo.
echo !S_ST_3!
echo !S_SEP2!
echo   !S_ST_OS!
ver
echo.
echo   !S_ST_ARCH!%PROCESSOR_ARCHITECTURE%
echo.
echo   !S_ST_PID!
reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v ProductId 2>nul | findstr /i "ProductId"
echo.
echo !S_SEP!
echo   !S_ST_WARN!
echo !S_SEP!
echo.
echo   !S_BACK!
pause >nul
title !S_APP!
goto main

:: ============================================================
::  二、Windows 更新控制
:: ============================================================
:update_menu
cls
title !S_UP_T
echo !S_SEP!
echo          !S_UP_T!
echo !S_SEP!
echo.
echo     !S_UP_1!
echo     !S_UP_2!
echo     !S_UP_3!
echo     !S_UP_4!
echo.
echo !S_SEP2!
echo     !S_UP_HINT!
echo !S_SEP!
choice /c 1234 /n /m "!S_SEL14!"
if errorlevel 4 goto main
if errorlevel 3 goto show_status
if errorlevel 2 goto resume_update
goto set_delay

:: ------------------------------------------------------------
::  设置延迟更新
:: ------------------------------------------------------------
:set_delay
cls
title !S_DL_T
echo !S_SEP!
echo          !S_DL_T!
echo !S_SEP!
echo.
:set_delay_input
set "DAYS="
set /p "DAYS=  !S_DL_IN! "
if not defined DAYS goto update_menu
echo(!DAYS!| findstr /r "^[1-9][0-9]*$" >nul
if errorlevel 1 (
    echo   !S_DL_BAD!
    goto set_delay_input
)
if !DAYS! GTR 36500 (
    echo   !S_DL_RANGE!
    goto set_delay_input
)

choice /c YN /n /m "  !S_DL_CONF_A!!DAYS!!S_DL_CONF_B! "
if errorlevel 2 goto set_delay

:: 一次写入目标截止日 = 当前 UTC + N 天，无后台常驻进程
set /a MAXPAUSE=DAYS
if !MAXPAUSE! LSS 35 set /a MAXPAUSE=35
if !MAXPAUSE! GTR 3650 set /a MAXPAUSE=3650
set /a DEFERFEAT=DAYS
if !DEFERFEAT! GTR 365 set /a DEFERFEAT=365
set /a DEFERQUAL=DAYS
if !DEFERQUAL! GTR 30 set /a DEFERQUAL=30

echo.
echo   !S_WAIT!
call :clear_legacy
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $n=[DateTime]::UtcNow; $f='yyyy-MM-ddTHH:mm:ssZ'; $ux='HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; if (-not (Test-Path $ux)) { [void](New-Item -Path $ux -Force) }; $s=$n.ToString($f); $e=$n.AddDays(!DAYS!).ToString($f); foreach($v in 'PauseUpdatesStartTime','PauseFeatureUpdatesStartTime','PauseQualityUpdatesStartTime') { Set-ItemProperty -Path $ux -Name $v -Value $s -Type String }; foreach($v in 'PauseUpdatesExpiryTime','PauseFeatureUpdatesEndTime','PauseQualityUpdatesEndTime') { Set-ItemProperty -Path $ux -Name $v -Value $e -Type String }; exit 0"
if errorlevel 1 (
    echo.
    echo   !S_DL_FAIL!
    echo.
    pause
    goto update_menu
)
reg add "%UXKEY%" /v FlightSettingsMaxPauseDays /t REG_DWORD /d !MAXPAUSE! /f >nul 2>&1

:: 官方延期策略（家庭版 / 专业版等不支持时自动跳过）
if !ISHOME! EQU 1 goto skip_wufb
if !BUILD! LSS 14393 goto skip_wufb
reg add "%POLKEY%" /v DeferFeatureUpdates /t REG_DWORD /d 1 /f >nul 2>&1
reg add "%POLKEY%" /v DeferFeatureUpdatesPeriodInDays /t REG_DWORD /d !DEFERFEAT! /f >nul 2>&1
reg add "%POLKEY%" /v DeferQualityUpdates /t REG_DWORD /d 1 /f >nul 2>&1
reg add "%POLKEY%" /v DeferQualityUpdatesPeriodInDays /t REG_DWORD /d !DEFERQUAL! /f >nul 2>&1
:skip_wufb

:: 锁定当前功能更新版本
if !ISHOME! EQU 1 goto skip_pin
if not defined DISPVER goto skip_pin
reg add "%POLKEY%" /v TargetReleaseVersion /t REG_DWORD /d 1 /f >nul 2>&1
reg add "%POLKEY%" /v TargetReleaseVersionInfo /t REG_SZ /d "!DISPVER!" /f >nul 2>&1
:skip_pin

call :repair_services
net start wuauserv >nul 2>&1
net start bits >nul 2>&1
gpupdate /target:computer /force /wait:20 >nul 2>&1

cls
echo !S_SEP!
echo          !S_OK_T!
echo !S_SEP!
echo.
echo   !S_OK_D!!DAYS!!S_OK_D2!
echo   !S_OK_R!!S_OK_V!
echo.
echo   !S_OK_TIP1!
echo   !S_OK_TIP2!
echo.
echo !S_SEP!
echo.
echo   !S_BACK!
pause >nul
goto update_menu

:: ------------------------------------------------------------
::  恢复 Windows 更新
:: ------------------------------------------------------------
:resume_update
cls
title !S_RS_T
echo !S_SEP!
echo          !S_RS_T!
echo !S_SEP!
echo.
echo   !S_RS_1!
call :clear_legacy
reg delete "%CFGKEY%" /f >nul 2>&1
reg delete "HKLM\SOFTWARE\WinOpt" /f >nul 2>&1
call :repair_services
net start wuauserv >nul 2>&1
net start bits >nul 2>&1
gpupdate /target:computer /force /wait:20 >nul 2>&1
echo.
echo   !S_RS_OK!
echo.
echo   !S_BACK!
pause >nul
goto update_menu

:: ------------------------------------------------------------
::  查看当前更新状态（只读）
:: ------------------------------------------------------------
:show_status
cls
title !S_SS_T
echo !S_SEP!
echo          !S_SS_T!
echo !S_SEP!
echo.
echo !S_SS_1!
reg query "%UXKEY%" 2>nul | findstr /i /c:"Pause" /c:"FlightSettingsMaxPauseDays"
if errorlevel 1 echo   !S_SS_NONE!
echo.
echo !S_SS_2!
reg query "%POLKEY%" 2>nul | findstr /i /c:"Defer" /c:"TargetReleaseVersion"
if errorlevel 1 echo   !S_SS_NONE!
echo.
echo   !S_BACK!
pause >nul
goto update_menu

:: ------------------------------------------------------------
::  清理历史遗留键
:: ------------------------------------------------------------
:clear_legacy
for %%N in (PauseUpdatesStartTime PauseUpdatesExpiryTime PauseFeatureUpdatesStartTime PauseFeatureUpdatesEndTime PauseQualityUpdatesStartTime PauseQualityUpdatesEndTime FlightSettingsMaxPauseDays PauseFeatureUpdates PauseQualityUpdates) do reg delete "%UXKEY%" /v %%N /f >nul 2>&1
for %%N in (PausedFeatureStatus PausedQualityStatus) do reg delete "%LEGAKEY%" /v %%N /f >nul 2>&1
for %%N in (DeferFeatureUpdates DeferFeatureUpdatesPeriodInDays DeferQualityUpdates DeferQualityUpdatesPeriodInDays PauseFeatureUpdatesStartTime PauseQualityUpdatesStartTime TargetReleaseVersion TargetReleaseVersionInfo) do reg delete "%POLKEY%" /v %%N /f >nul 2>&1
goto :eof

:: ------------------------------------------------------------
::  服务状态修复：仅把被禁用的更新相关服务改回「手动」
:: ------------------------------------------------------------
:repair_services
for %%S in (wuauserv UsoSvc bits WaaSMedicSvc) do call :fix_service %%S
goto :eof

:fix_service
set "SVSTART="
for /f "tokens=3" %%V in ('reg query "HKLM\SYSTEM\CurrentControlSet\Services\%~1" /v Start 2^>nul ^| findstr /i "REG_DWORD"') do set "SVSTART=%%V"
if not defined SVSTART goto :eof
if /i not "!SVSTART!"=="0x4" goto :eof
sc.exe config "%~1" start= demand >nul 2>&1
goto :eof

:: ============================================================
::  退出
:: ============================================================
:exit
cls
title !S_EX_T
echo !S_SEP!
echo          !S_EX_T!
echo !S_SEP!
echo.
echo   !S_EX_1!
echo.
echo   !S_EX_2!
pause >nul
endlocal
exit /b 0

:: ==========================================================================
::  字符串表（中文，GBK 936）
::  —— 只在此段出现中文字面量；仅当 936 已确认可用时才会被载入并输出。
:: ==========================================================================
:load_zh
set "S_APP=Windows 激活与更新控制工具"
set "S_SEP============================================================"
set "S_SEP2=------------------------------------------------------------"
set "S_NOADMIN=[权限不足] 请右键选择「以管理员身份运行」后重试。"
set "S_NOADMIN2=本工具需要写入 HKLM 注册表，必须提升权限。"
set "S_BACK=按任意键返回..."
set "S_WAIT=正在写入注册表，请稍候..."

:: 语言选择页
set "S_CPLINE=控制台代码页检测:  当前 !ORIGCP!  可用编码 936(GBK)  已确认"
set "S_LANG_Q=请选择界面语言 / Select language:"
set "S_OPT_EN=[1] English"
set "S_OPT_ZH=[2] 简体中文"
set "S_LANG_TIP=若中文显示为方框或乱码，请按 1 切换为英文界面。"

:: 主菜单
set "S_MAIN_T=系统激活与更新控制程序"
set "S_MAIN_1=1. 激活 Windows 和 Office"
set "S_MAIN_2=2. Windows 更新控制"
set "S_MAIN_3=3. 退出程序"
set "S_SYS=当前系统:"
set "S_BUILD=内部版本:"
set "S_SEL13=请输入选择 1-3: "
set "S_SEL14=请输入选择 1-4: "
set "S_SEL15=请输入选择 1-5: "

:: 激活菜单
set "S_ACT_T=Windows 和 Office 激活"
set "S_ACT_W1=警告: 选项 1-3 需要联网，并会打开第三方站点。"
set "S_ACT_W2=第三方资源存在合规与安全风险，建议优先使用正版授权。"
set "S_ACT_1=1. 命令行激活（联网，massgrave.dev）"
set "S_ACT_2=2. HEU 激活工具（支持离线）"
set "S_ACT_3=3. 下载并安装 Office（推荐地址）"
set "S_ACT_4=4. 查看激活状态"
set "S_ACT_5=5. 返回主菜单"

:: 命令行激活
set "S_IRM_T=Windows 和 Office 激活脚本（联网）"
set "S_IRM_1=正在打开脚本下载地址，请确保网络连接正常..."

:: HEU
set "S_HEU_T=HEU 激活工具（支持离线）"
set "S_HEU_OPEN=正在打开项目主页..."
set "S_HEU_M1=备用地址 1:"
set "S_HEU_PW=密码: "
set "S_HEU_M2=备用地址 2:"
set "S_HEU_M3=备用地址 3:"
set "S_HEU_NOTE1=蓝奏云链接经常失效，可将链接中的 lanzoup 依次替换为"
set "S_HEU_NOTE2=lanzouh、lanzous、lanzousi、lanzoux、lanzouw、lanzouo 重试。"

:: Office 下载
set "S_OFF_T=Office 安装（推荐下载地址）"
set "S_OFF_1=本工具不提供 Office 安装包，仅给出第三方下载站点："
set "S_OFF_2=推荐地址:"
set "S_OFF_3=该站点为第三方平台，请自行核对版本与来源，注意甄别捆绑组件。"
set "S_OFF_4=安装后可返回选项 4 查看激活状态。"

:: 激活状态
set "S_ST_T=激活状态查询工具"
set "S_ST_1=[1] Windows 激活状态"
set "S_ST_PERM=永久激活状态:"
set "S_ST_DETAIL=激活详细信息:"
set "S_ST_IID=安装 ID:"
set "S_ST_2=[2] Office 激活状态"
set "S_ST_DETECT=检测到 "
set "S_ST_X86=32 位"
set "S_ST_NOOFF=未检测到 Office 或版本不受支持。"
set "S_ST_NOOFF2=可用菜单 3 获取 Office 安装地址。"
set "S_ST_3=[3] 系统信息"
set "S_ST_OS=操作系统版本:"
set "S_ST_ARCH=系统类型: "
set "S_ST_PID=产品 ID:"
set "S_ST_WARN=注意: 激活密钥属于敏感数据，请妥善保管。"

:: 更新控制
set "S_UP_T=Windows 更新控制"
set "S_UP_1=1. 设置延迟更新"
set "S_UP_2=2. 恢复 Windows 更新"
set "S_UP_3=3. 查看当前更新状态"
set "S_UP_4=4. 返回主菜单"
set "S_UP_HINT=可设置 1 - 36500 天，一次写入即生效。"

:: 设置延迟
set "S_DL_T=设置延迟更新"
set "S_DL_IN=延迟更新的天数（1-36500），直接回车取消:"
set "S_DL_BAD=输入无效，请输入纯数字。"
set "S_DL_RANGE=超出范围，请输入 1 - 36500。"
set "S_DL_CONF_A=确认延迟 "
set "S_DL_CONF_B= 天？ Y 确认 / N 取消:"
set "S_DL_FAIL=写入失败，请确认已以管理员身份运行。"

:: 完成页
set "S_OK_T=操作完成"
set "S_OK_D=延迟天数: "
set "S_OK_D2= 天"
set "S_OK_R=执行结果: "
set "S_OK_V=已生效"
set "S_OK_TIP1=打开「设置 → Windows 更新」可查看暂停期。"
set "S_OK_TIP2=如需提前恢复，请选择菜单 2。"

:: 恢复
set "S_RS_T=恢复 Windows 更新"
set "S_RS_1=正在清除全部延迟设置..."
set "S_RS_OK=已恢复 Windows 更新。"

:: 状态
set "S_SS_T=当前 Windows 更新状态"
set "S_SS_1=[暂停设置] %UXKEY%"
set "S_SS_2=[策略延期与版本锁定] %POLKEY%"
set "S_SS_NONE=（未配置）"

:: 退出
set "S_EX_T=安全退出"
set "S_EX_1=感谢使用 Windows 激活与更新控制工具。"
set "S_EX_2=按任意键退出..."
goto :eof

:: ==========================================================================
::  字符串表（英文，纯 ASCII，936 不可用时使用）
:: ==========================================================================
:load_en
set "S_APP=Windows Activation and Update Toolkit"
set "S_SEP============================================================"
set "S_SEP2=------------------------------------------------------------"
set "S_NOADMIN=[Admin required] Right-click the file and pick Run as administrator."
set "S_NOADMIN2=This tool writes to HKLM and needs elevated privileges."
set "S_BACK=Press any key to return..."
set "S_WAIT=Writing registry values, please wait..."

:: Language page
set "S_CPLINE=Console code page detection: unavailable - code page 936 rejected"
set "S_LANG_Q=Select language:"
set "S_OPT_EN=[1] English"
set "S_OPT_ZH=[2] Chinese - unavailable on this system"
set "S_LANG_TIP=This system cannot switch to code page 936; English is used to avoid garbled text."

:: Main menu
set "S_MAIN_T=System Activation and Update Toolkit"
set "S_MAIN_1=1. Activate Windows and Office"
set "S_MAIN_2=2. Windows Update control"
set "S_MAIN_3=3. Exit"
set "S_SYS=Current system:"
set "S_BUILD=Build:"
set "S_SEL13=Enter 1-3: "
set "S_SEL14=Enter 1-4: "
set "S_SEL15=Enter 1-5: "

:: Activation menu
set "S_ACT_T=Windows and Office Activation"
set "S_ACT_W1=Warning: options 1-3 need Internet access and open third-party sites."
set "S_ACT_W2=Third-party resources carry compliance and security risks; genuine licenses are preferred."
set "S_ACT_1=1. Command-line activation - online, massgrave.dev"
set "S_ACT_2=2. HEU activator - supports offline use"
set "S_ACT_3=3. Download and install Office - recommended source"
set "S_ACT_4=4. Check activation status"
set "S_ACT_5=5. Back to main menu"

:: Online activation
set "S_IRM_T=Windows and Office Activation Script - online"
set "S_IRM_1=Opening the download page, make sure the network is available..."

:: HEU
set "S_HEU_T=HEU Activator - supports offline use"
set "S_HEU_OPEN=Opening the project page..."
set "S_HEU_M1=Mirror 1:"
set "S_HEU_PW=password: "
set "S_HEU_M2=Mirror 2:"
set "S_HEU_M3=Mirror 3:"
set "S_HEU_NOTE1=The lanzoup link often expires; replace lanzoup in the URL with"
set "S_HEU_NOTE2=lanzouh, lanzous, lanzousi, lanzoux, lanzouw or lanzouo and retry."

:: Office
set "S_OFF_T=Office Installation - Recommended Source"
set "S_OFF_1=This tool ships no Office installer; a third-party download site is provided:"
set "S_OFF_2=Recommended URL:"
set "S_OFF_3=The site is operated by a third party; verify the build and watch for bundled software."
set "S_OFF_4=After installation, use option 4 to check activation status."

:: Status
set "S_ST_T=Activation Status"
set "S_ST_1=[1] Windows activation status"
set "S_ST_PERM=Permanent activation status:"
set "S_ST_DETAIL=Activation details:"
set "S_ST_IID=Installation ID:"
set "S_ST_2=[2] Office activation status"
set "S_ST_DETECT=Detected "
set "S_ST_X86=32-bit"
set "S_ST_NOOFF=Office not detected, or the version is not supported."
set "S_ST_NOOFF2=Use menu 3 to get an Office download link."
set "S_ST_3=[3] System information"
set "S_ST_OS=OS version:"
set "S_ST_ARCH=Architecture: "
set "S_ST_PID=Product ID:"
set "S_ST_WARN=Note: activation keys are sensitive data, keep them safe."

:: Update control
set "S_UP_T=Windows Update Control"
set "S_UP_1=1. Set update delay"
set "S_UP_2=2. Restore Windows Update"
set "S_UP_3=3. Show current update status"
set "S_UP_4=4. Back to main menu"
set "S_UP_HINT=Range 1 - 36500 days, one write takes effect immediately."

:: Set delay
set "S_DL_T=Set Update Delay"
set "S_DL_IN=Days to delay (1-36500), press Enter to cancel:"
set "S_DL_BAD=Invalid input, digits only."
set "S_DL_RANGE=Out of range, enter 1 - 36500."
set "S_DL_CONF_A=Delay updates for "
set "S_DL_CONF_B= days? Y confirm / N cancel:"
set "S_DL_FAIL=Write failed, make sure the script runs as administrator."

:: Done
set "S_OK_T=Completed"
set "S_OK_D=Delay days: "
set "S_OK_D2="
set "S_OK_R=Result: "
set "S_OK_V=applied"
set "S_OK_TIP1=Open Settings - Windows Update to check the pause period."
set "S_OK_TIP2=Choose menu 2 to restore earlier."

:: Restore
set "S_RS_T=Restore Windows Update"
set "S_RS_1=Clearing all delay settings..."
set "S_RS_OK=Windows Update has been restored."

:: Status
set "S_SS_T=Current Windows Update Status"
set "S_SS_1=[Pause settings] %UXKEY%"
set "S_SS_2=[Policy deferral and version pin] %POLKEY%"
set "S_SS_NONE=(not configured)"

:: Exit
set "S_EX_T=Exit"
set "S_EX_1=Thanks for using the Windows Activation and Update Toolkit."
set "S_EX_2=Press any key to exit..."
goto :eof
