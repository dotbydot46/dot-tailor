[Setup]
AppId=DotAcademy.DotTailor.Offline
AppName=Dot Tailor Offline
AppVersion=0.8.10
AppPublisher=Dot Academy
DefaultDirName={localappdata}\Programs\Dot Tailor Offline
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=Dot-Tailor-Offline-Setup-0.8.10
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\dot_tailor.exe
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{autoprograms}\Dot Tailor Offline"; Filename: "{app}\dot_tailor.exe"
Name: "{autodesktop}\Dot Tailor Offline"; Filename: "{app}\dot_tailor.exe"
