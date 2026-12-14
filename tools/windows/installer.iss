; Copyright (C) 2026-2027 Dyne.org foundation
; Designed, written and maintained by Denis Roio <jaromil@dyne.org>
; SPDX-License-Identifier: GPL-3.0-or-later
#include ProductInclude

[Setup]
; The same AppId and scope are used for all upgrades.
AppId={{e990dbe5-91ec-4ef5-aa0d-7a7afd0457f3}
AppName={#ProductName}
AppVersion={#MyAppVersion}
AppPublisher={#ProductPublisher}
AppPublisherURL={#ProductHomepage}
VersionInfoCompany={#ProductPublisher}
VersionInfoProductName={#ProductName}
VersionInfoDescription={#ProductName} Setup
VersionInfoVersion={#ProductFixedVersion}
VersionInfoProductVersion={#ProductFixedVersion}
VersionInfoTextVersion={#MyAppVersion}
VersionInfoProductTextVersion={#MyAppVersion}
VersionInfoCopyright={#ProductCopyright}
DefaultDirName={localappdata}\Programs\{#ProductName}
DefaultGroupName={#ProductName}
UsePreviousGroup=no
DisableProgramGroupPage=yes
DisableWelcomePage=no
LicenseFile={#ProductLicenseFile}
UninstallDisplayName={#ProductName}
UninstallDisplayIcon={app}{#ProductBinSuffix}\{#ProductGuiExe}
PrivilegesRequired=lowest
ArchitecturesAllowed={#InnoArch}
ArchitecturesInstallIn64BitMode={#InnoArch}
WizardStyle=modern
SolidCompression=yes
OutputBaseFilename=ssh-desktop-windows-{#AssetArch}-setup

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; Retire launchers installed under the previous product name on upgrade.
Type: files; Name: "{userprograms}\sixel-desktop\sixel-desktop.lnk"; Check: FileExists(ExpandConstant('{app}\bin\sixel-desktop.exe'))
Type: dirifempty; Name: "{userprograms}\sixel-desktop"; Check: FileExists(ExpandConstant('{app}\bin\sixel-desktop.exe'))
Type: files; Name: "{userdesktop}\sixel-desktop.lnk"; Check: FileExists(ExpandConstant('{app}\bin\sixel-desktop.exe'))
Type: files; Name: "{app}\bin\sixel-desktop-gui.exe"
Type: files; Name: "{app}\bin\sixel-desktop.exe"

[Icons]
Name: "{group}\{#ProductName}"; Filename: "{app}{#ProductBinSuffix}\{#ProductGuiExe}"; WorkingDir: "{app}"
Name: "{userdesktop}\{#ProductName}"; Filename: "{app}{#ProductBinSuffix}\{#ProductGuiExe}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}{#ProductBinSuffix}\{#ProductGuiExe}"; Description: "{cm:LaunchProgram,{#ProductName}}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
