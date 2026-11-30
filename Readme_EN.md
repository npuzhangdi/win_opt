# win_opt — Windows Activation and Update Toolkit (English)

> 中文文档见 [Readme_CN.md](Readme_CN.md)

## 1. Overview

`win_opt` is a small Windows maintenance toolkit for individual technicians. It provides two capabilities:

1. **Activation entry points** — one place for the commonly used activation sites, the HEU activator download page, and an Office installation source, plus a built-in report of Windows and Office activation status.
2. **Windows Update control** — pause updates for 1–36500 days in a single write, restore them with one keystroke, and inspect what was actually written.

The tool contains **no activation code, no product keys, and no license-bypass logic**. The activation menu only opens external links. Update control is implemented by writing to the local registry; it installs no service and leaves no background process.

Two design goals:

- **No mojibake on any machine** — the same script renders Chinese correctly on any language edition of Windows 10/11, or degrades cleanly to an English interface.
- **Maintainable** — all UI text lives in string tables, separated from logic.

## 2. Requirements

| Item | Requirement |
|---|---|
| OS | Windows 10 / Windows 11 (x64 or x86) |
| Privileges | Administrator (every registry write requires elevation) |
| Batch build dependencies | OS built-ins only: `chcp` `choice` `reg` `cscript` `powershell` |
| PowerShell build dependencies | Windows PowerShell 5.1 (built in) or PowerShell 7.x |
| Network | Needed only by the activation entry points and the Office download link; update control is fully offline |

Not supported: Windows 8.1 and earlier. Windows Server behaves differently in update policy and has not been validated.

## 3. Files

| File | Type | Encoding | Purpose |
|---|---|---|---|
| `win_opt.bat` | Main program | GBK / CP936 | Batch build, adapts to the console code page at runtime |
| `win_opt.ps1` | Main program | **UTF-8 with BOM** | PowerShell build, feature-identical to the batch build |
| `Readme.md` / `Readme_CN.md` / `Readme_EN.md` | Docs | UTF-8 | Documentation |

The project keeps exactly two **main programs**. Use either one; there is no extra `.bat` launcher.

## 4. Quick Start

**Batch build**: right-click `win_opt.bat` → *Run as administrator*.

