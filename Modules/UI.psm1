Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'Visuals.psm1') -ErrorAction Stop

$script:UiReady = $false
$script:UiFont = $null

function Initialize-WinForms {
    if ($script:UiReady) { return }
    Initialize-Visuals
    try { [void][WinOpt.Visuals.Native]::SetProcessDPIAware() } catch { }
    [System.Windows.Forms.Application]::EnableVisualStyles()
    try { [System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false) } catch { }

    $families = [System.Drawing.FontFamily]::Families | ForEach-Object { $_.Name }
    if ($families -contains 'Microsoft YaHei UI') {
        $script:UiFont = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
    } elseif ($families -contains 'Microsoft YaHei') {
        $script:UiFont = New-Object System.Drawing.Font('Microsoft YaHei', 9)
    } else {
        $script:UiFont = New-Object System.Drawing.Font('Segoe UI', 9)
    }
    $script:UiReady = $true
}

function Get-UiFont { Initialize-WinForms; return $script:UiFont }

function Get-FontFamilies {
    Initialize-WinForms
    $names = @([System.Drawing.FontFamily]::Families | ForEach-Object { $_.Name } | Sort-Object)
    return @($names)
}

function Get-UiFontSized {
    param([single]$Size = 9)
    Initialize-WinForms
    $family = if ($script:UiFont) { $script:UiFont.FontFamily.Name } else { 'Microsoft YaHei UI' }
    return New-Object System.Drawing.Font($family, $Size)
}

function Get-UiColor {
    param([string]$Name, [string]$Default = '')
    try { return [System.Drawing.ColorTranslator]::FromHtml($Name) } catch { return [System.Drawing.Color]::FromName($Default) }
}

function Show-InfoDialog {
    param([string]$Text, [string]$Title = 'WinOpt', [string]$Icon = 'Information', [System.Windows.Forms.IWin32Window]$Owner = $null)
    Initialize-WinForms
    $ico = [System.Windows.Forms.MessageBoxIcon]$Icon
    if ($Owner) {
        [void][System.Windows.Forms.MessageBox]::Show($Owner, $Text, $Title, [System.Windows.Forms.MessageBoxButtons]::OK, $ico)
    } else {
        [void][System.Windows.Forms.MessageBox]::Show($Text, $Title, [System.Windows.Forms.MessageBoxButtons]::OK, $ico)
    }
}

function Show-ErrorDialog {
    param([string]$Text, [string]$Title = 'WinOpt', [System.Windows.Forms.IWin32Window]$Owner = $null)
    Show-InfoDialog -Text $Text -Title $Title -Icon 'Error' -Owner $Owner
}

