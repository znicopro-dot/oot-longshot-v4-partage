param([ValidateSet('Play','Configure','Doctor','Library')][string]$Action='Play')
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$ProjectRoot=Split-Path $PSScriptRoot -Parent
$Manifest=Get-Content -LiteralPath (Join-Path $ProjectRoot 'project.json') -Raw -Encoding UTF8 | ConvertFrom-Json

function Quote-Argument([string]$Value) {
    $out=New-Object Text.StringBuilder
    [void]$out.Append('"'); $slashes=0
    foreach($c in $Value.ToCharArray()) {
        if($c -eq '\') { $slashes++; continue }
        if($c -eq '"') { [void]$out.Append(('\' * (2*$slashes+1))); [void]$out.Append('"') }
        else { [void]$out.Append(('\' * $slashes)); [void]$out.Append($c) }
        $slashes=0
    }
    [void]$out.Append(('\' * (2*$slashes))); [void]$out.Append('"')
    return $out.ToString()
}
function New-BuildArguments([string]$ProfileDirectory,[string]$Builds,[string]$Game) {
    return @('build','--profile',$ProfileDirectory,'--builds-dir',$Builds,'--game',$Game,'--language','fr','--upscaler','none','--prepare-shaders','on','--compile-shaders','most','--jobs','4','--output','text')
}
function New-PlayArguments([string]$ProfileDirectory,[string]$Builds,[string]$User) {
    return @('play','--profile',$ProfileDirectory,'--builds-dir',$Builds,'--output','text','--','--user',$User)
}
if($Action -eq 'Library') { return }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$Runtime=Join-Path $env:LOCALAPPDATA $Manifest.runtimeDirectory
$Engine=Join-Path $Runtime 'engine\Longshot.exe'
$ProfileDirectory=Join-Path $Runtime 'profile'
$Builds=Join-Path $Runtime 'builds'
$User=Join-Path $Runtime 'user'
$Logs=Join-Path $Runtime 'logs'
$ConfigFile=Join-Path $Runtime 'launcher.json'
$Lock=$null
$ProgressForm=$null

function Write-Utf8([string]$Path,[string]$Text) {
    [IO.Directory]::CreateDirectory((Split-Path $Path -Parent)) | Out-Null
    [IO.File]::WriteAllText($Path,$Text,(New-Object Text.UTF8Encoding($false)))
}
function Show-Progress([string]$Text) {
    if($null -eq $script:ProgressForm) {
        $script:ProgressForm=New-Object Windows.Forms.Form
        $script:ProgressForm.Text='Ocarina - Longshot 4.1.0'
        $script:ProgressForm.ClientSize=New-Object Drawing.Size(570,140)
        $script:ProgressForm.StartPosition='CenterScreen'
        $script:ProgressForm.FormBorderStyle='FixedDialog'
        $script:ProgressForm.MaximizeBox=$false
        $script:ProgressForm.ControlBox=$false
        $script:Label=New-Object Windows.Forms.Label
        $script:Label.Location=New-Object Drawing.Point(18,16)
        $script:Label.Size=New-Object Drawing.Size(535,65)
        $script:Label.Font=New-Object Drawing.Font('Segoe UI',10)
        $bar=New-Object Windows.Forms.ProgressBar
        $bar.Location=New-Object Drawing.Point(20,98)
        $bar.Size=New-Object Drawing.Size(530,18)
        $bar.Style='Marquee'
        $script:ProgressForm.Controls.AddRange(@($script:Label,$bar))
        $script:ProgressForm.Show()
    }
    $script:Label.Text=$Text
    [Windows.Forms.Application]::DoEvents()
}
function Close-Progress {
    if($null -ne $script:ProgressForm) { $script:ProgressForm.Close(); $script:ProgressForm.Dispose(); $script:ProgressForm=$null }
}
function Invoke-Longshot([string[]]$Arguments,[string]$Name,[switch]$QuietProgress) {
    $start=New-Object Diagnostics.ProcessStartInfo
    $start.FileName=$Engine
    $start.WorkingDirectory=Split-Path $Engine -Parent
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.RedirectStandardOutput=$true
    $start.RedirectStandardError=$true
    $start.Arguments=($Arguments | ForEach-Object { Quote-Argument $_ }) -join ' '
    $proc=New-Object Diagnostics.Process
    $proc.StartInfo=$start
    [void]$proc.Start()
    $stdout=$proc.StandardOutput.ReadToEndAsync()
    $stderr=$proc.StandardError.ReadToEndAsync()
    while(-not $proc.HasExited) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
    $proc.WaitForExit()
    $text=$stdout.GetAwaiter().GetResult()+[Environment]::NewLine+$stderr.GetAwaiter().GetResult()
    Write-Utf8 (Join-Path $Logs ($Name+'.log')) $text
    $code=$proc.ExitCode; $proc.Dispose()
    if($code -ne 0) { throw "Longshot a retourne le code $code. Consulte le journal $Name.log dans $Logs." }
}
function Ensure-Engine {
    if((Test-Path -LiteralPath $Engine) -and ((Get-FileHash -LiteralPath $Engine -Algorithm SHA256).Hash -ieq $Manifest.builderSha256)) { return }
    Show-Progress 'Telechargement de Longshot 4.1.0 depuis le site officiel...'
    [IO.Directory]::CreateDirectory((Split-Path $Engine -Parent)) | Out-Null
    $part=$Engine+'.part'
    $client=New-Object Net.WebClient
    try {
        $task=$client.DownloadFileTaskAsync([Uri]$Manifest.builderUrl,$part)
        while(-not $task.IsCompleted) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
        $task.GetAwaiter().GetResult() | Out-Null
        if((Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash -ine $Manifest.builderSha256) { throw 'Empreinte du telechargement incorrecte : aucun fichier ne sera execute.' }
        Move-Item -LiteralPath $part -Destination $Engine -Force
    } finally { $client.Dispose(); if(Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force } }
}
function Select-Game {
    Close-Progress
    $choice=[Windows.Forms.MessageBox]::Show("Choisis ta copie compatible du jeu.`n`nOui : dossier contenant exefs et romfs.`nNon : fichier .nup ou .nx.`nAnnuler : quitter.",'Fichiers du jeu','YesNoCancel','Information')
    if($choice -eq 'Cancel') { return $null }
    if($choice -eq 'Yes') {
        $dialog=New-Object Windows.Forms.FolderBrowserDialog
        $dialog.Description='Dossier qui contient exefs et romfs'
        try { if($dialog.ShowDialog() -eq 'OK') { return $dialog.SelectedPath } } finally { $dialog.Dispose() }
    } else {
        $dialog=New-Object Windows.Forms.OpenFileDialog
        $dialog.Filter='Copie du jeu (*.nup;*.nx)|*.nup;*.nx'
        $dialog.CheckFileExists=$true
        try { if($dialog.ShowDialog() -eq 'OK') { return $dialog.FileName } } finally { $dialog.Dispose() }
    }
    return $null
}
try {
    if(-not [Environment]::Is64BitOperatingSystem) { throw 'Windows 64 bits est necessaire.' }
    [IO.Directory]::CreateDirectory($Runtime) | Out-Null
    try { $Lock=[IO.File]::Open((Join-Path $Runtime 'launcher.lock'),'OpenOrCreate','ReadWrite','None') }
    catch { throw 'Une autre instance de ce lanceur est deja ouverte.' }
    [IO.Directory]::CreateDirectory($Logs) | Out-Null
    # These settings are local to this process and its children; never change Windows' global environment.
    $env:LONGSHOT_CACHE=Join-Path $Runtime 'cache'
    $env:LONGSHOT_STORE=Join-Path $Runtime 'cache\store'
    $env:LONGSHOT_SHADER_STORE=Join-Path $Runtime 'cache\shader-store'
    Ensure-Engine
    if($Action -eq 'Doctor') {
        Show-Progress 'Diagnostic Longshot...'
        try { Invoke-Longshot @('doctor','--profile',$ProfileDirectory,'--output','text') 'diagnostic' }
        catch { if(-not(Test-Path -LiteralPath (Join-Path $Logs 'diagnostic.log'))) { throw } }
        finally { Close-Progress }
        Start-Process notepad.exe -ArgumentList (Quote-Argument (Join-Path $Logs 'diagnostic.log'))
        return
    }
    $config=$null
    if(Test-Path -LiteralPath $ConfigFile) { $config=Get-Content -LiteralPath $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json }
    $needsSetup=($Action -eq 'Configure' -or $null -eq $config)
    if($needsSetup) {
        $game=Select-Game
        if([string]::IsNullOrWhiteSpace($game)) { return }
        Show-Progress 'Verification de la copie du jeu...'
        Invoke-Longshot @('check','--game',$game,'--output','text') 'verification'
        $settings=Join-Path $ProfileDirectory 'settings\settings.toml'
        if(-not(Test-Path -LiteralPath $settings)) {
            Write-Utf8 $settings ([IO.File]::ReadAllText((Join-Path $ProjectRoot 'presets\settings.toml')))
        }
        Show-Progress "Preparation native du jeu et des shaders...`nLa premiere installation peut prendre plusieurs dizaines de minutes."
        Invoke-Longshot (New-BuildArguments $ProfileDirectory $Builds $game) 'installation'
        Write-Utf8 $ConfigFile (@{game=$game;longshot=$Manifest.longshotVersion} | ConvertTo-Json)
        Close-Progress
        if($Action -eq 'Configure') { [Windows.Forms.MessageBox]::Show('Installation terminee. Double-clique sur JOUER.vbs.','Longshot V4','OK','Information') | Out-Null; return }
    }
    Show-Progress 'Demarrage du jeu...'
    # The game's own window is shown normally. No console is added, and saved fullscreen choices remain in force.
    Close-Progress
    Invoke-Longshot (New-PlayArguments $ProfileDirectory $Builds $User) 'derniere-partie' -QuietProgress
} catch {
    Close-Progress
    [Windows.Forms.MessageBox]::Show($_.Exception.Message,'Longshot V4 - lancement impossible','OK','Error') | Out-Null
    exit 1
} finally {
    Close-Progress
    if($null -ne $Lock) { $Lock.Dispose() }
}
