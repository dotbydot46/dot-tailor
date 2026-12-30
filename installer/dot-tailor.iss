[Setup]
AppId=DotAcademy.DotTailor.Pilot
AppName=Dot Tailor
AppVersion=0.8.2-pilot
AppPublisher=Dot Academy
DefaultDirName={localappdata}\Programs\Dot Tailor
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\build\installer
OutputBaseFilename=Dot-Tailor-Setup-0.8.2-pilot
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\dot_tailor.exe
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{autoprograms}\Dot Tailor"; Filename: "{app}\dot_tailor.exe"
Name: "{autodesktop}\Dot Tailor"; Filename: "{app}\dot_tailor.exe"
[Registry]
Root: HKCU; Subkey: "Software\Classes\com.dotbydot.dottailor"; ValueType: string; ValueData: "URL:Dot Tailor"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\com.dotbydot.dottailor"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKCU; Subkey: "Software\Classes\com.dotbydot.dottailor\shell\open\command"; ValueType: string; ValueData: """{app}\dot_tailor.exe"" ""%1"""
