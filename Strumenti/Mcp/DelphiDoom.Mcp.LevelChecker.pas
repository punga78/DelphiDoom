{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - check of the geometry and things of a map          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelChecker;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Blockmap.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.GameProfile.Types;

type
  /// <summary>
  ///   Checks a map of a WAD without the engine: the lumps that must be there and their sizes,
  ///   indices of vertices, sides and sectors in range, a front side on every line, the
  ///   two-sided flag, a start for player 1, things inside the map, sector heights, the nodes,
  ///   the blockmap (the lump, or the one the engine would build) and a line that ends the
  ///   level. When the indices are valid TMcpLevelAnalyzer adds the checks of the geometry and
  ///   the walk from the start. Doom, Heretic and Strife maps and Hexen maps (with BEHAVIOR);
  ///   UDMF (TEXTMAP) is reported as not checked
  /// </summary>
  TMcpLevelChecker = class
  strict private
    type
      TCheckedLine = record
        Vertex1: Integer;
        Vertex2: Integer;
        Flags: Integer;
        Special: Integer;
        FrontSide: Integer;
        BackSide: Integer;
      end;
      TCheckedThing = record
        X: Integer;
        Y: Integer;
        ThingType: Integer;
      end;
  strict private
    FReport: TMcpLevelReport;
    FIssues: TList<TMcpLevelIssue>;
    FSource: IWadSource;
    FLumps: TDictionary<string, Integer>;
    FBlockmapBuilder: IBlockmapBuilder;
    FBlockmapReader: IBlockmapLumpReader;
    FProfile: TMcpGameProfile;
    procedure AddIssue(ASeverity: TMcpLevelSeverity; const ACode, AMessage: string; AObjectIndex: Integer);
    procedure MarkSegVertices(const AVertexUsed: TArray<Boolean>);
    procedure CheckBlockmap;
    procedure Analyze;
    procedure FindLumps(AMarker: Integer);
    function ReadLump(const AName: string; ARecordSize: Integer; out ACount: Integer): TBytes;
    procedure ReadThings(out AThings: TArray<TCheckedThing>);
    procedure ReadLines(out ALines: TArray<TCheckedLine>);
    procedure CheckLines(const ALines: TArray<TCheckedLine>; const AVertexUsed: TArray<Boolean>);
    procedure CheckSides(const ASectorUsed: TArray<Boolean>);
    procedure CheckThings(const AThings: TArray<TCheckedThing>);
    procedure CheckSectors(const ASectorUsed: TArray<Boolean>);
    procedure CheckExit(const ALines: TArray<TCheckedLine>);
    class function IsLevelLump(const AName: string): Boolean; static;
    class function FindMap(const ASource: IWadSource; const AMapName: string): Integer; static;
  public
    /// <summary>
    ///   Creates a checker; one checker can check many maps, one at a time. The blockmap
    ///   builder and reader are those of the engine (IdTech1\Blockmap)
    /// </summary>
    constructor Create(const ABlockmapBuilder: IBlockmapBuilder; const ABlockmapReader: IBlockmapLumpReader);
    /// <summary>Frees the lists</summary>
    destructor Destroy; override;
    /// <summary>
    ///   The report of the map AMapName (any case) of ASource; the last map with that name wins,
    ///   as in the engine. AGame names the profile (doom, heretic, hexen, strife); empty means
    ///   doom for Doom maps and hexen for Hexen maps. EMcpToolException when the source has no
    ///   such map or the game is unknown
    /// </summary>
    function Check(const ASource: IWadSource; const AMapName: string; const AGame: string = ''): TMcpLevelReport;
    /// <summary>The markers of the maps of a source: a lump followed by THINGS or TEXTMAP</summary>
    class function ListMaps(const ASource: IWadSource): TArray<string>; static;
  end;

implementation

uses
  DelphiDoom.Wad.Level.Types,
  DelphiDoom.Blockmap.Types,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelLumps,
  DelphiDoom.Mcp.LevelAnalyzer,
  DelphiDoom.Mcp.GameProfiles;

const
  LUMP_TEXTMAP = 'TEXTMAP';
  // ML_TWOSIDED of the linedef flags
  LINE_FLAG_TWO_SIDED = 4;
  // a side number of $FFFF (-1) means no side; above 32767 as unsigned, like the ports do
  NO_SIDE = $FFFF;
  PLAYER1_START = 1;
  LEVEL_LUMPS: array[0..18] of string = ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS',
    'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS', 'TEXTMAP',
    'ZNODES', 'DIALOGUE', 'ENDMAP', 'GL_VERT', 'GL_SEGS', 'GL_NODES');

