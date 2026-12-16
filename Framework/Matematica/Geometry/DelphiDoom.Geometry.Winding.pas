{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - the winding (idWinding)                      }
{                                                                              }
{  Port of the used part of idWinding (Winding.h, Winding.cpp) of Doom 3 GPL   }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later. The     }
{  texture coordinates of idVec5 are not ported: a point is a TGeoVec3.        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Geometry.Winding;

{$I DelphiDoom.Geometry.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.Pluecker;

type
  /// <summary>A convex polygon as a list of points in order (idWinding and idFixedWinding)</summary>
  TGeoWinding = class
  private
    FPoints: TArray<TGeoVec3>;
    FCount: Integer;
    function GetPoint(AIndex: Integer): TGeoVec3;
    procedure SetPoint(AIndex: Integer; const AValue: TGeoVec3);
  public
    /// <summary>Creates the object</summary>
    constructor Create; overload;
    /// <summary>A winding with a copy of the points</summary>
    constructor Create(const APoints: array of TGeoVec3); overload;
    /// <summary>A huge quadrilateral lying on the plane (idWinding::BaseForPlane)</summary>
    constructor CreateForPlane(const APlane: TGeoPlane);

    /// <summary>The number of points</summary>
    property NumPoints: Integer read FCount;
    /// <summary>A point by index</summary>
    property Points[AIndex: Integer]: TGeoVec3 read GetPoint write SetPoint; default;

    /// <summary>Removes every point</summary>
    procedure Clear;
    /// <summary>Appends a point</summary>
    procedure AddPoint(const APoint: TGeoVec3);
    /// <summary>A huge quadrilateral on the plane</summary>
    procedure BaseForPlane(const ANormal: TGeoVec3; ADist: Single); overload;
    /// <summary>A huge quadrilateral on the plane</summary>
    procedure BaseForPlane(const APlane: TGeoPlane); overload;
    /// <summary>
    ///   Keeps the part in front of the plane (idWinding::ClipInPlace). Returns false when
    ///   nothing is left (then the winding is empty)
    /// </summary>
    function ClipInPlace(const APlane: TGeoPlane; AEpsilon: Single = 0.1; AKeepOn: Boolean = False): Boolean;
    /// <summary>
    ///   Splits the winding by the plane (idFixedWinding::Split): the part in front stays in this winding, the
    ///   part behind goes to ABack. Returns PLANESIDE_FRONT, PLANESIDE_BACK or PLANESIDE_ON when the winding
    ///   is not cut (ABack is not touched), PLANESIDE_CROSS when it is
    /// </summary>
    function Split(ABack: TGeoWinding; const APlane: TGeoPlane; AEpsilon: Single = 0.1): Integer;
    /// <summary>Reverses the order of the points</summary>
    procedure ReverseSelf;
    /// <summary>The bounds of the points</summary>
    function GetBounds: TGeoBounds;
    /// <summary>True when a point is outside of the world limits (idWinding::IsHuge)</summary>
    function IsHuge: Boolean;
    /// <summary>A new winding with the same points</summary>
    function Copy: TGeoWinding;
    /// <summary>The average of the points</summary>
    function GetCenter: TGeoVec3;
    /// <summary>
    ///   The plane of the winding from the first two points and the centre (idWinding::GetPlane);
    ///   a zero plane with fewer than three points
    /// </summary>
    procedure GetPlane(out APlane: TGeoPlane);
    /// <summary>True when the point is inside the edges seen along the normal (idWinding::PointInside)</summary>
    function PointInside(const ANormal, APoint: TGeoVec3; AEpsilon: Single): Boolean;
    /// <summary>
    ///   Grows the convex winding, seen along the normal, so that it holds the point too
    ///   (idWinding::AddToConvexHull of one point). A point that is inside changes nothing
    /// </summary>
    procedure AddToConvexHull(const APoint, ANormal: TGeoVec3; AEpsilon: Single = 0.1);
    /// <summary>True when the segment crosses the winding plane inside the winding (idWinding::LineIntersection)</summary>
    function LineIntersection(const AWindingPlane: TGeoPlane; const AStart, AEnd: TGeoVec3;
      ABackFaceCull: Boolean = False): Boolean;
    /// <summary>
    ///   True when the ray goes through the winding (Pluecker side test); AScale is 0 when false
    ///   (idWinding::RayIntersection)
    /// </summary>
    function RayIntersection(const AWindingPlane: TGeoPlane; const AStart, ADir: TGeoVec3; out AScale: Single;
      ABackFaceCull: Boolean = False): Boolean;  end;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.Geometry.FloatMath;

{ TGeoWinding }

constructor TGeoWinding.Create;
begin
  inherited Create;
end;

constructor TGeoWinding.Create(const APoints: array of TGeoVec3);
var
  LIndex: Integer;
begin
  inherited Create;
  for LIndex := 0 to High(APoints) do
    AddPoint(APoints[LIndex]);
end;

constructor TGeoWinding.CreateForPlane(const APlane: TGeoPlane);
begin
  inherited Create;
  BaseForPlane(APlane);
end;

function TGeoWinding.GetPoint(AIndex: Integer): TGeoVec3;
begin
  Result := FPoints[AIndex];
end;

procedure TGeoWinding.SetPoint(AIndex: Integer; const AValue: TGeoVec3);
begin
  FPoints[AIndex] := AValue;
end;

procedure TGeoWinding.Clear;
begin
  FCount := 0;
end;

procedure TGeoWinding.AddPoint(const APoint: TGeoVec3);
begin
  if FCount >= Length(FPoints) then
    SetLength(FPoints, FCount * 2 + 4);
  FPoints[FCount] := APoint;
  Inc(FCount);
end;

procedure TGeoWinding.AddToConvexHull(const APoint, ANormal: TGeoVec3; AEpsilon: Single);
var
  LIndex, LStart, LCount, LFirst, LSecond: Integer;
  LDirection: TGeoVec3;
  LDistance: Single;
  LHullDirections: TArray<TGeoVec3>;
  LHullSides: TArray<Boolean>;
  LHullPoints: TArray<TGeoVec3>;
  LOutside: Boolean;
begin
  case FCount of
    0:
      begin
        AddPoint(APoint);
        Exit;
      end;
    1:
      begin
        // the same point is not added twice
        if not FPoints[0].Compare(APoint, AEpsilon) then
          AddPoint(APoint);
        Exit;
      end;
    2:
      begin
        if FPoints[0].Compare(APoint, AEpsilon) or FPoints[1].Compare(APoint, AEpsilon) then
          Exit;
        // with two points only, the normal gives the order
        LDirection := APoint - FPoints[0];
        LDirection := LDirection.Cross(FPoints[1] - FPoints[0]);
        if (LDirection.X = 0) and (LDirection.Y = 0) and (LDirection.Z = 0) then
          Exit;
        if LDirection.Dot(ANormal) > 0 then
          AddPoint(APoint)
        else
        begin
          AddPoint(FPoints[1]);
          FPoints[1] := APoint;
        end;
        Exit;
      end;
  end;

  SetLength(LHullDirections, FCount);
  SetLength(LHullSides, FCount);

  // the hull edge vectors
  for LIndex := 0 to FCount - 1 do
  begin
    LDirection := FPoints[(LIndex + 1) mod FCount] - FPoints[LIndex];
    LHullDirections[LIndex] := ANormal.Cross(LDirection);
  end;

  // the side of each hull edge
  LOutside := False;
  for LIndex := 0 to FCount - 1 do
  begin
    LDirection := APoint - FPoints[LIndex];
    LDistance := LDirection.Dot(LHullDirections[LIndex]);
    if LDistance >= AEpsilon then
      LOutside := True;
    LHullSides[LIndex] := LDistance >= -AEpsilon;
  end;

  // the point is effectively inside
  if not LOutside then
    Exit;

  // the transition from the back side to the front side
  LStart := 0;
  while LStart < FCount do
  begin
    if not LHullSides[LStart] and LHullSides[(LStart + 1) mod FCount] then
      Break;
    Inc(LStart);
  end;
  if LStart >= FCount then
    Exit;

  SetLength(LHullPoints, FCount + 1);
  LHullPoints[0] := APoint;
  LCount := 1;

  // every point that is not between two front edges
  LStart := (LStart + 1) mod FCount;
  for LIndex := 0 to FCount - 1 do
  begin
    LFirst := (LStart + LIndex) mod FCount;
    LSecond := (LStart + LIndex + 1) mod FCount;
    if LHullSides[LFirst] and LHullSides[LSecond] then
      Continue;
    LHullPoints[LCount] := FPoints[LSecond];
    Inc(LCount);
  end;

  FCount := 0;
  for LIndex := 0 to LCount - 1 do
    AddPoint(LHullPoints[LIndex]);
end;

procedure TGeoWinding.BaseForPlane(const ANormal: TGeoVec3; ADist: Single);
var
  LOrigin: TGeoVec3;
  LRight: TGeoVec3;
  LUp: TGeoVec3;
begin
  LOrigin := ANormal * ADist;
  ANormal.NormalVectors(LUp, LRight);
  LUp := LUp * MAX_WORLD_SIZE;
  LRight := LRight * MAX_WORLD_SIZE;

  FCount := 0;
  AddPoint(LOrigin - LRight + LUp);
  AddPoint(LOrigin + LRight + LUp);
  AddPoint(LOrigin + LRight - LUp);
  AddPoint(LOrigin - LRight - LUp);
end;

procedure TGeoWinding.BaseForPlane(const APlane: TGeoPlane);
begin
  BaseForPlane(APlane.Normal, APlane.Dist);
end;

function TGeoWinding.ClipInPlace(const APlane: TGeoPlane; AEpsilon: Single; AKeepOn: Boolean): Boolean;
var
  LDists: TArray<Single>;
  LSides: TArray<Integer>;
  LCounts: array[0..2] of Integer;
  LNewPoints: TArray<TGeoVec3>;
  LNewCount: Integer;
  LDot: Single;
  LIndex: Integer;
  LAxis: Integer;
  LNext: Integer;
  LP1: TGeoVec3;
  LP2: TGeoVec3;
  LMid: TGeoVec3;
  LPlaneNormal: TGeoVec3;
  LPlaneDist: Single;
begin
  LPlaneNormal := APlane.Normal;
  LPlaneDist := APlane.Dist;
  SetLength(LDists, FCount + 4);
  SetLength(LSides, FCount + 4);
  LCounts[PLANESIDE_FRONT] := 0;
  LCounts[PLANESIDE_BACK] := 0;
  LCounts[PLANESIDE_ON] := 0;

  // determine sides for each point
  for LIndex := 0 to FCount - 1 do
  begin
    LDot := APlane.Distance(FPoints[LIndex]);
    LDists[LIndex] := LDot;
    if LDot > AEpsilon then
      LSides[LIndex] := PLANESIDE_FRONT
    else if LDot < -AEpsilon then
      LSides[LIndex] := PLANESIDE_BACK
    else
      LSides[LIndex] := PLANESIDE_ON;
    Inc(LCounts[LSides[LIndex]]);
  end;
  LSides[FCount] := LSides[0];
  LDists[FCount] := LDists[0];

  // if the winding is on the plane and we should keep it
  if AKeepOn and (LCounts[PLANESIDE_FRONT] = 0) and (LCounts[PLANESIDE_BACK] = 0) then
    Exit(True);
  // if nothing at the front of the clipping plane
  if LCounts[PLANESIDE_FRONT] = 0 then
  begin
    FCount := 0;
    Exit(False);
  end;
  // if nothing at the back of the clipping plane
  if LCounts[PLANESIDE_BACK] = 0 then
    Exit(True);

  SetLength(LNewPoints, FCount + 4);
  LNewCount := 0;
  for LIndex := 0 to FCount - 1 do
  begin
    LP1 := FPoints[LIndex];
    if LSides[LIndex] = PLANESIDE_ON then
    begin
      LNewPoints[LNewCount] := LP1;
      Inc(LNewCount);
      Continue;
    end;
    if LSides[LIndex] = PLANESIDE_FRONT then
    begin
      LNewPoints[LNewCount] := LP1;
      Inc(LNewCount);
    end;
    if (LSides[LIndex + 1] = PLANESIDE_ON) or (LSides[LIndex + 1] = LSides[LIndex]) then
      Continue;

    // generate a split point
    LNext := (LIndex + 1) mod FCount;
    LP2 := FPoints[LNext];
    LDot := LDists[LIndex] / (LDists[LIndex] - LDists[LIndex + 1]);
    for LAxis := 0 to 2 do
    begin
      // avoid round off error when possible
      if LPlaneNormal[LAxis] = 1 then
        LMid[LAxis] := LPlaneDist
      else if LPlaneNormal[LAxis] = -1 then
        LMid[LAxis] := -LPlaneDist
      else
        LMid[LAxis] := LP1[LAxis] + LDot * (LP2[LAxis] - LP1[LAxis]);
    end;
    LNewPoints[LNewCount] := LMid;
    Inc(LNewCount);
  end;

  FPoints := LNewPoints;
  FCount := LNewCount;
  Result := True;
end;

procedure TGeoWinding.ReverseSelf;
var
  LIndex: Integer;
  LTemp: TGeoVec3;
begin
  for LIndex := 0 to (FCount shr 1) - 1 do
  begin
    LTemp := FPoints[LIndex];
    FPoints[LIndex] := FPoints[FCount - LIndex - 1];
    FPoints[FCount - LIndex - 1] := LTemp;
  end;
end;

function TGeoWinding.GetBounds: TGeoBounds;
var
  LIndex: Integer;
  LAxis: Integer;
begin
  if FCount = 0 then
  begin
    Result.Clear;
    Exit;
  end;
  Result.Mins := FPoints[0];
  Result.Maxs := FPoints[0];
  for LIndex := 1 to FCount - 1 do
    for LAxis := 0 to 2 do
      if FPoints[LIndex][LAxis] < Result.Mins[LAxis] then
        Result.Mins[LAxis] := FPoints[LIndex][LAxis]
      else if FPoints[LIndex][LAxis] > Result.Maxs[LAxis] then
        Result.Maxs[LAxis] := FPoints[LIndex][LAxis];
end;

function TGeoWinding.IsHuge: Boolean;
var
  LIndex: Integer;
  LAxis: Integer;
begin
  for LIndex := 0 to FCount - 1 do
    for LAxis := 0 to 2 do
      if (FPoints[LIndex][LAxis] <= MIN_WORLD_COORD) or (FPoints[LIndex][LAxis] >= MAX_WORLD_COORD) then
        Exit(True);
  Result := False;
end;

function TGeoWinding.Split(ABack: TGeoWinding; const APlane: TGeoPlane; AEpsilon: Single): Integer;
var
  LDists: TArray<Single>;
  LSides: TArray<Integer>;
  LCounts: array[0..2] of Integer;
  LFront: TArray<TGeoVec3>;
  LFrontCount: Integer;
  LDot: Single;
  LIndex: Integer;
  LAxis: Integer;
  LNext: Integer;
  LP1: TGeoVec3;
  LP2: TGeoVec3;
  LMid: TGeoVec3;
  LNormal: TGeoVec3;
begin
  LNormal := APlane.Normal;
  SetLength(LDists, FCount + 1);
  SetLength(LSides, FCount + 1);
  LCounts[PLANESIDE_FRONT] := 0;
  LCounts[PLANESIDE_BACK] := 0;
  LCounts[PLANESIDE_ON] := 0;

  // determine sides for each point
  for LIndex := 0 to FCount - 1 do
  begin
    LDot := APlane.Distance(FPoints[LIndex]);
    LDists[LIndex] := LDot;
    if LDot > AEpsilon then
      LSides[LIndex] := PLANESIDE_FRONT
    else if LDot < -AEpsilon then
      LSides[LIndex] := PLANESIDE_BACK
    else
      LSides[LIndex] := PLANESIDE_ON;
    Inc(LCounts[LSides[LIndex]]);
  end;

  if LCounts[PLANESIDE_BACK] = 0 then
  begin
    if LCounts[PLANESIDE_FRONT] = 0 then
      Exit(PLANESIDE_ON);
    Exit(PLANESIDE_FRONT);
  end;
  if LCounts[PLANESIDE_FRONT] = 0 then
    Exit(PLANESIDE_BACK);

  LSides[FCount] := LSides[0];
  LDists[FCount] := LDists[0];

  SetLength(LFront, FCount + 4);
  LFrontCount := 0;
  ABack.Clear;

  for LIndex := 0 to FCount - 1 do
  begin
    LP1 := FPoints[LIndex];

    if LSides[LIndex] = PLANESIDE_ON then
    begin
      LFront[LFrontCount] := LP1;
      Inc(LFrontCount);
      ABack.AddPoint(LP1);
      Continue;
    end;

    if LSides[LIndex] = PLANESIDE_FRONT then
    begin
      LFront[LFrontCount] := LP1;
      Inc(LFrontCount);
    end;
    if LSides[LIndex] = PLANESIDE_BACK then
      ABack.AddPoint(LP1);

    if (LSides[LIndex + 1] = PLANESIDE_ON) or (LSides[LIndex + 1] = LSides[LIndex]) then
      Continue;

    // generate a split point
    LNext := LIndex + 1;
    if LNext >= FCount then
      LP2 := FPoints[0]
    else
      LP2 := FPoints[LNext];

    LDot := LDists[LIndex] / (LDists[LIndex] - LDists[LIndex + 1]);
    for LAxis := 0 to 2 do
      // avoid round off error when possible
      if LNormal[LAxis] = 1.0 then
        LMid[LAxis] := APlane.Dist
      else if LNormal[LAxis] = -1.0 then
        LMid[LAxis] := -APlane.Dist
      else
        LMid[LAxis] := LP1[LAxis] + LDot * (LP2[LAxis] - LP1[LAxis]);

    LFront[LFrontCount] := LMid;
    Inc(LFrontCount);
    ABack.AddPoint(LMid);
  end;

  FPoints := System.Copy(LFront, 0, LFrontCount);
  FCount := LFrontCount;
  Result := PLANESIDE_CROSS;
end;

function TGeoWinding.Copy: TGeoWinding;
var
  LIndex: Integer;
begin
  Result := TGeoWinding.Create;
  for LIndex := 0 to FCount - 1 do
    Result.AddPoint(FPoints[LIndex]);
end;

function TGeoWinding.GetCenter: TGeoVec3;
var
  LIndex: Integer;
begin
  Result.Zero;
  for LIndex := 0 to FCount - 1 do
    Result := Result + FPoints[LIndex];
  Result := Result * (1.0 / FCount);
end;

procedure TGeoWinding.GetPlane(out APlane: TGeoPlane);
var
  LCenter, LDir1, LDir2: TGeoVec3;
begin
  if FCount < 3 then
  begin
    APlane.Zero;
    Exit;
  end;
  LCenter := GetCenter;
  LDir1 := FPoints[0] - LCenter;
  LDir2 := FPoints[1] - LCenter;
  APlane.Zero;
  APlane.SetNormal(LDir2.Cross(LDir1));
  APlane.NormalizeSelf;
  APlane.FitThroughPoint(FPoints[0]);
end;

function TGeoWinding.PointInside(const ANormal, APoint: TGeoVec3; AEpsilon: Single): Boolean;
var
  LIndex: Integer;
  LDir, LNormal, LPointVec: TGeoVec3;
begin
  for LIndex := 0 to FCount - 1 do
  begin
    LDir := FPoints[(LIndex + 1) mod FCount] - FPoints[LIndex];
    LPointVec := APoint - FPoints[LIndex];
    LNormal := LDir.Cross(ANormal);
    if LPointVec.Dot(LNormal) < -AEpsilon then
      Exit(False);
  end;
  Result := True;
end;

function TGeoWinding.LineIntersection(const AWindingPlane: TGeoPlane; const AStart, AEnd: TGeoVec3;
  ABackFaceCull: Boolean): Boolean;
var
  LFront, LBack, LFraction: Single;
  LMid: TGeoVec3;
begin
  LFront := AWindingPlane.Distance(AStart);
  LBack := AWindingPlane.Distance(AEnd);
  // if both points are at the same side of the plane
  if (LFront < 0) and (LBack < 0) then
    Exit(False);
  if (LFront > 0) and (LBack > 0) then
    Exit(False);
  // if back face culled
  if ABackFaceCull and (LFront < 0) then
    Exit(False);
  // the point of intersection with the winding plane
  if TGeoMath.Fabs(LFront - LBack) < 0.0001 then
    LMid := AEnd
  else
  begin
    LFraction := LFront / (LFront - LBack);
    LMid.X := AStart.X + (AEnd.X - AStart.X) * LFraction;
    LMid.Y := AStart.Y + (AEnd.Y - AStart.Y) * LFraction;
    LMid.Z := AStart.Z + (AEnd.Z - AStart.Z) * LFraction;
  end;
  Result := PointInside(AWindingPlane.Normal, LMid, 0);
end;

function TGeoWinding.RayIntersection(const AWindingPlane: TGeoPlane; const AStart, ADir: TGeoVec3;
  out AScale: Single; ABackFaceCull: Boolean): Boolean;
var
  LIndex: Integer;
  LSide, LLastSide: Boolean;
  LRay, LEdge: TGeoPluecker;
begin
  AScale := 0;
  LLastSide := False;
  LRay.FromRay(AStart, ADir);
  for LIndex := 0 to FCount - 1 do
  begin
    LEdge.FromLine(FPoints[LIndex], FPoints[(LIndex + 1) mod FCount]);
    LSide := LRay.PermutedInnerProduct(LEdge) > 0;
    if (LIndex <> 0) and (LSide <> LLastSide) then
      Exit(False);
    LLastSide := LSide;
  end;
  if (not ABackFaceCull) or LLastSide then
  begin
    AWindingPlane.RayIntersection(AStart, ADir, AScale);
    Exit(True);
  end;
  Result := False;
end;

end.
