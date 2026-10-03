param(
  [ValidateSet('before', 'after')][string]$Phase = 'after',
  [switch]$ComposeOnly,
  [string]$ReviewDirectory = '.codex-renders/polish'
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$reviewRoot = Join-Path (Get-Location) $ReviewDirectory
$fontRoot = Join-Path $reviewRoot 'fonts'
New-Item -ItemType Directory -Force $fontRoot | Out-Null

if (-not $ComposeOnly) {
  $sources = @{
    Baloo2='baloo2/Baloo2[wght].ttf'
    Nunito='nunito/Nunito[wght].ttf'
    Lora='lora/Lora[wght].ttf'
    BalooTamma2='balootamma2/BalooTamma2[wght].ttf'
    NotoSansKannada='notosanskannada/NotoSansKannada[wdth,wght].ttf'
    NotoSansDevanagari='notosansdevanagari/NotoSansDevanagari[wdth,wght].ttf'
  }
  foreach ($family in $sources.Keys) {
    $target = Join-Path $fontRoot "$family.ttf"
    if (-not (Test-Path -LiteralPath $target)) {
      Invoke-WebRequest -Uri ('https://raw.githubusercontent.com/google/fonts/main/ofl/' + $sources[$family]) -OutFile $target
    }
  }
  $flutterBin = Split-Path (Get-Command flutter).Source -Parent
  $icons = Join-Path $flutterBin 'cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
  & flutter test test/visual_polish_review_test.dart "--dart-define=POLISH_REVIEW_DIR=$reviewRoot/$Phase" "--dart-define=POLISH_REVIEW_PHASE=$Phase" "--dart-define=POLISH_FONT_DIR=$fontRoot" "--dart-define=POLISH_ICON_FONT=$icons"
  if ($LASTEXITCODE -ne 0) { throw 'Review render tests failed.' }
}

# These are contact sheets of real Flutter renders, with no retouching.
Add-Type -AssemblyName System.Drawing
$comparisonRoot = Join-Path $reviewRoot 'comparisons'
New-Item -ItemType Directory -Force $comparisonRoot | Out-Null
$areas = @('home','stories','detail','story_reader','comic_reader','profile','settings','about','auth','dialog','theme_picker')
$captionFont = [System.Drawing.Font]::new('Segoe UI', 18)
$captionBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(245,239,229))
foreach ($mode in @('light','dark')) {
  $overview = [System.Drawing.Bitmap]::new(1600, 1395)
  $overviewGraphics = [System.Drawing.Graphics]::FromImage($overview)
  $overviewGraphics.Clear([System.Drawing.Color]::FromArgb(32,35,42))
  $overviewGraphics.InterpolationMode = 'HighQualityBicubic'
  $index = 0
  foreach ($area in $areas) {
    $beforePath = Join-Path $reviewRoot "before/${area}_${mode}_before.png"
    $afterPath = Join-Path $reviewRoot "after/${area}_${mode}_after.png"
    if (-not ((Test-Path $beforePath) -and (Test-Path $afterPath))) { continue }
    $before = [System.Drawing.Image]::FromFile($beforePath)
    $after = [System.Drawing.Image]::FromFile($afterPath)
    $pair = [System.Drawing.Bitmap]::new(1200,1326)
    $graphics = [System.Drawing.Graphics]::FromImage($pair)
    $graphics.Clear([System.Drawing.Color]::FromArgb(32,35,42))
    $graphics.DrawString("$area / $mode / BEFORE",$captionFont,$captionBrush,12,12)
    $graphics.DrawString("$area / $mode / AFTER",$captionFont,$captionBrush,612,12)
    $graphics.DrawImage($before,12,48,585,1266)
    $graphics.DrawImage($after,612,48,585,1266)
    $pair.Save((Join-Path $comparisonRoot "${area}_${mode}.png"))
    $x = ($index % 4) * 400
    $y = [math]::Floor($index / 4) * 465
    $overviewGraphics.DrawImage($pair,[int]$x,[int]$y,400,442)
    $index++
    $graphics.Dispose(); $pair.Dispose(); $before.Dispose(); $after.Dispose()
  }
  $overview.Save((Join-Path $reviewRoot "overview_$mode.png"))
  $overviewGraphics.Dispose(); $overview.Dispose()
}
$captionFont.Dispose(); $captionBrush.Dispose()

$cards = foreach ($mode in @('light','dark')) {
  foreach ($area in $areas) {
    "<section><h2>$area / $mode</h2><div><figure><figcaption>Before</figcaption><img loading='lazy' src='before/${area}_${mode}_before.png'></figure><figure><figcaption>After</figcaption><img loading='lazy' src='after/${area}_${mode}_after.png'></figure></div></section>"
  }
}
$html = @"
<!doctype html><html lang='en'><meta charset='utf-8'><meta name='viewport' content='width=device-width'><title>Balnadu visual polish review</title>
<style>body{background:#20232a;color:#f5efe5;font:16px system-ui;margin:24px auto;max-width:1100px;padding:0 16px}h1{font-size:32px}section{margin:36px 0}section>div{display:flex;gap:16px}figure{margin:0;flex:1;min-width:0}figcaption{padding:12px}img{width:100%;border-radius:20px}p{line-height:1.6;color:#c9c5c0}</style>
<h1>Balnadu visual polish</h1><p>Real Flutter widget review renders at 390 x 844 logical pixels. Before is the unmodified working tree at the start of the polish pass. Both use the same seeded progress and font fixtures. These are review renders, not device screenshots.</p>
$($cards -join "`n")</html>
"@
Set-Content -LiteralPath (Join-Path $reviewRoot 'index.html') -Value $html -Encoding utf8
Write-Output "Review gallery: $reviewRoot/index.html"

