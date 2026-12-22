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
# Only the process with the window freezes, not its elevated helper.
$old = @(Get-Process ANVIEW | Where-Object { $_.MainWindowTitle -eq 'ANVIEW' } | ForEach-Object Id)
if ($old.Count -ne 1) { throw "expected one window process, got $old" }
[void][N]::NtSuspendProcess((Get-Process -Id $old[0]).Handle)
Start-Process .\ANVIEW.exe; Start-Sleep 40
if ((Ids) -contains $old[0]) { Logs; throw 'the frozen window was not closed' }
Password-Shown 'after a frozen window'

# 2. Opening it again only brings the healthy window to the front.
function Main-Windows { @(Windows-Of ANVIEW | Where-Object { $_.Title -eq 'ANVIEW' -and $_.W -gt 500 }) }
$healthy = @(Main-Windows)[0].H
Start-Process .\ANVIEW.exe; Start-Process .\ANVIEW.exe; Start-Sleep 25
$now = @(Main-Windows)
if ($now.Count -ne 1 -or $now[0].H -ne $healthy) { Logs; $now; throw 'expected the same single window' }
'PASS: opened again, still the same window'

# The X button must end every ANVIEW process.
function Close-All([string]$name) {
    [void][W]::PostMessage((Main-Window).H, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)
    for ($i = 0; $i -lt 20 -and (Ids); $i++) { Start-Sleep 1 }
    if (Ids) { Get-CimInstance Win32_Process -Filter "Name='ANVIEW.exe'" | Format-List ProcessId, ParentProcessId, CreationDate, CommandLine; Get-ChildItem "$env:windir\System32\config\systemprofile\AppData\Roaming\ANVIEW\log" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object { "== $($_.FullName)"; Get-Content $_.FullName -Tail 40 }; Logs; throw "${name}: still running after closing" }
    "PASS: ${name}: everything closed after $i s"
}
Close-All 'after opening twice'

# Three clicks at once, with nothing running yet.
1..3 | ForEach-Object { Start-Process .\ANVIEW.exe }
[void](Main-Window); Start-Sleep 30
$n = @(Main-Windows).Count
if ($n -ne 1) { Logs; throw "three clicks opened $n windows" }
'PASS: three clicks, one window'
Password-Shown 'after three clicks'
Close-All 'after three clicks'

# 3. The pipe stays taken by something that cannot be closed and never answers.
$server = New-Object IO.Pipes.NamedPipeServerStream('ANVIEW\query', 'InOut', 1)
$client = New-Object IO.Pipes.NamedPipeClientStream('.', 'ANVIEW\query', 'InOut')
$client.Connect(2000)
Start-Process .\ANVIEW.exe; [void](Main-Window); Start-Sleep 40
Password-Shown 'pipe that is never released'
$client.Dispose(); $server.Dispose()
Logs
