param(
  [ValidateSet('labels','tap','screenshot')][string]$Mode = 'labels',
  [string]$Label,
  [string]$Output,
  [ValidateSet('test.gallerycleaner.gallery_cleaner','test.gallerycleaner.gallery_cleaner.eng19sandbox','test.gallerycleaner.gallery_cleaner.eng21sandbox','test.gallerycleaner.gallery_cleaner.eng21sandbox2')][string]$Package = 'test.gallerycleaner.gallery_cleaner'
)
$ErrorActionPreference='Stop'
$OutputEncoding = New-Object System.Text.UTF8Encoding($false)
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$adb=if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe' } elseif ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe' } else { 'adb' }
$focus=(& $adb shell dumpsys window | Select-String 'mCurrentFocus') -join ''
if (-not $focus.Contains($package)) { throw 'Expected the test app in foreground; refusing to inspect other apps' }
if ($Mode -eq 'screenshot') {
  if (-not $Output) { throw 'Provide a local screenshot output path' }
  & $adb shell screencap -p /data/local/tmp/gallerycleaner_regression.png
  & $adb pull /data/local/tmp/gallerycleaner_regression.png $Output | Out-Null
  exit $LASTEXITCODE
}
& $adb shell uiautomator dump /data/local/tmp/gallerycleaner_regression.xml | Out-Null
[xml]$tree=(& $adb exec-out cat /data/local/tmp/gallerycleaner_regression.xml) -join "`n"
$nodes=@($tree.SelectNodes('//node') | Where-Object { $_.package -eq $package })
if ($Mode -eq 'labels') {
  $nodes | Where-Object { $_.text -or $_.'content-desc' } | ForEach-Object {
    [PSCustomObject]@{text=$_.text;description=$_.'content-desc';bounds=$_.bounds}
  } | ConvertTo-Json -Compress
  exit 0
}
$node=$nodes | Where-Object { $_.text -eq $Label -or $_.'content-desc' -eq $Label } | Select-Object -First 1
if (-not $node) { throw 'Requested app label not found' }
if ($node.bounds -notmatch '^\[(\d+),(\d+)\]\[(\d+),(\d+)\]$') { throw 'Invalid bounds' }
$x=[int]( ([int]$Matches[1]+[int]$Matches[3])/2 )
$y=[int]( ([int]$Matches[2]+[int]$Matches[4])/2 )
& $adb shell input tap $x $y
