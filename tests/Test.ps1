$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
. (Join-Path $root 'scripts/Launcher.ps1') -Action Library
function Assert($Condition,[string]$Message) { if(-not $Condition) { throw $Message } }
$q=Quote-Argument 'C:\Un dossier\'
Assert ($q -ceq '"C:\Un dossier\\"') 'Le dossier termine par une barre doit etre correctement cite.'
Assert ((Quote-Argument '') -ceq '""') 'Une valeur vide doit etre conservee.'
Assert ((Quote-Argument 'a"b') -ceq '"a\"b"') 'Une citation interne doit etre protegee.'
$temp=Join-Path ([IO.Path]::GetTempPath()) ('oot-lanceur-test-'+[Guid]::NewGuid().ToString('N'))
try {
    [IO.Directory]::CreateDirectory($temp) | Out-Null
    $probe=Join-Path $temp 'arguments avec espaces.ps1'
    [IO.File]::WriteAllText($probe,'param([string]$Value); [Console]::OutputEncoding=[Text.Encoding]::UTF8; ConvertTo-Json -Compress @{value=$Value}')
    $expected='D:\Mes jeux & amis\Zelda.nup'
    $start=New-Object Diagnostics.ProcessStartInfo
    $start.FileName=Join-Path $PSHOME 'powershell.exe'
    $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.RedirectStandardOutput=$true
    $start.StandardOutputEncoding=[Text.Encoding]::UTF8
    $start.Arguments=(@('-NoProfile','-ExecutionPolicy','Bypass','-File',$probe,'-Value',$expected) | ForEach-Object { Quote-Argument $_ }) -join ' '
    $proc=[Diagnostics.Process]::Start($start)
    $result=$proc.StandardOutput.ReadToEnd() | ConvertFrom-Json
    $proc.WaitForExit()
    Assert ($proc.ExitCode -eq 0 -and $result.value -ceq $expected) 'Le passage reel des chemins au processus enfant a echoue.'
    $proc.Dispose()
} finally {
    if(Test-Path -LiteralPath $probe) { Remove-Item -LiteralPath $probe -Force }
    if(Test-Path -LiteralPath $temp) { [IO.Directory]::Delete($temp) }
}
$build=@(New-BuildArguments 'D:\Jeux perso\profile' 'D:\Jeux perso\builds' 'E:\Mon jeu\Zelda.nup')
Assert ($build[0] -eq 'build') 'Commande de construction incorrecte.'
Assert ($build[6] -eq 'E:\Mon jeu\Zelda.nup') 'Le chemin du jeu a ete fragmente.'
Assert ($build -contains 'none') 'Les modules optionnels doivent rester opt-in.'
Assert (-not($build -contains '--accept-licenses')) 'Ne pas accepter de licence tierce automatiquement.'
$play=@(New-PlayArguments 'D:\profile' 'D:\builds' 'D:\user')
Assert ($play[0] -eq 'play') 'Commande de lancement incorrecte.'
Assert (-not(($play -join ' ') -match 'safe-start|fullscreen=false')) 'Ne pas remplacer les reglages personnels au lancement.'
$settings=Get-Content -LiteralPath (Join-Path $root 'presets/settings.toml') -Raw -Encoding UTF8
Assert ($settings -match 'key_plus = "9,13"') 'Pause doit conserver Tabulation et Entree.'
Assert ($settings -match 'dlss = "amd-fsr-3-1"') 'FSR 3.1 doit etre conserve.'
Assert (-not($settings -match '(?m)^\s*(gpu_device|gpu_device_id|auto_for|audio_output_device_id|microphone_device)\s*=')) 'Un peripherique propre au PC reste present.'
$bindingSection=($settings -split '(?m)^\[lines\]\s*$')[1]
$bindings=[regex]::Matches($bindingSection,'(?m)^(?:pad_|key_)\w+\s*=')
Assert ($bindings.Count -eq 51) 'Le profil doit conserver ses 51 affectations.'
$manifest=Get-Content -LiteralPath (Join-Path $root 'project.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Assert ($manifest.longshotVersion -eq '4.1.0') 'La version doit rester fixee.'
Assert ($manifest.builderSha256 -match '^[a-f0-9]{64}$') 'SHA256 invalide.'
Assert ($manifest.builderUrl -match '^https://git\.magicbean\.dev/MagicBeanDev/Longshot/releases/download/v4\.1\.0/') 'Origine du constructeur inattendue.'
$parseErrors=$null
[void][Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'scripts/Launcher.ps1'),[ref]$null,[ref]$parseErrors)
Assert ($null -eq $parseErrors -or @($parseErrors).Count -eq 0) 'Erreur de syntaxe PowerShell.'
& (Join-Path $root 'scripts/Check-Public.ps1') -Root $root
Write-Output 'Tous les controles hors jeu sont passes.'
