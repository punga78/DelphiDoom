{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - which sector holds a point of a map                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.SectorLocator;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.LevelMap.Types;

type
  /// <summary>
  ///   Finds the sector of a point with the lines of the map, without nodes: a ray from the point
  ///   towards +x crosses the boundary of the sector that holds it an odd number of times. The
  ///   lines with the same sector on both sides are not a boundary and are skipped. The map must
  ///   have valid indices (level_check without errors)
  /// </summary>
  TMcpSectorLocator = class
  strict private
    FMap: TMcpLevelMap;
    FParity: TArray<Boolean>;
    function SectorOfSide(ASide: Integer): Integer;
  public
    /// <summary>A locator over AMap (copied: later changes of the caller do not count)</summary>
    constructor Create(const AMap: TMcpLevelMap);
    /// <summary>
    ///   The sector that holds (AX, AY), MCP_MAP_NONE when none does. When broken lines make more
    ///   than one sector hold it, the one with the lowest index
    /// </summary>
    function Locate(AX, AY: Double): Integer;
    /// <summary>True when (AX, AY) is inside ASector</summary>
    function IsInside(AX, AY: Double; ASector: Integer): Boolean;
    /// <summary>The point half a unit to the right (front) or left (back) of the middle of a line</summary>
    procedure SidePoint(ALine: Integer; AFront: Boolean; out AX, AY: Double);
  end;

implementation

const
  SIDE_DISTANCE = 0.5;

{ TMcpSectorLocator }

constructor TMcpSectorLocator.Create(const AMap: TMcpLevelMap);
begin
  inherited Create;
  FMap := AMap;
  SetLength(FParity, Length(FMap.Sectors));
end;

function TMcpSectorLocator.SectorOfSide(ASide: Integer): Integer;
begin
  if (ASide < 0) or (ASide > High(FMap.Sides)) then
    Exit(MCP_MAP_NONE);
  Result := FMap.Sides[ASide].Sector;
  if (Result < 0) or (Result > High(FMap.Sectors)) then
    Result := MCP_MAP_NONE;
end;

function TMcpSectorLocator.Locate(AX, AY: Double): Integer;
var
  LIndex: Integer;
  LLine: TMcpMapLine;
  LFront: Integer;
  LBack: Integer;
  LX1: Double;
  LY1: Double;
  LX2: Double;
  LY2: Double;
  LCrossX: Double;
begin
  for LIndex := 0 to High(FParity) do
    FParity[LIndex] := False;
  for LLine in FMap.Lines do
  begin
    LFront := SectorOfSide(LLine.FrontSide);
    LBack := SectorOfSide(LLine.BackSide);
    if LFront = LBack then
      Continue;
    LX1 := FMap.Vertices[LLine.Vertex1].X;
    LY1 := FMap.Vertices[LLine.Vertex1].Y;
    LX2 := FMap.Vertices[LLine.Vertex2].X;
    LY2 := FMap.Vertices[LLine.Vertex2].Y;
    // half open in y: a ray through a vertex counts it for one of its two lines only
    if (LY1 > AY) = (LY2 > AY) then
      Continue;
    LCrossX := LX1 + (AY - LY1) * (LX2 - LX1) / (LY2 - LY1);
    if LCrossX <= AX then
      Continue;
    if LFront <> MCP_MAP_NONE then
      FParity[LFront] := not FParity[LFront];
    if LBack <> MCP_MAP_NONE then
      FParity[LBack] := not FParity[LBack];
  end;
  for LIndex := 0 to High(FParity) do
    if FParity[LIndex] then
      Exit(LIndex);
  Result := MCP_MAP_NONE;
end;

function TMcpSectorLocator.IsInside(AX, AY: Double; ASector: Integer): Boolean;
begin
  if (ASector < 0) or (ASector > High(FMap.Sectors)) then
    Exit(False);
  Locate(AX, AY);
  Result := FParity[ASector];
end;

procedure TMcpSectorLocator.SidePoint(ALine: Integer; AFront: Boolean; out AX, AY: Double);
var
  LLine: TMcpMapLine;
  LDeltaX: Double;
  LDeltaY: Double;
  LLength: Double;
begin
  LLine := FMap.Lines[ALine];
  LDeltaX := FMap.Vertices[LLine.Vertex2].X - FMap.Vertices[LLine.Vertex1].X;
  LDeltaY := FMap.Vertices[LLine.Vertex2].Y - FMap.Vertices[LLine.Vertex1].Y;
  AX := (FMap.Vertices[LLine.Vertex1].X + FMap.Vertices[LLine.Vertex2].X) / 2;
  AY := (FMap.Vertices[LLine.Vertex1].Y + FMap.Vertices[LLine.Vertex2].Y) / 2;
  LLength := Sqrt(LDeltaX * LDeltaX + LDeltaY * LDeltaY);
  if LLength = 0 then
    Exit;
  // the right of (dx, dy) is (dy, -dx): the front side of a Doom line
  if AFront then
  begin
    AX := AX + LDeltaY / LLength * SIDE_DISTANCE;
    AY := AY - LDeltaX / LLength * SIDE_DISTANCE;
  end
  else
  begin
    AX := AX - LDeltaY / LLength * SIDE_DISTANCE;
    AY := AY + LDeltaX / LLength * SIDE_DISTANCE;
  end;
end;

end.