resourcestring
  SMapNotFound = 'The WAD has no map "%s"; its maps are: %s';
  SNoMaps = '(none)';
  SUdmfNotChecked = 'UDMF maps (TEXTMAP) are not checked yet';
  SMissingLump = 'The lump %s of the map is missing';
  SBadLumpSize = 'The size of %s (%d bytes) is not a multiple of %d';
  SLineVertex = 'Linedef %d uses vertex %d, but the map has %d vertices';
  SLineZeroLength = 'Linedef %d has zero length';
  SLineNoFront = 'Linedef %d has no front (right) side';
  SLineSide = 'Linedef %d uses sidedef %d, but the map has %d sidedefs';
  SLineTwoSidedNoBack = 'Linedef %d has the two-sided flag but no back side';
  SLineBackNotTwoSided = 'Linedef %d has a back side but not the two-sided flag';
  SSideSector = 'Sidedef %d uses sector %d, but the map has %d sectors';
  SNoPlayerStart = 'The map has no start for player 1 (thing type 1)';
  SThingOutside = 'Thing %d (type %d) at (%d, %d) is outside the bounding box of the vertices';
  SSectorHeight = 'Sector %d has its ceiling (%d) below its floor (%d)';
  SSectorUnused = 'Sector %d is used by no sidedef';
  SVertexUnused = '%d vertices are used by no linedef';
  SNodesMissing = 'SEGS, SSECTORS or NODES is missing or empty: the map needs a node builder';
  SNoExit = 'No line ends the level (the exit may still come from a script)';
  SBlockmapUnusable = 'The BLOCKMAP lump cannot be used: the engine builds it again when the map is loaded';
  SBlockmapBuild = 'The engine cannot build the blockmap of the map: %s';

{ TMcpLevelChecker }

constructor TMcpLevelChecker.Create(const ABlockmapBuilder: IBlockmapBuilder;
  const ABlockmapReader: IBlockmapLumpReader);
begin
  inherited Create;
  if not Assigned(ABlockmapBuilder) then
    raise EArgumentNilException.Create('ABlockmapBuilder');
  if not Assigned(ABlockmapReader) then
    raise EArgumentNilException.Create('ABlockmapReader');
  FBlockmapBuilder := ABlockmapBuilder;
  FBlockmapReader := ABlockmapReader;
  FIssues := TList<TMcpLevelIssue>.Create;
  FLumps := TDictionary<string, Integer>.Create;
end;

destructor TMcpLevelChecker.Destroy;
begin
  FLumps.Free;
  FIssues.Free;
  inherited Destroy;
end;

class function TMcpLevelChecker.IsLevelLump(const AName: string): Boolean;
var
  LName: string;
begin
  for LName in LEVEL_LUMPS do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

class function TMcpLevelChecker.ListMaps(const ASource: IWadSource): TArray<string>;
var
  LIndex: Integer;
  LNext: string;
  LMaps: TList<string>;
begin
  LMaps := TList<string>.Create;
  try
    for LIndex := 0 to ASource.Count - 2 do
    begin
      LNext := ASource.Entries[LIndex + 1].Name;
      if (SameText(LNext, LEVEL_LUMP_THINGS) or SameText(LNext, LUMP_TEXTMAP)) and
         not IsLevelLump(ASource.Entries[LIndex].Name) then
        LMaps.Add(ASource.Entries[LIndex].Name);
    end;
    Result := LMaps.ToArray;
  finally
    LMaps.Free;
  end;
end;

