# Crea (o ricrea) l'attività pianificata di Windows che lancia
# update-claude-ecosystem.ps1 ogni 15 giorni alle 9:00. Se il PC è spento a
# quell'ora, parte appena possibile (StartWhenAvailable). Non servono diritti
# di amministratore: l'attività gira con l'utente corrente, solo se è connesso.

$script = Join-Path $PSScriptRoot "update-claude-ecosystem.ps1"
$shell = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
if (-not $shell) { $shell = (Get-Command powershell).Source }

$action = New-ScheduledTaskAction -Execute $shell `
  -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$trigger = New-ScheduledTaskTrigger -Daily -DaysInterval 15 -At 9:00
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)

Register-ScheduledTask -TaskName "Claude Code - aggiornamento ecosistema" `
  -Description "Aggiorna Claude Code, plugin di tutti i profili, skill globali e graphify (claude-multi-profiles)." `
  -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null

Get-ScheduledTask -TaskName "Claude Code - aggiornamento ecosistema" |
  Get-ScheduledTaskInfo | Select-Object TaskName, NextRunTime
