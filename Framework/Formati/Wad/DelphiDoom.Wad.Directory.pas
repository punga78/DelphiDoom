{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - directory of the lumps of several sources         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Directory;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Types, DelphiDoom.Wad.Intf;

type
  /// <summary>
  ///   The lumps of the sources added so far, one after the other. A lump has
  ///   an index in the whole; the last lump with a name takes precedence.
  ///   Holds no global state: the engine owns an instance
  /// </summary>
  TWadDirectory = class(TInterfacedObject, IWadDirectory, IWadFinder, ILumpReader)
  private
    type
      TLumpRef = record
        SourceIndex: Integer;
        EntryIndex: Integer;
      end;
  private
    FSources: TList<IWadSource>;
    FLumps: TList<TLumpRef>;
    FNames: TArray<string>;
    FSizes: TArray<Integer>;
    FOffsets: TArray<Integer>;
    FFlags: TArray<Cardinal>;
    FByName: TDictionary<string, TList<Integer>>;
    procedure Rebuild;
    procedure CheckLump(ALump: Integer);
  public
    /// <summary>
    /// Creates an empty directory with no sources.
    /// </summary>
    constructor Create;
    destructor Destroy; override;

    { IWadDirectory }
    /// <summary>
    /// Returns the total number of lumps.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// Returns the number of sources.
    /// </summary>
    function GetSourceCount: Integer;
    /// <summary>
    /// Returns the source at AIndex; no range check beyond the list's own.
    /// </summary>
    function GetSource(AIndex: Integer): IWadSource;
    /// <summary>
    /// Appends the source, numbers its lumps after the existing ones and rebuilds the name index
    /// and marker flags.
    /// </summary>
    /// <remarks>Raises EWadException if ASource is nil.</remarks>
    procedure AddSource(const ASource: IWadSource);
    /// <summary>
    /// Removes every source after the first ASourceCount, with their lumps, and rebuilds the index.
    /// </summary>
    /// <remarks>Raises EWadException if ASourceCount is negative or above the number of sources.</remarks>
    procedure Truncate(ASourceCount: Integer);
    /// <summary>
    /// Swaps the source at AIndex with another one, keeping lump numbers stable.
    /// </summary>
    /// <remarks>Raises EWadException if the index is invalid, ASource is nil or its lump count differs.</remarks>
    procedure ReplaceSource(AIndex: Integer; const ASource: IWadSource);
    /// <summary>
    /// Upper-case name of the lump; raises EWadException if the lump number does not exist.
    /// </summary>
    function LumpName(ALump: Integer): string;
    /// <summary>
    /// Size in bytes of the lump; raises EWadException if the lump number does not exist.
    /// </summary>
    function LumpSize(ALump: Integer): Integer;
    /// <summary>
    /// Offset of the lump in its source file; raises EWadException if the lump number does not
    /// exist.
    /// </summary>
    function LumpOffset(ALump: Integer): Integer;
    /// <summary>
    /// TYPE_* bits of the marker pairs (F_START/F_END and so on) that enclose the lump, computed on
    /// the names.
    /// </summary>
    /// <remarks>Raises EWadException if the lump number does not exist.</remarks>
    function LumpFlags(ALump: Integer): Cardinal;
    /// <summary>
    /// Index of the source of the lump; raises EWadException if the lump number does not exist.
    /// </summary>
    function LumpSourceIndex(ALump: Integer): Integer;

    { IWadFinder }
    /// <summary>
    /// Finds the last lump with the name (upper-cased first), optionally only inside marker pairs
    /// of the kinds in AFlags.
    /// </summary>
    /// <param name="AFlags">TYPE_* mask; 0 accepts any lump.</param>
    /// <returns>The lump number, or -1.</returns>
    function CheckNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Finds the first lump with the name, ignoring case; -1 if none.
    /// </summary>
    function CheckFirstNumForName(const AName: string): Integer;
    /// <summary>
    /// Finds the last lump with the name whose number is between AFirst and ALast, both included;
    /// -1 if none.
    /// </summary>
    function CheckNumForNameInRange(const AName: string; AFirst, ALast: Integer): Integer;
    /// <summary>
    /// Like CheckNumForName, but raises EWadException when the lump is not found.
    /// </summary>
    function GetNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Like CheckFirstNumForName, but raises EWadException when the lump is not found.
    /// </summary>
    function GetFirstNumForName(const AName: string): Integer;

    { ILumpReader }
    /// <summary>
    /// Reads a lump from its source into a new array.
    /// </summary>
    /// <remarks>Raises EWadException if the lump does not exist or lies outside its file.</remarks>
    function ReadLump(ALump: Integer): TBytes;
    /// <summary>
    /// Reads a lump from its source straight into ADestination, which must hold LumpSize bytes.
    /// </summary>
    procedure ReadLumpInto(ALump: Integer; ADestination: Pointer);
    /// <summary>
    /// Reads a lump and returns it as a string, one character per byte (Latin-1 style, no
    /// decoding).
    /// </summary>
    function TextLump(ALump: Integer): string;
  end;

implementation

uses
  DelphiDoom.Wad.Name, DelphiDoom.Wad.Indicators;

const
  STheSourceIsNil = 'The source is nil';
  SNoSuchLump = 'Lump %d does not exist (there are %d)';
  SNameNotFound = 'Lump "%s" not found';
  SBadSourceCount = 'Cannot keep %d sources (there are %d)';
  SBadSourceIndex = 'Source %d does not exist (there are %d)';
  SOtherLumpCount = 'The new source has %d lumps, the one it replaces %d';

{ TWadDirectory }

constructor TWadDirectory.Create;
begin
  inherited Create;
  FSources := TList<IWadSource>.Create;
  FLumps := TList<TLumpRef>.Create;
  FByName := TObjectDictionary<string, TList<Integer>>.Create([doOwnsValues]);
end;

destructor TWadDirectory.Destroy;
begin
  FByName.Free;
  FLumps.Free;
  FSources.Free;
  inherited Destroy;
end;

procedure TWadDirectory.Rebuild;
var
  LIndex: Integer;
  LRef: TLumpRef;
  LEntry: TWadEntry;
  LList: TList<Integer>;
begin
  FByName.Clear;
  SetLength(FNames, FLumps.Count);
  SetLength(FSizes, FLumps.Count);
  SetLength(FOffsets, FLumps.Count);
  for LIndex := 0 to FLumps.Count - 1 do
  begin
    LRef := FLumps[LIndex];
    LEntry := FSources[LRef.SourceIndex].Entries[LRef.EntryIndex];
    FNames[LIndex] := LEntry.Name;
    FSizes[LIndex] := LEntry.Size;
    FOffsets[LIndex] := LEntry.Offset;
    if not FByName.TryGetValue(LEntry.Name, LList) then
    begin
      LList := TList<Integer>.Create;
      FByName.Add(LEntry.Name, LList);
    end;
    LList.Add(LIndex);
  end;
  FFlags := TWadIndicators.ComputeFlags(FNames);
end;

procedure TWadDirectory.CheckLump(ALump: Integer);
begin
  if (ALump < 0) or (ALump >= FLumps.Count) then
    raise EWadException.CreateFmt(SNoSuchLump, [ALump, FLumps.Count]);
end;

function TWadDirectory.GetCount: Integer;
begin
  Result := FLumps.Count;
end;

function TWadDirectory.GetSourceCount: Integer;
begin
  Result := FSources.Count;
end;

function TWadDirectory.GetSource(AIndex: Integer): IWadSource;
begin
  Result := FSources[AIndex];
end;

procedure TWadDirectory.AddSource(const ASource: IWadSource);
var
  LRef: TLumpRef;
  LIndex: Integer;
begin
  if not Assigned(ASource) then
    raise EWadException.Create(STheSourceIsNil);
  LRef.SourceIndex := FSources.Add(ASource);
  for LIndex := 0 to ASource.Count - 1 do
  begin
    LRef.EntryIndex := LIndex;
    FLumps.Add(LRef);
  end;
  Rebuild;
end;

procedure TWadDirectory.Truncate(ASourceCount: Integer);
var
  LIndex: Integer;
begin
  if (ASourceCount < 0) or (ASourceCount > FSources.Count) then
    raise EWadException.CreateFmt(SBadSourceCount, [ASourceCount, FSources.Count]);
  for LIndex := FLumps.Count - 1 downto 0 do
    if FLumps[LIndex].SourceIndex >= ASourceCount then
      FLumps.Delete(LIndex);
  while FSources.Count > ASourceCount do
    FSources.Delete(FSources.Count - 1);
  Rebuild;
end;

procedure TWadDirectory.ReplaceSource(AIndex: Integer; const ASource: IWadSource);
begin
  if (AIndex < 0) or (AIndex >= FSources.Count) then
    raise EWadException.CreateFmt(SBadSourceIndex, [AIndex, FSources.Count]);
  if not Assigned(ASource) then
    raise EWadException.Create(STheSourceIsNil);
  if ASource.Count <> FSources[AIndex].Count then
    raise EWadException.CreateFmt(SOtherLumpCount, [ASource.Count, FSources[AIndex].Count]);
  FSources[AIndex] := ASource;
  Rebuild;
end;

function TWadDirectory.LumpName(ALump: Integer): string;
begin
  CheckLump(ALump);
  Result := FNames[ALump];
end;

function TWadDirectory.LumpSize(ALump: Integer): Integer;
begin
  CheckLump(ALump);
  Result := FSizes[ALump];
end;

function TWadDirectory.LumpOffset(ALump: Integer): Integer;
begin
  CheckLump(ALump);
  Result := FOffsets[ALump];
end;

function TWadDirectory.LumpFlags(ALump: Integer): Cardinal;
begin
  CheckLump(ALump);
  Result := FFlags[ALump];
end;

function TWadDirectory.LumpSourceIndex(ALump: Integer): Integer;
begin
  CheckLump(ALump);
  Result := FLumps[ALump].SourceIndex;
end;

function TWadDirectory.CheckNumForName(const AName: string; AFlags: Cardinal): Integer;
var
  LList: TList<Integer>;
  LIndex: Integer;
begin
  Result := -1;
  if not FByName.TryGetValue(TWadLumpName.UpperCase(AName), LList) then
    Exit;
  // the last one takes precedence
  for LIndex := LList.Count - 1 downto 0 do
    if (AFlags = 0) or ((FFlags[LList[LIndex]] and AFlags) <> 0) then
      Exit(LList[LIndex]);
end;

function TWadDirectory.CheckFirstNumForName(const AName: string): Integer;
var
  LList: TList<Integer>;
begin
  if FByName.TryGetValue(TWadLumpName.UpperCase(AName), LList) then
    Result := LList[0]
  else
    Result := -1;
end;

function TWadDirectory.CheckNumForNameInRange(const AName: string; AFirst,
  ALast: Integer): Integer;
var
  LList: TList<Integer>;
  LIndex: Integer;
begin
  Result := -1;
  if not FByName.TryGetValue(TWadLumpName.UpperCase(AName), LList) then
    Exit;
  for LIndex := LList.Count - 1 downto 0 do
    if LList[LIndex] <= ALast then
    begin
      if LList[LIndex] >= AFirst then
        Result := LList[LIndex];
      Exit;
    end;
end;

function TWadDirectory.GetNumForName(const AName: string; AFlags: Cardinal): Integer;
begin
  Result := CheckNumForName(AName, AFlags);
  if Result = -1 then
    raise EWadException.CreateFmt(SNameNotFound, [AName]);
end;

function TWadDirectory.GetFirstNumForName(const AName: string): Integer;
begin
  Result := CheckFirstNumForName(AName);
  if Result = -1 then
    raise EWadException.CreateFmt(SNameNotFound, [AName]);
end;

function TWadDirectory.ReadLump(ALump: Integer): TBytes;
var
  LRef: TLumpRef;
begin
  CheckLump(ALump);
  LRef := FLumps[ALump];
  Result := FSources[LRef.SourceIndex].ReadEntry(LRef.EntryIndex);
end;

procedure TWadDirectory.ReadLumpInto(ALump: Integer; ADestination: Pointer);
var
  LRef: TLumpRef;
begin
  CheckLump(ALump);
  LRef := FLumps[ALump];
  FSources[LRef.SourceIndex].ReadEntryInto(LRef.EntryIndex, ADestination);
end;
function TWadDirectory.TextLump(ALump: Integer): string;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  LBytes := ReadLump(ALump);
  SetLength(Result, Length(LBytes));
  for LIndex := 0 to High(LBytes) do
    Result[LIndex + 1] := Char(LBytes[LIndex]);
end;

end.