class function TMcpLevelChecker.FindMap(const ASource: IWadSource; const AMapName: string): Integer;
var
  LIndex: Integer;
  LNext: string;
begin
  for LIndex := ASource.Count - 2 downto 0 do
    if SameText(ASource.Entries[LIndex].Name, AMapName) then
    begin
      LNext := ASource.Entries[LIndex + 1].Name;
      if SameText(LNext, LEVEL_LUMP_THINGS) or SameText(LNext, LUMP_TEXTMAP) then
        Exit(LIndex);
    end;
  Result := -1;
end;

procedure TMcpLevelChecker.AddIssue(ASeverity: TMcpLevelSeverity; const ACode, AMessage: string;
  AObjectIndex: Integer);
var
  LIssue: TMcpLevelIssue;
begin
  if ASeverity = TMcpLevelSeverity.Error then
    Inc(FReport.ErrorCount)
  else
    Inc(FReport.WarningCount);
  if FIssues.Count >= MCP_MAX_LEVEL_ISSUES then
    Exit;
  LIssue.Severity := ASeverity;
  LIssue.Code := ACode;
  LIssue.Message := AMessage;
  LIssue.ObjectIndex := AObjectIndex;
  FIssues.Add(LIssue);
end;

procedure TMcpLevelChecker.FindLumps(AMarker: Integer);
var
  LIndex: Integer;
  LName: string;
begin
  FLumps.Clear;
  LIndex := AMarker + 1;
  while (LIndex < FSource.Count) and IsLevelLump(FSource.Entries[LIndex].Name) do
  begin
    LName := UpperCase(FSource.Entries[LIndex].Name);
    if not FLumps.ContainsKey(LName) then
      FLumps.Add(LName, LIndex);
    Inc(LIndex);
  end;
end;

function TMcpLevelChecker.ReadLump(const AName: string; ARecordSize: Integer; out ACount: Integer): TBytes;
var
  LIndex: Integer;
begin
  ACount := 0;
  if not FLumps.TryGetValue(AName, LIndex) then
  begin
    AddIssue(TMcpLevelSeverity.Error, 'MISSING_LUMP', Format(SMissingLump, [AName]), -1);
    Exit(nil);
  end;
  Result := FSource.ReadEntry(LIndex);
  if Length(Result) mod ARecordSize <> 0 then
    AddIssue(TMcpLevelSeverity.Error, 'BAD_LUMP_SIZE',
      Format(SBadLumpSize, [AName, Length(Result), ARecordSize]), -1);
  ACount := Length(Result) div ARecordSize;
end;

procedure TMcpLevelChecker.ReadThings(out AThings: TArray<TCheckedThing>);
var
  LBytes: TBytes;
  LIndex: Integer;
  LDoom: TArray<TWadThing>;
  LHexen: TArray<TWadHexenThing>;
begin
  if FReport.Format = TMcpLevelFormat.Hexen then
  begin
    LBytes := ReadLump(LEVEL_LUMP_THINGS, SizeOf(TWadHexenThing), FReport.ThingCount);
    SetLength(LHexen, FReport.ThingCount);
    if FReport.ThingCount > 0 then
      Move(LBytes[0], LHexen[0], FReport.ThingCount * SizeOf(TWadHexenThing));
    SetLength(AThings, FReport.ThingCount);
    for LIndex := 0 to FReport.ThingCount - 1 do
    begin
      AThings[LIndex].X := LHexen[LIndex].X;
      AThings[LIndex].Y := LHexen[LIndex].Y;
      AThings[LIndex].ThingType := LHexen[LIndex].ThingType;
    end;
  end
  else
  begin
    LBytes := ReadLump(LEVEL_LUMP_THINGS, SizeOf(TWadThing), FReport.ThingCount);
    SetLength(LDoom, FReport.ThingCount);
    if FReport.ThingCount > 0 then
      Move(LBytes[0], LDoom[0], FReport.ThingCount * SizeOf(TWadThing));
    SetLength(AThings, FReport.ThingCount);
    for LIndex := 0 to FReport.ThingCount - 1 do
    begin
      AThings[LIndex].X := LDoom[LIndex].X;
      AThings[LIndex].Y := LDoom[LIndex].Y;
      AThings[LIndex].ThingType := LDoom[LIndex].ThingType;
    end;
  end;
