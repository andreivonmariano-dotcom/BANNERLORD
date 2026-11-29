param([Parameter(Mandatory=$true)][string]$Source)
$ErrorActionPreference='Stop'
function Verify-Dispatch([string]$code){
 $tokens=$null;$errors=$null;$ast=[System.Management.Automation.Language.Parser]::ParseInput($code,[ref]$tokens,[ref]$errors)
 if($errors.Count){return $false}
 $clauses=@($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.IfStatementAst]},$true)|ForEach-Object{$_.Clauses}|ForEach-Object{[pscustomobject]@{condition=$_.Item1.Extent.Text;body=$_.Item2.Extent.Text;start=$_.Item1.Extent.StartOffset}})
 $pulse=@($clauses|Where-Object{$_.condition -match '\$InputKind\s+-in\s+@\('})
 $hover=@($clauses|Where-Object{$_.condition -eq '$InputKind -eq "Hover"'})
 $fallback=@($clauses|Where-Object{$_.condition -eq '$InputKind -ne "Click"'})
 if($pulse.Count -ne 1 -or $hover.Count -ne 1 -or $fallback.Count -ne 1){return $false}
 if($pulse[0].condition -ne '$InputKind -in @("NormalPulse","MoveStop")'){return $false}
 if($hover[0].body -match 'mouse_event|keybd_event|SendScan|Start-Sleep' -or $hover[0].body -notmatch 'SetCursorPos' -or $hover[0].body -notmatch '\breturn\b'){return $false}
 if($hover[0].start -ge $fallback[0].start){return $false}
 if($pulse[0].body -notmatch 'finally\s*\{\s*SendScan 0x02' -or $pulse[0].body -notmatch 'SendScan 0x03'){return $false}
 return $true
}
$code=[IO.File]::ReadAllText($Source)
$cases=@(
 @{name='corrected dispatch';code=$code;expected=$true},
 @{name='historical hover-to-move regression';code=$code.Replace('if($InputKind -in @("NormalPulse","MoveStop"))','if($InputKind -in @("NormalPulse","MoveStop","Hover"))');expected=$false},
 @{name='hover accidental mouse action';code=$code.Replace('"HOVER_SENT";return','[L010Frame]::mouse_event(2,0,0,0,[UIntPtr]::Zero);"HOVER_SENT";return');expected=$false},
 @{name='hover accidental keyboard action';code=$code.Replace('"HOVER_SENT";return','SendScan 0x03;"HOVER_SENT";return');expected=$false},
 @{name='hover fallthrough';code=$code.Replace('"HOVER_SENT";return','"HOVER_SENT"');expected=$false},
 @{name='stop key swapped';code=$code.Replace('SendScan 0x02','SendScan 0x39');expected=$false},
 @{name='normal key swapped';code=$code.Replace('SendScan 0x03','SendScan 0x39');expected=$false}
)
foreach($c in $cases){$actual=Verify-Dispatch $c.code;if($actual -ne $c.expected){throw ('FAIL '+$c.name)};'PASS '+$c.name}
'TOTAL_PASS='+$cases.Count

