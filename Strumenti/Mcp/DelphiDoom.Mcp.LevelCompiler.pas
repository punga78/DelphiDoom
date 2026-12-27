{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - rooms and lines of a description to a Doom map     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelCompiler;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.LevelDescription.Types;

type
  /// <summary>
  ///   Turns the rooms of a level description into vertices, lines, sides and sectors. Each room
  ///   is turned clockwise (the inside to the right of every wall, the front side of Doom); every
  ///   wall is split at the corners of other rooms that lie on it, so that two rooms sharing a
  ///   stretch of wall share the same lines. Each wall looks at the rooms just to its right and
  ///   to its left, the innermost one winning (then the first in the description): a wall
  ///   between two rooms becomes a two-sided line, a wall of a room inside another (a platform)
  ///   a two-sided line towards the room around it, a wall of a void room (a pillar) a one-sided
  ///   line of the room around it. Walls that cross, rooms that cross themselves, void rooms
  ///   outside every room and rooms left without walls are refused with a message that names the
  ///   rooms and the point. Then the lines of the description give specials, tags, flags and
  ///   textures to the lines that lie on them
  /// </summary>
  TMcpLevelCompiler = class
  strict private
    type
      TEdge = record
        Vertex1: Integer;
        Vertex2: Integer;
        Room: Integer;
      end;
  strict private
    FDescription: TMcpLevelDescription;
    FRooms: TArray<TArray<TMcpPoint>>;
    FAreas: TArray<Int64>;
    FVertexIndex: TDictionary<Int64, Integer>;
    FVertices: TList<TMcpPoint>;
    FEdges: TList<TEdge>;
    FSectorOfRoom: TArray<Integer>;
    FMap: TMcpLevelMap;
    class function PointKey(const APoint: TMcpPoint): Int64; static;
    class function Cross(const AOrigin, AFirst, ASecond: TMcpPoint): Int64; static;
    class function SegmentsCross(const AStart1, AEnd1, AStart2, AEnd2: TMcpPoint): Boolean; static;
    class function PointInPolygon(const APolygon: TArray<TMcpPoint>; AX, AY: Double): Boolean; static;
    function RoomName(ARoom: Integer): string;
    procedure PrepareRooms;
    procedure CollectVertices;
    procedure SplitEdges;
    procedure CheckCrossings;
    function RoomBeside(const AEdge: TEdge; ARight: Boolean): Integer;
    function AddSide(ARoom: Integer; const AUpper, AMiddle, ALower: string): Integer;
    procedure AddLine(AVertex1, AVertex2, AFrontRoom, ABackRoom: Integer);
    procedure MakeLines;
    procedure ApplySide(const ASide: TMcpSideDescription; ASideIndex, ADescription: Integer; const AName: string);
    procedure ApplyLines;
  public
    /// <summary>Creates the lists</summary>
    constructor Create;
    /// <summary>Frees the lists</summary>
    destructor Destroy; override;
    /// <summary>The map of ADescription, without nodes; EMcpToolException when it cannot be built</summary>
    function Compile(const ADescription: TMcpLevelDescription): TMcpLevelMap;
  end;

implementation

uses
  System.Math,
  System.Generics.Defaults,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LevelCheck.Types;

const
  // how far from the middle of a wall the point that finds the room behind it lies
  SIDE_OFFSET = 1 / 64;
  SKY_FLAT = 'F_SKY1';
  MAX_VERTICES = 65535;

resourcestring
  SRoomName = 'sectors[%d] ("%s")';
  STooFewCorners = '%s has fewer than 3 different corners';
  SZeroArea = '%s has no area: its corners lie on one line';
  SSelfCrossing = '%s crosses itself near (%d, %d)';
  SWallsCross = 'The walls of %s and %s cross between (%d, %d)-(%d, %d) and (%d, %d)-(%d, %d)';
  STooManyWalls = 'More than two rooms share the wall (%d, %d)-(%d, %d)';
  SVoidOutside = '%s is void but lies inside no room';
  SHidden = '%s lies under other rooms and gets no wall: two rooms cannot have the same floor';
  STooManyVertices = 'The map has %d corners: the format allows %d';
  SNoLine = 'lines[%d]: no wall of the map lies on (%d, %d)-(%d, %d); a line must follow the walls of the rooms';
  SNoBackSide = 'lines[%d]: the wall (%d, %d)-(%d, %d) has no %s side to change (it is one-sided)';
  SBackName = 'back';
  SFrontName = 'front';

{ TMcpLevelCompiler }

constructor TMcpLevelCompiler.Create;
begin
  inherited Create;
  FVertexIndex := TDictionary<Int64, Integer>.Create;
  FVertices := TList<TMcpPoint>.Create;
  FEdges := TList<TEdge>.Create;
end;

destructor TMcpLevelCompiler.Destroy;
begin
  FEdges.Free;
  FVertices.Free;
  FVertexIndex.Free;
  inherited Destroy;
end;

class function TMcpLevelCompiler.PointKey(const APoint: TMcpPoint): Int64;
begin
  Result := (Int64(APoint.X) shl 32) or Int64(Cardinal(APoint.Y));
end;

class function TMcpLevelCompiler.Cross(const AOrigin, AFirst, ASecond: TMcpPoint): Int64;
begin
  Result := Int64(AFirst.X - AOrigin.X) * (ASecond.Y - AOrigin.Y) -
    Int64(AFirst.Y - AOrigin.Y) * (ASecond.X - AOrigin.X);
end;

class function TMcpLevelCompiler.SegmentsCross(const AStart1, AEnd1, AStart2, AEnd2: TMcpPoint): Boolean;
var
  LSide1: Int64;
  LSide2: Int64;
  LSide3: Int64;
  LSide4: Int64;
begin
  // a proper crossing: each segment has the ends of the other strictly on its two sides
  LSide1 := Cross(AStart1, AEnd1, AStart2);
  LSide2 := Cross(AStart1, AEnd1, AEnd2);
  LSide3 := Cross(AStart2, AEnd2, AStart1);
  LSide4 := Cross(AStart2, AEnd2, AEnd1);
  Result := (Sign(LSide1) * Sign(LSide2) < 0) and (Sign(LSide3) * Sign(LSide4) < 0);
end;

class function TMcpLevelCompiler.PointInPolygon(const APolygon: TArray<TMcpPoint>; AX, AY: Double): Boolean;
var
  LIndex: Integer;
  LPrevious: Integer;
  LX1: Double;
  LY1: Double;
  LX2: Double;
  LY2: Double;
begin
  Result := False;
  LPrevious := High(APolygon);
  for LIndex := 0 to High(APolygon) do
  begin
    LX1 := APolygon[LPrevious].X;
    LY1 := APolygon[LPrevious].Y;
    LX2 := APolygon[LIndex].X;
    LY2 := APolygon[LIndex].Y;
    if ((LY1 > AY) <> (LY2 > AY)) and (AX < LX1 + (AY - LY1) * (LX2 - LX1) / (LY2 - LY1)) then
      Result := not Result;
    LPrevious := LIndex;
  end;
end;

function TMcpLevelCompiler.RoomName(ARoom: Integer): string;
begin
  Result := Format(SRoomName, [ARoom, FDescription.Rooms[ARoom].Id]);
end;

procedure TMcpLevelCompiler.PrepareRooms;
var
  LRoom: Integer;
  LPoints: TList<TMcpPoint>;
  LPoint: TMcpPoint;
  LIndex: Integer;
  LOther: Integer;
  LCount: Integer;
  LArea: Int64;
begin
  SetLength(FRooms, Length(FDescription.Rooms));
  SetLength(FAreas, Length(FDescription.Rooms));
  LPoints := TList<TMcpPoint>.Create;
  try
    for LRoom := 0 to High(FDescription.Rooms) do
    begin
      // a corner repeated next to itself (or the last equal to the first) is dropped
      LPoints.Clear;
      for LPoint in FDescription.Rooms[LRoom].Points do
        if (LPoints.Count = 0) or (PointKey(LPoints.Last) <> PointKey(LPoint)) then
          LPoints.Add(LPoint);
      while (LPoints.Count > 1) and (PointKey(LPoints.First) = PointKey(LPoints.Last)) do
        LPoints.Delete(LPoints.Count - 1);
      if LPoints.Count < 3 then
        raise EMcpToolException.CreateFmt(STooFewCorners, [RoomName(LRoom)]);
      LCount := LPoints.Count;
      // twice the signed area: positive when the corners go counterclockwise (y up)
      LArea := 0;
      for LIndex := 0 to LCount - 1 do
        LArea := LArea + Int64(LPoints[LIndex].X) * LPoints[(LIndex + 1) mod LCount].Y -
          Int64(LPoints[(LIndex + 1) mod LCount].X) * LPoints[LIndex].Y;
      if LArea = 0 then
        raise EMcpToolException.CreateFmt(SZeroArea, [RoomName(LRoom)]);
      if LArea > 0 then
        LPoints.Reverse;
      FAreas[LRoom] := Abs(LArea);
      for LIndex := 0 to LCount - 1 do
        for LOther := LIndex + 2 to LCount - 1 do
        begin
          if (LIndex = 0) and (LOther = LCount - 1) then
            Continue;
          if SegmentsCross(LPoints[LIndex], LPoints[(LIndex + 1) mod LCount], LPoints[LOther],
            LPoints[(LOther + 1) mod LCount]) then
            raise EMcpToolException.CreateFmt(SSelfCrossing, [RoomName(LRoom), LPoints[LOther].X, LPoints[LOther].Y]);
        end;
      FRooms[LRoom] := LPoints.ToArray;
    end;
  finally
    LPoints.Free;
  end;
end;

procedure TMcpLevelCompiler.CollectVertices;
var
  LRoom: Integer;
  LPoint: TMcpPoint;
begin
  for LRoom := 0 to High(FRooms) do
    for LPoint in FRooms[LRoom] do
      if not FVertexIndex.ContainsKey(PointKey(LPoint)) then
      begin
        FVertexIndex.Add(PointKey(LPoint), FVertices.Count);
        FVertices.Add(LPoint);
      end;
  if FVertices.Count > MAX_VERTICES then
    raise EMcpToolException.CreateFmt(STooManyVertices, [FVertices.Count, MAX_VERTICES]);
end;

procedure TMcpLevelCompiler.SplitEdges;
var
  LRoom: Integer;
  LIndex: Integer;
  LStart: TMcpPoint;
  LEnd: TMcpPoint;
  LVertex: Integer;
  LPoint: TMcpPoint;
  LLength: Int64;
  LDot: Int64;
  LSplits: TList<TPair<Int64, Integer>>;
  LPrevious: Integer;
  LSplit: TPair<Int64, Integer>;
  LEdge: TEdge;
begin
  LSplits := TList<TPair<Int64, Integer>>.Create;
  try
    for LRoom := 0 to High(FRooms) do
      for LIndex := 0 to High(FRooms[LRoom]) do
      begin
        LStart := FRooms[LRoom][LIndex];
        LEnd := FRooms[LRoom][(LIndex + 1) mod Length(FRooms[LRoom])];
        LLength := Int64(LEnd.X - LStart.X) * (LEnd.X - LStart.X) + Int64(LEnd.Y - LStart.Y) * (LEnd.Y - LStart.Y);
        // the corners of every room that lie inside this wall, in order along it
        LSplits.Clear;
        for LVertex := 0 to FVertices.Count - 1 do
        begin
          LPoint := FVertices[LVertex];
          if Cross(LStart, LEnd, LPoint) <> 0 then
            Continue;
          LDot := Int64(LPoint.X - LStart.X) * (LEnd.X - LStart.X) + Int64(LPoint.Y - LStart.Y) * (LEnd.Y - LStart.Y);
          if (LDot > 0) and (LDot < LLength) then
            LSplits.Add(TPair<Int64, Integer>.Create(LDot, LVertex));
        end;
        LSplits.Sort(TComparer<TPair<Int64, Integer>>.Construct(
          function(const ALeft, ARight: TPair<Int64, Integer>): Integer
          begin
            Result := CompareValue(ALeft.Key, ARight.Key);
          end));
        LPrevious := FVertexIndex[PointKey(LStart)];
        LEdge.Room := LRoom;
        for LSplit in LSplits do
        begin
          LEdge.Vertex1 := LPrevious;
          LEdge.Vertex2 := LSplit.Value;
          FEdges.Add(LEdge);
          LPrevious := LSplit.Value;
        end;
        LEdge.Vertex1 := LPrevious;
        LEdge.Vertex2 := FVertexIndex[PointKey(LEnd)];
        FEdges.Add(LEdge);
      end;
  finally
    LSplits.Free;
  end;
end;

procedure TMcpLevelCompiler.CheckCrossings;
var
  LOrder: TArray<Integer>;
  LIndex: Integer;
  LOther: Integer;
  LFirst: TEdge;
  LSecond: TEdge;
  LMinimum: TArray<Integer>;
  LMaximum: TArray<Integer>;
begin
  // a sweep along x: only walls whose x ranges meet are compared
  SetLength(LOrder, FEdges.Count);
  SetLength(LMinimum, FEdges.Count);
  SetLength(LMaximum, FEdges.Count);
  for LIndex := 0 to FEdges.Count - 1 do
  begin
    LOrder[LIndex] := LIndex;
    LMinimum[LIndex] := Min(FVertices[FEdges[LIndex].Vertex1].X, FVertices[FEdges[LIndex].Vertex2].X);
    LMaximum[LIndex] := Max(FVertices[FEdges[LIndex].Vertex1].X, FVertices[FEdges[LIndex].Vertex2].X);
  end;
  TArray.Sort<Integer>(LOrder, TComparer<Integer>.Construct(
    function(const ALeft, ARight: Integer): Integer
    begin
      Result := CompareValue(LMinimum[ALeft], LMinimum[ARight]);
      if Result = 0 then
        Result := CompareValue(ALeft, ARight);
    end));
  for LIndex := 0 to High(LOrder) do
  begin
    LFirst := FEdges[LOrder[LIndex]];
    LOther := LIndex + 1;
    while (LOther <= High(LOrder)) and (LMinimum[LOrder[LOther]] <= LMaximum[LOrder[LIndex]]) do
    begin
      LSecond := FEdges[LOrder[LOther]];
      if SegmentsCross(FVertices[LFirst.Vertex1], FVertices[LFirst.Vertex2], FVertices[LSecond.Vertex1],
        FVertices[LSecond.Vertex2]) then
        raise EMcpToolException.CreateFmt(SWallsCross, [RoomName(LFirst.Room), RoomName(LSecond.Room),
          FVertices[LFirst.Vertex1].X, FVertices[LFirst.Vertex1].Y, FVertices[LFirst.Vertex2].X,
          FVertices[LFirst.Vertex2].Y, FVertices[LSecond.Vertex1].X, FVertices[LSecond.Vertex1].Y,
          FVertices[LSecond.Vertex2].X, FVertices[LSecond.Vertex2].Y]);
      Inc(LOther);
    end;
  end;
end;

function TMcpLevelCompiler.RoomBeside(const AEdge: TEdge; ARight: Boolean): Integer;
var
  LStart: TMcpPoint;
  LEnd: TMcpPoint;
  LLength: Double;
  LNormalX: Double;
  LNormalY: Double;
  LX: Double;
  LY: Double;
  LRoom: Integer;
begin
  LStart := FVertices[AEdge.Vertex1];
  LEnd := FVertices[AEdge.Vertex2];
  LLength := Sqrt(Sqr(Double(LEnd.X - LStart.X)) + Sqr(Double(LEnd.Y - LStart.Y)));
  // the right of (dx, dy) is (dy, -dx)
  LNormalX := (LEnd.Y - LStart.Y) / LLength * SIDE_OFFSET;
  LNormalY := -(LEnd.X - LStart.X) / LLength * SIDE_OFFSET;
  if not ARight then
  begin
    LNormalX := -LNormalX;
    LNormalY := -LNormalY;
  end;
  LX := (LStart.X + LEnd.X) / 2 + LNormalX;
  LY := (LStart.Y + LEnd.Y) / 2 + LNormalY;
  // the innermost room wins: a platform inside a hall, a pillar inside a room
  Result := MCP_MAP_NONE;
  for LRoom := 0 to High(FRooms) do
    if PointInPolygon(FRooms[LRoom], LX, LY) and ((Result = MCP_MAP_NONE) or (FAreas[LRoom] < FAreas[Result])) then
      Result := LRoom;
  if (Result <> MCP_MAP_NONE) and FDescription.Rooms[Result].Void then
    Result := MCP_MAP_NONE;
end;

function TMcpLevelCompiler.AddSide(ARoom: Integer; const AUpper, AMiddle, ALower: string): Integer;
var
  LSide: TMcpMapSide;
begin
  LSide := Default(TMcpMapSide);
  LSide.UpperTexture := AUpper;
  LSide.MiddleTexture := AMiddle;
  LSide.LowerTexture := ALower;
  LSide.Sector := FSectorOfRoom[ARoom];
  Result := Length(FMap.Sides);
  FMap.Sides := FMap.Sides + [LSide];
end;

procedure TMcpLevelCompiler.AddLine(AVertex1, AVertex2, AFrontRoom, ABackRoom: Integer);
var
  LLine: TMcpMapLine;
  LFront: TMcpMapSector;
  LBack: TMcpMapSector;
  LBothSky: Boolean;
  LUpper: string;
  LLower: string;
begin
  LLine := Default(TMcpMapLine);
  LLine.Vertex1 := AVertex1;
  LLine.Vertex2 := AVertex2;
  LLine.BackSide := MCP_MAP_NONE;
  if ABackRoom = MCP_MAP_NONE then
  begin
    LLine.Flags := MCP_LINE_BLOCKING;
    LLine.FrontSide := AddSide(AFrontRoom, MCP_NO_TEXTURE, FDescription.Rooms[AFrontRoom].WallTexture, MCP_NO_TEXTURE);
  end
  else
  begin
    LLine.Flags := MCP_LINE_TWO_SIDED;
    LFront := FDescription.Rooms[AFrontRoom].Sector;
    LBack := FDescription.Rooms[ABackRoom].Sector;
    // the steps between the two rooms get the wall of the room they are seen from
    LBothSky := SameText(LFront.CeilingTexture, SKY_FLAT) and SameText(LBack.CeilingTexture, SKY_FLAT);
    LUpper := MCP_NO_TEXTURE;
    LLower := MCP_NO_TEXTURE;
    if not LBothSky and (LFront.CeilingHeight > LBack.CeilingHeight) then
      LUpper := FDescription.Rooms[AFrontRoom].WallTexture;
    if LFront.FloorHeight < LBack.FloorHeight then
      LLower := FDescription.Rooms[AFrontRoom].WallTexture;
    LLine.FrontSide := AddSide(AFrontRoom, LUpper, MCP_NO_TEXTURE, LLower);
    LUpper := MCP_NO_TEXTURE;
    LLower := MCP_NO_TEXTURE;
    if not LBothSky and (LBack.CeilingHeight > LFront.CeilingHeight) then
      LUpper := FDescription.Rooms[ABackRoom].WallTexture;
    if LBack.FloorHeight < LFront.FloorHeight then
      LLower := FDescription.Rooms[ABackRoom].WallTexture;
    LLine.BackSide := AddSide(ABackRoom, LUpper, MCP_NO_TEXTURE, LLower);
  end;
  FMap.Lines := FMap.Lines + [LLine];
end;

procedure TMcpLevelCompiler.MakeLines;
var
  LGroups: TDictionary<Int64, TList<Integer>>;
  LOrder: TList<Int64>;
  LKey: Int64;
  LIndex: Integer;
  LEdge: TEdge;
  LGroup: TList<Integer>;
  LFirst: TEdge;
  LRight: Integer;
  LLeft: Integer;
  LRoomHasLine: TArray<Boolean>;
  LSidesOfSector: TArray<Integer>;
  LSide: TMcpMapSide;
  LRoom: Integer;
begin
  SetLength(LRoomHasLine, Length(FRooms));
  LGroups := TObjectDictionary<Int64, TList<Integer>>.Create([doOwnsValues]);
  LOrder := TList<Int64>.Create;
  try
    for LIndex := 0 to FEdges.Count - 1 do
    begin
      LEdge := FEdges[LIndex];
      LKey := (Int64(Min(LEdge.Vertex1, LEdge.Vertex2)) shl 32) or Max(LEdge.Vertex1, LEdge.Vertex2);
      if not LGroups.TryGetValue(LKey, LGroup) then
      begin
        LGroup := TList<Integer>.Create;
        LGroups.Add(LKey, LGroup);
        LOrder.Add(LKey);
      end;
      LGroup.Add(LIndex);
    end;

    // each wall once: the rooms on its two sides decide what line it is
    for LKey in LOrder do
    begin
      LGroup := LGroups[LKey];
      LFirst := FEdges[LGroup[0]];
      if LGroup.Count > 2 then
        raise EMcpToolException.CreateFmt(STooManyWalls, [FVertices[LFirst.Vertex1].X, FVertices[LFirst.Vertex1].Y,
          FVertices[LFirst.Vertex2].X, FVertices[LFirst.Vertex2].Y]);
      LRight := RoomBeside(LFirst, True);
      LLeft := RoomBeside(LFirst, False);
      if LRight = LLeft then
        Continue;
      for LIndex in LGroup do
        LRoomHasLine[FEdges[LIndex].Room] := True;
      if LRight = MCP_MAP_NONE then
        AddLine(LFirst.Vertex2, LFirst.Vertex1, LLeft, MCP_MAP_NONE)
      else if LLeft = MCP_MAP_NONE then
        AddLine(LFirst.Vertex1, LFirst.Vertex2, LRight, MCP_MAP_NONE)
      else
        AddLine(LFirst.Vertex1, LFirst.Vertex2, LRight, LLeft);
    end;
  finally
    LOrder.Free;
    LGroups.Free;
  end;

  for LRoom := 0 to High(FRooms) do
    if FDescription.Rooms[LRoom].Void and not LRoomHasLine[LRoom] then
      raise EMcpToolException.CreateFmt(SVoidOutside, [RoomName(LRoom)]);
  // a room that got no wall lies under other rooms: two floors in one place
  SetLength(LSidesOfSector, Length(FMap.Sectors));
  for LSide in FMap.Sides do
    Inc(LSidesOfSector[LSide.Sector]);
  for LRoom := 0 to High(FRooms) do
    if (FSectorOfRoom[LRoom] <> MCP_MAP_NONE) and (LSidesOfSector[FSectorOfRoom[LRoom]] = 0) then
      raise EMcpToolException.CreateFmt(SHidden, [RoomName(LRoom)]);
end;

procedure TMcpLevelCompiler.ApplySide(const ASide: TMcpSideDescription; ASideIndex, ADescription: Integer;
  const AName: string);
var
  LLine: TMcpLineDescription;
begin
  if not (ASide.HasUpper or ASide.HasMiddle or ASide.HasLower or ASide.HasOffsetX or ASide.HasOffsetY) then
    Exit;
  if ASideIndex = MCP_MAP_NONE then
  begin
    LLine := FDescription.Lines[ADescription];
    raise EMcpToolException.CreateFmt(SNoBackSide, [ADescription, LLine.StartPoint.X, LLine.StartPoint.Y,
      LLine.EndPoint.X, LLine.EndPoint.Y, AName]);
  end;
  if ASide.HasUpper then
    FMap.Sides[ASideIndex].UpperTexture := ASide.Upper;
  if ASide.HasMiddle then
    FMap.Sides[ASideIndex].MiddleTexture := ASide.Middle;
  if ASide.HasLower then
    FMap.Sides[ASideIndex].LowerTexture := ASide.Lower;
  if ASide.HasOffsetX then
    FMap.Sides[ASideIndex].OffsetX := ASide.OffsetX;
  if ASide.HasOffsetY then
    FMap.Sides[ASideIndex].OffsetY := ASide.OffsetY;
end;

procedure TMcpLevelCompiler.ApplyLines;
var
  LIndex: Integer;
  LLine: Integer;
  LDescription: TMcpLineDescription;
  LStart: TMcpPoint;
  LEnd: TMcpPoint;
  LFound: Boolean;
  LLength: Int64;
  LDot1: Int64;
  LDot2: Int64;
  LSameWay: Boolean;
  LFrontSide: Integer;
  LBackSide: Integer;
  LSwap: Integer;
begin
  for LIndex := 0 to High(FDescription.Lines) do
  begin
    LDescription := FDescription.Lines[LIndex];
    LFound := False;
    LLength := Int64(LDescription.EndPoint.X - LDescription.StartPoint.X) * (LDescription.EndPoint.X -
      LDescription.StartPoint.X) + Int64(LDescription.EndPoint.Y - LDescription.StartPoint.Y) *
      (LDescription.EndPoint.Y - LDescription.StartPoint.Y);
    for LLine := 0 to High(FMap.Lines) do
    begin
      LStart := FVertices[FMap.Lines[LLine].Vertex1];
      LEnd := FVertices[FMap.Lines[LLine].Vertex2];
      if (LLength = 0) or (Cross(LDescription.StartPoint, LDescription.EndPoint, LStart) <> 0) or
        (Cross(LDescription.StartPoint, LDescription.EndPoint, LEnd) <> 0) then
        Continue;
      LDot1 := Int64(LStart.X - LDescription.StartPoint.X) * (LDescription.EndPoint.X - LDescription.StartPoint.X) +
        Int64(LStart.Y - LDescription.StartPoint.Y) * (LDescription.EndPoint.Y - LDescription.StartPoint.Y);
      LDot2 := Int64(LEnd.X - LDescription.StartPoint.X) * (LDescription.EndPoint.X - LDescription.StartPoint.X) +
        Int64(LEnd.Y - LDescription.StartPoint.Y) * (LDescription.EndPoint.Y - LDescription.StartPoint.Y);
      if (LDot1 < 0) or (LDot1 > LLength) or (LDot2 < 0) or (LDot2 > LLength) then
        Continue;
      LFound := True;
      LSameWay := LDot2 > LDot1;
      // a two-sided line takes the direction of the description: a manual door acts on the sector
      // behind its line, so "from -> to" must be able to choose which room is in front
      if not LSameWay and (FMap.Lines[LLine].BackSide <> MCP_MAP_NONE) then
      begin
        LSwap := FMap.Lines[LLine].Vertex1;
        FMap.Lines[LLine].Vertex1 := FMap.Lines[LLine].Vertex2;
        FMap.Lines[LLine].Vertex2 := LSwap;
        LSwap := FMap.Lines[LLine].FrontSide;
        FMap.Lines[LLine].FrontSide := FMap.Lines[LLine].BackSide;
        FMap.Lines[LLine].BackSide := LSwap;
        LSameWay := True;
      end;
      // the front of the description is the right going from -> to: on a one-sided line made the
      // other way it is the back
      if LSameWay then
      begin
        LFrontSide := FMap.Lines[LLine].FrontSide;
        LBackSide := FMap.Lines[LLine].BackSide;
      end
      else
      begin
        LFrontSide := FMap.Lines[LLine].BackSide;
        LBackSide := FMap.Lines[LLine].FrontSide;
      end;
      if LDescription.HasSpecial then
        FMap.Lines[LLine].Special := LDescription.Special;
      if LDescription.HasTag then
        FMap.Lines[LLine].Tag := LDescription.Tag;
      if LDescription.HasArguments then
        FMap.Lines[LLine].Arguments := LDescription.Arguments;
      // the two-sided flag follows the geometry, whatever the description says
      if LDescription.HasFlags then
        FMap.Lines[LLine].Flags := (LDescription.Flags and not MCP_LINE_TWO_SIDED) or
          (FMap.Lines[LLine].Flags and MCP_LINE_TWO_SIDED);
      ApplySide(LDescription.Front, LFrontSide, LIndex, SFrontName);
      ApplySide(LDescription.Back, LBackSide, LIndex, SBackName);
    end;
    if not LFound then
      raise EMcpToolException.CreateFmt(SNoLine, [LIndex, LDescription.StartPoint.X, LDescription.StartPoint.Y,
        LDescription.EndPoint.X, LDescription.EndPoint.Y]);
  end;
end;

function TMcpLevelCompiler.Compile(const ADescription: TMcpLevelDescription): TMcpLevelMap;
var
  LRoom: Integer;
  LIndex: Integer;
begin
  FDescription := ADescription;
  FVertexIndex.Clear;
  FVertices.Clear;
  FEdges.Clear;
  FMap := Default(TMcpLevelMap);
  FMap.Format := ADescription.Profile.Format;
  FMap.Behavior := ADescription.Behavior;
  FMap.Things := ADescription.Things;

  SetLength(FSectorOfRoom, Length(ADescription.Rooms));
  for LRoom := 0 to High(ADescription.Rooms) do
    if ADescription.Rooms[LRoom].Void then
      FSectorOfRoom[LRoom] := MCP_MAP_NONE
    else
    begin
      FSectorOfRoom[LRoom] := Length(FMap.Sectors);
      FMap.Sectors := FMap.Sectors + [ADescription.Rooms[LRoom].Sector];
    end;

  PrepareRooms;
  CollectVertices;
  SplitEdges;
  CheckCrossings;
  MakeLines;
  ApplyLines;

  SetLength(FMap.Vertices, FVertices.Count);
  for LIndex := 0 to FVertices.Count - 1 do
  begin
    FMap.Vertices[LIndex].X := FVertices[LIndex].X;
    FMap.Vertices[LIndex].Y := FVertices[LIndex].Y;
  end;
  Result := FMap;
end;

end.