end;

procedure TMcpLevelChecker.ReadLines(out ALines: TArray<TCheckedLine>);
var
  LBytes: TBytes;
  LIndex: Integer;
  LDoom: TArray<TWadLinedef>;
  LHexen: TArray<TWadHexenLinedef>;
begin
  if FReport.Format = TMcpLevelFormat.Hexen then
  begin
    LBytes := ReadLump(LEVEL_LUMP_LINEDEFS, SizeOf(TWadHexenLinedef), FReport.LinedefCount);
    SetLength(LHexen, FReport.LinedefCount);
    if FReport.LinedefCount > 0 then
      Move(LBytes[0], LHexen[0], FReport.LinedefCount * SizeOf(TWadHexenLinedef));
    SetLength(ALines, FReport.LinedefCount);
    for LIndex := 0 to FReport.LinedefCount - 1 do
    begin
      ALines[LIndex].Vertex1 := Word(LHexen[LIndex].Vertex1);
      ALines[LIndex].Vertex2 := Word(LHexen[LIndex].Vertex2);
      ALines[LIndex].Flags := Word(LHexen[LIndex].Flags);
      ALines[LIndex].Special := LHexen[LIndex].Special;
      ALines[LIndex].FrontSide := Word(LHexen[LIndex].SideNumber[0]);
      ALines[LIndex].BackSide := Word(LHexen[LIndex].SideNumber[1]);
    end;
  end
  else
  begin
    LBytes := ReadLump(LEVEL_LUMP_LINEDEFS, SizeOf(TWadLinedef), FReport.LinedefCount);
    SetLength(LDoom, FReport.LinedefCount);
    if FReport.LinedefCount > 0 then
      Move(LBytes[0], LDoom[0], FReport.LinedefCount * SizeOf(TWadLinedef));
    SetLength(ALines, FReport.LinedefCount);
    for LIndex := 0 to FReport.LinedefCount - 1 do
    begin
      ALines[LIndex].Vertex1 := Word(LDoom[LIndex].Vertex1);
      ALines[LIndex].Vertex2 := Word(LDoom[LIndex].Vertex2);
      ALines[LIndex].Flags := Word(LDoom[LIndex].Flags);
      ALines[LIndex].Special := Word(LDoom[LIndex].Special);
      ALines[LIndex].FrontSide := Word(LDoom[LIndex].SideNumber[0]);
      ALines[LIndex].BackSide := Word(LDoom[LIndex].SideNumber[1]);
    end;
  end;
end;

procedure TMcpLevelChecker.CheckLines(const ALines: TArray<TCheckedLine>; const AVertexUsed: TArray<Boolean>);
var
  LIndex: Integer;
  LLine: TCheckedLine;
  LVertexesBytes: TBytes;
  LVertices: TArray<TWadVertex>;
  LValid: Boolean;
