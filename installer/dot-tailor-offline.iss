[Setup]
AppId=DotAcademy.DotTailor.P01
AppName=Dot Tailor P01
AppVersion=0.8.12
AppPublisher=Dot Academy
DefaultDirName={localappdata}\Programs\Dot Tailor P01
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=Dot-Tailor-P01-Setup-0.8.12
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\dot_tailor.exe
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{autoprograms}\Dot Tailor P01"; Filename: "{app}\dot_tailor.exe"
Name: "{autodesktop}\Dot Tailor P01"; Filename: "{app}\dot_tailor.exe"
