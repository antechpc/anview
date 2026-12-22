param([string]$step)
. "$PSScriptRoot\common.ps1"
if ($step -eq 'start') {
    Start-Process .\ANVIEW.exe
    $w = Main-Window; Start-Sleep 25
    [void][W]::SetForegroundWindow($w.H); Start-Sleep 1
    # "Sao chep ca hai"
    [W]::Click($w.X + 84, $w.Y + 326); Start-Sleep 1
    $text = Get-Clipboard -Raw
    Shot host-1-main
    if ($text -notmatch 'ID: ([\d ]+)[\r\n]+.*?: (\S+)') { throw "unexpected clipboard: $text" }
    "$($Matches[1] -replace ' ')", $Matches[2] | Set-Content host.txt -Encoding ascii
    'ID and password copied from the window'
    exit 0
}
Set-Content note.txt '' -Encoding ascii
Start-Process notepad.exe note.txt; Start-Sleep 3
$ok = $false
for ($i = 1; $i -le 16; $i++) {
    Start-Sleep 12
    Shot ('host-2-{0:00}' -f $i)
    $e = Get-Process notepad -ErrorAction SilentlyContinue
    if ((Get-Content note.txt -Raw) -match 'anview-ok') { $ok = $true; Start-Sleep 8; Shot host-3-done; break }
}
Windows-Of ANVIEW | Format-Table -AutoSize | Out-String -Width 160
Logs
if (-not $ok) { throw 'the technician never typed into this machine' }
'PASS: the text typed on the other machine was saved here'