begin
  if FLumps.ContainsKey(LEVEL_LUMP_VERTEXES) then
  begin
    LVertexesBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_VERTEXES]);
    SetLength(LVertices, FReport.VertexCount);
    if FReport.VertexCount > 0 then
      Move(LVertexesBytes[0], LVertices[0], FReport.VertexCount * SizeOf(TWadVertex));
  end;
  for LIndex := 0 to High(ALines) do
  begin
    LLine := ALines[LIndex];
    LValid := True;
    if LLine.Vertex1 >= FReport.VertexCount then
    begin
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_VERTEX',
        Format(SLineVertex, [LIndex, LLine.Vertex1, FReport.VertexCount]), LIndex);
      LValid := False;
    end
    else
      AVertexUsed[LLine.Vertex1] := True;
    if LLine.Vertex2 >= FReport.VertexCount then
    begin
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_VERTEX',
        Format(SLineVertex, [LIndex, LLine.Vertex2, FReport.VertexCount]), LIndex);
      LValid := False;
    end
    else
      AVertexUsed[LLine.Vertex2] := True;
    if LValid and (LVertices[LLine.Vertex1].X = LVertices[LLine.Vertex2].X) and
       (LVertices[LLine.Vertex1].Y = LVertices[LLine.Vertex2].Y) then
      AddIssue(TMcpLevelSeverity.Warning, 'LINEDEF_ZERO_LENGTH', Format(SLineZeroLength, [LIndex]), LIndex);

    if LLine.FrontSide = NO_SIDE then
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_NO_FRONT', Format(SLineNoFront, [LIndex]), LIndex)
    else if LLine.FrontSide >= FReport.SidedefCount then
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_SIDE',
        Format(SLineSide, [LIndex, LLine.FrontSide, FReport.SidedefCount]), LIndex);
    if (LLine.BackSide <> NO_SIDE) and (LLine.BackSide >= FReport.SidedefCount) then
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_SIDE',
        Format(SLineSide, [LIndex, LLine.BackSide, FReport.SidedefCount]), LIndex);

    if ((LLine.Flags and LINE_FLAG_TWO_SIDED) <> 0) and (LLine.BackSide = NO_SIDE) then
      AddIssue(TMcpLevelSeverity.Error, 'LINEDEF_TWOSIDED', Format(SLineTwoSidedNoBack, [LIndex]), LIndex)
    else if ((LLine.Flags and LINE_FLAG_TWO_SIDED) = 0) and (LLine.BackSide <> NO_SIDE) then
      AddIssue(TMcpLevelSeverity.Warning, 'LINEDEF_TWOSIDED', Format(SLineBackNotTwoSided, [LIndex]), LIndex);
  end;
end;

procedure TMcpLevelChecker.CheckSides(const ASectorUsed: TArray<Boolean>);
var
  LBytes: TBytes;
  LSides: TArray<TWadSidedef>;
  LIndex: Integer;
  LSector: Integer;
begin
  LBytes := ReadLump(LEVEL_LUMP_SIDEDEFS, SizeOf(TWadSidedef), FReport.SidedefCount);
  SetLength(LSides, FReport.SidedefCount);
  if FReport.SidedefCount > 0 then
    Move(LBytes[0], LSides[0], FReport.SidedefCount * SizeOf(TWadSidedef));
  for LIndex := 0 to High(LSides) do
  begin
    LSector := Word(LSides[LIndex].Sector);
    if LSector >= FReport.SectorCount then
      AddIssue(TMcpLevelSeverity.Error, 'SIDEDEF_SECTOR',
        Format(SSideSector, [LIndex, LSides[LIndex].Sector, FReport.SectorCount]), LIndex)
    else
      ASectorUsed[LSector] := True;
  end;
end;

procedure TMcpLevelChecker.CheckThings(const AThings: TArray<TCheckedThing>);
var
  LIndex: Integer;
  LHasStart: Boolean;
  LBytes: TBytes;
  LVertices: TArray<TWadVertex>;
  LMinX: Integer;
  LMinY: Integer;
  LMaxX: Integer;
  LMaxY: Integer;
begin
  LHasStart := False;
  for LIndex := 0 to High(AThings) do
    if AThings[LIndex].ThingType = PLAYER1_START then
      LHasStart := True;
  if not LHasStart then
    AddIssue(TMcpLevelSeverity.Error, 'NO_PLAYER_START', SNoPlayerStart, -1);

  if (FReport.VertexCount = 0) or not FLumps.ContainsKey(LEVEL_LUMP_VERTEXES) then
    Exit;
  LBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_VERTEXES]);
  SetLength(LVertices, FReport.VertexCount);
  Move(LBytes[0], LVertices[0], FReport.VertexCount * SizeOf(TWadVertex));
  LMinX := LVertices[0].X;
  LMaxX := LMinX;
  LMinY := LVertices[0].Y;
  LMaxY := LMinY;
  for LIndex := 1 to High(LVertices) do
  begin
    if LVertices[LIndex].X < LMinX then
      LMinX := LVertices[LIndex].X;
    if LVertices[LIndex].X > LMaxX then
      LMaxX := LVertices[LIndex].X;
    if LVertices[LIndex].Y < LMinY then
      LMinY := LVertices[LIndex].Y;
    if LVertices[LIndex].Y > LMaxY then
      LMaxY := LVertices[LIndex].Y;
  end;
  for LIndex := 0 to High(AThings) do
    if (AThings[LIndex].X < LMinX) or (AThings[LIndex].X > LMaxX) or (AThings[LIndex].Y < LMinY) or
       (AThings[LIndex].Y > LMaxY) then
      AddIssue(TMcpLevelSeverity.Warning, 'THING_OUTSIDE', Format(SThingOutside,
        [LIndex, AThings[LIndex].ThingType, AThings[LIndex].X, AThings[LIndex].Y]), LIndex);
