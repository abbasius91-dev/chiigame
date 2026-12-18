$source = 'C:\work\chilldev\tmp\gait_agent\reference_composite.png'
foreach ($row in @(0,1,7)) {
  foreach ($col in 0..13) {
    $crop = '64x64+' + ($col * 128 + 32) + '+' + ($row * 128 + 32)
    $out = 'C:\work\chilldev\tmp\gait_agent\r' + ($row+1) + '_f' + ($col+1).ToString('00') + '.png'
    magick $source -crop $crop +repage -filter point -resize 400% $out
  }
  $first = @(1..7 | ForEach-Object { 'C:\work\chilldev\tmp\gait_agent\r' + ($row+1) + '_f' + $_.ToString('00') + '.png' })
  $second = @(8..14 | ForEach-Object { 'C:\work\chilldev\tmp\gait_agent\r' + ($row+1) + '_f' + $_.ToString('00') + '.png' })
  magick montage @first -tile 7x1 -geometry +4+4 -background '#ababab' ('C:\work\chilldev\tmp\gait_agent\r'+($row+1)+'_first.png')
  magick montage @second -tile 7x1 -geometry +4+4 -background '#ababab' ('C:\work\chilldev\tmp\gait_agent\r'+($row+1)+'_second.png')
}