function Show-ConfirmDialog {
    param(
        [string]$Text,
        [string]$Title = 'WinOpt',
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    Initialize-WinForms
    if ($Owner) {
        $r = [System.Windows.Forms.MessageBox]::Show($Owner, $Text, $Title, [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question, [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
    } else {
        $r = [System.Windows.Forms.MessageBox]::Show($Text, $Title, [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question, [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
    }
    return ($r -eq [System.Windows.Forms.DialogResult]::Yes)
}

function Get-UiScaleFactor {
    try {
        $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
        try { $dpi = [double]$g.DpiX } finally { $g.Dispose() }
        if ($dpi -gt 0) {
            $s = [Math]::Round($dpi / 96.0, 2)
            if ($s -gt 1.0) { return $s }
        }
    } catch { }
    return 1.0
}

function Complete-DialogForm {
    param([System.Windows.Forms.Form]$Form)
    if ($null -eq $Form) { return }
    $s = Get-UiScaleFactor
    if ($s -le 1.0) { return }
    $Form.Scale((New-Object System.Drawing.SizeF([single]$s, [single]$s)))
    $logical = $Form.WinOptLogicalSize
    if ($null -ne $logical) {
        $Form.Size = New-Object System.Drawing.Size(
            [int][Math]::Round($logical.Width * $s),
            [int][Math]::Round($logical.Height * $s))
    }
}

function New-DialogForm {
    param(
        [string]$Title,
        [int]$Width = 520,
        [int]$Height = 300,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    Initialize-WinForms
    $form = New-Object System.Windows.Forms.Form
    $form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
    $form | Add-Member -NotePropertyName 'WinOptLogicalSize' -NotePropertyValue (New-Object System.Drawing.Size($Width, $Height)) -Force
    $form.Text = $Title
    $form.Width = $Width
    $form.Height = $Height
    $form.StartPosition = 'CenterParent'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.ShowInTaskbar = $false
    $form.Font = Get-UiFont
    $form.BackColor = [System.Drawing.Color]::White
    if ($null -eq $Owner) { $form.StartPosition = 'CenterScreen' }
    return $form
}

function Show-TextDialog {
    param(
        [string]$Title,
        [string]$Prompt,
        [string]$Default = '',
        [scriptblock]$Validate = $null,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    $form = New-DialogForm -Title $Title -Width 500 -Height 230 -Owner $Owner
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $Prompt
    $label.AutoSize = $false
    $label.SetBounds(18, 16, 445, 44)
    $form.Controls.Add($label)

    $box = New-Object System.Windows.Forms.TextBox
    $box.SetBounds(18, 66, 445, 25)
    $box.Text = $Default
    $box.SelectAll()
    $form.Controls.Add($box)

    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = '确定 / OK'
    $ok.SetBounds(280, 118, 90, 30)
    $ok.DialogResult = [System.Windows.Forms.DialogResult]::None
    $form.Controls.Add($ok)

    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = '取消 / Cancel'
    $cancel.SetBounds(380, 118, 90, 30)
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($cancel)

    $form.AcceptButton = $ok
    $form.CancelButton = $cancel
    $form.ActiveControl = $box
    Complete-DialogForm -Form $form

    $ok.Add_Click({
        if ($Validate) {
            $value = $box.Text.Trim()
            $message = & $Validate $value
            if (-not [string]::IsNullOrWhiteSpace($message)) {
                [void][System.Windows.Forms.MessageBox]::Show($form, $message, $Title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
                $box.Focus()
                return
            }
        }
        $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
    })

    $result = if ($Owner) { $form.ShowDialog($Owner) } else { $form.ShowDialog() }
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) { return $box.Text.Trim() }
    return $null
}

function Show-OutputDialog {
    param(
        [string]$Title,
        [string]$Text,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    $form = New-DialogForm -Title $Title -Width 840 -Height 580 -Owner $Owner
    $form.FormBorderStyle = 'Sizable'
    $form.MaximizeBox = $true

    $box = New-Object System.Windows.Forms.TextBox
    $box.Multiline = $true
    $box.ReadOnly = $true
    $box.ScrollBars = 'Both'
    $box.WordWrap = $false
    $box.Anchor = 'Top,Bottom,Left,Right'
    $box.SetBounds(14, 14, 796, 478)
    try { $box.Font = New-Object System.Drawing.Font('Consolas', 9) } catch { }
    $box.Text = $Text
    $form.Controls.Add($box)

    $close = New-Object System.Windows.Forms.Button
    $close.Text = '关闭 / Close'
    $close.Anchor = 'Bottom,Right'
    $close.SetBounds(715, 502, 95, 30)
    $close.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($close)
    $form.AcceptButton = $close
    $form.CancelButton = $close
    Complete-DialogForm -Form $form

    if ($Owner) { [void]$form.ShowDialog($Owner) } else { [void]$form.ShowDialog() }
}

function Select-Folder {
    param([string]$Description = 'Select folder', [System.Windows.Forms.IWin32Window]$Owner = $null)
    Initialize-WinForms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = $Description
    $dialog.ShowNewFolderButton = $true
    $result = if ($Owner) { $dialog.ShowDialog($Owner) } else { $dialog.ShowDialog() }
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) { return $dialog.SelectedPath }
    return $null
}

function Show-CustomToolDialog {
    param(
        [object]$Existing = $null,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    $isEdit = ($null -ne $Existing)
    $title = if ($isEdit) { '编辑自定义工具 / Edit custom tool' } else { '添加自定义工具 / Add custom tool' }
    $form = New-DialogForm -Title $title -Width 680 -Height 540 -Owner $Owner

    $y = 18
    $addLabel = {
        param([string]$text, [int]$top)
        $l = New-Object System.Windows.Forms.Label
        $l.Text = $text
        $l.AutoSize = $false
        $l.SetBounds(18, $top, 115, 24)
        $form.Controls.Add($l)
    }

    & $addLabel '名称 / Name' $y
    $nameBox = New-Object System.Windows.Forms.TextBox
    $nameBox.SetBounds(135, $y, 510, 25)
    $form.Controls.Add($nameBox)
    $y += 40

    & $addLabel '分类 / Category' $y
    $categoryBox = New-Object System.Windows.Forms.ComboBox
    $categoryBox.DropDownStyle = 'DropDown'
    $categoryBox.SetBounds(135, $y, 510, 25)
    [void]$categoryBox.Items.AddRange(@('Custom','System','Activation','Update','Settings','Permission','Links'))
    $categoryBox.Text = 'Custom'
    $form.Controls.Add($categoryBox)
    $y += 40

    & $addLabel '程序 / Command' $y
    $commandBox = New-Object System.Windows.Forms.TextBox
    $commandBox.SetBounds(135, $y, 420, 25)
    $form.Controls.Add($commandBox)
    $browseExe = New-Object System.Windows.Forms.Button
    $browseExe.Text = '浏览 / Browse'
    $browseExe.SetBounds(563, $y - 1, 82, 27)
    $form.Controls.Add($browseExe)
    $y += 40

    & $addLabel '参数 / Arguments' $y
    $argsBox = New-Object System.Windows.Forms.TextBox
    $argsBox.SetBounds(135, $y, 510, 25)
    $form.Controls.Add($argsBox)
    $y += 40

    & $addLabel '工作目录 / Work dir' $y
    $workBox = New-Object System.Windows.Forms.TextBox
    $workBox.SetBounds(135, $y, 420, 25)
    $form.Controls.Add($workBox)
    $browseDir = New-Object System.Windows.Forms.Button
    $browseDir.Text = '浏览 / Browse'
    $browseDir.SetBounds(563, $y - 1, 82, 27)
    $form.Controls.Add($browseDir)
    $y += 40

    & $addLabel '说明 / Description' $y
    $descBox = New-Object System.Windows.Forms.TextBox
    $descBox.Multiline = $true
    $descBox.SetBounds(135, $y, 510, 58)
    $form.Controls.Add($descBox)
    $y += 72

    $adminCheck = New-Object System.Windows.Forms.CheckBox
    $adminCheck.Text = '以管理员身份运行 / Run as administrator'
    $adminCheck.SetBounds(135, $y, 300, 24)
    $form.Controls.Add($adminCheck)

    $save = New-Object System.Windows.Forms.Button
    $save.Text = '保存 / Save'
    $save.SetBounds(460, 445, 95, 30)
    $save.DialogResult = [System.Windows.Forms.DialogResult]::None
    $form.Controls.Add($save)

    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = '取消 / Cancel'
    $cancel.SetBounds(563, 445, 95, 30)
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($cancel)

    $browseExe.Add_Click({
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Filter = 'Programs|*.exe;*.bat;*.cmd;*.ps1;*.msc;*.lnk|All files|*.*'
        if ($dlg.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
            $commandBox.Text = $dlg.FileName
        }
    })
    $browseDir.Add_Click({
        $path = Select-Folder -Description 'Select working directory' -Owner $form
        if ($path) { $workBox.Text = $path }
    })

    $save.Add_Click({
        if ([string]::IsNullOrWhiteSpace($nameBox.Text)) {
            [void][System.Windows.Forms.MessageBox]::Show($form, '名称不能为空 / Name is required.', $title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
            $form.DialogResult = [System.Windows.Forms.DialogResult]::None
            $nameBox.Focus()
            return
        }
        if ([string]::IsNullOrWhiteSpace($commandBox.Text)) {
            [void][System.Windows.Forms.MessageBox]::Show($form, '程序或命令不能为空 / Program or command is required.', $title, [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
            $commandBox.Focus()
            return
        }
        $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
    })

    if ($isEdit) {
        $nameBox.Text = [string]$Existing.NameZh
        $categoryBox.Text = [string]$Existing.Category
        $commandBox.Text = [string]$Existing.Command
        $argsBox.Text = [string]$Existing.Arguments
        $workBox.Text = [string]$Existing.WorkingDirectory
        $descBox.Text = [string]$Existing.DescZh
        $adminCheck.Checked = [bool]$Existing.Admin
    }

    $form.AcceptButton = $save
    $form.CancelButton = $cancel
    $form.ActiveControl = $nameBox
    Complete-DialogForm -Form $form
    $result = if ($Owner) { $form.ShowDialog($Owner) } else { $form.ShowDialog() }
    if ($result -ne [System.Windows.Forms.DialogResult]::OK) { return $null }

    return [PSCustomObject]@{
        Name             = $nameBox.Text.Trim()
        Category         = if ([string]::IsNullOrWhiteSpace($categoryBox.Text)) { 'Custom' } else { $categoryBox.Text.Trim() }
        Command          = $commandBox.Text.Trim()
        Arguments        = $argsBox.Text.Trim()
        WorkingDirectory = $workBox.Text.Trim()
        Description      = $descBox.Text.Trim()
        RunAsAdmin       = $adminCheck.Checked
    }
}

function Show-ChoiceListDialog {
    param(
        [Parameter(Mandatory)][string]$Title,
        [string]$Prompt = '',
        [Parameter(Mandatory)][object[]]$Items,
        [string]$DisplayMember = '',
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    Initialize-WinForms
    $width = 620
    $height = [Math]::Max(260, 150 + (@($Items).Count * 26))
    $form = New-DialogForm -Title $Title -Width $width -Height $height -Owner $Owner
    if (-not [string]::IsNullOrWhiteSpace($Prompt)) {
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = $Prompt
        $lbl.SetBounds(18, 14, 580, 40)
        $lbl.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#334155')
        $form.Controls.Add($lbl)
    }
    $list = New-Object System.Windows.Forms.ListBox
    $list.SetBounds(18, 60, 580, [Math]::Max(70, $height - 150))
    $list.Anchor = 'Top,Left,Right,Bottom'
    $list.Font = Get-UiFont
    if (-not [string]::IsNullOrWhiteSpace($DisplayMember)) { $list.DisplayMember = $DisplayMember }
    foreach ($i in @($Items)) { [void]$list.Items.Add($i) }
    $form.Controls.Add($list)
    if (@($Items).Count -gt 0) { $list.SelectedIndex = 0 }

    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = '确定 / OK'
    $ok.SetBounds(380, $height - 56, 100, 30)
    $ok.Anchor = 'Bottom,Right'
    $ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($ok)
    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = '取消 / Cancel'
    $cancel.SetBounds(490, $height - 56, 100, 30)
    $cancel.Anchor = 'Bottom,Right'
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($cancel)
    $form.AcceptButton = $ok
    $form.CancelButton = $cancel
    $form.ActiveControl = $list
    Complete-DialogForm -Form $form

    $result = if ($Owner) { $form.ShowDialog($Owner) } else { $form.ShowDialog() }
    if ($result -eq [System.Windows.Forms.DialogResult]::OK -and $list.SelectedIndex -ge 0) {
        return $list.SelectedItem
    }
    return $null
}

function Show-PortableEntryDialog {
    param(
        [Parameter(Mandatory)][string]$ToolName,
        [Parameter(Mandatory)][string]$ToolDir,
        [Parameter(Mandatory)][object[]]$Entries,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    Initialize-WinForms
    if (@($Entries).Count -eq 0) { return $null }
    if (@($Entries).Count -eq 1) { return (@($Entries))[0] }

    $items = @()
    foreach ($entry in @($Entries)) {
        $relative = [string]$entry.Relative
        $label = $relative
        if ([string]::IsNullOrWhiteSpace($label)) { $label = [string]$entry.Name }
        $items += [PSCustomObject]@{
            Display   = ('{0}   ({1})' -f $label, [IO.Path]::GetExtension($relative).TrimStart('.').ToUpperInvariant())
            Entry     = $entry
        }
    }

    $prompt = ('"{0}" 包含多个可启动项，请选择：`r`n`r`n目录：`r`n{1}' -f $ToolName, $ToolDir)
    $chosen = Show-ChoiceListDialog -Title '选择启动项' -Prompt $prompt -Items @($items) -DisplayMember 'Display' -Owner $Owner
    if ($null -eq $chosen) { return $null }
    return $chosen.Entry
}

function Show-SkinChoiceDialog {
    param(
        [Parameter(Mandatory)][object[]]$Skins,
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    Initialize-WinForms
    $items = @()
    foreach ($skin in @($Skins)) {
        $name = [string]$skin.DisplayName
        if ([string]::IsNullOrWhiteSpace($name)) { $name = [string]$skin.Name }
        $items += [PSCustomObject]@{
            Display = $name
            Skin    = $skin
        }
    }
    $prompt = '选择界面主题（主题会保存到 settings.json 并立即应用）：'
    $chosen = Show-ChoiceListDialog -Title '选择皮肤' -Prompt $prompt -Items @($items) -DisplayMember 'Display' -Owner $Owner
    if ($null -eq $chosen) { return $null }
    return $chosen.Skin
}function Show-CustomToolAction {
    param(
        [Parameter(Mandatory)]$Tool,
        [string]$DisplayName = '',
        [string]$DisplayDesc = '',
        [System.Windows.Forms.IWin32Window]$Owner = $null
    )
    $form = New-DialogForm -Title 'Custom tool' -Width 560 -Height 250 -Owner $Owner
    $label = New-Object System.Windows.Forms.Label
    $label.SetBounds(18, 16, 510, 70)
    if ([string]::IsNullOrWhiteSpace($DisplayName)) { $DisplayName = [string]$Tool.NameZh }
    if ([string]::IsNullOrWhiteSpace($DisplayDesc)) {
        if ($Tool.PSObject.Properties.Name -contains 'DescZh') { $DisplayDesc = [string]$Tool.DescZh }
    }
    $label.Text = ("{0}`r`n{1}`r`n{2}" -f $DisplayName, $DisplayDesc, $Tool.Command)
    $form.Controls.Add($label)

    $run = New-Object System.Windows.Forms.Button
    $run.Text = '运行 / Run'
    $run.SetBounds(85, 135, 100, 32)
    $run.DialogResult = [System.Windows.Forms.DialogResult]::Yes
    $form.Controls.Add($run)

    $edit = New-Object System.Windows.Forms.Button
    $edit.Text = '编辑 / Edit'
    $edit.SetBounds(195, 135, 100, 32)
    $edit.DialogResult = [System.Windows.Forms.DialogResult]::Retry
    $form.Controls.Add($edit)

    $del = New-Object System.Windows.Forms.Button
    $del.Text = '删除 / Delete'
    $del.SetBounds(305, 135, 100, 32)
    $del.DialogResult = [System.Windows.Forms.DialogResult]::Abort
    $form.Controls.Add($del)

    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = '取消 / Cancel'
    $cancel.SetBounds(415, 135, 100, 32)
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($cancel)
    $form.CancelButton = $cancel
    Complete-DialogForm -Form $form

    $r = if ($Owner) { $form.ShowDialog($Owner) } else { $form.ShowDialog() }
    if ($r -eq [System.Windows.Forms.DialogResult]::Yes) { return 'Run' }
    if ($r -eq [System.Windows.Forms.DialogResult]::Retry) { return 'Edit' }
    if ($r -eq [System.Windows.Forms.DialogResult]::Abort) { return 'Delete' }
    return 'Cancel'
}

Export-ModuleMember -Function @(
    'Initialize-WinForms','Get-UiFont','Get-FontFamilies','Get-UiFontSized','Get-UiScaleFactor','Show-InfoDialog','Show-ErrorDialog','Show-ConfirmDialog',
    'Show-TextDialog','Show-OutputDialog','Select-Folder','Show-ChoiceListDialog','Show-PortableEntryDialog','Show-SkinChoiceDialog','Show-CustomToolDialog','Show-CustomToolAction'
)
