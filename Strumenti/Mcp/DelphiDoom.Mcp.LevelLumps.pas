{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a map in memory to and from its binary lumps       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelLumps;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.LevelMap.Types;

type
  /// <summary>
  ///   Writes a TMcpLevelMap as the lumps THINGS, LINEDEFS, SIDEDEFS, VERTEXES, SECTORS (and
  ///   BEHAVIOR for Hexen) of the Doom or Hexen format, and reads them back. Values that do not
  ///   fit the binary records are an EMcpToolException that names the object
  /// </summary>
  TMcpLevelLumps = class
  strict private
    class procedure CheckRange(AValue, AMinimum, AMaximum: Integer; const AObject: string;
      AIndex: Integer; const AField: string); static;
    class function Name8ToString(const AName: array of AnsiChar): string; static;
    class procedure StringToName8(const AText: string; var AName: array of AnsiChar; const AObject: string;
      AIndex: Integer); static;
    class function EncodeThings(const AMap: TMcpLevelMap): TBytes; static;
    class function EncodeLines(const AMap: TMcpLevelMap): TBytes; static;
    class function EncodeSides(const AMap: TMcpLevelMap): TBytes; static;
    class function EncodeVertices(const AMap: TMcpLevelMap): TBytes; static;
    class function EncodeSectors(const AMap: TMcpLevelMap): TBytes; static;
    class function FindLump(const ALumps: TArray<TMcpLump>; const AName: string; ARecordSize: Integer;
      out ACount: Integer): TBytes; static;
  public
    /// <summary>The lumps of AMap after its marker, without nodes, in the order of the WAD</summary>
    class function Encode(const AMap: TMcpLevelMap): TArray<TMcpLump>; static;
    /// <summary>
    ///   The map of the lumps ALumps (the ones after a marker); Hexen when BEHAVIOR is there.
    ///   EMcpToolException when a lump is missing or its size is not a multiple of its record
    /// </summary>
    class function Decode(const ALumps: TArray<TMcpLump>): TMcpLevelMap; static;
    /// <summary>A side index of the binary format (-1 or $FFFF means none) as MCP_MAP_NONE or the index</summary>
    class function SideFromWord(AValue: Integer): Integer; static;
  end;

implementation

uses
  DelphiDoom.Wad.Level.Types,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types;

const
  NO_SIDE_WORD = $FFFF;
  SMALLINT_MINIMUM = -32768;
  SMALLINT_MAXIMUM = 32767;
  // indices of vertices, sides and sectors are read as unsigned words, like the ports do
  INDEX_MAXIMUM = 65534;
  OBJECT_THING = 'thing';
  OBJECT_LINE = 'line';
  OBJECT_SIDE = 'side';
  OBJECT_VERTEX = 'vertex';
  OBJECT_SECTOR = 'sector';

resourcestring
  SOutOfRange = 'The %s %d has %s = %d, outside %d..%d of the binary format';
  STextureTooLong = 'The %s %d has the name "%s": names have 1 to 8 characters';
  STextureCharacter = 'The %s %d has the name "%s": only ASCII characters are allowed';
  SMissingLump = 'The map has no %s lump';
  SBadLumpSize = 'The size of %s (%d bytes) is not a multiple of %d';

{ TMcpLevelLumps }

class procedure TMcpLevelLumps.CheckRange(AValue, AMinimum, AMaximum: Integer; const AObject: string;
  AIndex: Integer; const AField: string);
begin
  if (AValue < AMinimum) or (AValue > AMaximum) then
    raise EMcpToolException.CreateFmt(SOutOfRange, [AObject, AIndex, AField, AValue, AMinimum, AMaximum]);
end;

class function TMcpLevelLumps.SideFromWord(AValue: Integer): Integer;
begin
  Result := Word(AValue);
  if Result = NO_SIDE_WORD then
    Result := MCP_MAP_NONE;
end;

class function TMcpLevelLumps.Name8ToString(const AName: array of AnsiChar): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := Low(AName) to High(AName) do
  begin
    if AName[LIndex] = #0 then
      Break;
    Result := Result + Char(Ord(AName[LIndex]));
  end;
end;

class procedure TMcpLevelLumps.StringToName8(const AText: string; var AName: array of AnsiChar;
  const AObject: string; AIndex: Integer);
var
  LIndex: Integer;
begin
  FillChar(AName[0], Length(AName), 0);
  // an empty name stays eight zero bytes, as some maps have it: a map read and written again is unchanged
  if Length(AText) > Length(AName) then
    raise EMcpToolException.CreateFmt(STextureTooLong, [AObject, AIndex, AText]);
  for LIndex := 1 to Length(AText) do
  begin
    if (Ord(AText[LIndex]) <= 32) or (Ord(AText[LIndex]) > 126) then
      raise EMcpToolException.CreateFmt(STextureCharacter, [AObject, AIndex, AText]);
    AName[LIndex - 1] := AnsiChar(Ord(UpCase(AText[LIndex])) and $FF);
  end;
end;

class function TMcpLevelLumps.EncodeThings(const AMap: TMcpLevelMap): TBytes;
var
  LIndex: Integer;
  LArgument: Integer;
  LThing: TMcpMapThing;
  LDoom: TArray<TWadThing>;
  LHexen: TArray<TWadHexenThing>;
begin
  for LIndex := 0 to High(AMap.Things) do
  begin
    LThing := AMap.Things[LIndex];
    CheckRange(LThing.X, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'x');
    CheckRange(LThing.Y, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'y');
    CheckRange(LThing.Angle, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'angle');
    CheckRange(LThing.ThingType, 0, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'type');
    CheckRange(LThing.Flags, 0, $FFFF, OBJECT_THING, LIndex, 'flags');
  end;
  if AMap.Format = TMcpLevelFormat.Hexen then
  begin
    SetLength(LHexen, Length(AMap.Things));
    for LIndex := 0 to High(AMap.Things) do
    begin
      LThing := AMap.Things[LIndex];
      CheckRange(LThing.Tid, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'tid');
      CheckRange(LThing.Z, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_THING, LIndex, 'z');
      CheckRange(LThing.Special, 0, 255, OBJECT_THING, LIndex, 'special');
      LHexen[LIndex] := Default(TWadHexenThing);
      LHexen[LIndex].Tid := LThing.Tid;
      LHexen[LIndex].X := LThing.X;
      LHexen[LIndex].Y := LThing.Y;
      LHexen[LIndex].Z := LThing.Z;
      LHexen[LIndex].Angle := LThing.Angle;
      LHexen[LIndex].ThingType := LThing.ThingType;
      LHexen[LIndex].Options := SmallInt(Word(LThing.Flags));
      LHexen[LIndex].Special := LThing.Special;
      for LArgument := 0 to MCP_SPECIAL_ARGUMENTS - 1 do
        LHexen[LIndex].Arguments[LArgument] := LThing.Arguments[LArgument];
    end;
    SetLength(Result, Length(LHexen) * SizeOf(TWadHexenThing));
    if Length(Result) > 0 then
      Move(LHexen[0], Result[0], Length(Result));
  end
  else
  begin
    SetLength(LDoom, Length(AMap.Things));
    for LIndex := 0 to High(AMap.Things) do
    begin
      LThing := AMap.Things[LIndex];
      LDoom[LIndex].X := LThing.X;
      LDoom[LIndex].Y := LThing.Y;
      LDoom[LIndex].Angle := LThing.Angle;
      LDoom[LIndex].ThingType := LThing.ThingType;
      LDoom[LIndex].Options := SmallInt(Word(LThing.Flags));
    end;
    SetLength(Result, Length(LDoom) * SizeOf(TWadThing));
    if Length(Result) > 0 then
      Move(LDoom[0], Result[0], Length(Result));
  end;
end;

class function TMcpLevelLumps.EncodeLines(const AMap: TMcpLevelMap): TBytes;
var
  LIndex: Integer;
  LArgument: Integer;
  LLine: TMcpMapLine;
  LDoom: TArray<TWadLinedef>;
  LHexen: TArray<TWadHexenLinedef>;
begin
  for LIndex := 0 to High(AMap.Lines) do
  begin
    LLine := AMap.Lines[LIndex];
    CheckRange(LLine.Vertex1, 0, INDEX_MAXIMUM, OBJECT_LINE, LIndex, 'vertex1');
    CheckRange(LLine.Vertex2, 0, INDEX_MAXIMUM, OBJECT_LINE, LIndex, 'vertex2');
    CheckRange(LLine.FrontSide, MCP_MAP_NONE, INDEX_MAXIMUM, OBJECT_LINE, LIndex, 'front');
    CheckRange(LLine.BackSide, MCP_MAP_NONE, INDEX_MAXIMUM, OBJECT_LINE, LIndex, 'back');
    CheckRange(LLine.Flags, 0, $FFFF, OBJECT_LINE, LIndex, 'flags');
  end;
  if AMap.Format = TMcpLevelFormat.Hexen then
  begin
    SetLength(LHexen, Length(AMap.Lines));
    for LIndex := 0 to High(AMap.Lines) do
    begin
      LLine := AMap.Lines[LIndex];
      CheckRange(LLine.Special, 0, 255, OBJECT_LINE, LIndex, 'special');
      LHexen[LIndex].Vertex1 := SmallInt(Word(LLine.Vertex1));
      LHexen[LIndex].Vertex2 := SmallInt(Word(LLine.Vertex2));
      LHexen[LIndex].Flags := SmallInt(Word(LLine.Flags));
      LHexen[LIndex].Special := LLine.Special;
      for LArgument := 0 to MCP_SPECIAL_ARGUMENTS - 1 do
        LHexen[LIndex].Arguments[LArgument] := LLine.Arguments[LArgument];
      LHexen[LIndex].SideNumber[0] := SmallInt(Word(LLine.FrontSide));
      LHexen[LIndex].SideNumber[1] := SmallInt(Word(LLine.BackSide));
    end;
    SetLength(Result, Length(LHexen) * SizeOf(TWadHexenLinedef));
    if Length(Result) > 0 then
      Move(LHexen[0], Result[0], Length(Result));
  end
  else
  begin
    SetLength(LDoom, Length(AMap.Lines));
    for LIndex := 0 to High(AMap.Lines) do
    begin
      LLine := AMap.Lines[LIndex];
      CheckRange(LLine.Special, 0, $FFFF, OBJECT_LINE, LIndex, 'special');
      CheckRange(LLine.Tag, SMALLINT_MINIMUM, $FFFF, OBJECT_LINE, LIndex, 'tag');
      LDoom[LIndex].Vertex1 := SmallInt(Word(LLine.Vertex1));
      LDoom[LIndex].Vertex2 := SmallInt(Word(LLine.Vertex2));
      LDoom[LIndex].Flags := SmallInt(Word(LLine.Flags));
      LDoom[LIndex].Special := SmallInt(Word(LLine.Special));
      LDoom[LIndex].Tag := SmallInt(Word(LLine.Tag));
      LDoom[LIndex].SideNumber[0] := SmallInt(Word(LLine.FrontSide));
      LDoom[LIndex].SideNumber[1] := SmallInt(Word(LLine.BackSide));
    end;
    SetLength(Result, Length(LDoom) * SizeOf(TWadLinedef));
    if Length(Result) > 0 then
      Move(LDoom[0], Result[0], Length(Result));
  end;
end;

class function TMcpLevelLumps.EncodeSides(const AMap: TMcpLevelMap): TBytes;
var
  LIndex: Integer;
  LSide: TMcpMapSide;
  LRecords: TArray<TWadSidedef>;
begin
  SetLength(LRecords, Length(AMap.Sides));
  for LIndex := 0 to High(AMap.Sides) do
  begin
    LSide := AMap.Sides[LIndex];
    CheckRange(LSide.OffsetX, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_SIDE, LIndex, 'offsetX');
    CheckRange(LSide.OffsetY, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_SIDE, LIndex, 'offsetY');
    CheckRange(LSide.Sector, 0, INDEX_MAXIMUM, OBJECT_SIDE, LIndex, 'sector');
    LRecords[LIndex].TextureOffset := LSide.OffsetX;
    LRecords[LIndex].RowOffset := LSide.OffsetY;
    StringToName8(LSide.UpperTexture, LRecords[LIndex].TopTexture, OBJECT_SIDE, LIndex);
    StringToName8(LSide.LowerTexture, LRecords[LIndex].BottomTexture, OBJECT_SIDE, LIndex);
    StringToName8(LSide.MiddleTexture, LRecords[LIndex].MiddleTexture, OBJECT_SIDE, LIndex);
    LRecords[LIndex].Sector := SmallInt(Word(LSide.Sector));
  end;
  SetLength(Result, Length(LRecords) * SizeOf(TWadSidedef));
  if Length(Result) > 0 then
    Move(LRecords[0], Result[0], Length(Result));
end;

class function TMcpLevelLumps.EncodeVertices(const AMap: TMcpLevelMap): TBytes;
var
  LIndex: Integer;
  LRecords: TArray<TWadVertex>;
begin
  SetLength(LRecords, Length(AMap.Vertices));
  for LIndex := 0 to High(AMap.Vertices) do
  begin
    CheckRange(AMap.Vertices[LIndex].X, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_VERTEX, LIndex, 'x');
    CheckRange(AMap.Vertices[LIndex].Y, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_VERTEX, LIndex, 'y');
    LRecords[LIndex].X := AMap.Vertices[LIndex].X;
    LRecords[LIndex].Y := AMap.Vertices[LIndex].Y;
  end;
  SetLength(Result, Length(LRecords) * SizeOf(TWadVertex));
  if Length(Result) > 0 then
    Move(LRecords[0], Result[0], Length(Result));
end;

class function TMcpLevelLumps.EncodeSectors(const AMap: TMcpLevelMap): TBytes;
var
  LIndex: Integer;
  LSector: TMcpMapSector;
  LRecords: TArray<TWadSector>;
begin
  SetLength(LRecords, Length(AMap.Sectors));
  for LIndex := 0 to High(AMap.Sectors) do
  begin
    LSector := AMap.Sectors[LIndex];
    CheckRange(LSector.FloorHeight, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_SECTOR, LIndex, 'floor');
    CheckRange(LSector.CeilingHeight, SMALLINT_MINIMUM, SMALLINT_MAXIMUM, OBJECT_SECTOR, LIndex, 'ceiling');
    CheckRange(LSector.LightLevel, 0, 255, OBJECT_SECTOR, LIndex, 'light');
    CheckRange(LSector.Special, 0, $FFFF, OBJECT_SECTOR, LIndex, 'special');
    CheckRange(LSector.Tag, SMALLINT_MINIMUM, $FFFF, OBJECT_SECTOR, LIndex, 'tag');
    LRecords[LIndex].FloorHeight := LSector.FloorHeight;
    LRecords[LIndex].CeilingHeight := LSector.CeilingHeight;
    StringToName8(LSector.FloorTexture, LRecords[LIndex].FloorTexture, OBJECT_SECTOR, LIndex);
    StringToName8(LSector.CeilingTexture, LRecords[LIndex].CeilingTexture, OBJECT_SECTOR, LIndex);
    LRecords[LIndex].LightLevel := LSector.LightLevel;
    LRecords[LIndex].Special := SmallInt(Word(LSector.Special));
    LRecords[LIndex].Tag := SmallInt(Word(LSector.Tag));
  end;
  SetLength(Result, Length(LRecords) * SizeOf(TWadSector));
  if Length(Result) > 0 then
    Move(LRecords[0], Result[0], Length(Result));
end;

class function TMcpLevelLumps.Encode(const AMap: TMcpLevelMap): TArray<TMcpLump>;
begin
  Result := [TMcpLump.Create(LEVEL_LUMP_THINGS, EncodeThings(AMap)),
    TMcpLump.Create(LEVEL_LUMP_LINEDEFS, EncodeLines(AMap)),
    TMcpLump.Create(LEVEL_LUMP_SIDEDEFS, EncodeSides(AMap)),
    TMcpLump.Create(LEVEL_LUMP_VERTEXES, EncodeVertices(AMap)),
    TMcpLump.Create(LEVEL_LUMP_SECTORS, EncodeSectors(AMap))];
  if AMap.Format = TMcpLevelFormat.Hexen then
    Result := Result + [TMcpLump.Create(LEVEL_LUMP_BEHAVIOR, AMap.Behavior)];
end;

class function TMcpLevelLumps.FindLump(const ALumps: TArray<TMcpLump>; const AName: string;
  ARecordSize: Integer; out ACount: Integer): TBytes;
var
  LLump: TMcpLump;
begin
  for LLump in ALumps do
    if SameText(LLump.Name, AName) then
    begin
      if Length(LLump.Data) mod ARecordSize <> 0 then
        raise EMcpToolException.CreateFmt(SBadLumpSize, [AName, Length(LLump.Data), ARecordSize]);
      ACount := Length(LLump.Data) div ARecordSize;
      Exit(LLump.Data);
    end;
  raise EMcpToolException.CreateFmt(SMissingLump, [AName]);
end;

class function TMcpLevelLumps.Decode(const ALumps: TArray<TMcpLump>): TMcpLevelMap;
var
  LLump: TMcpLump;
  LBytes: TBytes;
  LCount: Integer;
  LIndex: Integer;
  LArgument: Integer;
  LDoomThings: TArray<TWadThing>;
  LHexenThings: TArray<TWadHexenThing>;
  LDoomLines: TArray<TWadLinedef>;
  LHexenLines: TArray<TWadHexenLinedef>;
  LSides: TArray<TWadSidedef>;
  LVertices: TArray<TWadVertex>;
  LSectors: TArray<TWadSector>;
begin
  Result := Default(TMcpLevelMap);
  Result.Format := TMcpLevelFormat.Doom;
  for LLump in ALumps do
    if SameText(LLump.Name, LEVEL_LUMP_BEHAVIOR) then
    begin
      Result.Format := TMcpLevelFormat.Hexen;
      Result.Behavior := Copy(LLump.Data);
    end;

  if Result.Format = TMcpLevelFormat.Hexen then
  begin
    LBytes := FindLump(ALumps, LEVEL_LUMP_THINGS, SizeOf(TWadHexenThing), LCount);
    SetLength(LHexenThings, LCount);
    if LCount > 0 then
      Move(LBytes[0], LHexenThings[0], LCount * SizeOf(TWadHexenThing));
    SetLength(Result.Things, LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      Result.Things[LIndex].Tid := LHexenThings[LIndex].Tid;
      Result.Things[LIndex].X := LHexenThings[LIndex].X;
      Result.Things[LIndex].Y := LHexenThings[LIndex].Y;
      Result.Things[LIndex].Z := LHexenThings[LIndex].Z;
      Result.Things[LIndex].Angle := LHexenThings[LIndex].Angle;
      Result.Things[LIndex].ThingType := LHexenThings[LIndex].ThingType;
      Result.Things[LIndex].Flags := Word(LHexenThings[LIndex].Options);
      Result.Things[LIndex].Special := LHexenThings[LIndex].Special;
      for LArgument := 0 to MCP_SPECIAL_ARGUMENTS - 1 do
        Result.Things[LIndex].Arguments[LArgument] := LHexenThings[LIndex].Arguments[LArgument];
    end;
    LBytes := FindLump(ALumps, LEVEL_LUMP_LINEDEFS, SizeOf(TWadHexenLinedef), LCount);
    SetLength(LHexenLines, LCount);
    if LCount > 0 then
      Move(LBytes[0], LHexenLines[0], LCount * SizeOf(TWadHexenLinedef));
    SetLength(Result.Lines, LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      Result.Lines[LIndex] := Default(TMcpMapLine);
      Result.Lines[LIndex].Vertex1 := Word(LHexenLines[LIndex].Vertex1);
      Result.Lines[LIndex].Vertex2 := Word(LHexenLines[LIndex].Vertex2);
      Result.Lines[LIndex].Flags := Word(LHexenLines[LIndex].Flags);
      Result.Lines[LIndex].Special := LHexenLines[LIndex].Special;
      for LArgument := 0 to MCP_SPECIAL_ARGUMENTS - 1 do
        Result.Lines[LIndex].Arguments[LArgument] := LHexenLines[LIndex].Arguments[LArgument];
      Result.Lines[LIndex].FrontSide := SideFromWord(LHexenLines[LIndex].SideNumber[0]);
      Result.Lines[LIndex].BackSide := SideFromWord(LHexenLines[LIndex].SideNumber[1]);
    end;
  end
  else
  begin
    LBytes := FindLump(ALumps, LEVEL_LUMP_THINGS, SizeOf(TWadThing), LCount);
    SetLength(LDoomThings, LCount);
    if LCount > 0 then
      Move(LBytes[0], LDoomThings[0], LCount * SizeOf(TWadThing));
    SetLength(Result.Things, LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      Result.Things[LIndex] := Default(TMcpMapThing);
      Result.Things[LIndex].X := LDoomThings[LIndex].X;
      Result.Things[LIndex].Y := LDoomThings[LIndex].Y;
      Result.Things[LIndex].Angle := LDoomThings[LIndex].Angle;
      Result.Things[LIndex].ThingType := LDoomThings[LIndex].ThingType;
      Result.Things[LIndex].Flags := Word(LDoomThings[LIndex].Options);
    end;
    LBytes := FindLump(ALumps, LEVEL_LUMP_LINEDEFS, SizeOf(TWadLinedef), LCount);
    SetLength(LDoomLines, LCount);
    if LCount > 0 then
      Move(LBytes[0], LDoomLines[0], LCount * SizeOf(TWadLinedef));
    SetLength(Result.Lines, LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      Result.Lines[LIndex] := Default(TMcpMapLine);
      Result.Lines[LIndex].Vertex1 := Word(LDoomLines[LIndex].Vertex1);
      Result.Lines[LIndex].Vertex2 := Word(LDoomLines[LIndex].Vertex2);
      Result.Lines[LIndex].Flags := Word(LDoomLines[LIndex].Flags);
      Result.Lines[LIndex].Special := Word(LDoomLines[LIndex].Special);
      Result.Lines[LIndex].Tag := Word(LDoomLines[LIndex].Tag);
      Result.Lines[LIndex].FrontSide := SideFromWord(LDoomLines[LIndex].SideNumber[0]);
      Result.Lines[LIndex].BackSide := SideFromWord(LDoomLines[LIndex].SideNumber[1]);
    end;
  end;

  LBytes := FindLump(ALumps, LEVEL_LUMP_SIDEDEFS, SizeOf(TWadSidedef), LCount);
  SetLength(LSides, LCount);
  if LCount > 0 then
    Move(LBytes[0], LSides[0], LCount * SizeOf(TWadSidedef));
  SetLength(Result.Sides, LCount);
  for LIndex := 0 to LCount - 1 do
  begin
    Result.Sides[LIndex].OffsetX := LSides[LIndex].TextureOffset;
    Result.Sides[LIndex].OffsetY := LSides[LIndex].RowOffset;
    Result.Sides[LIndex].UpperTexture := Name8ToString(LSides[LIndex].TopTexture);
    Result.Sides[LIndex].LowerTexture := Name8ToString(LSides[LIndex].BottomTexture);
    Result.Sides[LIndex].MiddleTexture := Name8ToString(LSides[LIndex].MiddleTexture);
    Result.Sides[LIndex].Sector := Word(LSides[LIndex].Sector);
  end;

  LBytes := FindLump(ALumps, LEVEL_LUMP_VERTEXES, SizeOf(TWadVertex), LCount);
  SetLength(LVertices, LCount);
  if LCount > 0 then
    Move(LBytes[0], LVertices[0], LCount * SizeOf(TWadVertex));
  SetLength(Result.Vertices, LCount);
  for LIndex := 0 to LCount - 1 do
  begin
    Result.Vertices[LIndex].X := LVertices[LIndex].X;
    Result.Vertices[LIndex].Y := LVertices[LIndex].Y;
  end;

  LBytes := FindLump(ALumps, LEVEL_LUMP_SECTORS, SizeOf(TWadSector), LCount);
  SetLength(LSectors, LCount);
  if LCount > 0 then
    Move(LBytes[0], LSectors[0], LCount * SizeOf(TWadSector));
  SetLength(Result.Sectors, LCount);
  for LIndex := 0 to LCount - 1 do
  begin
    Result.Sectors[LIndex].FloorHeight := LSectors[LIndex].FloorHeight;
    Result.Sectors[LIndex].CeilingHeight := LSectors[LIndex].CeilingHeight;
    Result.Sectors[LIndex].FloorTexture := Name8ToString(LSectors[LIndex].FloorTexture);
    Result.Sectors[LIndex].CeilingTexture := Name8ToString(LSectors[LIndex].CeilingTexture);
    Result.Sectors[LIndex].LightLevel := LSectors[LIndex].LightLevel;
    Result.Sectors[LIndex].Special := Word(LSectors[LIndex].Special);
    Result.Sectors[LIndex].Tag := Word(LSectors[LIndex].Tag);
  end;
end;

end.
