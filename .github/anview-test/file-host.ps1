. "$PSScriptRoot\common.ps1"
# The technician sends this file name into the user's home folder.
$got = "$env:USERPROFILE\anview-gui-file.txt"
for ($i = 1; $i -le 20; $i++) {
    Start-Sleep 10
    if ($i % 3 -eq 0) { Shot ('host-{0:00}' -f $i) }
    if ((Test-Path $got) -and (Get-Item $got).Length -eq 200000) { "PASS: file received, $((Get-FileHash $got).Hash)"; Logs; exit 0 }
}
Get-ChildItem $env:USERPROFILE | Out-String
Logs
throw 'the file did not arrive'
