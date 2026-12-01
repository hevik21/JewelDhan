# Run from the Flutter project root:  powershell -ExecutionPolicy Bypass -File .\patch-language.ps1
# Safe to run twice. It only touches lib\*.dart files.
$utf8 = New-Object System.Text.UTF8Encoding($false)
$skip = @('i18n.dart','main.dart','app_config.dart')
$hintFiles = @('basket_screen.dart','browse_screen.dart','item_list_screen.dart','new_arrivals_screen.dart','seller_screen.dart','announcement_banner.dart','item_detail_screen.dart')
$count = 0
Get-ChildItem -Path .\lib -Filter *.dart | ForEach-Object {
  if ($skip -contains $_.Name) { return }
  $t = [IO.File]::ReadAllText($_.FullName)
  $o = $t
  if ($t -match "import 'package:flutter/material.dart';") {
    $t = $t.Replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart' hide Text;`r`nimport 'i18n.dart';")
  }
  if ($hintFiles -contains $_.Name) {
    $t = [regex]::Replace($t, "(hintText|tooltip): '([^'\$\\]+)'", '$1: tr(''$2'')')
    $t = [regex]::Replace($t, "(SnackBarAction\(\s*label: )'([^'\$\\]+)'", '$1tr(''$2'')')
  }
  if ($t -ne $o) {
    [IO.File]::WriteAllText($_.FullName, $t, $utf8)
    Write-Host "patched $($_.Name)"
    $count++
  }
}
Write-Host "Done. $count file(s) patched."