end;

procedure TMcpLevelChecker.CheckSectors(const ASectorUsed: TArray<Boolean>);
var
  LBytes: TBytes;
  LSectors: TArray<TWadSector>;
  LIndex: Integer;
begin
  LBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_SECTORS]);
  SetLength(LSectors, FReport.SectorCount);
  if FReport.SectorCount > 0 then
    Move(LBytes[0], LSectors[0], FReport.SectorCount * SizeOf(TWadSector));
  for LIndex := 0 to High(LSectors) do
  begin
    if LSectors[LIndex].CeilingHeight < LSectors[LIndex].FloorHeight then
      AddIssue(TMcpLevelSeverity.Warning, 'SECTOR_HEIGHT', Format(SSectorHeight,
        [LIndex, LSectors[LIndex].CeilingHeight, LSectors[LIndex].FloorHeight]), LIndex);
    if not ASectorUsed[LIndex] then
      AddIssue(TMcpLevelSeverity.Warning, 'SECTOR_UNUSED', Format(SSectorUnused, [LIndex]), LIndex);
  end;
end;

procedure TMcpLevelChecker.CheckExit(const ALines: TArray<TCheckedLine>);
var
  LLine: TCheckedLine;
begin
  for LLine in ALines do
    if TMcpGameProfiles.Contains(FProfile.ExitSpecials, LLine.Special) then
      Exit;
  AddIssue(TMcpLevelSeverity.Warning, 'NO_EXIT', SNoExit, -1);
end;

procedure TMcpLevelChecker.MarkSegVertices(const AVertexUsed: TArray<Boolean>);
var
  LBytes: TBytes;
  LSegs: TArray<TWadSeg>;
  LSeg: TWadSeg;
begin
  // the node builder splits lines: the new vertices are used by the segs only
  if not FLumps.ContainsKey(LEVEL_LUMP_SEGS) then
    Exit;
  LBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_SEGS]);
  SetLength(LSegs, Length(LBytes) div SizeOf(TWadSeg));
  if Length(LSegs) > 0 then
    Move(LBytes[0], LSegs[0], Length(LSegs) * SizeOf(TWadSeg));
  for LSeg in LSegs do
  begin
    if Word(LSeg.Vertex1) < Length(AVertexUsed) then
      AVertexUsed[Word(LSeg.Vertex1)] := True;
    if Word(LSeg.Vertex2) < Length(AVertexUsed) then
      AVertexUsed[Word(LSeg.Vertex2)] := True;
  end;
end;

procedure TMcpLevelChecker.CheckBlockmap;
var
  LBytes: TBytes;
  LVertices: TArray<TWadVertex>;
  LDoomLines: TArray<TWadLinedef>;
  LHexenLines: TArray<TWadHexenLinedef>;
  LPoints: TArray<TBlockmapPoint>;
  LLines: TArray<TBlockmapLine>;
  LIndex: Integer;
  LVertex1: Integer;
  LVertex2: Integer;
