param([string]$Root=(Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference='Stop'
$allowed=@('README.md','LICENSE','.gitignore','project.json','JOUER.vbs','JOUER.cmd','CONFIGURER.cmd','DIAGNOSTIC.cmd','SAUVEGARDES.vbs','presets/settings.toml','scripts/Launcher.ps1','scripts/Check-Public.ps1','tests/Test.ps1','.github/workflows/validate.yml')
$bad=@()
foreach($file in Get-ChildItem -LiteralPath $Root -File -Recurse -Force) {
    $relative=$file.FullName.Substring($Root.TrimEnd('\','/').Length+1).Replace('\','/')
    if($relative.StartsWith('.git/')) { continue }
    if($relative -notin $allowed) { $bad+=$relative; continue }
    $text=[IO.File]::ReadAllText($file.FullName)
    if($text -match '(?i)[a-z]:\\Users\\[^\\\s]+\\|\{[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}') { $bad+="Donnees propres au PC : $relative" }
    if($file.Length -gt 1MB) { $bad+="Fichier inattendu trop volumineux : $relative" }
}
if($bad.Count) { throw ('Fichiers a retirer du partage : '+($bad -join ', ')) }
Write-Output 'Partage verifie : uniquement code, documentation et reglages sans donnees du jeu.'
