; Installateur Windows — HabitatRural (Inno Setup)
; Variables passées par la ligne de commande : /DAppVersion=1.0.0
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{C7F2A9B3-4D1E-4F5A-8B22-9E3D4C5A6B71} ; تم تغيير الـ ID
AppName=HabitatRural
AppVersion={#AppVersion}
AppPublisher=Ton Nom
DefaultDirName={autopf}\HabitatRural
DefaultGroupName=HabitatRural
OutputDir=..\installer_output
OutputBaseFilename=HabitatRural-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
WizardStyle=modern
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\habitat_rural.exe
; SetupIconFile=..\assets\app_icon.ico ; أزل التعليق إذا وضعت أيقونة

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "Créer un raccourci sur le Bureau"; Flags: checkedonce

[Files]
Source: "..\dist_windows\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\HabitatRural"; Filename: "{app}\habitat_rural.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\HabitatRural"; Filename: "{app}\habitat_rural.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\habitat_rural.exe"; Description: "Lancer HabitatRural"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; Les données (dans AppData) ne sont volontairement PAS supprimées.