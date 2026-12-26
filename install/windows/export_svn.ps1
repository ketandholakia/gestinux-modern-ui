# extract revision and write-it to revision.inc 
$content = get-content tmp\export_svn.tmp
$lastline = $content[$content.length - 1 ]
write-host $lastline
$revision = [regex]::replace($lastline, "[^0-9]", "")
$line="'$revision'"
# ASCII encoding is specified because by default it is UTF-8 
# and UTF8 is always with BOM 
# Since we have only digits it is simpler like that...
$line  | Out-File -Encoding ASCII tmp\gestinux\revision.inc









