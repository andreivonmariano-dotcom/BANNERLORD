param([int]$TargetPid,[string]$Name,[string]$Reference,[string]$ExpectedSha,[int]$X=-1,[int]$Y=-1,[int]$RegionWidth=80,[int]$RegionHeight=30,[ValidateSet("Click","Party","Escape","Stop","WheelDown","NormalPulse","MoveStop","Hover")][string]$InputKind="Click")
$ErrorActionPreference='Stop'
if($Name -notmatch '^game-l010-[a-z0-9-]+$'){throw 'name'}
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public static class L010Frame {
[StructLayout(LayoutKind.Sequential)] public struct R{public int l,t,r,b;}
[StructLayout(LayoutKind.Sequential)] public struct P{public int x,y;}
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h,out R r);
[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h,ref P p);
[DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(P p);
[DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h,uint f);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
[DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte scan,uint flags,UIntPtr e);
[DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint data,UIntPtr e);
}
"@
[void][L010Frame]::SetProcessDPIAware()
$p=Get-Process -Id $TargetPid;$h=$p.MainWindowHandle
if($p.ProcessName -ne 'TaleWorlds.MountAndBlade.Launcher' -or $h -eq 0 -or $p.SessionId -ne (Get-Process -Id $PID).SessionId -or !$p.Responding -or ($p.MainWindowTitle -ne 'M&B II: Bannerlord' -and $p.MainWindowTitle -notlike 'Mount and Blade II Bannerlord - Singleplayer PID:*' -and $p.MainWindowTitle -notlike 'Mount and Blade II Bannerlord PID:*')){throw 'target'}
[void][L010Frame]::SetForegroundWindow($h);Start-Sleep -Milliseconds 400
if([L010Frame]::GetForegroundWindow() -ne $h){throw 'focus'}
$r=New-Object L010Frame+R;$origin=New-Object L010Frame+P
if($p.MainWindowTitle -eq 'M&B II: Bannerlord'){
if(![L010Frame]::GetWindowRect($h,[ref]$r)){throw 'rect'};$origin.x=$r.l;$origin.y=$r.t;$ww=$r.r-$r.l;$hh=$r.b-$r.t
}else{if(![L010Frame]::GetClientRect($h,[ref]$r) -or ![L010Frame]::ClientToScreen($h,[ref]$origin)){throw 'rect'};$ww=$r.r;$hh=$r.b}
if($ww -lt 600 -or $hh -lt 350 -or $ww*$hh -gt 16000000){throw 'bounds'}
$b=New-Object Drawing.Bitmap($ww,$hh);$g=[Drawing.Graphics]::FromImage($b)
try{
$g.CopyFromScreen($origin.x,$origin.y,0,0,$b.Size)
if([L010Frame]::GetForegroundWindow() -ne $h){throw 'focus lost'}
$dir=Join-Path $env:LOCALAPPDATA 'BannerlordResearchLab\DesktopLab'
$path=Join-Path $dir ($Name+'.png');if(Test-Path $path){throw 'existing frame'}
$b.Save($path,[Drawing.Imaging.ImageFormat]::Png)
'FRAME '+$ww+'x'+$hh+' SHA '+(Get-FileHash $path).Hash
if($Reference){
 if($Reference -notmatch '^game-l010-[a-z0-9-]+$'){throw 'reference name'}
 $ref=Join-Path $dir ($Reference+'.png');if((Get-FileHash $ref).Hash -ne $ExpectedSha){throw 'reference hash'}
 $old=[Drawing.Bitmap]::FromFile($ref)
 try{
 if($old.Width -ne $ww -or $old.Height -ne $hh){throw 'changed bounds'}
 $left=$X-[int]($RegionWidth/2);$top=$Y-[int]($RegionHeight/2);if($left -lt 0 -or $top -lt 0 -or $left+$RegionWidth -gt $ww -or $top+$RegionHeight -gt $hh){throw 'bad region'}
 $ok=0;$n=0
 for($yy=$top;$yy -lt $top+$RegionHeight;$yy+=2){for($xx=$left;$xx -lt $left+$RegionWidth;$xx+=2){$c=$b.GetPixel($xx,$yy);$d=$old.GetPixel($xx,$yy);if([Math]::Abs([int]$c.R-[int]$d.R)+[Math]::Abs([int]$c.G-[int]$d.G)+[Math]::Abs([int]$c.B-[int]$d.B) -le 24){$ok++};$n++}}
 'REGION_MATCH '+$ok+'/'+$n
 if($ok/$n -lt .92){throw 'pixel guard'}
 }finally{$old.Dispose()}
 $pt=New-Object L010Frame+P;$pt.x=$origin.x+$X;$pt.y=$origin.y+$Y
 if([L010Frame]::GetForegroundWindow() -ne $h -or [L010Frame]::GetAncestor([L010Frame]::WindowFromPoint($pt),2) -ne $h){throw 'click occluded'}
 if($InputKind -eq "WheelDown"){[void][L010Frame]::SetCursorPos($pt.x,$pt.y); if([L010Frame]::GetForegroundWindow() -ne $h -or [L010Frame]::GetAncestor([L010Frame]::WindowFromPoint($pt),2) -ne $h){throw "wheel focus"}; [L010Frame]::mouse_event(0x800,0,0,[uint32]4294966936,[UIntPtr]::Zero); "WHEEL_SENT"; return}; if($InputKind -in @("NormalPulse","MoveStop")){
 if($ww -ne 1920 -or $hh -ne 1080 -or $p.MainWindowTitle -notlike "Mount and Blade II Bannerlord - Singleplayer PID:*" -or $Reference -notmatch "^game-l010-map-"){throw "map scope"}
 $doc=Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Mount and Blade II Bannerlord"
 if((Get-FileHash (Join-Path $doc "Configs\BannerlordGameKeys.xml")).Hash -ne "53E17DC691007A33DC927AE174448DC490DB071139D244F9384CA07F63773A80"){throw "key binding changed"}
 [xml]$keys=Get-Content (Join-Path $doc "Configs\BannerlordGameKeys.xml") -Raw
 $stop=$keys.SelectSingleNode('//HotKeyCategory[@name="MapHotKeyCategory"]/GameKey[Id="MapTimeStop"]/Keys/KeyboardKey')
 $normal=$keys.SelectSingleNode('//HotKeyCategory[@name="MapHotKeyCategory"]/GameKey[Id="MapTimeNormal"]/Keys/KeyboardKey')
 if($stop.InnerText -ne "D1" -or $normal.InnerText -ne "D2"){throw "map key binding"}
 function CheckFocus {if([L010Frame]::GetForegroundWindow() -ne $h -or !$p.Responding){throw "focus or response lost; no further input"}}
 function SendScan([byte]$scan){CheckFocus;[L010Frame]::keybd_event(0,$scan,8,[UIntPtr]::Zero);try{Start-Sleep -Milliseconds 80}finally{[L010Frame]::keybd_event(0,$scan,10,[UIntPtr]::Zero)}}
 $sw=[Diagnostics.Stopwatch]::StartNew()
 try{
  if($InputKind -eq "NormalPulse"){SendScan 0x03}
  else{CheckFocus;[void][L010Frame]::SetCursorPos($pt.x,$pt.y);if([L010Frame]::GetAncestor([L010Frame]::WindowFromPoint($pt),2) -ne $h){throw "target occluded"};[L010Frame]::mouse_event(2,0,0,0,[UIntPtr]::Zero);try{Start-Sleep -Milliseconds 75}finally{[L010Frame]::mouse_event(4,0,0,0,[UIntPtr]::Zero)}}
  Start-Sleep -Milliseconds 650
 }finally{
  SendScan 0x02
  $sw.Stop(); "STOP_SENT_MS "+$sw.ElapsedMilliseconds
 }
 Start-Sleep -Milliseconds 350;CheckFocus
 $g.CopyFromScreen($origin.x,$origin.y,0,0,$b.Size)
 $after=Join-Path $dir ($Name+"-after.png");if(Test-Path $after){throw "after exists"};$b.Save($after,[Drawing.Imaging.ImageFormat]::Png)
 $preview=New-Object Drawing.Bitmap($b,960,540);try{$preview.Save((Join-Path $dir ($Name+"-after-preview.jpg")),[Drawing.Imaging.ImageFormat]::Jpeg)}finally{$preview.Dispose()}
 "POSTFRAME_SHA "+(Get-FileHash $after).Hash
 return
}if($InputKind -eq "Hover"){[void][L010Frame]::SetCursorPos($pt.x,$pt.y);"HOVER_SENT";return};if($InputKind -ne "Click"){ $scan=switch($InputKind){"Party"{0x19};"Escape"{0x01};"Stop"{0x02}}; [L010Frame]::keybd_event(0,[byte]$scan,8,[UIntPtr]::Zero);try{Start-Sleep -Milliseconds 80}finally{[L010Frame]::keybd_event(0,[byte]$scan,10,[UIntPtr]::Zero)}; "KEY_SENT "+$InputKind;return }; [void][L010Frame]::SetCursorPos($pt.x,$pt.y)
 if([L010Frame]::GetForegroundWindow() -ne $h -or [L010Frame]::GetAncestor([L010Frame]::WindowFromPoint($pt),2) -ne $h){throw 'click occluded'}
 [L010Frame]::mouse_event(2,0,0,0,[UIntPtr]::Zero);try{Start-Sleep -Milliseconds 75}finally{[L010Frame]::mouse_event(4,0,0,0,[UIntPtr]::Zero)}
 'CLICK_SENT'
}
}finally{$g.Dispose();$b.Dispose()}
