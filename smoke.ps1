$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class W {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowLongW(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public delegate bool Cb(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(Cb cb, IntPtr l);
  public static string List(uint want) {
    var o = new System.Text.StringBuilder();
    EnumWindows((h, l) => { uint pid; uint tid = GetWindowThreadProcessId(h, out pid); if (pid == want) {
      var t = new System.Text.StringBuilder(128); GetWindowTextW(h, t, 128);
      o.AppendLine("WIN " + h + " tid=" + tid + " vis=" + IsWindowVisible(h) + " icon=" + IsIconic(h) + " ex=" + GetWindowLongW(h, -20).ToString("x") + " '" + t + "'"); } return true; }, IntPtr.Zero);
    return o.ToString();
  }
}
'@
New-Item -ItemType Directory -Force shots | Out-Null
$title = 'Flood Box Nightly'
function Shot($name) {
  Start-Sleep -Seconds 3
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $bmp.Save("$PWD/shots/$name.png"); $g.Dispose(); $bmp.Dispose()
}
function State($step, $p) {
  $app = [W]::FindWindowW('BloodUIWindow', $title)
  $main = (Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
  "$step running=$([bool]$main)"
}
$p = Start-Process ./flood-box.exe -PassThru -RedirectStandardError err.txt
Start-Sleep -Seconds 8
Shot '1-start'; State 'start' $p
$p.Refresh(); $app = $p.MainWindowHandle
"app window $app"
$tray = [W]::FindWindowW($title, [NullString]::Value)
"tray window $tray"
# WM_CLOSE on the app window should hide, not quit.
[W]::PostMessageW($app, 0x10, 0, 0) | Out-Null
Shot '2-closed'; "after close running=$(!$p.HasExited) visible=$([W]::IsWindowVisible($app))"
# Left click on the tray icon.
[W]::PostMessageW($tray, 0x8014, 0, 0x202) | Out-Null
Shot '3-panel'
# Second launch should surface the first instance and exit.
$q = Start-Process ./flood-box.exe -PassThru
Start-Sleep -Seconds 4
"second exited=$($q.HasExited) first visible=$([W]::IsWindowVisible($app))"
Shot '4-reopened'
[W]::ShowWindow($app, 6) | Out-Null
Start-Sleep -Seconds 2
"after minimize visible=$([W]::IsWindowVisible($app)) iconic=$([W]::IsIconic($app))"
[W]::List($p.Id)
[W]::PostMessageW($tray, 0x8015, 0, 0) | Out-Null
Start-Sleep -Seconds 2
"after reopen visible=$([W]::IsWindowVisible($app))"
Shot '5-restored'
# Right click shows the menu.
[W]::PostMessageW($tray, 0x8014, 0, 0x205) | Out-Null
Shot '6-menu'
"running=$(!$p.HasExited)"
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$q = New-Object System.Drawing.Imaging.EncoderParameters 1
$q.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality, [long]70)
foreach ($f in Get-ChildItem shots/*.png) {
  $img = [System.Drawing.Image]::FromFile($f.FullName)
  $ms = New-Object IO.MemoryStream
  $img.Save($ms, $codec, $q); $img.Dispose()
  "IMG $($f.BaseName) $([Convert]::ToBase64String($ms.ToArray()))"
}
"ERRLOG"; Get-Content err.txt -ErrorAction SilentlyContinue
