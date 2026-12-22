. "$PSScriptRoot\common.ps1"
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class N { [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr h); }
'@
function Ids { @(Get-Process ANVIEW -ErrorAction SilentlyContinue | ForEach-Object Id) }
function Password-Shown([string]$name) {
    $w = Main-Window
    [void][W]::SetForegroundWindow($w.H); Start-Sleep 1
    [Windows.Forms.Clipboard]::Clear()
    [W]::Click($w.X + 75, $w.Y + 379); Start-Sleep 1
    Shot $name
    $text = Get-Clipboard -Raw
    if ($text -notmatch 'ID: [\d ]+[\r\n]+.*?: \d{6}\s*$') { Logs; throw "${name}: no password, clipboard: $text" }
    "PASS: $name"
}

# 1. A frozen process that Windows can still end.
Start-Process .\ANVIEW.exe; [void](Main-Window); Start-Sleep 20
Password-Shown 'first window'
$old = Ids
foreach ($id in $old) { [void][N]::NtSuspendProcess((Get-Process -Id $id).Handle) }
Start-Process .\ANVIEW.exe; Start-Sleep 40
if (Ids | Where-Object { $_ -eq $old[0] -and $old.Count -eq 1 }) { Logs; throw 'the frozen window was not closed' }
Password-Shown 'after a frozen window'

# 2. A second window next to a healthy one must leave it running.
$healthy = Ids
Start-Process .\ANVIEW.exe; Start-Sleep 20
if ($healthy | Where-Object { (Ids) -notcontains $_ }) { Logs; throw 'a healthy window was closed' }
'PASS: healthy window kept'
Get-Process ANVIEW | Stop-Process -Force; Start-Sleep 3

# 3. The pipe stays taken by something that cannot be closed and never answers.
$server = New-Object IO.Pipes.NamedPipeServerStream('ANVIEW\query', 'InOut', 1)
$client = New-Object IO.Pipes.NamedPipeClientStream('.', 'ANVIEW\query', 'InOut')
$client.Connect(2000)
Start-Process .\ANVIEW.exe; [void](Main-Window); Start-Sleep 40
Password-Shown 'pipe that is never released'
$client.Dispose(); $server.Dispose()
Logs
