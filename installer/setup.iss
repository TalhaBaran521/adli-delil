[Setup]
AppId=AdliDelilDesktop
AppName=Adli Delil
AppVersion=1.0
DefaultDirName={localappdata}\Programs\AdliDelil
DefaultGroupName=Adli Delil
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
DisableWelcomePage=no
WizardStyle=modern
OutputDir=..
OutputBaseFilename=Adli-Delil-Kurulum
Compression=lzma2/fast
UninstallDisplayIcon={app}\AdliDelil.exe
[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
[Files]
Source: "..\target\windows-build\payload\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{group}\Adli Delil"; Filename: "{app}\AdliDelil.exe"
Name: "{userdesktop}\Adli Delil"; Filename: "{app}\AdliDelil.exe"
[Run]
Filename: "{app}\AdliDelil.exe"; Description: "Adli Delil uygulamasını aç"; Flags: postinstall nowait skipifsilent
[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var Code: Integer;
begin
  if CurStep = ssPostInstall then begin
    WizardForm.StatusLabel.Caption := 'Yerel veritabanı ve personel hesapları hazırlanıyor...';
    if not Exec(ExpandConstant('{app}\AdliDelil.exe'), '/prepare', '', SW_HIDE, ewWaitUntilTerminated, Code) or (Code <> 0) then
      RaiseException('Yerel veritabanı hazırlanamadı.');
  end;
end;
