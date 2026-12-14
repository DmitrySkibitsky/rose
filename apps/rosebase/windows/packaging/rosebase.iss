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
; The app that updates itself is started again, silent as the installer is.
Filename: "{app}\rosebase.exe"; Flags: nowait; Check: IsUpdate

[Code]
const
  SYNCHRONIZE = $00100000;

function OpenProcess(DesiredAccess: DWORD; InheritHandle: BOOL; ProcessId: DWORD): THandle;
  external 'OpenProcess@kernel32.dll stdcall';
function WaitForSingleObject(Handle: THandle; Milliseconds: DWORD): DWORD;
  external 'WaitForSingleObject@kernel32.dll stdcall';
function CloseHandle(Handle: THandle): BOOL;
  external 'CloseHandle@kernel32.dll stdcall';

{ /WAITPID=<id>: the app that started the installer to update itself
  (docs/architecture/006-app-family.md#updates). }
function IsUpdate(): Boolean;
begin
  Result := StrToIntDef(ExpandConstant('{param:waitpid|0}'), 0) <> 0;
end;

{ The app's files can be replaced only once it has exited; it closes as soon
  as it has started the installer. }
function InitializeSetup(): Boolean;
var
  Process: THandle;
begin
  if IsUpdate() then
  begin
    Process := OpenProcess(SYNCHRONIZE, False, StrToIntDef(ExpandConstant('{param:waitpid|0}'), 0));
    if Process <> 0 then
    begin
      WaitForSingleObject(Process, 60000);
      CloseHandle(Process);
    end;
  end;
  Result := True;
end;
