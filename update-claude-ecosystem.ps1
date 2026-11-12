# Aggiorna l'ecosistema di sviluppo di Claude Code su tutti i profili:
# - Claude Code (CLI);
# - per ogni profilo (~/.claude-* con settings.json e plugins/): marketplace
#   e plugin installati per l'utente (scope "user");
# - skill globali installate con la CLI "skills" (~/.agents/skills);
# - graphify (strumento uv "graphifyy").
# Registro in %LOCALAPPDATA%\claude-ecosystem-update\. Pensato per l'attività
# pianificata creata da register-claude-ecosystem-update.ps1 (ogni 15 giorni),
# ma si può lanciare anche a mano.

$ErrorActionPreference = "Continue"
$logDir = Join-Path $env:LOCALAPPDATA "claude-ecosystem-update"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir ("update-{0:yyyy-MM-dd_HHmm}.log" -f (Get-Date))
Start-Transcript -Path $log -Append | Out-Null

function Step($title) { Write-Output ""; Write-Output "=== $title ===" }

Step "Claude Code"
# Output dei programmi esterni passato da Out-String: senza, Start-Transcript non lo registra.
Write-Output ("prima: " + (claude --version 2>&1 | Out-String).Trim())
claude update 2>&1 | Out-String | Write-Output
Write-Output ("dopo: " + (claude --version 2>&1 | Out-String).Trim())

$profiles = Get-ChildItem -Path $HOME -Directory -Force -Filter ".claude-*" |
  Where-Object { (Test-Path (Join-Path $_.FullName "settings.json")) -and (Test-Path (Join-Path $_.FullName "plugins")) }

foreach ($p in $profiles) {
  Step "Profilo $($p.Name)"
  $env:CLAUDE_CONFIG_DIR = $p.FullName
  claude plugin marketplace update 2>&1
  $plugins = @()
  try { $plugins = claude plugin list --json 2>$null | ConvertFrom-Json } catch { Write-Output "elenco dei plugin non leggibile: $_" }
  $ids = $plugins | Where-Object { $_.scope -eq "user" } | Select-Object -ExpandProperty id -Unique
  foreach ($id in $ids) {
    claude plugin update $id 2>&1 | Select-Object -Last 1
  }
}
Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue

Step "Skill globali (npx skills)"
npx -y skills update -g -y 2>&1 | Select-Object -Last 15

Step "graphify"
if (Get-Command uv -ErrorAction SilentlyContinue) {
  uv tool upgrade graphifyy 2>&1
} else {
  Write-Output "uv non trovato: graphify non aggiornato"
}

Step "Fine"
Write-Output "Profili: $($profiles.Name -join ', ')"
Write-Output "Riavvia Claude Code (e VS Code) perché gli aggiornamenti dei plugin abbiano effetto."
Set-Content -Path (Join-Path $logDir "last-run.txt") -Value (Get-Date -Format "yyyy-MM-dd HH:mm")
Stop-Transcript | Out-Null

# Tiene solo gli ultimi 20 registri.
Get-ChildItem $logDir -Filter "update-*.log" | Sort-Object LastWriteTime -Descending |
  Select-Object -Skip 20 | Remove-Item -Force