begin
  if FLumps.ContainsKey(LEVEL_LUMP_BLOCKMAP) then
  begin
    if FBlockmapReader.IsUsable(FSource.ReadEntry(FLumps[LEVEL_LUMP_BLOCKMAP])) then
      Exit;
    AddIssue(TMcpLevelSeverity.Warning, 'BLOCKMAP_UNUSABLE', SBlockmapUnusable, -1);
  end;
  // the engine builds the blockmap when the lump is missing or unusable: it must be able to
  LBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_VERTEXES]);
  SetLength(LVertices, FReport.VertexCount);
  if FReport.VertexCount > 0 then
    Move(LBytes[0], LVertices[0], FReport.VertexCount * SizeOf(TWadVertex));
  SetLength(LPoints, FReport.VertexCount);
  for LIndex := 0 to High(LVertices) do
  begin
    LPoints[LIndex].X := LVertices[LIndex].X * BLOCKMAP_FRACUNIT;
    LPoints[LIndex].Y := LVertices[LIndex].Y * BLOCKMAP_FRACUNIT;
  end;
  LBytes := FSource.ReadEntry(FLumps[LEVEL_LUMP_LINEDEFS]);
  SetLength(LLines, FReport.LinedefCount);
  if FReport.Format = TMcpLevelFormat.Hexen then
  begin
    SetLength(LHexenLines, FReport.LinedefCount);
    if FReport.LinedefCount > 0 then
      Move(LBytes[0], LHexenLines[0], FReport.LinedefCount * SizeOf(TWadHexenLinedef));
  end
  else
  begin
    SetLength(LDoomLines, FReport.LinedefCount);
    if FReport.LinedefCount > 0 then
      Move(LBytes[0], LDoomLines[0], FReport.LinedefCount * SizeOf(TWadLinedef));
  end;
  for LIndex := 0 to High(LLines) do
  begin
    if FReport.Format = TMcpLevelFormat.Hexen then
    begin
      LVertex1 := Word(LHexenLines[LIndex].Vertex1);
      LVertex2 := Word(LHexenLines[LIndex].Vertex2);
    end
    else
    begin
      LVertex1 := Word(LDoomLines[LIndex].Vertex1);
      LVertex2 := Word(LDoomLines[LIndex].Vertex2);
    end;
    LLines[LIndex].X1 := LPoints[LVertex1].X;
    LLines[LIndex].Y1 := LPoints[LVertex1].Y;
    LLines[LIndex].X2 := LPoints[LVertex2].X;
    LLines[LIndex].Y2 := LPoints[LVertex2].Y;
  end;
  try
    FBlockmapBuilder.Build(LPoints, LLines);
  except
    on E: EBlockmapException do
      AddIssue(TMcpLevelSeverity.Error, 'BLOCKMAP_BUILD', Format(SBlockmapBuild, [E.Message]), -1);
  end;
end;

procedure TMcpLevelChecker.Analyze;
var
  LLumps: TArray<TMcpLump>;
  LPair: TPair<string, Integer>;
  LMap: TMcpLevelMap;
  LAnalyzer: TMcpLevelAnalyzer;
  LIssues: TArray<TMcpLevelIssue>;
  LIssue: TMcpLevelIssue;
  LReachability: TMcpReachability;
begin
  for LPair in FLumps do
    LLumps := LLumps + [TMcpLump.Create(LPair.Key, FSource.ReadEntry(LPair.Value))];
  LMap := TMcpLevelLumps.Decode(LLumps);
  LAnalyzer := TMcpLevelAnalyzer.Create;
  try
    LIssues := LAnalyzer.Analyze(LMap, FProfile, LReachability);
  finally
    LAnalyzer.Free;
  end;
  if LReachability.StartSector <> MCP_MAP_NONE then
    FReport.ReachableSectors := LReachability.ReachableCount;
  for LIssue in LIssues do
    AddIssue(LIssue.Severity, LIssue.Code, LIssue.Message, LIssue.ObjectIndex);
end;

function TMcpLevelChecker.Check(const ASource: IWadSource; const AMapName: string;
  const AGame: string): TMcpLevelReport;
