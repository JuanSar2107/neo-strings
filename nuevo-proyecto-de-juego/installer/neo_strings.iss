; Instalador de Neo Strings para Windows (Inno Setup 6).
;
; Requisitos: exportar antes el juego a ..\..\build\windows\NeoStrings.exe
; (Godot: Proyecto > Exportar > Windows Desktop).
;
; Compilar:
;   "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\neo_strings.iss
; o abrir este archivo con Inno Setup y pulsar "Compile".
; Resultado: ..\..\build\web\downloads\NeoStrings_Setup.exe

#define AppName "Neo Strings"
#define AppVersion "1.0.0"
#define AppPublisher "Neo Strings"
#define AppExe "NeoStrings.exe"
#define BuildDir "..\..\build\windows"

[Setup]
; El AppId identifica el juego para actualizaciones y desinstalación: no cambiarlo.
AppId={{49E72546-48AB-4F4E-8934-BD4A2DE24C70}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Instala sin pedir permisos de administrador (en la carpeta del usuario),
; pero permite elegir "para todos los usuarios" si se quiere.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\..\build\web\downloads
OutputBaseFilename=NeoStrings_Setup
SetupIconFile=..\assets\sprites\icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
WizardSizePercent=110

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\LEEME.txt"; DestDir: "{app}"; Flags: ignoreversion isreadme

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Los récords y ajustes del jugador (en %APPDATA%\Godot\app_userdata\Neo Strings)
; se conservan al desinstalar, para no perder el progreso.
