Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$form = New-Object System.Windows.Forms.Form
$form.Text = 'AI Programs - Local Models'
$form.Size = New-Object System.Drawing.Size(850, 700)
$form.StartPosition = 'CenterScreen'
$list = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'apps.json') -Encoding UTF8 | ConvertFrom-Json
$top = 20
foreach ($item in $list) {
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $item.id
    $button.Location = New-Object System.Drawing.Point(20, $top)
    $button.Size = New-Object System.Drawing.Size(180, 48)
    $button.Tag = $item.id
    $button.Add_Click({
        param($sender, $event)
        $file = Join-Path $PSScriptRoot ($sender.Tag + '.cmd')
        Start-Process -FilePath $file
    })
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $item.description + '  |  ' + $item.status
    $label.Location = New-Object System.Drawing.Point(215, ($top + 12))
    $label.Size = New-Object System.Drawing.Size(600, 36)
    $form.Controls.Add($button)
    $form.Controls.Add($label)
    $top += 58
}
$help = New-Object System.Windows.Forms.Button
$help.Text = 'Instructions / Status'
$help.Location = New-Object System.Drawing.Point(20, $top)
$help.Size = New-Object System.Drawing.Size(220, 35)
$help.Add_Click({ Start-Process -FilePath (Join-Path $PSScriptRoot 'README.html') })
$form.Controls.Add($help)
$connect = New-Object System.Windows.Forms.Button
$connect.Text = 'OpenBot account'
$connect.Location = New-Object System.Drawing.Point(250, $top)
$connect.Size = New-Object System.Drawing.Size(170, 35)
$connect.Add_Click({ Start-Process -FilePath (Join-Path $PSScriptRoot 'OpenBot-Connect.cmd') })
$form.Controls.Add($connect)
$resume = New-Object System.Windows.Forms.Button
$resume.Text = 'After restart'
$resume.Location = New-Object System.Drawing.Point(435, $top)
$resume.Size = New-Object System.Drawing.Size(170, 35)
$resume.Add_Click({ Start-Process -FilePath (Join-Path $PSScriptRoot 'Resume-After-Restart.cmd') })
$form.Controls.Add($resume)
$stop = New-Object System.Windows.Forms.Button
$stop.Text = 'Stop web servers'
$stop.Location = New-Object System.Drawing.Point(620, $top)
$stop.Size = New-Object System.Drawing.Size(185, 35)
$stop.Add_Click({ Start-Process -FilePath (Join-Path $PSScriptRoot 'Stop-App-Servers.cmd') })
$form.Controls.Add($stop)
[void]$form.ShowDialog()
