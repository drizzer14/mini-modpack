; 14th_ua's Mini Modpack - Windows installer (Inno Setup 6.x)
;
; What it does, one double-click:
;   1. Detects the World of Tanks install folder (registry + common paths), lets
;      the user confirm/override it, and validates it (version.xml present).
;   2. Resolves the client version (e.g. 2.4.1.0) and targets mods\<version>\.
;   3. Lets the user pick which of the seven bundled mods to install.
;   4. For each selected mod, removes any older build of that SAME mod already
;      in mods\<version>\ (so a re-install never double-loads two versions),
;      then installs the fresh .wotmod.
;   5. Spotting Calculator only: its settings-panel dependencies (OpenWG
;      GameFace, Aslain ModMenu, ModsList API) ride along as a sub-component,
;      each copied ONLY when no same-or-newer copy of it is already present
;      (older copies are then deleted -- same policy as Spotting Calculator's
;      own installer) and never removed on uninstall (other mods share them).
;      14th_ua HP hard-requires OpenWG GameFace, so the same OpenWG copy (same
;      version-aware rule) also
;      rides along whenever 14th_ua HP is selected. The other five mods are
;      dependency-free.
;   6. On leaving the folder page, checks GitHub for a newer modpack release and
;      offers to download, SHA-256-verify and run its installer (same updater as
;      Garage Progress Bar's).
;
; Build:  see installer\build_installer.ps1  (needs Inno Setup's ISCC + the
;         payload staged by build\gather_payload.py).

#define AppVer "1.8.1"
; Used by the GitHub update check (see [Code]): the Atom feed + release-asset URLs
; are built from these, and SetupBaseName must match this .exe's filename convention.
#define RepoOwner     "drizzer14"
#define RepoName      "mini-modpack"
#define SetupBaseName "14th_ua-MiniModpack-Setup"
#define SupportedClientVersion "2.4.2.2"
#include "..\payload\payload.iss"

[Setup]
UninstallFilesDir={localappdata}\14th_ua-MiniModpack\uninstall
AppId={{6C9F2E7A-4B1D-4E63-9A2C-3F8D5B7C1A02}
AppName=14th_ua's Mini Modpack
AppVersion={#AppVer}
AppPublisher=14th_ua
DefaultDirName={code:DetectWotRoot}
DisableProgramGroupPage=yes
DisableReadyPage=no
DirExistsWarning=no
AppendDefaultDirName=no
UsePreviousAppDir=no
OutputDir=..\dist
OutputBaseFilename={#SetupBaseName}-{#AppVer}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayName=14th_ua's Mini Modpack (WoT mods)

[Types]
Name: "full"; Description: "All mods (recommended)"
Name: "custom"; Description: "Choose mods"; Flags: iscustom

[Components]
Name: "hint"; Description: "14th_ua's Hint Silencer"; Types: full custom
Name: "classicons"; Description: "Class Icons Recolor"; Types: full custom
Name: "reticle"; Description: "Neutral Reticle"; Types: full custom
Name: "rename"; Description: "UA Vehicle Rename"; Types: full custom
Name: "spotting"; Description: "Spotting Calculator"; Types: full custom
Name: "spotting\deps"; Description: "Settings-panel dependencies: Aslain ModMenu, ModsList API, OpenWG GameFace (each skipped if already installed)"; Types: full custom
Name: "teamhp"; Description: "14th_ua HP (team HP bar; also installs OpenWG GameFace if missing)"; Types: full custom
Name: "shellcaliber"; Description: "Shell Caliber (ammo tooltip title shows the shell's own name, with caliber)"; Types: full custom

[Files]
Source: "..\payload\{#HintSilencerWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: hint
Source: "..\payload\{#ClassIconsWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: classicons
Source: "..\payload\{#NeutralReticleWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: reticle
Source: "..\payload\{#UaRenameWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: rename
Source: "..\payload\{#SpottingWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: spotting
Source: "..\payload\{#TeamHpWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: teamhp
Source: "..\payload\{#ShellCaliberWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion; Components: shellcaliber
; Vendor deps: copied only when no same-or-newer copy is installed (older
; copies are then deleted), never uninstalled (other mods share them) --
; mirrors spotting_calculator's own installer. OpenWG also serves 14th_ua HP
; (hard dependency). The licence line precedes the OpenWG .wotmod: Checks run
; per entry, so after that copy NeedVendor would turn False for it.
Source: "..\payload\vendor\openwg-gameface-LICENSE.txt"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion uninsneveruninstall; Components: spotting\deps or teamhp; Check: NeedVendor('{#OpenWgWotmod}')
Source: "..\payload\vendor\{#OpenWgWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion uninsneveruninstall; Components: spotting\deps or teamhp; Check: NeedVendor('{#OpenWgWotmod}'); AfterInstall: PurgeOlderVendor('{#OpenWgWotmod}')
Source: "..\payload\vendor\{#ModMenuWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion uninsneveruninstall; Components: spotting\deps; Check: NeedVendor('{#ModMenuWotmod}'); AfterInstall: PurgeOlderVendor('{#ModMenuWotmod}')
Source: "..\payload\vendor\{#ModsListWotmod}"; DestDir: "{code:GetModsVersionDir}"; Flags: ignoreversion uninsneveruninstall; Components: spotting\deps; Check: NeedVendor('{#ModsListWotmod}'); AfterInstall: PurgeOlderVendor('{#ModsListWotmod}')

[Messages]
; Repurpose the "Select Destination Location" page for picking the WoT root.
SelectDirLabel3=Setup will install the selected mods into the [name] mods folder of the World of Tanks installation below.
SelectDirBrowseLabel=Confirm your World of Tanks installation folder (the one containing version.xml). To continue, click Next. To choose a different folder, click Browse.

[Code]
var
  GVersion: string;          { resolved game version, e.g. 2.4.1.0 }
  GUpdateChecked: Boolean;   { the GitHub update check has run once this session }
  GRelaunching: Boolean;     { a newer installer was launched; suppress cancel prompt }
  DownloadPage: TDownloadWizardPage;

{ ---- WoT root / version detection (same shape as Garage Progress Bar's) --- }

function IsWotRoot(Path: string): Boolean;
begin
  Path := RemoveBackslashUnlessRoot(Path);
  Result := (Path <> '') and
            (FileExists(Path + '\version.xml') or
             FileExists(Path + '\WorldOfTanks.exe'));
end;

{ Parse "<version> v.2.4.1.0 #930 </version>" -> "2.4.1.0" }
function ReadGameVersion(Root: string): string;
var
  S: AnsiString;
  ver: string;
  p, i: Integer;
begin
  Result := '';
  if not LoadStringFromFile(Root + '\version.xml', S) then
    Exit;
  p := Pos('v.', S);
  if p = 0 then
    Exit;
  i := p + 2;
  ver := '';
  while (i <= Length(S)) and (((S[i] >= '0') and (S[i] <= '9')) or (S[i] = '.')) do
  begin
    ver := ver + S[i];
    Inc(i);
  end;
  while (Length(ver) > 0) and (ver[Length(ver)] = '.') do
    ver := Copy(ver, 1, Length(ver) - 1);
  Result := ver;
end;

{ Best-effort: scan an Uninstall hive for a "World of Tanks" entry. }
function ScanUninstall(RootKey: Integer; SubPath: string): string;
var
  Names: TArrayOfString;
  i: Integer;
  dn, loc: string;
begin
  Result := '';
  if not RegGetSubkeyNames(RootKey, SubPath, Names) then
    Exit;
  for i := 0 to GetArrayLength(Names) - 1 do
  begin
    if RegQueryStringValue(RootKey, SubPath + '\' + Names[i], 'DisplayName', dn) then
    begin
      if Pos('World of Tanks', dn) > 0 then
      begin
        if RegQueryStringValue(RootKey, SubPath + '\' + Names[i], 'InstallLocation', loc) then
        begin
          if IsWotRoot(loc) then
          begin
            Result := RemoveBackslashUnlessRoot(loc);
            Exit;
          end;
        end;
      end;
    end;
  end;
end;

function DetectFromRegistry(): string;
begin
  Result := ScanUninstall(HKLM, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
  if Result = '' then
    Result := ScanUninstall(HKLM, 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall');
  if Result = '' then
    Result := ScanUninstall(HKCU, 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall');
end;

function DetectFromCommonPaths(): string;
var
  cands: TArrayOfString;
  i: Integer;
begin
  Result := '';
  SetArrayLength(cands, 6);
  cands[0] := 'C:\Games\World_of_Tanks_EU';
  cands[1] := 'D:\Games\World_of_Tanks_EU';
  cands[2] := 'C:\Games\World_of_Tanks';
  cands[3] := 'D:\Games\World_of_Tanks';
  cands[4] := ExpandConstant('{autopf}\World_of_Tanks_EU');
  cands[5] := ExpandConstant('{autopf}\World_of_Tanks');
  for i := 0 to GetArrayLength(cands) - 1 do
    if IsWotRoot(cands[i]) then
    begin
      Result := cands[i];
      Exit;
    end;
end;

{ DefaultDirName callback. }
function DetectWotRoot(Param: string): string;
begin
  Result := DetectFromRegistry();
  if Result = '' then
    Result := DetectFromCommonPaths();
  if Result = '' then
    Result := 'C:\Games\World_of_Tanks_EU';  { harmless default; user confirms on the dir page }
end;

{ mods\<version> under the user-confirmed WoT root (the chosen app dir). }
function GetModsVersionDir(Param: string): string;
begin
  Result := ExpandConstant('{app}') + '\mods\' + GVersion;
end;

{ ---- vendor dependencies: version-aware presence ------------------------- }
{ Shared verbatim by every 14th_ua installer. A bundled vendor .wotmod
  '<id>_<version>.wotmod' is skipped only when a copy of the SAME package id at
  the same or a newer version already sits under mods\<version>\ (recursive). An
  older copy does not count (it may be dead on this client): the bundled build
  is installed and the older copies of that id are deleted. The exact-id match
  keeps it narrow, e.g. a leftover izeberg settings-API build never satisfies
  aslain.modmenu. }

{ Compare dotted numeric versions part by part as integers, so Aslain's
  zero-padded 2.1.04 equals 2.1.4. Negative, zero or positive like CompareText. }
function CompareDottedVer(A, B: string): Integer;
var
  p: Integer;
  PartA, PartB: string;
begin
  Result := 0;
  while (Result = 0) and ((A <> '') or (B <> '')) do
  begin
    p := Pos('.', A);
    if p = 0 then
      p := Length(A) + 1;
    PartA := Copy(A, 1, p - 1);
    Delete(A, 1, p);
    p := Pos('.', B);
    if p = 0 then
      p := Length(B) + 1;
    PartB := Copy(B, 1, p - 1);
    Delete(B, 1, p);
    Result := StrToIntDef(PartA, 0) - StrToIntDef(PartB, 0);
  end;
end;

{ Package id of a '<id>_<version>.wotmod' file name: the text before the last '_'. }
function WotmodId(FileName: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Length(FileName) downto 1 do
    if FileName[i] = '_' then
    begin
      Result := Copy(FileName, 1, i - 1);
      Exit;
    end;
end;

{ Version of FileName when it is exactly Id + '_' + dotted digits + '.wotmod',
  else ''. Anything else (another id, a suffix, a non-numeric part) is ignored. }
function WotmodVer(FileName, Id: string): string;
var
  i: Integer;
begin
  Result := '';
  if Length(FileName) < Length(Id) + 9 then
    Exit;
  if CompareText(Copy(FileName, 1, Length(Id) + 1), Id + '_') <> 0 then
    Exit;
  if CompareText(Copy(FileName, Length(FileName) - 6, 7), '.wotmod') <> 0 then
    Exit;
  Result := Copy(FileName, Length(Id) + 2, Length(FileName) - Length(Id) - 8);
  if (Result[1] < '0') or (Result[1] > '9') then
  begin
    Result := '';
    Exit;
  end;
  for i := 1 to Length(Result) do
    if not (((Result[i] >= '0') and (Result[i] <= '9')) or (Result[i] = '.')) then
    begin
      Result := '';
      Exit;
    end;
end;

{ Highest version of package Id found under Dir (recursive), '' when none. }
function MaxWotmodVerIn(Dir, Id: string): string;
var
  FR: TFindRec;
  v: string;
begin
  Result := '';
  if FindFirst(Dir + '\*', FR) then
  begin
    try
      repeat
        if (FR.Name <> '.') and (FR.Name <> '..') then
        begin
          if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
            v := MaxWotmodVerIn(Dir + '\' + FR.Name, Id)
          else
            v := WotmodVer(FR.Name, Id);
          if (v <> '') and ((Result = '') or (CompareDottedVer(v, Result) > 0)) then
            Result := v;
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
  end;
end;

{ [Files] Check: True unless Bundled's package id is already installed at
  Bundled's version or newer. }
function NeedVendor(Bundled: string): Boolean;
var
  Id, Have: string;
begin
  Id := WotmodId(Bundled);
  Have := MaxWotmodVerIn(GetModsVersionDir(''), Id);
  Result := (Have = '') or (CompareDottedVer(Have, WotmodVer(Bundled, Id)) < 0);
  if Result then
    Log('Vendor ' + Id + ': found "' + Have + '", installing bundled ' + Bundled)
  else
    Log('Vendor ' + Id + ': ' + Have + ' already installed, skipping bundled ' + Bundled);
end;

{ Delete every Id copy older than Ver under Dir (recursive). }
procedure PurgeOlderWotmodsIn(Dir, Id, Ver: string);
var
  FR: TFindRec;
  v: string;
begin
  if FindFirst(Dir + '\*', FR) then
  begin
    try
      repeat
        if (FR.Name <> '.') and (FR.Name <> '..') then
        begin
          if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
            PurgeOlderWotmodsIn(Dir + '\' + FR.Name, Id, Ver)
          else
          begin
            v := WotmodVer(FR.Name, Id);
            if (v <> '') and (CompareDottedVer(v, Ver) < 0) then
            begin
              if DeleteFile(Dir + '\' + FR.Name) then
                Log('Removed outdated ' + Dir + '\' + FR.Name)
              else
                Log('Could not remove outdated ' + Dir + '\' + FR.Name);
            end;
          end;
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
  end;
end;

{ [Files] AfterInstall: once the bundled build is in, drop the older copies. }
procedure PurgeOlderVendor(Bundled: string);
var
  Id: string;
begin
  Id := WotmodId(Bundled);
  PurgeOlderWotmodsIn(GetModsVersionDir(''), Id, WotmodVer(Bundled, Id));
end;

{ ---- WoT-running guard (file locks) -------------------------------------- }

function IsWotRunning(): Boolean;
var
  rc: Integer;
  tmp: string;
  content: AnsiString;
begin
  Result := False;
  tmp := ExpandConstant('{tmp}\wot_tasklist.txt');
  if Exec(ExpandConstant('{cmd}'),
          '/C tasklist /FI "IMAGENAME eq WorldOfTanks.exe" /NH > "' + tmp + '"',
          '', SW_HIDE, ewWaitUntilTerminated, rc) then
  begin
    if LoadStringFromFile(tmp, content) then
      Result := Pos('WorldOfTanks.exe', content) > 0;
  end;
end;

{ ---- GitHub update check (ported from Garage Progress Bar's) ------------- }

{ Case-insensitive test for a command-line switch (e.g. /SKIPUPDATECHECK). }
function HasCmdParam(const P: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if CompareText(ParamStr(i), P) = 0 then
    begin
      Result := True;
      Exit;
    end;
end;

{ Pull the newest release tag from a GitHub releases.atom feed -> "1.8.1".
  The first /releases/tag/ link in the feed is the latest release. }
function ParseAtomTag(S: AnsiString): string;
var
  p, i: Integer;
  v: string;
begin
  Result := '';
  p := Pos('/releases/tag/', S);
  if p = 0 then
    Exit;
  i := p + Length('/releases/tag/');
  if (i <= Length(S)) and ((S[i] = 'v') or (S[i] = 'V')) then
    Inc(i);
  v := '';
  while (i <= Length(S)) and (((S[i] >= '0') and (S[i] <= '9')) or (S[i] = '.')) do
  begin
    v := v + S[i];
    Inc(i);
  end;
  while (Length(v) > 0) and (v[Length(v)] = '.') do
    v := Copy(v, 1, Length(v) - 1);
  Result := v;
end;

{ Best-effort latest release version from the repo's Atom feed, or '' on failure.
  The Atom feed needs no API token or User-Agent (unlike api.github.com). }
function FetchLatestTag(): string;
var
  S: AnsiString;
begin
  Result := '';
  try
    DownloadTemporaryFile(
      'https://github.com/{#RepoOwner}/{#RepoName}/releases.atom',
      'modpack_releases.atom', '', nil);
    if LoadStringFromFile(ExpandConstant('{tmp}\modpack_releases.atom'), S) then
      Result := ParseAtomTag(S);
  except
    Result := '';  { offline / feed changed / parse failed -> stay silent }
  end;
end;

{ Download <Url>.sha256 (a plain hex digest, optionally "sha256sum"-style "<hex>  name")
  and compare it against the already-downloaded FileName's actual SHA-256. False if the
  hash file is missing, unreadable, or doesn't match -- never runs an unverified binary. }
function VerifyDownloadedSha256(Url, FileName: string): Boolean;
var
  hashFile, expected, actual: string;
  hashText: AnsiString;
  sp: Integer;
begin
  Result := False;
  hashFile := FileName + '.sha256';
  DownloadPage.Clear;
  DownloadPage.Add(Url + '.sha256', hashFile, '');
  DownloadPage.Show;
  try
    try
      DownloadPage.Download;
    except
      Exit;  { no .sha256 published for this asset -> refuse to run it }
    end;
  finally
    DownloadPage.Hide;
  end;
  if not LoadStringFromFile(ExpandConstant('{tmp}\' + hashFile), hashText) then
    Exit;
  expected := Trim(String(hashText));
  sp := Pos(' ', expected);
  if sp > 0 then
    expected := Copy(expected, 1, sp - 1);  { "sha256sum" format: "<hex>  filename" }
  actual := GetSHA256OfFile(ExpandConstant('{tmp}\' + FileName));
  Result := (expected <> '') and (actual <> '') and (CompareText(expected, actual) = 0);
end;

{ Download the given installer asset into the temp dir, verify it against the pinned
  <asset>.sha256 published on the release, and launch it. True on ok. }
function DownloadAndRun(Url, FileName: string): Boolean;
var
  rc: Integer;
begin
  Result := False;
  DownloadPage.Clear;
  DownloadPage.Add(Url, FileName, '');
  DownloadPage.Show;
  try
    try
      DownloadPage.Download;
      Result := True;
    except
      Result := False;
    end;
  finally
    DownloadPage.Hide;
  end;
  if not Result then
    Exit;
  if not VerifyDownloadedSha256(Url, FileName) then
  begin
    Result := False;
    MsgBox('Could not verify the downloaded update''s checksum (missing or mismatched ' +
           '.sha256 on the release). Refusing to run it for your safety.'#13#10#13#10 +
           'Opening the release page so you can download and verify it manually.',
           mbError, MB_OK);
    ShellExec('open',
      'https://github.com/{#RepoOwner}/{#RepoName}/releases/latest', '', '',
      SW_SHOWNORMAL, ewNoWait, rc);
    Exit;
  end;
  Result := Exec(ExpandConstant('{tmp}\' + FileName), '', '',
                 SW_SHOWNORMAL, ewNoWait, rc);
end;

{ If GitHub has a release newer than this installer, offer to fetch and run it.
  Returns True when a newer installer was launched (caller should close). }
function MaybeOfferUpdate(): Boolean;
var
  latest, assetName, assetUrl: string;
begin
  Result := False;
  if HasCmdParam('/SKIPUPDATECHECK') then
    Exit;

  latest := FetchLatestTag();
  if latest = '' then
    Exit;

  if CompareDottedVer(latest, '{#AppVer}') <= 0 then
    Exit;  { already current }

  if MsgBox('A newer version of 14th_ua''s Mini Modpack is available.'#13#10#13#10 +
            'Latest available: ' + latest + #13#10 +
            'This installer: {#AppVer}'#13#10#13#10 +
            'Download and run the latest installer now?',
            mbConfirmation, MB_YESNO) <> IDYES then
    Exit;

  assetName := '{#SetupBaseName}-' + latest + '.exe';
  assetUrl := 'https://github.com/{#RepoOwner}/{#RepoName}/releases/download/v' +
              latest + '/' + assetName;
  if DownloadAndRun(assetUrl, assetName) then
    Result := True
  else
    MsgBox('Could not download the new installer automatically.'#13#10 +
           'You can get it manually from:'#13#10 +
           'https://github.com/{#RepoOwner}/{#RepoName}/releases/latest'#13#10#13#10 +
           'Setup will continue with the bundled version.',
           mbInformation, MB_OK);
end;

{ ---- wizard flow --------------------------------------------------------- }

procedure InitializeWizard();
begin
  { Pre-create the download page reused by the self-update flow. }
  DownloadPage := CreateDownloadPage('Checking for updates',
    'Downloading the latest installer from GitHub...', nil);
end;

{ Don't show the "Exit Setup?" confirmation when we close to launch the newer one. }
procedure CancelButtonClick(CurPageID: Integer; var Cancel, Confirm: Boolean);
begin
  if GRelaunching then
    Confirm := False;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = wpSelectDir then
  begin
    if not IsWotRoot(ExpandConstant('{app}')) then
    begin
      MsgBox('That folder does not look like a World of Tanks installation ' +
             '(no version.xml found). Please choose your WoT install folder ' +
             '(for example C:\Games\World_of_Tanks_EU).', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    GVersion := ReadGameVersion(ExpandConstant('{app}'));
    if GVersion = '' then
    begin
      MsgBox('Could not read the client version from version.xml in that ' +
             'folder. Please make sure it is your World of Tanks install folder.',
             mbError, MB_OK);
      Result := False;
      Exit;
    end;
    { The WoT folder is confirmed. Check GitHub once; if a newer modpack installer
      exists, fetch and launch it, then close this wizard. Best-effort -- silent
      when offline / current. Runs before the client-version warning: a newer
      modpack is the usual fix for a client mismatch. }
    if not GUpdateChecked then
    begin
      GUpdateChecked := True;
      if MaybeOfferUpdate() then
      begin
        GRelaunching := True;
        Result := False;
        WizardForm.Close;
        Exit;
      end;
    end;
    if GVersion <> '{#SupportedClientVersion}' then
    begin
      if MsgBox('This modpack was built and tested for World of Tanks ' +
                'client {#SupportedClientVersion}, but this installation ' +
                'reports client ' + GVersion + '. The bundled mods may ' +
                'not load, or may misbehave, on a different client.' + #13#10#13#10 +
                'Continue anyway?', mbConfirmation, MB_YESNO) = IDNO then
      begin
        Result := False;
        Exit;
      end;
    end;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if IsWotRunning() then
    Result := 'World of Tanks is currently running. Please close the game ' +
              'completely (exit the launcher too), then run this installer again.';
end;

{ Remove any older VERSIONED .wotmod of the given package-id prefix from
  mods\<version>\, so a re-install (or a version bump) never leaves two
  copies of the same mod loaded side by side. Only runs for a component the
  user actually selected. A plain wildcard on "<IdPrefix>_*.wotmod" would
  also sweep up an unrelated "<IdPrefix>_debug.wotmod" dev build, so only
  delete a match whose suffix starts with a digit (a version number). }
procedure CleanStalePackage(IdPrefix: string);
var
  Dir: string;
  FindRec: TFindRec;
  Rest: string;
begin
  Dir := GetModsVersionDir('');
  if FindFirst(Dir + '\' + IdPrefix + '_*.wotmod', FindRec) then
  begin
    try
      repeat
        Rest := Copy(FindRec.Name, Length(IdPrefix) + 2, MaxInt);
        if (Rest <> '') and (Rest[1] >= '0') and (Rest[1] <= '9') then
          DeleteFile(Dir + '\' + FindRec.Name);
      until not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
  begin
    if WizardIsComponentSelected('hint') then
      CleanStalePackage('{#HintSilencerIdPrefix}');
    if WizardIsComponentSelected('classicons') then
      CleanStalePackage('{#ClassIconsIdPrefix}');
    if WizardIsComponentSelected('reticle') then
      CleanStalePackage('{#NeutralReticleIdPrefix}');
    if WizardIsComponentSelected('rename') then
      CleanStalePackage('{#UaRenameIdPrefix}');
    if WizardIsComponentSelected('spotting') then
      CleanStalePackage('{#SpottingIdPrefix}');
    if WizardIsComponentSelected('teamhp') then
      CleanStalePackage('{#TeamHpIdPrefix}');
    if WizardIsComponentSelected('shellcaliber') then
      CleanStalePackage('{#ShellCaliberIdPrefix}');
  end;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpReady then
  begin
    { Remind the user to fully restart the client. }
    WizardForm.ReadyMemo.Lines.Add(#13#10 +
      'After installing, fully restart World of Tanks to load the mods.');

    { Per-mod notes/disclaimers, shown only for a component the user
      actually selected -- see README.md "Notes & disclaimers". }
    if WizardIsComponentSelected('classicons') or WizardIsComponentSelected('reticle') then
      WizardForm.ReadyMemo.Lines.Add(#13#10 +
        'Class Icons Recolor / Neutral Reticle are derived from Wargaming ' +
        'client assets (not endorsed by Wargaming) and replace those stock ' +
        'files wholesale, so they conflict with any other mod overriding ' +
        'the same files.');
    if WizardIsComponentSelected('rename') then
      WizardForm.ReadyMemo.Lines.Add(#13#10 +
        'UA Vehicle Rename renames vehicles to community Ukrainian names; ' +
        'some default names include mature language by design.');
    if WizardIsComponentSelected('spotting') then
      WizardForm.ReadyMemo.Lines.Add(#13#10 +
        'Spotting Calculator''s settings panel needs Aslain ModMenu, ' +
        'ModsList API and OpenWG GameFace (bundled; each installed only if ' +
        'missing or outdated); its minimap rings work without them. Fair Play: it uses ' +
        'only your own vehicle data and values you enter.');
    if WizardIsComponentSelected('teamhp') then
      WizardForm.ReadyMemo.Lines.Add(#13#10 +
        '14th_ua HP needs OpenWG GameFace (bundled; installed only if ' +
        'missing or outdated). During a battle it sets the game option "Show vehicle HP ' +
        'in players panel" to Never and restores your setting afterwards. ' +
        'Fair Play note: its red "one-shot" band uses only your loaded ' +
        'shell''s damage and the HP the players panel already shows. ' +
        'Contains a font derived from Wargaming client assets (not endorsed ' +
        'by Wargaming).');
  end;
end;
