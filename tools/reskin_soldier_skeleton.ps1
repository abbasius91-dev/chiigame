# Direct per-pixel reskin of the original Soldier atlas. No generated redraw.
Add-Type -AssemblyName System.Drawing
$sourcePath = 'C:/Users/User/Downloads/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Characters(100x100 split)/Soldier/Soldier/Soldier.png'
$source = [Drawing.Bitmap]::new($sourcePath)
$result = [Drawing.Bitmap]::new($source)
$boneLight = [Drawing.Color]::FromArgb(242,233,206)
$boneMid = [Drawing.Color]::FromArgb(208,195,164)
$boneDark = [Drawing.Color]::FromArgb(144,130,108)
$clear = [Drawing.Color]::Transparent
$black = [Drawing.Color]::Black
$frameCounts = @(6,8,6,6,9,4,4)
for ($row=0; $row -lt 7; $row++) {
 for ($frame=0; $frame -lt $frameCounts[$row]; $frame++) {
  $ox=$frame*100; $oy=$row*100
  $top=100; $headXs=[Collections.Generic.List[int]]::new()
  for($y=40;$y -lt 47;$y++) { for($x=44;$x -lt 55;$x++) {
   $p=$source.GetPixel($ox+$x,$oy+$y)
   if($p.A -gt 0 -and $p.B -gt $p.R+8 -and $p.G -gt $p.R+8) {
    if($y -lt $top){$top=$y}
   }
  }}
  if($top -eq 100){continue}
  for($y=$top;$y -le $top+3;$y++){for($x=44;$x -lt 55;$x++){
   $p=$source.GetPixel($ox+$x,$oy+$y)
   if($p.A -gt 0 -and $p.B -gt $p.R+8 -and $p.G -gt $p.R+8){$headXs.Add($x)}
  }}
  $cx=[int][Math]::Round(($headXs | Measure-Object -Average).Average)
  for($y=25;$y -lt 70;$y++){for($x=25;$x -lt 80;$x++){
   $p=$source.GetPixel($ox+$x,$oy+$y)
   if($p.A -eq 0){continue}
   $blue=$p.B -gt $p.R+8 -and $p.G -gt $p.R+8
   $skin=$p.R -gt 160 -and $p.G -gt 140 -and $p.B -gt 130 -and $p.R -ge $p.B
   $red=$p.R -gt $p.G*1.7 -and $p.R -gt $p.B*1.4 -and $p.R -lt 170
   $inBody=$x -ge $cx-5 -and $x -le $cx+5
   if(($blue -and $inBody) -or $skin -or ($red -and $y -ge $top+9)){
    $light=($p.R+$p.G+$p.B)/3
    $color=if($light -gt 150){$boneLight}elseif($light -gt 85){$boneMid}else{$boneDark}
    $result.SetPixel($ox+$x,$oy+$y,$color)
   }
  }}
  if($row -lt 6 -and $top -lt 48){
   $skull=@('.######..','#llllll#.','#lllllll#','#ll##l###','#ll##l##.','.#lllll#.','..#l#l#..','...###...')
   for($sy=0;$sy -lt 8;$sy++){for($sx=0;$sx -lt 9;$sx++){
    $mark=$skull[$sy][$sx]
    $paint=if($mark -eq '#'){$black}elseif($mark -eq 'l'){$boneLight}else{$clear}
    $result.SetPixel($ox+$cx-4+$sx,$oy+$top-1+$sy,$paint)
   }}
   for($ry=0;$ry -lt 3;$ry++){for($rx=-1;$rx -le 3;$rx++){
    $px=$ox+$cx+$rx; $py=$oy+$top+9+$ry
    if($source.GetPixel($px,$py).A -gt 0){
     $paint=if($ry -eq 1 -and $rx -ne 1){$clear}else{$boneMid}
     $result.SetPixel($px,$py,$paint)
    }
   }}
   if($row -lt 2){
    # Keep body/limb poses, replace the shield with the archer's small bow.
    for($by=0;$by -lt 12;$by++){
     $bx=$cx+6+[int][Math]::Round(3*[Math]::Sin([Math]::PI*$by/11))
     $py=$oy+$top+5+$by
     $result.SetPixel($ox+$bx+1,$py,$black)
     $result.SetPixel($ox+$bx,$py,[Drawing.Color]::FromArgb(148,104,53))
     if($by -gt 0 -and $by -lt 11){$result.SetPixel($ox+$cx+6,$py,[Drawing.Color]::FromArgb(201,192,190))}
    }
   }
  }
  # Remove the helmet's pointed crest, cut eye sockets into its existing head.
  if($false){
   for($x=$cx-2;$x -le $cx+2;$x++){
    if($top -gt 0){$result.SetPixel($ox+$x,$oy+$top-1,$clear)}
   }
   foreach($eyeX in @($cx,$cx+3)){
    $p=$result.GetPixel($ox+$eyeX,$oy+$top+4)
    if($p.A -gt 0){$result.SetPixel($ox+$eyeX,$oy+$top+4,$black)}
   }
   # Thin ribs, a spine, and the gaps between bones replace solid chest armor.
   for($y=$top+9;$y -le $top+11;$y++){for($x=$cx-1;$x -le $cx+3;$x++){
    $p=$result.GetPixel($ox+$x,$oy+$y)
    if($p.A -eq 0){continue}
    if($y -eq $top+10 -and $x -ne $cx+1){$result.SetPixel($ox+$x,$oy+$y,$clear)}
    else{$result.SetPixel($ox+$x,$oy+$y,$boneMid)}
   }}
  }
 }
}
$result.Save('C:/work/chilldev/assets/characters/enemies/skeleton_archer/skeleton_soldier_atlas_v2.png')
$result.Dispose(); $source.Dispose()
