{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the list of the mods                   }
{                                                                              }
{  FS_GetModList of qcommon\files.c and the order of Sys_ListFiles of          }
{  win32\win_main.c. Based on the Quake III Arena GPL Source Code (id          }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ModList;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.ModList.Intf;

type
  /// <summary>The folders FS_GetModList looks in</summary>
  TQ3ModListPaths = record
    /// <summary>fs_homepath, searched first for the folders and for description.txt</summary>
    HomePath: string;
    /// <summary>fs_basepath</summary>
    BasePath: string;
    /// <summary>fs_cdpath; empty: not searched</summary>
    CdPath: string;
    /// <summary>The folder of the base game, never a mod (com_basegame of ioquake3, "baseq3" in the 1.32)</summary>
    BaseGame: string;
  end;

  /// <summary>
  ///   FS_GetModList on a disk: the folders of the home, base and cd path, each list in the order of the Sys_ListFiles
  ///   of Windows (a bubble sort with strgtr: case sensitive, and two names one the start of the other are equal),
  ///   one after the other and each name once without regard to case; the base game and the names that start with a
  ///   dot are not mods, a folder is a mod when it has a .pk3 in the base, the cd or the home path. The description is
  ///   the first 48 bytes of &lt;mod&gt;/description.txt (home, then base, then cd path; up to its first zero), the name of
  ///   the folder when the file is not there or is empty. Differences from the C: an empty cd path is not searched (the
  ///   C lists "\*", the root of the current drive); the base game is the one given (OpenArena runs on ioquake3, whose
  ///   com_basegame is baseoa) and not the literal "baseq3"
  /// </summary>
  // stile-ok: S05 record dei percorsi usato solo da questa classe
  TQ3ModList = class(TInterfacedObject, IQ3HostModList)
  strict private
    const
      DESCRIPTION_BYTES = 48;
      PAK_EXTENSION = '.pk3';
      DESCRIPTION_FILE = 'description.txt';
    var
      FDisk: IGameDisk;
      FPaths: TQ3ModListPaths;
    function Folders(const APath: string): TArray<string>;
    function HasPaks(const AName: string): Boolean;
    function Description(const AName: string): AnsiString;
  public
    /// <summary>EArgumentNilException without ADisk</summary>
    constructor Create(const ADisk: IGameDisk; const APaths: TQ3ModListPaths);
    /// <summary>
    ///   Sys_ListFiles of Windows: the bubble sort with strgtr, which swaps two neighbours when the second is
    ///   greater at the first byte that differs (bytes with their sign, as char); the result is from the greatest
    ///   down, and a name that is the start of another stays where it is
    /// </summary>
    class procedure SortAsWindows(var ANames: TArray<string>); static;
    /// <summary>The mods with their description, in the order of the list</summary>
    procedure Mods(out ANames, ADescriptions: TArray<AnsiString>);
    /// <inheritdoc/>
    function ModList(ABufferSize: Integer; out ACount: Integer): TBytes;
  end;

implementation

uses
  System.Classes, System.IOUtils;

constructor TQ3ModList.Create(const ADisk: IGameDisk; const APaths: TQ3ModListPaths);
begin
  inherited Create;
  if not Assigned(ADisk) then
    raise EArgumentNilException.Create('ADisk');
  FDisk := ADisk;
  FPaths := APaths;
end;

// strgtr( s0, s1 ): true when s1 is greater at the first byte that differs, within the shorter of the two
function GreaterAfter(const AFirst, ASecond: AnsiString): Boolean;
var
  LLength, LIndex: Integer;
begin
  LLength := Length(AFirst);
  if Length(ASecond) < LLength then
    LLength := Length(ASecond);
  for LIndex := 1 to LLength do
  begin
    if ShortInt(ASecond[LIndex]) > ShortInt(AFirst[LIndex]) then
      Exit(True);
    if ShortInt(ASecond[LIndex]) < ShortInt(AFirst[LIndex]) then
      Exit(False);
  end;
  Result := False;
end;

class procedure TQ3ModList.SortAsWindows(var ANames: TArray<string>);
var
  LSwapped: Boolean;
  LIndex: Integer;
  LName: string;
begin
  repeat
    LSwapped := False;
    for LIndex := 1 to High(ANames) do
      if GreaterAfter(AnsiString(ANames[LIndex - 1]), AnsiString(ANames[LIndex])) then
      begin
        LName := ANames[LIndex];
        ANames[LIndex] := ANames[LIndex - 1];
        ANames[LIndex - 1] := LName;
        LSwapped := True;
      end;
  until not LSwapped;
end;

function TQ3ModList.Folders(const APath: string): TArray<string>;
begin
  Result := nil;
  if APath = '' then
    Exit;
  Result := FDisk.ListFiles(APath, '/');
  SortAsWindows(Result);
end;

function TQ3ModList.HasPaks(const AName: string): Boolean;
var
  LPath: string;
  LPaths: TArray<string>;
begin
  // the base path, the cd path, the home path
  LPaths := [FPaths.BasePath, FPaths.CdPath, FPaths.HomePath];
  for LPath in LPaths do
    if (LPath <> '') and (Length(FDisk.ListFiles(TPath.Combine(LPath, AName), PAK_EXTENSION)) > 0) then
      Exit(True);
  Result := False;
end;

// FS_SV_FOpenFileRead( "<mod>/description.txt" ) and fread( 48 bytes )
function TQ3ModList.Description(const AName: string): AnsiString;
var
  LPath: string;
  LPaths: TArray<string>;
  LStream: TStream;
  LBytes: TBytes;
  LRead, LEnd: Integer;
begin
  LPaths := [FPaths.HomePath, FPaths.BasePath, FPaths.CdPath];
  for LPath in LPaths do
  begin
    if LPath = '' then
      Continue;
    LStream := FDisk.OpenRead(TPath.Combine(TPath.Combine(LPath, AName), DESCRIPTION_FILE));
    if not Assigned(LStream) then
      Continue;
    try
      // a file of no bytes is "not there" (nDescLen > 0 fails): the name of the folder
      if LStream.Size = 0 then
        Exit(AnsiString(AName));
      SetLength(LBytes, DESCRIPTION_BYTES);
      LRead := LStream.Read(LBytes[0], DESCRIPTION_BYTES);
    finally
      LStream.Free;
    end;
    // the text ends at its first zero (strlen)
    LEnd := 0;
    while (LEnd < LRead) and (LBytes[LEnd] <> 0) do
      Inc(LEnd);
    SetLength(Result, LEnd);
    if LEnd > 0 then
      Move(LBytes[0], Result[1], LEnd);
    Exit;
  end;
  Result := AnsiString(AName);
end;

procedure TQ3ModList.Mods(out ANames, ADescriptions: TArray<AnsiString>);
var
  LAll: TArray<string>;
  LIndex, LEarlier: Integer;
  LDrop: Boolean;
  LName: string;
begin
  ANames := nil;
  ADescriptions := nil;
  // Sys_ConcatenateFileLists( home, base, cd )
  LAll := Folders(FPaths.HomePath) + Folders(FPaths.BasePath) + Folders(FPaths.CdPath);
  for LIndex := 0 to High(LAll) do
  begin
    LName := LAll[LIndex];
    // the duplicates are dropped
    LDrop := False;
    for LEarlier := 0 to LIndex - 1 do
      if SameText(LAll[LEarlier], LName) then
      begin
        LDrop := True;
        Break;
      end;
    if LDrop or SameText(LName, FPaths.BaseGame) or LName.StartsWith('.') then
      Continue;
    if not HasPaks(LName) then
      Continue;
    ANames := ANames + [AnsiString(LName)];
    ADescriptions := ADescriptions + [Description(LName)];
  end;
end;

function TQ3ModList.ModList(ABufferSize: Integer; out ACount: Integer): TBytes;
var
  LNames, LDescriptions: TArray<AnsiString>;
  LIndex, LTotal, LNameLength, LDescriptionLength: Integer;
begin
  Result := nil;
  ACount := 0;
  Mods(LNames, LDescriptions);
  LTotal := 0;
  for LIndex := 0 to High(LNames) do
  begin
    LNameLength := Length(LNames[LIndex]) + 1;
    LDescriptionLength := Length(LDescriptions[LIndex]) + 1;
    // "if (nTotal + nLen + 1 + nDescLen + 1 < bufsize)", or the list stops here
    if LTotal + LNameLength + 1 + LDescriptionLength + 1 >= ABufferSize then
      Break;
    SetLength(Result, LTotal + LNameLength + LDescriptionLength);
    Move(LNames[LIndex][1], Result[LTotal], LNameLength - 1);
    Result[LTotal + LNameLength - 1] := 0;
    if LDescriptionLength > 1 then
      Move(LDescriptions[LIndex][1], Result[LTotal + LNameLength], LDescriptionLength - 1);
    Result[LTotal + LNameLength + LDescriptionLength - 1] := 0;
    Inc(LTotal, LNameLength + LDescriptionLength);
    Inc(ACount);
  end;
end;

end.
