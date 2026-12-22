$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class W {
  public struct R { public int L, T, Rt, B; }
  delegate bool E(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] static extern bool EnumWindows(E e, IntPtr p);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, uint x, uint y, uint d, IntPtr e);
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint f, IntPtr e);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint c, uint t);
  [DllImport("user32.dll")] static extern short VkKeyScan(char c);
  // With scan codes, as a real keyboard sends them. SendKeys leaves them at zero.
  static void K(byte vk, bool up) { keybd_event(vk, (byte)MapVirtualKey(vk, 0), up ? 2u : 0u, IntPtr.Zero); System.Threading.Thread.Sleep(60); }
  public static void Type(string s) { foreach (char c in s) { byte vk = (byte)(VkKeyScan(c) & 0xff); K(vk, false); K(vk, true); } }
  public static void CtrlS() { K(0x11, false); K(0x53, false); K(0x53, true); K(0x11, true); }
  public static void Click(int x, int y) { SetCursorPos(x, y); System.Threading.Thread.Sleep(200); mouse_event(2,0,0,0,IntPtr.Zero); System.Threading.Thread.Sleep(80); mouse_event(4,0,0,0,IntPtr.Zero); System.Threading.Thread.Sleep(400); }
  public static List<string> List(uint[] pids) { var o = new List<string>(); EnumWindows((h,p)=>{ uint id; GetWindowThreadProcessId(h, out id); if (IsWindowVisible(h) && Array.IndexOf(pids,id)>=0) { var s=new StringBuilder(300); GetWindowText(h,s,300); R r; GetWindowRect(h,out r); if (r.Rt-r.L>50) o.Add(h.ToInt64()+"|"+r.L+"|"+r.T+"|"+(r.Rt-r.L)+"|"+(r.B-r.T)+"|"+s); } return true; }, IntPtr.Zero); return o; }
}
'@
New-Item -ItemType Directory -Force pic | Out-Null
function Shot([string]$name) {
    $b = [Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
    [Drawing.Graphics]::FromImage($bmp).CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
    $bmp.Save("$pwd\pic\$name.png")
}
function Windows-Of([string]$proc) {
    $ids = [uint32[]]@(Get-Process -Name $proc -ErrorAction SilentlyContinue | ForEach-Object Id)
    if (-not $ids) { return }
    [W]::List($ids) | ForEach-Object { $p = $_.Split('|', 6); [pscustomobject]@{ H = [IntPtr][long]$p[0]; X = [int]$p[1]; Y = [int]$p[2]; W = [int]$p[3]; HT = [int]$p[4]; Title = $p[5] } }
}
function Main-Window {
    for ($i = 0; $i -lt 60; $i++) {
        $w = Windows-Of ANVIEW | Where-Object { $_.Title -eq 'ANVIEW' -and $_.W -gt 500 } | Select-Object -First 1
        if ($w) { return $w }
        Start-Sleep 2
    }
    throw 'the ANVIEW window did not appear'
}
function Logs { Get-ChildItem "$env:APPDATA\ANVIEW\log" -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object { "== $($_.FullName)"; Get-Content $_.FullName -Tail 80 } }
