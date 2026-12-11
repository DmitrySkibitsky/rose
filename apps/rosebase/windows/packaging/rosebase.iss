; Rosebase's Windows installer, built by tool/package-windows.ps1 with Inno Setup
; (docs/development.md#windows). Defines: Version, NumericVersion, Bundle, OutDir, OutName.

[Setup]
; Identifies the installed app to its next installer: never changes.
AppId={{6B1F0C2E-5C0B-4B57-9C55-3F0E7B8A41D9}
AppName=Rosebase
AppVersion={#Version}
AppVerName=Rosebase {#Version}
AppPublisher=Dmitry Skibitsky
AppPublisherURL=https://github.com/DmitrySkibitsky/rose
AppSupportURL=https://github.com/DmitrySkibitsky/rose/issues
VersionInfoVersion={#NumericVersion}
; For the signed-in user, without administrator rights.
PrivilegesRequired=lowest
DefaultDirName={autopf}\Rosebase
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\rosebase.exe
OutputDir={#OutDir}
OutputBaseFilename={#OutName}
Compression=lzma2/max
SolidCompression=yes

[InstallDelete]
; What an older version had and this one does not must not stay beside it.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#Bundle}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Icons]
Name: "{autoprograms}\Rosebase"; Filename: "{app}\rosebase.exe"
Name: "{autodesktop}\Rosebase"; Filename: "{app}\rosebase.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\rosebase.exe"; Description: "{cm:LaunchProgram,Rosebase}"; Flags: nowait postinstall skipifsilent
