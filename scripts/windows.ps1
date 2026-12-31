# Run from a Windows machine with Flutter, Visual Studio C++ and Inno Setup 6.
param([switch]$PrepareOnly, [switch]$Offline)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
function Invoke-FlutterStep {
  & flutter @args
  if ($LASTEXITCODE -ne 0) { throw 'Flutter command failed' }
}
if (!(Test-Path windows)) {
  $tempProject = Join-Path $env:TEMP ("dot-tailor-" + [guid]::NewGuid())
  Invoke-FlutterStep create --no-pub --platforms=windows --org com.dotbydot --project-name dot_tailor $tempProject
  Copy-Item -LiteralPath (Join-Path $tempProject 'windows') -Destination windows -Recurse
}
$cpp='windows/runner/main.cpp'
$rc='windows/runner/Runner.rc'
$title = if ($Offline) {'L"Dot Tailor P01"'} else {'L"Dot Tailor"'}
(Get-Content $cpp -Raw).Replace('L"dot_tailor"', $title).Replace('L"Dot Tailor"', $title).Replace('L"Dot Tailor P01"', $title) | Set-Content $cpp -Encoding utf8
(Get-Content $rc -Raw).Replace('"dot_tailor"', '"Dot Tailor"').Replace('"com.dotbydot"', '"Dot Academy"') | Set-Content $rc -Encoding utf8
# Use the same transparent mark as the Android and login screens.
$source = Get-Content lib/brand_logo.dart -Raw
if ($source -notmatch "base64Decode\('([^']+)'\)") {throw 'Missing brand mark'}
$webp=Join-Path $env:TEMP 'dot-tailor-mark.webp'
[IO.File]::WriteAllBytes($webp,[Convert]::FromBase64String($Matches[1]))
if (Get-Command magick -ErrorAction SilentlyContinue) {
  magick $webp -background none -gravity center -extent 128x128 -define icon:auto-resize=128,64,48,32,16 windows/runner/resources/app_icon.ico
  if ($LASTEXITCODE -ne 0) {throw 'Icon generation failed'}
}
if ($PrepareOnly) {return}
if ($Offline) {
  Invoke-FlutterStep pub get
  Invoke-FlutterStep build windows --release --build-name=0.8.13 --build-number=43 --dart-define=DOT_LOCAL_ONLY=true --dart-define=DOT_FIXED_PILOT=true
} else {
# The pilot uses the same public client settings as Android. No privileged keys.
if (!$env:SUPABASE_URL -or !$env:SUPABASE_KEY) {
  $ci=Get-Content .github/workflows/ci.yml -Raw
  if ($ci -notmatch 'SUPABASE_URL=(https://[\w.-]+)\s+--dart-define=SUPABASE_KEY=(sb_publishable_[\w-]+)') {throw 'Set SUPABASE_URL and SUPABASE_KEY'}
  $env:SUPABASE_URL=$Matches[1]
  $env:SUPABASE_KEY=$Matches[2]
}
if (!$env:SUPABASE_KEY.StartsWith('sb_publishable_')) {throw 'Expected a public client key'}
Invoke-FlutterStep pub get
Invoke-FlutterStep build windows --release "--dart-define=SUPABASE_URL=$env:SUPABASE_URL" "--dart-define=SUPABASE_KEY=$env:SUPABASE_KEY"
}
# Ship the app-local x64 C++ runtime so the shop PC needs no developer tools.
$vswhere=Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs=& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$crt=Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory | Sort-Object FullName -Descending | Select-Object -First 1
if (!$crt) {throw 'Visual C++ redistributables missing'}
Copy-Item "$($crt.FullName)\*.dll" -Destination build/windows/x64/runner/Release -Force
$compiler=Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Inno Setup 6\ISCC.exe'
if (!(Test-Path $compiler)) { $compiler=(Get-Command ISCC.exe).Source }
$spec = if ($Offline) {'installer/dot-tailor-offline.iss'} else {'installer/dot-tailor.iss'}
if ($Offline) {
  & dart compile exe scripts/preflight.dart -o build/preflight.exe
  if ($LASTEXITCODE -ne 0) {throw 'Cannot build upgrade guard'}
}
& $compiler $spec
if ($LASTEXITCODE -ne 0) {throw 'Installer packaging failed'}
