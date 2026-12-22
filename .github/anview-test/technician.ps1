. "$PSScriptRoot\common.ps1"
$id, $pw = Get-Content host.txt
Start-Process .\ANVIEW.exe
$w = Main-Window; Start-Sleep 20
$w = Main-Window
[void][W]::SetForegroundWindow($w.H); Start-Sleep 1
[W]::Click($w.X + 500, $w.Y + 133); [Windows.Forms.SendKeys]::SendWait('^a'); [Windows.Forms.SendKeys]::SendWait($id); Start-Sleep 1
[W]::Click($w.X + 500, $w.Y + 192); [Windows.Forms.SendKeys]::SendWait($pw); Start-Sleep 1
Shot tech-1-filled
[W]::Click($w.X + 431, $w.Y + 246)
Start-Sleep 25
Shot tech-2-connected
$all = @(Windows-Of ANVIEW); $all | Format-Table -AutoSize | Out-String -Width 160
$r = $all | Where-Object { $_.Title -ne 'ANVIEW' -and $_.W -gt 400 } | Select-Object -First 1
if (-not $r) { $r = $all | Where-Object { $_.H -ne $w.H -and $_.W -gt 400 } | Select-Object -First 1 }
if (-not $r) { Logs; throw 'no session window' }
[void][W]::SetForegroundWindow($r.H); Start-Sleep 1
# Notepad is in front on the other machine: type there and save with Ctrl+S.
[W]::Click($r.X + [int]($r.W / 2), $r.Y + [int]($r.HT / 2)); Start-Sleep 1
Shot tech-3-clicked
[Windows.Forms.SendKeys]::SendWait('anview-ok'); Start-Sleep 2
[Windows.Forms.SendKeys]::SendWait('^s'); Start-Sleep 5
Shot tech-4-typed
Start-Sleep 20
Shot tech-5-later
Logs