var
  LMarker: Integer;
  LThings: TArray<TCheckedThing>;
  LLines: TArray<TCheckedLine>;
  LVertexUsed: TArray<Boolean>;
  LSectorUsed: TArray<Boolean>;
  LUnusedVertices: Integer;
  LIndex: Integer;
  LMaps: string;
  LSegs: Integer;
  LSubsectors: Integer;
  LNodes: Integer;
begin
  LMarker := FindMap(ASource, AMapName);
  if LMarker < 0 then
  begin
    LMaps := string.Join(', ', ListMaps(ASource));
    if LMaps = '' then
      LMaps := SNoMaps;
    raise EMcpToolException.CreateFmt(SMapNotFound, [AMapName, LMaps]);
  end;
  FSource := ASource;
  try
    FIssues.Clear;
    FReport := Default(TMcpLevelReport);
    FReport.ReachableSectors := -1;
    FReport.MapName := UpperCase(ASource.Entries[LMarker].Name);
    FindLumps(LMarker);
    if FLumps.ContainsKey(LUMP_TEXTMAP) then
    begin
      FReport.Format := TMcpLevelFormat.Udmf;
      AddIssue(TMcpLevelSeverity.Warning, 'UDMF_NOT_CHECKED', SUdmfNotChecked, -1);
    end
    else
    begin
      if FLumps.ContainsKey(LEVEL_LUMP_BEHAVIOR) then
        FReport.Format := TMcpLevelFormat.Hexen
      else
        FReport.Format := TMcpLevelFormat.Doom;
      if AGame = '' then
        FProfile := TMcpGameProfiles.ForFormat(FReport.Format)
      else
        FProfile := TMcpGameProfiles.Find(AGame);
      FReport.Game := FProfile.Name;
      ReadThings(LThings);
      ReadLines(LLines);
      ReadLump(LEVEL_LUMP_VERTEXES, SizeOf(TWadVertex), FReport.VertexCount);
      ReadLump(LEVEL_LUMP_SECTORS, SizeOf(TWadSector), FReport.SectorCount);
      SetLength(LVertexUsed, FReport.VertexCount);
      SetLength(LSectorUsed, FReport.SectorCount);
      CheckSides(LSectorUsed);
      CheckLines(LLines, LVertexUsed);
      CheckThings(LThings);
      if FLumps.ContainsKey(LEVEL_LUMP_SECTORS) then
        CheckSectors(LSectorUsed);
      MarkSegVertices(LVertexUsed);
      LUnusedVertices := 0;
      for LIndex := 0 to High(LVertexUsed) do
        if not LVertexUsed[LIndex] then
          Inc(LUnusedVertices);
      if LUnusedVertices > 0 then
        AddIssue(TMcpLevelSeverity.Warning, 'VERTEX_UNUSED', Format(SVertexUnused, [LUnusedVertices]), -1);
      LSegs := 0;
      LSubsectors := 0;
      LNodes := 0;
      if FLumps.ContainsKey(LEVEL_LUMP_SEGS) then
        LSegs := ASource.Entries[FLumps[LEVEL_LUMP_SEGS]].Size;
      if FLumps.ContainsKey(LEVEL_LUMP_SSECTORS) then
        LSubsectors := ASource.Entries[FLumps[LEVEL_LUMP_SSECTORS]].Size;
      if FLumps.ContainsKey(LEVEL_LUMP_NODES) then
        LNodes := ASource.Entries[FLumps[LEVEL_LUMP_NODES]].Size;
      // a map of one convex sector has one subsector and no node at all (r_main handles numnodes = 0)
      FReport.HasNodes := (LSegs > 0) and (LSubsectors > 0) and
        ((LNodes > 0) or (LSubsectors = SizeOf(TWadSubsector)));
      if not FReport.HasNodes then
        AddIssue(TMcpLevelSeverity.Warning, 'NODES_MISSING', SNodesMissing, -1);
      CheckExit(LLines);
      // the geometry can be read only when every index is valid
      if FReport.ErrorCount = 0 then
      begin
        CheckBlockmap;
        Analyze;
      end;
    end;
    FReport.Issues := FIssues.ToArray;
    Result := FReport;
  finally
    FSource := nil;
  end;
end;

end.
