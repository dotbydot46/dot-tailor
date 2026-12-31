[Setup]
AppId=DotAcademy.DotTailor.P01
AppName=Dot Tailor P01
AppVersion=0.8.13
AppPublisher=Dot Academy
DefaultDirName={localappdata}\Programs\Dot Tailor P01
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=Dot-Tailor-P01-Setup-0.8.13
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\dot_tailor.exe
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\build\preflight.exe"; Flags: dontcopy
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{autoprograms}\Dot Tailor P01"; Filename: "{app}\dot_tailor.exe"
Name: "{autodesktop}\Dot Tailor P01"; Filename: "{app}\dot_tailor.exe"

[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Code: Integer;
begin
  Result := '';
  if not FileExists(ExpandConstant('{localappdata}\Dot Academy\Dot Tailor P01\shop.sqlite')) then exit;
  Result := 'Update stopped. Close Dot Tailor and check your disk space and shop profile. Setup must verify a backup before updating.';
  ExtractTemporaryFile('preflight.exe');
  if Exec(ExpandConstant('{tmp}\preflight.exe'), '', ExpandConstant('{tmp}'), SW_HIDE, ewWaitUntilTerminated, Code) then
    if Code = 0 then Result := '';
end;