**PowerShell build**: open a PowerShell window (Win+R, type `powershell`, press Enter) and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\code\Projects\win_opt\win_opt.ps1"
```

Replace the path with the actual script location; keep the quotes if the path contains spaces. `-ExecutionPolicy Bypass` applies to this process only and does not change the system policy.

Startup flow:

```
Language selection → Elevation check → Main menu
```

- The batch build prints a localized notice and exits if not elevated.
- The PowerShell build offers to relaunch itself elevated when you press `Y`.

> Double-clicking a `.ps1` file opens Notepad, because that is the default Windows file association. Use the command line above for the PowerShell build; no `.bat` launcher is provided.

## 5. Menu Map

```
Main menu
├─ 1. Activate Windows and Office
│   ├─ 1. Command-line activation (online, massgrave.dev)
│   ├─ 2. HEU activator (offline capable, 3 mirrors)
│   ├─ 3. Download and install Office (officetool.plus)
│   ├─ 4. Check activation status (slmgr + ospp.vbs + system info)
│   └─ 5. Back to main menu
├─ 2. Windows Update control
│   ├─ 1. Set update delay (1–36500 days)
│   ├─ 2. Restore Windows Update (clear all keys, repair services)
│   ├─ 3. Show current update status (read-only)
│   └─ 4. Back to main menu
└─ 3. Exit
```

All menus are single-key. Invalid input prints a hint on the same screen and asks again; it never terminates the session.

## 6. Text Encoding (the most important design decision)

The bytes of Chinese text inside a script file are fixed at save time, so **one file cannot be both GBK and UTF-8**. The two builds therefore use opposite, but equally reliable, strategies.

### 6.1 Batch build: detect at runtime

The file itself is saved as GBK (CP936). At startup it:

1. reads the active console code page back from `chcp` (taking field 2 via `delims=:`, so the localized wording does not matter);
2. runs `chcp 936` and **reads the code page back again** to confirm;
3. on success → Chinese interface, GBK bytes rendered as CP936;
4. on failure → restore the original code page and switch to a pure-ASCII English interface (not a single non-ASCII byte is emitted, so garbling is physically impossible).

This also covers systems that enabled *Beta: Use Unicode UTF-8 for worldwide language support* (ANSI code page 65001): CP936 can still be selected explicitly.

### 6.2 PowerShell build: solved at the file level

The `.ps1` is saved as **UTF-8 with BOM**:

- Windows PowerShell 5.1 forces UTF-8 parsing when a BOM is present, ignoring the ANSI code page;
- PowerShell 7.x is UTF-8 by default;
- console output goes through `Write-Host`, i.e. the Unicode channel, with no code page conversion.

Hence no code page detection or switching is needed at all.

> **Hard rule: never run `chcp 65001` inside the `.ps1`.**
> `slmgr.vbs` and `ospp.vbs` are invoked through `cscript` and emit ANSI bytes. Switching the console to UTF-8 makes the activation report garbled immediately.

### 6.3 If Chinese renders as boxes

Final rendering depends on the **console font** (the Win10+ default includes CJK glyphs, so most machines are fine). To fix:

1. Right-click the console title bar → *Properties* → *Font* → pick a CJK-capable font such as *SimSun* / *MS Gothic*;
2. or simply press `1` on the first screen to use English.

## 7. Implementation

### 7.1 How the pause is written

No resident process and no scheduled task. The tool writes **absolute timestamps once**:

- start = current UTC, end = current UTC + N days, formatted `yyyy-MM-ddTHH:mm:ssZ`;
- `FlightSettingsMaxPauseDays` is raised to the requested value so the Settings UI accepts the duration.

Effective values are clamped exactly as the UI ranges require:

| Value | Rule | Reason |
|---|---|---|
| `FlightSettingsMaxPauseDays` | `min(max(N, 35), 3650)` | Windows requires at least 35 days and allows at most 3650 |
| `DeferFeatureUpdatesPeriodInDays` | `min(N, 365)` | Feature-update deferral caps at 365 days |
| `DeferQualityUpdatesPeriodInDays` | `min(N, 30)` | Quality-update deferral caps at 30 days |

Once the pause expires, Windows resumes updating on its own; run the tool again to re-apply.

### 7.2 Registry keys written

| Path | Values | Purpose |
|---|---|---|
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings` | `PauseUpdatesStartTime`<br>`PauseUpdatesExpiryTime`<br>`PauseFeatureUpdatesStartTime` / `PauseFeatureUpdatesEndTime`<br>`PauseQualityUpdatesStartTime` / `PauseQualityUpdatesEndTime`<br>`FlightSettingsMaxPauseDays` | Pause window and maximum pause length read by the Settings UI |
| `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferFeatureUpdates` + `DeferFeatureUpdatesPeriodInDays`<br>`DeferQualityUpdates` + `DeferQualityUpdatesPeriodInDays`<br>`TargetReleaseVersion` + `TargetReleaseVersionInfo` | Official deferral policy; `TargetReleaseVersion` pins the current feature-update version to block upgrades |
| `HKLM\SOFTWARE\Microsoft\WindowsUpdate\UpdatePolicy\Settings` | `PausedFeatureStatus` / `PausedQualityStatus` | Cleanup of legacy values only, never written |
| `HKLM\SOFTWARE\WinOpt\UpdateDelay` | — | Config key created by the old script; removed on restore |

### 7.3 When policy values are skipped

- Home edition (`EditionID` contains `Core`) → all policy values and the version pin are skipped; only pause timestamps are written.
- Build < 14393 → policy values skipped.
- `DisplayVersion` unavailable → version pin skipped.

### 7.4 Service handling

`Repair-UpdateServices` does exactly one thing: for `wuauserv`, `UsoSvc`, `bits`, and `WaaSMedicSvc`, a `Start` value of `4` (disabled) is changed back to `3` (manual). No other service configuration is touched. The tool then attempts to start `wuauserv` and `bits`, and runs `gpupdate /target:computer /force`.

## 8. Restoring Windows Update

**Preferred**: menu → `2` → `2`. This clears every value listed above, removes `HKLM\SOFTWARE\WinOpt` if present, and repairs the services.

**Manual** (elevated Command Prompt):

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

Alternatively, click *Resume updates* in Settings → Windows Update and reboot.

