Set-StrictMode -Version Latest

$script:VisualsReady = $false

function Initialize-Visuals {
    if ($script:VisualsReady) { return }
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    if (-not ('WinOpt.Visuals.WinOptVisuals' -as [type])) {
        $visualsDll = Join-Path $PSScriptRoot 'WinOpt.Visuals.dll'
        if ($PSVersionTable.PSEdition -eq 'Desktop' -and (Test-Path -LiteralPath $visualsDll -PathType Leaf)) {
            Add-Type -Path $visualsDll -ErrorAction Stop
            $script:VisualsReady = $true
            return
        }

        # Source-only checkouts and PowerShell 7 use their host's compiler.
        $files = @(
            (Join-Path $PSScriptRoot 'Visuals.Core.cs'),
            (Join-Path $PSScriptRoot 'Visuals.Icons.cs'),
            (Join-Path $PSScriptRoot 'Visuals.Controls.cs'),
            (Join-Path $PSScriptRoot 'Visuals.Simple.cs')
        )
        $refs = @(
            [System.Windows.Forms.Form].Assembly.Location,
            [System.Windows.Forms.Message].Assembly.Location,
            [System.Drawing.Bitmap].Assembly.Location,
            [System.Drawing.RectangleF].Assembly.Location,
            [System.Drawing.Color].Assembly.Location,
            [System.ComponentModel.Component].Assembly.Location,
            [System.Runtime.InteropServices.DllImportAttribute].Assembly.Location,
            (Join-Path $PSHOME 'System.Private.Windows.Core.dll'),
            (Join-Path $PSHOME 'System.Private.Windows.GdiPlus.dll')
        ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
        Add-Type -Path $files -ReferencedAssemblies $refs -ErrorAction Stop
    }
    $script:VisualsReady = $true
}

Export-ModuleMember -Function Initialize-Visuals
