{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - the plane (idPlane)                          }
{                                                                              }
{  Port of idPlane (Plane.h, Plane.cpp) of Doom 3 GPL Source Code. Copyright   }
{  (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit is        }
{  derived from the Doom 3 GPL source code and is therefore available under    }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Geometry.Plane;

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3;

type
  /// <summary>
  ///   A plane a*x + b*y + c*z + d = 0, like idPlane (16 bytes). The normal is (a, b, c);
  ///   Dist is -d, so a point is in front when Distance is positive
  /// </summary>
  TGeoPlane = record
    A: Single;
    B: Single;
    C: Single;
    D: Single;
  public
    /// <summary>
    /// Builds the plane A*x + B*y + C*z + D = 0; the point is in front when the result is positive.
    /// </summary>
    class function Make(AA, AB, AC, AD: Single): TGeoPlane; overload; static;
    /// <summary>
    /// Builds a plane from a normal and the distance from the origin; D is stored as -ADist.
    /// </summary>
    class function Make(const ANormal: TGeoVec3; ADist: Single): TGeoPlane; overload; static;

    /// <summary>
    /// The same plane facing the other way: all four coefficients negated.
    /// </summary>
    class operator Negative(const AValue: TGeoPlane): TGeoPlane;

    /// <summary>
    /// Sets all four coefficients to zero.
    /// </summary>
    procedure Zero;
    /// <summary>
    /// The normal (A, B, C); not necessarily of unit length.
    /// </summary>
    function Normal: TGeoVec3;
    /// <summary>
    /// Sets A, B and C from ANormal and leaves D alone.
    /// </summary>
    procedure SetNormal(const ANormal: TGeoVec3);
    /// <summary>Distance from the origin: -d</summary>
    function Dist: Single;
    /// <summary>
    /// Sets the distance from the origin; D becomes -ADist.
    /// </summary>
    procedure SetDist(ADist: Single);
    /// <summary>Plane type, one of PLANETYPE_* (idPlane::Type)</summary>
    function PlaneType: Integer;
    /// <summary>Normalises the normal and returns its old length (idPlane::Normalize)</summary>
    function NormalizeSelf(AFixDegenerate: Boolean = True): Single;
    /// <summary>
    /// Snaps a normal that is nearly axial to exactly axial.
    /// </summary>
    /// <returns>True when the normal changed; D is left untouched.</returns>
    function FixDegenerateNormal: Boolean;
    /// <summary>Snaps an almost axial normal and its distance (idPlane::FixDegeneracies)</summary>
    function FixDegeneracies(ADistEpsilon: Single): Boolean;
    /// <summary>The plane through three points; false when they are collinear</summary>
    function FromPoints(const AP1, AP2, AP3: TGeoVec3; AFixDegenerate: Boolean = True): Boolean;
    /// <summary>Moves the plane so that it contains the point, keeping the normal</summary>
    procedure FitThroughPoint(const APoint: TGeoVec3);
    /// <summary>
    /// Signed distance of the point, A*x + B*y + C*z + D: positive in front, negative behind. It is a
    /// true distance only when the normal has unit length.
    /// </summary>
    function Distance(const AVector: TGeoVec3): Single;
    /// <summary>PLANESIDE_FRONT, _BACK or _ON</summary>
    function Side(const AVector: TGeoVec3; AEpsilon: Single = 0.1): Integer;
    /// <summary>Exact comparison</summary>
    function Compare(const APlane: TGeoPlane): Boolean; overload;
    /// <summary>Every coefficient within the epsilon (idPlane::Compare with epsilon)</summary>
    function Compare(const APlane: TGeoPlane; AEpsilon: Single): Boolean; overload;
    /// <summary>The normal within the first epsilon and the distance within the second</summary>
    function Compare(const APlane: TGeoPlane; ANormalEpsilon, ADistEpsilon: Single): Boolean; overload;
    /// <summary>The plane through the point with the normal dir1 x dir2; false when they are parallel</summary>
    function FromVecs(const ADir1, ADir2, APoint: TGeoVec3; AFixDegenerate: Boolean = True): Boolean;
    /// <summary>The plane moved by the translation (idPlane::Translate)</summary>
    function Translate(const ATranslation: TGeoVec3): TGeoPlane;
    /// <summary>
    /// Moves the plane by ATranslation: D becomes D minus the translation dotted with the normal.
    /// </summary>
    procedure TranslateSelf(const ATranslation: TGeoVec3);
    /// <summary>The plane rotated about the origin by the axis (idPlane::Rotate)</summary>
    function Rotate(const AOrigin: TGeoVec3; const AAxis: TGeoMat3): TGeoPlane;
    /// <summary>
    /// Rotates the plane about AOrigin: the normal is multiplied by AAxis and D is adjusted
    /// so that the distance of AOrigin from the plane is unchanged.
    /// </summary>
    procedure RotateSelf(const AOrigin: TGeoVec3; const AAxis: TGeoMat3);
    /// <summary>True when the segment crosses the plane (idPlane::LineIntersection)</summary>
    function LineIntersection(const AStart, AEnd: TGeoVec3): Boolean;
    /// <summary>
    ///   The ray hits the plane at start + dir * scale; false when it is parallel
    ///   (idPlane::RayIntersection). AScale is 0 when false
    /// </summary>
    function RayIntersection(const AStart, ADir: TGeoVec3; out AScale: Single): Boolean;
    /// <summary>The line where two planes meet (idPlane::PlaneIntersection), false when parallel</summary>
    function PlaneIntersection(const APlane: TGeoPlane; out AStart, ADir: TGeoVec3): Boolean;
    /// <summary>The normal is multiplied by the matrix, the distance is kept (idPlane::operator*=)</summary>
    procedure RotateNormal(const AMatrix: TGeoMat3);
  end;

  PGeoPlane = ^TGeoPlane;

implementation

uses
  DelphiDoom.Geometry.Types, DelphiDoom.Geometry.FloatMath;

{ TGeoPlane }

class function TGeoPlane.Make(AA, AB, AC, AD: Single): TGeoPlane;
begin
  Result.A := AA;
  Result.B := AB;
  Result.C := AC;
  Result.D := AD;
end;

class function TGeoPlane.Make(const ANormal: TGeoVec3; ADist: Single): TGeoPlane;
begin
  Result.A := ANormal.X;
  Result.B := ANormal.Y;
  Result.C := ANormal.Z;
  Result.D := -ADist;
end;

class operator TGeoPlane.Negative(const AValue: TGeoPlane): TGeoPlane;
begin
  Result.A := -AValue.A;
  Result.B := -AValue.B;
  Result.C := -AValue.C;
  Result.D := -AValue.D;
end;

procedure TGeoPlane.Zero;
begin
  A := 0;
  B := 0;
  C := 0;
  D := 0;
end;

function TGeoPlane.Normal: TGeoVec3;
begin
  Result.X := A;
  Result.Y := B;
  Result.Z := C;
end;

procedure TGeoPlane.SetNormal(const ANormal: TGeoVec3);
begin
  A := ANormal.X;
  B := ANormal.Y;
  C := ANormal.Z;
end;

function TGeoPlane.Dist: Single;
begin
  Result := -D;
end;

procedure TGeoPlane.SetDist(ADist: Single);
begin
  D := -ADist;
end;

function TGeoPlane.PlaneType: Integer;
begin
  if A = 0 then
  begin
    if B = 0 then
    begin
      if C > 0 then
        Result := PLANETYPE_Z
      else
        Result := PLANETYPE_NEGZ;
    end
    else if C = 0 then
    begin
      if B > 0 then
        Result := PLANETYPE_Y
      else
        Result := PLANETYPE_NEGY;
    end
    else
      Result := PLANETYPE_ZEROX;
  end
  else if B = 0 then
  begin
    if C = 0 then
    begin
      if A > 0 then
        Result := PLANETYPE_X
      else
        Result := PLANETYPE_NEGX;
    end
    else
      Result := PLANETYPE_ZEROY;
  end
  else if C = 0 then
    Result := PLANETYPE_ZEROZ
  else
    Result := PLANETYPE_NONAXIAL;
end;

function TGeoPlane.NormalizeSelf(AFixDegenerate: Boolean): Single;
var
  LNormal: TGeoVec3;
begin
  LNormal := Normal;
  Result := LNormal.NormalizeSelf;
  SetNormal(LNormal);
  if AFixDegenerate then
    FixDegenerateNormal;
end;

function TGeoPlane.FixDegenerateNormal: Boolean;
var
  LNormal: TGeoVec3;
begin
  LNormal := Normal;
  Result := LNormal.FixDegenerateNormal;
  SetNormal(LNormal);
end;

function TGeoPlane.FixDegeneracies(ADistEpsilon: Single): Boolean;
begin
  Result := FixDegenerateNormal;
  // only fix dist if the normal was degenerate
  if Result then
    if TGeoMath.Fabs(D - TGeoMath.Rint(D)) < ADistEpsilon then
      D := TGeoMath.Rint(D);
end;

function TGeoPlane.FromPoints(const AP1, AP2, AP3: TGeoVec3; AFixDegenerate: Boolean): Boolean;
var
  LNormal: TGeoVec3;
begin
  LNormal := (AP1 - AP2).Cross(AP3 - AP2);
  SetNormal(LNormal);
  if NormalizeSelf(AFixDegenerate) = 0 then
    Exit(False);
  D := -(Normal.Dot(AP2));
  Result := True;
end;

procedure TGeoPlane.FitThroughPoint(const APoint: TGeoVec3);
begin
  D := -(A * APoint.X + B * APoint.Y + C * APoint.Z);
end;

function TGeoPlane.Distance(const AVector: TGeoVec3): Single;
begin
  Result := A * AVector.X + B * AVector.Y + C * AVector.Z + D;
end;

function TGeoPlane.Side(const AVector: TGeoVec3; AEpsilon: Single): Integer;
var
  LDistance: Single;
begin
  LDistance := Distance(AVector);
  if LDistance > AEpsilon then
    Result := PLANESIDE_FRONT
  else if LDistance < -AEpsilon then
    Result := PLANESIDE_BACK
  else
    Result := PLANESIDE_ON;
end;

function TGeoPlane.Compare(const APlane: TGeoPlane): Boolean;
begin
  Result := (A = APlane.A) and (B = APlane.B) and (C = APlane.C) and (D = APlane.D);
end;

function TGeoPlane.Compare(const APlane: TGeoPlane; AEpsilon: Single): Boolean;
begin
  Result := not ((TGeoMath.Fabs(A - APlane.A) > AEpsilon) or (TGeoMath.Fabs(B - APlane.B) > AEpsilon) or
    (TGeoMath.Fabs(C - APlane.C) > AEpsilon) or (TGeoMath.Fabs(D - APlane.D) > AEpsilon));
end;

function TGeoPlane.Compare(const APlane: TGeoPlane; ANormalEpsilon, ADistEpsilon: Single): Boolean;
begin
  if TGeoMath.Fabs(D - APlane.D) > ADistEpsilon then
    Exit(False);
  Result := Normal.Compare(APlane.Normal, ANormalEpsilon);
end;

function TGeoPlane.FromVecs(const ADir1, ADir2, APoint: TGeoVec3; AFixDegenerate: Boolean): Boolean;
begin
  SetNormal(ADir1.Cross(ADir2));
  if NormalizeSelf(AFixDegenerate) = 0 then
    Exit(False);
  D := -(Normal.Dot(APoint));
  Result := True;
end;

function TGeoPlane.Translate(const ATranslation: TGeoVec3): TGeoPlane;
begin
  Result := Make(A, B, C, D - ATranslation.Dot(Normal));
end;

procedure TGeoPlane.TranslateSelf(const ATranslation: TGeoVec3);
begin
  D := D - ATranslation.Dot(Normal);
end;

function TGeoPlane.Rotate(const AOrigin: TGeoVec3; const AAxis: TGeoMat3): TGeoPlane;
var
  LNormal: TGeoVec3;
  LOldDot: Single;
  LNewDot: Single;
begin
  LNormal := Normal * AAxis;
  LOldDot := AOrigin.Dot(Normal);
  LNewDot := AOrigin.Dot(LNormal);
  Result := Make(LNormal, 0);
  Result.D := D + LOldDot - LNewDot;
end;

procedure TGeoPlane.RotateSelf(const AOrigin: TGeoVec3; const AAxis: TGeoMat3);
begin
  D := D + AOrigin.Dot(Normal);
  SetNormal(Normal * AAxis);
  D := D - AOrigin.Dot(Normal);
end;

function TGeoPlane.LineIntersection(const AStart, AEnd: TGeoVec3): Boolean;
var
  LD1: Single;
  LD2: Single;
  LFraction: Single;
begin
  LD1 := Normal.Dot(AStart) + D;
  LD2 := Normal.Dot(AEnd) + D;
  if LD1 = LD2 then
    Exit(False);
  if (LD1 > 0) and (LD2 > 0) then
    Exit(False);
  if (LD1 < 0) and (LD2 < 0) then
    Exit(False);
  LFraction := LD1 / (LD1 - LD2);
  Result := (LFraction >= 0) and (LFraction <= 1);
end;

function TGeoPlane.RayIntersection(const AStart, ADir: TGeoVec3; out AScale: Single): Boolean;
var
  LD1: Single;
  LD2: Single;
begin
  AScale := 0;
  LD1 := Normal.Dot(AStart) + D;
  LD2 := Normal.Dot(ADir);
  if LD2 = 0 then
    Exit(False);
  AScale := -(LD1 / LD2);
  Result := True;
end;

function TGeoPlane.PlaneIntersection(const APlane: TGeoPlane; out AStart, ADir: TGeoVec3): Boolean;
var
  LN00: Double;
  LN01: Double;
  LN11: Double;
  LDet: Double;
  LInvDet: Double;
  LF0: Double;
  LF1: Double;
  LDetFloat: Single;
  LScale0: Single;
  LScale1: Single;
begin
  AStart.Zero;
  ADir.Zero;
  LN00 := Normal.LengthSqr;
  LN01 := Normal.Dot(APlane.Normal);
  LN11 := APlane.Normal.LengthSqr;
  LDet := LN00 * LN11 - LN01 * LN01;
  // idMath::Fabs takes a float: the double determinant is rounded first
  LDetFloat := LDet;
  if TGeoMath.Fabs(LDetFloat) < Single(1e-6) then
    Exit(False);
  LInvDet := 1.0 / LDet;
  LF0 := (LN01 * APlane.D - LN11 * D) * LInvDet;
  LF1 := (LN01 * D - LN00 * APlane.D) * LInvDet;
  ADir := Normal.Cross(APlane.Normal);
  // the product double * idVec3 of the original converts the double to float
  LScale0 := LF0;
  LScale1 := LF1;
  AStart := LScale0 * Normal + LScale1 * APlane.Normal;
  Result := True;
end;

procedure TGeoPlane.RotateNormal(const AMatrix: TGeoMat3);
begin
  SetNormal(Normal * AMatrix);
end;

end.