## 9. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Batch build shows garbled Chinese | Console font lacks CJK glyphs, or CP936 did not take effect | Check the *console code page* line on the first screen; press `1` for English; see 6.3 for the font |
| PowerShell build shows garbled Chinese | The BOM was stripped, so PS 5.1 parsed the file as GBK | Re-save as UTF-8 with BOM (see 10.2) |
| PowerShell build reports syntax errors with garbled text | Same as above | Same as above |
| "Run as administrator" notice, then exit | Not elevated | Relaunch elevated, or press `Y` in the PS build |
| Write failed / access denied | UAC not elevated, or security software blocking registry writes | Retry elevated; check the security software log |
| Updates still arrive after setting the delay | Device is managed by Group Policy/Intune, or `UseWUServer` points to WSUS | The tool cannot override managed policy; contact your administrator |
| Policy portion does nothing on Home | Home edition does not honour `DeferFeatureUpdates` and similar values | Expected; the pause timestamps still apply |
| `slmgr -xpr` opens a dialog | Inherent `slmgr` behaviour | Normal, just close it |
| Blocked by SmartScreen on first run | The file carries the "downloaded from the internet" mark | Right-click the file → *Properties* → *Unblock* |
| Double-clicking `.ps1` opens Notepad | Windows file association | Run `powershell -NoProfile -ExecutionPolicy Bypass -File "path\to\win_opt.ps1"` |

## 10. Maintenance

### 10.1 Editing the batch build

All UI text lives in the `:load_zh` and `:load_en` tables, using the `S_` prefix. Screens may only emit `echo !S_xxx!` — **never** inline Chinese literals inside `echo`, because GBK trail bytes in the `0x40`–`0x7E` range are misinterpreted by the parser inside parenthesised blocks.

Always round-trip through a UTF-8 copy; never patch the GBK file in place:

```bash
iconv -f GBK -t UTF-8 win_opt.bat > src.utf8     # export
# edit src.utf8
iconv -f UTF-8 -t GBK src.utf8 | sed 's/$/\r/' > win_opt.bat   # write back
```

> Running `sed` directly on the GBK file corrupts multi-byte sequences and can destroy the whole file.

### 10.2 Editing the PowerShell build

The file **must** stay UTF-8 with BOM and CRLF. Text lives in the `Get-StringsZH` / `Get-StringsEN` hash tables; key names must match one-to-one. Screens read text only through `$Msg.<Key>`.

Self-check after editing:

```powershell
$p = '.\win_opt.ps1'
$t = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8)
[IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($true)))
$errs = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $p), [ref]$null, [ref]$errs)
if ($errs.Count) { $errs | ForEach-Object { $_.Message } } else { 'PARSE OK' }
```

### 10.3 Layout conventions

- Separator lines are exactly 60 columns; no line exceeds 74 display columns (CJK counts as 2) to fit an 80-column console;
- blank line between main-menu entries, no blank lines between sub-menu entries;
- adding a menu entry requires updating the `Read-Choice` `-Valid` array, the `switch` branch, and both string tables.

## 11. Verification Status

| Item | Status |
|---|---|
| Batch build syntax and both language paths | Executed successfully |
| PowerShell build `Parser::ParseFile` check | Passed (PARSE OK) |
| PowerShell build menu navigation and input validation | Executed successfully |
| String width and key-set parity | Verified statically (identical key counts, no missing or extra keys) |
| Registry write and restore | **Not verified on a real machine** (sandbox blocked registry writes) |
| Activation report (`slmgr` / `ospp.vbs`) | **Not verified on a real machine** (`slmgr -xpr` opens a dialog, avoided during testing) |

On first use in a target environment, verify in this order: show status → set 35 days → show status again → restore → show status again, confirming that values are written and removed as expected.

## 12. Disclaimer

- This tool contains, bundles, and downloads no activation code, product key, or license-bypass logic. The activation menu only opens third-party links; their compliance and safety are the user's own responsibility and risk. Genuine licences are strongly recommended.
- "Pause updates" modifies the local registry and therefore delays security patches. On domain-joined, Intune-, or MDM-managed devices such changes may violate organisational policy.
- The author accepts no liability for system state changes, data loss, or compliance issues arising from use of this tool. Confirm you are authorised to administer the target device before use.
