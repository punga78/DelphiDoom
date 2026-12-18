{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the checksums of the pure paks         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_FOpenFileRead references, FS_LoadedPak*, FS_ReferencedPak*,             }
{  FS_FileIsInPAK) and md4.c (Com_BlockChecksumKey). Copyright (C) 1999-2005   }
{  Id Software, Inc. This unit is derived from the Quake III Arena source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.PakChecksums;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the checksums are 32 bit words that the C prints as signed numbers.

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Search.Intf,
  DelphiDoom.Wad.GameSearchFilter.Intf,
  DelphiDoom.Q3Host.Pak.Intf;

type
  /// <summary>
  ///   IQ3PakChecksums on the paks of the file system of Framework\Formati\Wad: the order is the search order of the file
  ///   system, the checksum of a pak is the one of LoadZipFile (MD4 of the CRC-32 of its files) and the one with the
  ///   feed (Com_BlockChecksumKey) is made on demand, so a new feed needs no restart of the file system. What the C
  ///   keeps in the pak (<c>referenced</c>) is kept here by the name of its file. Differences: none known; the
  ///   random number of fs_fakeChkSum comes from the program (ARandom, never 0)
  /// </summary>
  TQ3PakChecksums = class(TInterfacedObject, IQ3PakChecksums)
  strict private
    const
      // BIG_INFO_STRING
      INFO_LIMIT = 8192;
    var
      FInspector: IGameFileSystemInspector;
      FBaseGame: string;
      FDemoExtension: string;
      FFilter: IGameSearchFilter;
      FRandom: TFunc<Integer>;
      FFeed: Integer;
      FFakeChecksum: Integer;
      FReferences: TDictionary<string, Integer>;
    class procedure Append(var AInfo: AnsiString; const AText: AnsiString); static;
    class function EndsWith(const AName, ASuffix: AnsiString): Boolean; static;
    class function PakGameName(const APack: IGamePack): string; static;
    class function PakBaseName(const APack: IGamePack): string; static;
    class function PakKey(const APack: IGamePack): string; static;
    class function NumberText(AValue: Integer): AnsiString; static;
    function PureChecksumOf(const APack: IGamePack): Integer;
    function ReferencesOf(const APack: IGamePack): Integer;
    function IsGeneralReference(const AName: AnsiString): Boolean;
    function IsConfigurationFile(const AName: AnsiString): Boolean;
    function FindPack(const AName: AnsiString): IGamePack;
    function GetChecksumFeed: Integer;
  public
    /// <summary>
    ///   AInspector gives the paks in search order; ABaseGame is BASEGAME ("baseoa"), ADemoExtension the extension of
    ///   the demos of the protocol (".dm_68"), ARandom the source of fs_fakeChkSum (a value that is never 0)
    /// </summary>
    constructor Create(const AInspector: IGameFileSystemInspector; const ABaseGame, ADemoExtension: string;
      const ARandom: TFunc<Integer>);
    destructor Destroy; override;
    /// <summary>The extension of the demos of the protocol that runs (known after the paks): a demo is no data</summary>
    property DemoExtension: string read FDemoExtension write FDemoExtension;
    /// <summary>
    ///   The rule of a pure client (nil: none): a pak that it leaves out is not asked for a file (FS_PakIsPure in
    ///   FS_FileIsInPAK and in the references)
    /// </summary>
    property Filter: IGameSearchFilter read FFilter write FFilter;
    /// <summary>IQ3PakChecksums.SetChecksumFeed: a feed that is new forgets the references</summary>
    procedure SetChecksumFeed(AFeed: Integer);
    /// <summary>IQ3PakChecksums.ClearReferences</summary>
    procedure ClearReferences(AFlags: Integer);
    /// <summary>IQ3PakChecksums.NoteFileRead</summary>
    procedure NoteFileRead(const AName: AnsiString; const APack: IGamePack);
    /// <summary>IQ3PakChecksums.Touch</summary>
    function Touch(const AName: AnsiString): Boolean;
    /// <summary>IQ3PakChecksums.LoadedChecksums</summary>
    function LoadedChecksums: AnsiString;
    /// <summary>IQ3PakChecksums.LoadedNames</summary>
    function LoadedNames: AnsiString;
    /// <summary>IQ3PakChecksums.LoadedPureChecksums</summary>
    function LoadedPureChecksums: AnsiString;
    /// <summary>IQ3PakChecksums.ReferencedChecksums</summary>
    function ReferencedChecksums: AnsiString;
    /// <summary>IQ3PakChecksums.ReferencedNames</summary>
    function ReferencedNames: AnsiString;
    /// <summary>IQ3PakChecksums.ReferencedPureChecksums</summary>
    function ReferencedPureChecksums: AnsiString;
    /// <summary>IQ3PakChecksums.FileIsInPak</summary>
    function FileIsInPak(const AName: AnsiString; out APureChecksum: Integer): Boolean;
  end;

implementation

uses
  System.StrUtils, DelphiDoom.Q3Host.PureClientPaks, DelphiDoom.IdLib.Hashing.Md4, DelphiDoom.IdLib.Hashing.Types;

constructor TQ3PakChecksums.Create(const AInspector: IGameFileSystemInspector; const ABaseGame, ADemoExtension: string;
  const ARandom: TFunc<Integer>);
begin
  inherited Create;
  FInspector := AInspector;
  FBaseGame := ABaseGame;
  FDemoExtension := ADemoExtension;
  FRandom := ARandom;
  FReferences := TDictionary<string, Integer>.Create;
end;

destructor TQ3PakChecksums.Destroy;
begin
  FReferences.Free;
  inherited Destroy;
end;

// Q_strcat: what does not fit is cut
class procedure TQ3PakChecksums.Append(var AInfo: AnsiString; const AText: AnsiString);
begin
  AInfo := Copy(AInfo + AText, 1, INFO_LIMIT - 1);
end;

class function TQ3PakChecksums.EndsWith(const AName, ASuffix: AnsiString): Boolean;
begin
  Result := (Length(AName) >= Length(ASuffix)) and
    SameText(string(Copy(AName, Length(AName) - Length(ASuffix) + 1, Length(ASuffix))), string(ASuffix));
end;

// pak->pakGamename: the folder that holds the file
class function TQ3PakChecksums.PakGameName(const APack: IGamePack): string;
begin
  Result := ExtractFileName(ExtractFileDir(APack.FileName));
end;

// pak->pakBasename: the name of the file without ".pk3"
class function TQ3PakChecksums.PakBaseName(const APack: IGamePack): string;
begin
  Result := ExtractFileName(APack.FileName);
  if (Length(Result) > 4) and SameText(Copy(Result, Length(Result) - 3, 4), '.pk3') then
    Result := Copy(Result, 1, Length(Result) - 4);
end;

class function TQ3PakChecksums.PakKey(const APack: IGamePack): string;
begin
  Result := LowerCase(APack.FileName);
end;

// va("%i ", value): the C prints the 32 bit word as a signed number
class function TQ3PakChecksums.NumberText(AValue: Integer): AnsiString;
begin
  Result := AnsiString(IntToStr(AValue) + ' ');
end;

// Com_BlockChecksumKey over the CRC-32 values of the pak: the key first, as four bytes
function TQ3PakChecksums.PureChecksumOf(const APack: IGamePack): Integer;
var
  LCrcs: IGamePackHeaderCrcs;
  LValues: TArray<Cardinal>;
  LMd4: TIdMd4;
  LKey: Integer;
begin
  LValues := nil;
  if Supports(APack, IGamePackHeaderCrcs, LCrcs) then
    LValues := LCrcs.HeaderCrcs;
  LKey := FFeed;
  LMd4 := TIdMd4.Create;
  try
    LMd4.Update(LKey, SizeOf(LKey));
    if Length(LValues) > 0 then
      LMd4.Update(LValues[0], 4 * Length(LValues));
    Result := Integer(TIdDigests.FoldToCardinal(LMd4.Final));
  finally
    LMd4.Free;
  end;
end;

function TQ3PakChecksums.ReferencesOf(const APack: IGamePack): Integer;
begin
  if not FReferences.TryGetValue(PakKey(APack), Result) then
    Result := 0;
end;

// the files that every pak has (shaders, scripts, menus, level shots) do not make a pak referenced
function TQ3PakChecksums.IsGeneralReference(const AName: AnsiString): Boolean;
begin
  Result := not (EndsWith(AName, '.shader') or EndsWith(AName, '.txt') or EndsWith(AName, '.cfg') or
    EndsWith(AName, '.config') or (Pos(AnsiString('levelshots'), AName) > 0) or EndsWith(AName, '.bot') or
    EndsWith(AName, '.arena') or EndsWith(AName, '.menu'));
end;

// the files of a folder that a pure client may read
function TQ3PakChecksums.IsConfigurationFile(const AName: AnsiString): Boolean;
begin
  Result := TQ3PureClientPaks.IsConfigurationFile(string(AName), FDemoExtension);
end;

function TQ3PakChecksums.FindPack(const AName: AnsiString): IGamePack;
var
  LPack: IGamePack;
begin
  Result := nil;
  // a name may not back up the path
  if (Pos(AnsiString('..'), AName) > 0) or (Pos(AnsiString('::'), AName) > 0) then
    Exit;
  for LPack in FInspector.Packs do
    if (not Assigned(FFilter) or FFilter.AllowsPack(LPack)) and (LPack.FindEntry(string(AName)) >= 0) then
      Exit(LPack);
end;

function TQ3PakChecksums.GetChecksumFeed: Integer;
begin
  Result := FFeed;
end;

procedure TQ3PakChecksums.SetChecksumFeed(AFeed: Integer);
begin
  if AFeed = FFeed then
    Exit;
  FFeed := AFeed;
  // FS_Restart: the paks are opened again, with nothing referenced
  FReferences.Clear;
end;

procedure TQ3PakChecksums.ClearReferences(AFlags: Integer);
var
  LKey: string;
  LKeys: TArray<string>;
begin
  if AFlags = 0 then
    AFlags := -1;
  LKeys := FReferences.Keys.ToArray;
  for LKey in LKeys do
    FReferences[LKey] := FReferences[LKey] and not AFlags;
end;

procedure TQ3PakChecksums.NoteFileRead(const AName: AnsiString; const APack: IGamePack);
var
  LName: AnsiString;
  LFlags: Integer;
begin
  LName := AName;
  // qpaths are not supposed to have a leading slash
  if (LName <> '') and (LName[1] in ['/', '\']) then
    Delete(LName, 1, 1);
  if not Assigned(APack) then
  begin
    // a file of a folder: a pure server does not know it, except the ones that are no data
    if not IsConfigurationFile(LName) then
      FFakeChecksum := FRandom();
    Exit;
  end;
  LFlags := ReferencesOf(APack);
  // mark the pak as having been referenced and mark specifics on cgame and ui
  if ((LFlags and Q3_PAK_GENERAL_REF) = 0) and IsGeneralReference(LName) then
    LFlags := LFlags or Q3_PAK_GENERAL_REF;
  if Pos(AnsiString('qagame.qvm'), LName) > 0 then
    LFlags := LFlags or Q3_PAK_QAGAME_REF;
  if Pos(AnsiString('cgame.qvm'), LName) > 0 then
    LFlags := LFlags or Q3_PAK_CGAME_REF;
  if Pos(AnsiString('ui.qvm'), LName) > 0 then
    LFlags := LFlags or Q3_PAK_UI_REF;
  FReferences.AddOrSetValue(PakKey(APack), LFlags);
end;

function TQ3PakChecksums.Touch(const AName: AnsiString): Boolean;
var
  LPack: IGamePack;
begin
  LPack := FindPack(AName);
  Result := Assigned(LPack);
  if Result then
    NoteFileRead(AName, LPack);
end;

function TQ3PakChecksums.LoadedChecksums: AnsiString;
var
  LPack: IGamePack;
begin
  Result := '';
  for LPack in FInspector.Packs do
    Append(Result, NumberText(Integer(LPack.Checksum)));
end;

function TQ3PakChecksums.LoadedNames: AnsiString;
var
  LPack: IGamePack;
begin
  Result := '';
  for LPack in FInspector.Packs do
  begin
    if Result <> '' then
      Append(Result, ' ');
    Append(Result, AnsiString(PakBaseName(LPack)));
  end;
end;

function TQ3PakChecksums.LoadedPureChecksums: AnsiString;
var
  LPack: IGamePack;
begin
  Result := '';
  for LPack in FInspector.Packs do
    Append(Result, NumberText(PureChecksumOf(LPack)));
end;

// a pak counts when it was referenced or when it does not belong to the base game
function TQ3PakChecksums.ReferencedChecksums: AnsiString;
var
  LPack: IGamePack;
begin
  Result := '';
  for LPack in FInspector.Packs do
    if (ReferencesOf(LPack) <> 0) or not StartsText(FBaseGame, PakGameName(LPack)) then
      Append(Result, NumberText(Integer(LPack.Checksum)));
end;

// the separator goes in even before a pak that is left out, as in the C
function TQ3PakChecksums.ReferencedNames: AnsiString;
var
  LPack: IGamePack;
begin
  Result := '';
  for LPack in FInspector.Packs do
  begin
    if Result <> '' then
      Append(Result, ' ');
    if (ReferencesOf(LPack) <> 0) or not StartsText(FBaseGame, PakGameName(LPack)) then
    begin
      Append(Result, AnsiString(PakGameName(LPack)));
      Append(Result, '/');
      Append(Result, AnsiString(PakBaseName(LPack)));
    end;
  end;
end;

// "cgame ui @ general ... encoded": the flags go 4, 2, 1; cgame and ui stop at the first pak, and the fake checksum is
// written after every flag (a defect of the C that makes the answer of a client with a loose file wrong on purpose)
function TQ3PakChecksums.ReferencedPureChecksums: AnsiString;
var
  LPack: IGamePack;
  LFlags, LChecksum, LCount, LPure: Integer;
begin
  Result := '';
  LChecksum := FFeed;
  LCount := 0;
  LFlags := Q3_PAK_CGAME_REF;
  while LFlags <> 0 do
  begin
    if (LFlags and Q3_PAK_GENERAL_REF) <> 0 then
      // a delimiter between the must haves and the general references
      Append(Result, '@ ');
    for LPack in FInspector.Packs do
      if (ReferencesOf(LPack) and LFlags) <> 0 then
      begin
        LPure := PureChecksumOf(LPack);
        Append(Result, NumberText(LPure));
        if (LFlags and (Q3_PAK_CGAME_REF or Q3_PAK_UI_REF)) <> 0 then
          Break;
        LChecksum := LChecksum xor LPure;
        Inc(LCount);
      end;
    if FFakeChecksum <> 0 then
      // only added if a non-pure file is referenced
      Append(Result, NumberText(FFakeChecksum));
    LFlags := LFlags shr 1;
  end;
  // last checksum is the encoded number of referenced pk3s
  LChecksum := LChecksum xor LCount;
  Append(Result, NumberText(LChecksum));
end;

function TQ3PakChecksums.FileIsInPak(const AName: AnsiString; out APureChecksum: Integer): Boolean;
var
  LName: AnsiString;
  LPack: IGamePack;
begin
  APureChecksum := 0;
  LName := AName;
  if (LName <> '') and (LName[1] in ['/', '\']) then
    Delete(LName, 1, 1);
  LPack := FindPack(LName);
  Result := Assigned(LPack);
  if Result then
    APureChecksum := PureChecksumOf(LPack);
end;

end.
