{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - a winding with texture coordinates           }
{                                                                              }
{  Port of the part of idWinding and idFixedWinding (Winding.h, Winding.cpp)   }
{  of the Doom 3 GPL Source Code that keeps the texture coordinates of the     }
{  idVec5 points: ClipInPlace and idFixedWinding::Split interpolate s and t    }
{  as well. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.  }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Geometry.TexturedWinding;

{$I DelphiDoom.Geometry.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TexturedPoint;

const
  /// <summary>The points an idFixedWinding can hold (MAX_POINTS_ON_WINDING)</summary>
  GEO_MAX_POINTS_ON_WINDING = 64;

type
  /// <summary>
  ///   A convex polygon whose points carry texture coordinates (idFixedWinding of idVec5): clipping and splitting
  ///   interpolate s and t along the cut edges. At most GEO_MAX_POINTS_ON_WINDING points, as the fixed winding
  ///   of the original (a cut that would need more keeps the winding as it was)
  /// </summary>
  TGeoTexturedWinding = class
  strict private
    FPoints: TArray<TGeoTexturedPoint>;
    FCount: Integer;
    function GetPoint(AIndex: Integer): TGeoTexturedPoint;
    procedure SetPoint(AIndex: Integer; const AValue: TGeoTexturedPoint);
  public
    /// <summary>An empty winding</summary>
    constructor Create;
    /// <summary>The number of points</summary>
    property NumPoints: Integer read FCount;
    /// <summary>A point by index</summary>
    property Points[AIndex: Integer]: TGeoTexturedPoint read GetPoint write SetPoint; default;
    /// <summary>Sets the number of points (idWinding::SetNumPoints); new points are zero</summary>
    procedure SetNumPoints(const ACount: Integer);
    /// <summary>Removes every point</summary>
    procedure Clear;
    /// <summary>Appends a point</summary>
    procedure AddPoint(const APoint: TGeoTexturedPoint);
    /// <summary>Makes this winding a copy of the other one (idFixedWinding::operator=)</summary>
    procedure Assign(const ASource: TGeoTexturedWinding);
    /// <summary>
    ///   Keeps the part in front of the plane (idWinding::ClipInPlace). Returns false when nothing is left (then
    ///   the winding is empty)
    /// </summary>
    function ClipInPlace(const APlane: TGeoPlane; const AEpsilon: Single = 0.1;
      const AKeepOn: Boolean = False): Boolean;
    /// <summary>
    ///   Splits the winding by the plane (idFixedWinding::Split): the part in front stays here, the part behind goes
    ///   to ABack. PLANESIDE_FRONT, PLANESIDE_BACK or PLANESIDE_ON when it is not cut (nothing changes, ABack is not
    ///   touched), PLANESIDE_CROSS when it is
    /// </summary>
    function Split(const ABack: TGeoTexturedWinding; const APlane: TGeoPlane; const AEpsilon: Single = 0.1): Integer;
    /// <summary>The plane of the winding (idWinding::GetPlane); a zero plane with fewer than three points</summary>
    procedure GetPlane(out APlane: TGeoPlane);
    /// <summary>The bounds of the points (idWinding::GetBounds)</summary>
    function GetBounds: TGeoBounds;
    /// <summary>The average of the points (idWinding::GetCenter); zero without points</summary>
    function GetCenter: TIdVec3;
    /// <summary>The area of the polygon (idWinding::GetArea); 0 with fewer than three points</summary>
    function GetArea: Single;
    /// <summary>Removes the points nearer than the epsilon to the one before (idWinding::RemoveEqualPoints)</summary>
    procedure RemoveEqualPoints(const AEpsilon: Single = 0.1);
  end;

implementation

uses
  DelphiDoom.Geometry.Types;

{ TGeoTexturedWinding }

constructor TGeoTexturedWinding.Create;
begin
  inherited Create;
  SetLength(FPoints, GEO_MAX_POINTS_ON_WINDING);
end;

function TGeoTexturedWinding.GetPoint(AIndex: Integer): TGeoTexturedPoint;
begin
  Result := FPoints[AIndex];
end;

procedure TGeoTexturedWinding.SetPoint(AIndex: Integer; const AValue: TGeoTexturedPoint);
begin
  FPoints[AIndex] := AValue;
end;

procedure TGeoTexturedWinding.SetNumPoints(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := FCount to ACount - 1 do
    FPoints[LIndex] := Default(TGeoTexturedPoint);
  FCount := ACount;
end;

procedure TGeoTexturedWinding.Clear;
begin
  FCount := 0;
end;

procedure TGeoTexturedWinding.AddPoint(const APoint: TGeoTexturedPoint);
begin
  FPoints[FCount] := APoint;
  Inc(FCount);
end;

procedure TGeoTexturedWinding.Assign(const ASource: TGeoTexturedWinding);
var
  LIndex: Integer;
begin
  FCount := ASource.NumPoints;
  for LIndex := 0 to FCount - 1 do
    FPoints[LIndex] := ASource[LIndex];
end;

function TGeoTexturedWinding.ClipInPlace(const APlane: TGeoPlane; const AEpsilon: Single;
  const AKeepOn: Boolean): Boolean;
var
  LDists: array[0..GEO_MAX_POINTS_ON_WINDING + 4] of Single;
  LSides: array[0..GEO_MAX_POINTS_ON_WINDING + 4] of Integer;
  LCounts: array[0..2] of Integer;
  LNewPoints: array[0..GEO_MAX_POINTS_ON_WINDING + 4] of TGeoTexturedPoint;
  LNewCount, LMaxPoints, LIndex, LAxis: Integer;
  LDot: Single;
  LP1, LP2, LMid: TGeoTexturedPoint;
  LNormal: TIdVec3;
begin
  LNormal := APlane.Normal;
  LCounts[PLANESIDE_FRONT] := 0;
  LCounts[PLANESIDE_BACK] := 0;
  LCounts[PLANESIDE_ON] := 0;

  // determine sides for each point
  for LIndex := 0 to FCount - 1 do
  begin
    LDot := APlane.Distance(FPoints[LIndex].Xyz);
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

  // cant use counts[0]+2 because of fp grouping errors
  LMaxPoints := FCount + 4;
  LNewCount := 0;
  for LIndex := 0 to FCount - 1 do
  begin
    LP1 := FPoints[LIndex];
    // can't split -- fall back to original
    if LNewCount + 1 > LMaxPoints then
      Exit(True);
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
    if LNewCount + 1 > LMaxPoints then
      Exit(True);

    // generate a split point
    LP2 := FPoints[(LIndex + 1) mod FCount];
    LDot := LDists[LIndex] / (LDists[LIndex] - LDists[LIndex + 1]);
    for LAxis := 0 to 2 do
      // avoid round off error when possible
      if LNormal[LAxis] = 1.0 then
        LMid.Xyz[LAxis] := APlane.Dist
      else if LNormal[LAxis] = -1.0 then
        LMid.Xyz[LAxis] := -APlane.Dist
      else
        LMid.Xyz[LAxis] := LP1.Xyz[LAxis] + LDot * (LP2.Xyz[LAxis] - LP1.Xyz[LAxis]);
    LMid.S := LP1.S + LDot * (LP2.S - LP1.S);
    LMid.T := LP1.T + LDot * (LP2.T - LP1.T);
    LNewPoints[LNewCount] := LMid;
    Inc(LNewCount);
  end;

  if LNewCount > GEO_MAX_POINTS_ON_WINDING then
    Exit(True);
  FCount := LNewCount;
  for LIndex := 0 to LNewCount - 1 do
    FPoints[LIndex] := LNewPoints[LIndex];
  Result := True;
end;

function TGeoTexturedWinding.Split(const ABack: TGeoTexturedWinding; const APlane: TGeoPlane;
  const AEpsilon: Single): Integer;
var
  LDists: array[0..GEO_MAX_POINTS_ON_WINDING + 4] of Single;
  LSides: array[0..GEO_MAX_POINTS_ON_WINDING + 4] of Integer;
  LCounts: array[0..2] of Integer;
  LFront: array[0..GEO_MAX_POINTS_ON_WINDING] of TGeoTexturedPoint;
  LFrontCount, LIndex, LAxis: Integer;
  LDot: Single;
  LP1, LP2, LMid: TGeoTexturedPoint;
  LNormal: TIdVec3;
begin
  LNormal := APlane.Normal;
  LCounts[PLANESIDE_FRONT] := 0;
  LCounts[PLANESIDE_BACK] := 0;
  LCounts[PLANESIDE_ON] := 0;

  // determine sides for each point
  for LIndex := 0 to FCount - 1 do
  begin
    LDot := APlane.Distance(FPoints[LIndex].Xyz);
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

  LFrontCount := 0;
  ABack.Clear;

  for LIndex := 0 to FCount - 1 do
  begin
    LP1 := FPoints[LIndex];
    // can't split -- fall back to original
    if (LFrontCount + 1 > GEO_MAX_POINTS_ON_WINDING) or (ABack.NumPoints + 1 > GEO_MAX_POINTS_ON_WINDING) then
      Exit(PLANESIDE_FRONT);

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
    if (LFrontCount + 1 > GEO_MAX_POINTS_ON_WINDING) or (ABack.NumPoints + 1 > GEO_MAX_POINTS_ON_WINDING) then
      Exit(PLANESIDE_FRONT);

    // generate a split point
    if LIndex + 1 >= FCount then
      LP2 := FPoints[0]
    else
      LP2 := FPoints[LIndex + 1];
    LDot := LDists[LIndex] / (LDists[LIndex] - LDists[LIndex + 1]);
    for LAxis := 0 to 2 do
      // avoid round off error when possible
      if LNormal[LAxis] = 1.0 then
        LMid.Xyz[LAxis] := APlane.Dist
      else if LNormal[LAxis] = -1.0 then
        LMid.Xyz[LAxis] := -APlane.Dist
      else
        LMid.Xyz[LAxis] := LP1.Xyz[LAxis] + LDot * (LP2.Xyz[LAxis] - LP1.Xyz[LAxis]);
    LMid.S := LP1.S + LDot * (LP2.S - LP1.S);
    LMid.T := LP1.T + LDot * (LP2.T - LP1.T);
    LFront[LFrontCount] := LMid;
    Inc(LFrontCount);
    ABack.AddPoint(LMid);
  end;

  for LIndex := 0 to LFrontCount - 1 do
    FPoints[LIndex] := LFront[LIndex];
  FCount := LFrontCount;
  Result := PLANESIDE_CROSS;
end;

procedure TGeoTexturedWinding.GetPlane(out APlane: TGeoPlane);
var
  LCenter, LDir1, LDir2: TIdVec3;
  LIndex: Integer;
begin
  if FCount < 3 then
  begin
    APlane.Zero;
    Exit;
  end;
  LCenter.Zero;
  for LIndex := 0 to FCount - 1 do
    LCenter := LCenter + FPoints[LIndex].Xyz;
  LCenter := LCenter * (1.0 / FCount);
  LDir1 := FPoints[0].Xyz - LCenter;
  LDir2 := FPoints[1].Xyz - LCenter;
  APlane.Zero;
  APlane.SetNormal(LDir2.Cross(LDir1));
  APlane.NormalizeSelf;
  APlane.FitThroughPoint(FPoints[0].Xyz);
end;

function TGeoTexturedWinding.GetBounds: TGeoBounds;
var
  LIndex, LAxis: Integer;
begin
  if FCount = 0 then
  begin
    Result.Clear;
    Exit;
  end;
  Result.Mins := FPoints[0].Xyz;
  Result.Maxs := FPoints[0].Xyz;
  for LIndex := 1 to FCount - 1 do
    for LAxis := 0 to 2 do
      if FPoints[LIndex].Xyz[LAxis] < Result.Mins[LAxis] then
        Result.Mins[LAxis] := FPoints[LIndex].Xyz[LAxis]
      else if FPoints[LIndex].Xyz[LAxis] > Result.Maxs[LAxis] then
        Result.Maxs[LAxis] := FPoints[LIndex].Xyz[LAxis];
end;

function TGeoTexturedWinding.GetCenter: TIdVec3;
var
  LIndex: Integer;
  LScale: Single;
begin
  Result.Zero;
  if FCount = 0 then
    Exit;
  for LIndex := 0 to FCount - 1 do
    Result := Result + FPoints[LIndex].Xyz;
  LScale := 1.0 / FCount;
  Result := Result * LScale;
end;

function TGeoTexturedWinding.GetArea: Single;
var
  LIndex: Integer;
  LTotal: Single;
  LDir1, LDir2: TIdVec3;
begin
  LTotal := 0;
  for LIndex := 2 to FCount - 1 do
  begin
    LDir1 := FPoints[LIndex - 1].Xyz - FPoints[0].Xyz;
    LDir2 := FPoints[LIndex].Xyz - FPoints[0].Xyz;
    LTotal := LTotal + LDir1.Cross(LDir2).Length;
  end;
  Result := LTotal * 0.5;
end;

procedure TGeoTexturedWinding.RemoveEqualPoints(const AEpsilon: Single);
var
  LIndex, LNext: Integer;
  LDelta: TIdVec3;
begin
  LIndex := 0;
  while LIndex < FCount do
  begin
    LDelta := FPoints[LIndex].Xyz - FPoints[(LIndex + FCount - 1) mod FCount].Xyz;
    if LDelta.LengthSqr >= AEpsilon * AEpsilon then
    begin
      Inc(LIndex);
      Continue;
    end;
    Dec(FCount);
    for LNext := LIndex to FCount - 1 do
      FPoints[LNext] := FPoints[LNext + 1];
  end;
end;

end.
