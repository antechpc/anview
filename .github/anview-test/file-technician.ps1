. "$PSScriptRoot\common.ps1"
$id, $pw = Get-Content host.txt
[IO.File]::WriteAllText("$env:USERPROFILE\anview-gui-file.txt", 'x' * 200000)
Start-Process .\ANVIEW.exe; $w = Main-Window; Start-Sleep 20; $w = Main-Window
[void][W]::SetForegroundWindow($w.H); Start-Sleep 1
[W]::Click($w.X + 500, $w.Y + 137); [Windows.Forms.SendKeys]::SendWait('^a'); [Windows.Forms.SendKeys]::SendWait($id); Start-Sleep 1
[W]::Click($w.X + 500, $w.Y + 203); [Windows.Forms.SendKeys]::SendWait($pw); Start-Sleep 1
# "Chi gui file"
[W]::Click($w.X + 570, $w.Y + 262); Start-Sleep 25
Shot tech-1
$all = @(Windows-Of ANVIEW); $all | Format-Table -AutoSize | Out-String -Width 160
$r = $all | Where-Object { $_.H -ne $w.H -and $_.W -gt 400 } | Select-Object -First 1
if (-not $r) { Logs; throw 'no file window' }
[void][W]::ShowWindow($r.H, 3); Start-Sleep 3
Shot tech-2-files
# Search the local side for the file, select it, "Gui".
[W]::Click(306, 140); Start-Sleep 1
[Windows.Forms.SendKeys]::SendWait('anview-gui'); Start-Sleep 2
[W]::Click(90, 254); Start-Sleep 1
Shot tech-3-selected
[W]::Click(320, 192); Start-Sleep 12
Shot tech-4-sent
Logs
