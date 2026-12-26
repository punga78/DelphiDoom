{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a trace against the triangles of a        }
{  surface in model space                                                      }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\tr_trace.cpp (R_LocalTrace) and      }
{  idlib\math\Simd_Generic.cpp (idSIMD_Generic::TracePointCull).               }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LocalTrace;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>localTrace_t</summary>
  TD3LocalTraceResult = record
    /// <summary>1 when nothing is hit</summary>
    Fraction: Single;
    Point: TGeoVec3;
    Normal: TGeoVec3;
    /// <summary>The three vertexes of the triangle hit</summary>
    Indexes: array[0..2] of Integer;
  end;

  /// <summary>
  ///   R_LocalTrace: the first triangle of a surface that a moving sphere of a radius (0 for a point) reaches, coming
  ///   at it from the front; the triangle is expanded by the radius in its plane
  /// </summary>
  // stile-ok: S05 il record del risultato della sola classe
  TD3LocalTrace = class sealed
  strict private
    class function SignBit(const AValue: Single): Byte; static;
    class function CullBits(const AVerts: TArray<TGeoVec3>; const ARadius: Single;
      const APlanes: array of TGeoPlane; out ATotalOr: Byte): TArray<Byte>; static;
    class function OutsideEdge(const AVerts: TArray<TGeoVec3>; const AIndexes: array of Integer;
      const ADirs: array of TGeoVec3; const ANormal: TGeoVec3; const AFirst: Integer;
      const ARadiusSqr: Single): Boolean; static;
  public
    /// <summary>R_LocalTrace from <c>AStart</c> to <c>AEnd</c>, in the space of the surface</summary>
    class function Trace(const AStart, AEnd: TGeoVec3; const ARadius: Single;
      const ASurface: ID3TriSurface): TD3LocalTraceResult; static;
  end;

implementation

{$Q-} {$R-}
// the sign bits are read from the bits of the floats (FLOATSIGNBITSET): no overflow or range check

class function TD3LocalTrace.SignBit(const AValue: Single): Byte;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := Byte(PCardinal(@LValue)^ shr 31);
end;

// idSIMD_Generic::TracePointCull
class function TD3LocalTrace.CullBits(const AVerts: TArray<TGeoVec3>; const ARadius: Single;
  const APlanes: array of TGeoPlane; out ATotalOr: Byte): TArray<Byte>;
var
  LIndex: Integer;
  LBits: Byte;
  LD0, LD1, LD2, LD3, LT: Single;
begin
  SetLength(Result, Length(AVerts));
  ATotalOr := 0;
  for LIndex := 0 to High(AVerts) do
  begin
    LD0 := APlanes[0].Distance(AVerts[LIndex]);
    LD1 := APlanes[1].Distance(AVerts[LIndex]);
    LD2 := APlanes[2].Distance(AVerts[LIndex]);
    LD3 := APlanes[3].Distance(AVerts[LIndex]);

    LT := LD0 + ARadius;
    LBits := SignBit(LT);
    LT := LD1 + ARadius;
    LBits := LBits or (SignBit(LT) shl 1);
    LT := LD2 + ARadius;
    LBits := LBits or (SignBit(LT) shl 2);
    LT := LD3 + ARadius;
    LBits := LBits or (SignBit(LT) shl 3);

    LT := LD0 - ARadius;
    LBits := LBits or (SignBit(LT) shl 4);
    LT := LD1 - ARadius;
    LBits := LBits or (SignBit(LT) shl 5);
    LT := LD2 - ARadius;
    LBits := LBits or (SignBit(LT) shl 6);
    LT := LD3 - ARadius;
    LBits := LBits or (SignBit(LT) shl 7);

    // flip lower four bits
    LBits := LBits xor $0F;

    ATotalOr := ATotalOr or LBits;
    Result[LIndex] := LBits;
  end;
end;

// one of the three edge tests of R_LocalTrace: the edge from the vertex AFirst to the next one, the third vertex after
// them; true if the point is outside the edge (expanded by the radius)
class function TD3LocalTrace.OutsideEdge(const AVerts: TArray<TGeoVec3>; const AIndexes: array of Integer;
  const ADirs: array of TGeoVec3; const ANormal: TGeoVec3; const AFirst: Integer; const ARadiusSqr: Single): Boolean;
var
  LFirst, LSecond, LThird: Integer;
  LCross, LEdge: TGeoVec3;
  LD, LEdgeLengthSqr, LLimit: Single;
begin
  Result := False;
  LFirst := AFirst;
  LSecond := (AFirst + 1) mod 3;
  LThird := (AFirst + 2) mod 3;

  LCross := ADirs[LFirst].Cross(ADirs[LSecond]);
  LD := ANormal.Dot(LCross);
  if LD <= 0.0 then
    Exit;
  if ARadiusSqr <= 0.0 then
    Exit(True);
  LEdge := AVerts[AIndexes[LFirst]] - AVerts[AIndexes[LSecond]];
  LEdgeLengthSqr := LEdge.LengthSqr;
  LLimit := LEdgeLengthSqr * ARadiusSqr;
  if LCross.LengthSqr > LLimit then
    Exit(True);
  LD := LEdge.Dot(ADirs[LFirst]);
  if LD < 0.0 then
  begin
    LEdge := AVerts[AIndexes[LFirst]] - AVerts[AIndexes[LThird]];
    LD := LEdge.Dot(ADirs[LFirst]);
    if (LD < 0.0) and (ADirs[LFirst].LengthSqr > ARadiusSqr) then
      Exit(True);
  end
  else if LD > LEdgeLengthSqr then
  begin
    LEdge := AVerts[AIndexes[LSecond]] - AVerts[AIndexes[LThird]];
    LD := LEdge.Dot(ADirs[LSecond]);
    if (LD < 0.0) and (ADirs[LSecond].LengthSqr > ARadiusSqr) then
      Exit(True);
  end;
end;

class function TD3LocalTrace.Trace(const AStart, AEnd: TGeoVec3; const ARadius: Single;
  const ASurface: ID3TriSurface): TD3LocalTraceResult;
var
  LPlanes: array[0..3] of TGeoPlane;
  LStartDir, LLeft, LDown, LPoint, LNormal: TGeoVec3;
  LDirs: array[0..2] of TGeoVec3;
  LTriangle: array[0..2] of Integer;
  LVerts: TArray<TGeoVec3>;
  LIndexes: TArray<Integer>;
  LFacePlanes: TArray<TGeoPlane>;
  LCullBits: TArray<Byte>;
  LTotalOr, LTriOr: Byte;
  LRadiusSqr, LD1, LD2, LF: Single;
  LQuotient: Double;
  LIndex, LFace, LCorner: Integer;
begin
  Result := Default(TD3LocalTraceResult);
  Result.Fraction := 1.0;

  // create two planes orthogonal to each other that intersect along the trace
  LStartDir := AEnd - AStart;
  LStartDir.NormalizeSelf;
  LStartDir.NormalVectors(LLeft, LDown);
  LPlanes[0].SetNormal(LLeft);
  LPlanes[0].D := -AStart.Dot(LLeft);
  LPlanes[1].SetNormal(LDown);
  LPlanes[1].D := -AStart.Dot(LDown);

  // create front and end planes so the trace is on the positive sides of both
  LPlanes[2].SetNormal(LStartDir);
  LPlanes[2].D := -AStart.Dot(LStartDir);
  LPlanes[3].SetNormal(-LStartDir);
  LPlanes[3].D := -AEnd.Dot(-LStartDir);

  // catagorize each point against the four planes
  LVerts := ASurface.Verts;
  LCullBits := CullBits(LVerts, ARadius, LPlanes, LTotalOr);

  // if we don't have points on both sides of both the ray planes, no intersection
  if ((LTotalOr xor (LTotalOr shr 4)) and 3) <> 0 then
    Exit;

  // if we don't have any points between front and end, no intersection
  if ((LTotalOr xor (LTotalOr shr 1)) and 4) <> 0 then
    Exit;

  // scan for triangles that cross both planes
  LRadiusSqr := ARadius * ARadius;
  LStartDir := AEnd - AStart;

  LIndexes := ASurface.Indexes;
  LFacePlanes := ASurface.FacePlanes;
  LIndex := 0;
  LFace := 0;
  while LIndex < ASurface.NumIndexes do
  begin
    // get sidedness info for the triangle
    LTriOr := LCullBits[LIndexes[LIndex]] or LCullBits[LIndexes[LIndex + 1]] or LCullBits[LIndexes[LIndex + 2]];

    // if we don't have points on both sides of both the ray planes, no intersection, and if we don't have any
    // points between front and end, no intersection
    if (((LTriOr xor (LTriOr shr 4)) and 3) = 0) and (((LTriOr xor (LTriOr shr 1)) and 4) = 0) then
    begin
      LD1 := LFacePlanes[LFace].Distance(AStart);
      LD2 := LFacePlanes[LFace].Distance(AEnd);

      // coming at it from behind or parallel, starts past it, finishes in front of it
      if (LD1 > LD2) and (LD1 >= 0.0) and (LD2 <= 0.0) then
      begin
        // d1 / ( d1 - d2 ) is one x87 expression of the original: in a Double, rounded to a float once
        LQuotient := LD1;
        LQuotient := LQuotient / (LQuotient - LD2);
        LF := LQuotient;
        // shouldn't happen; have already hit something closer
        if (LF >= 0.0) and (LF < Result.Fraction) then
        begin
          // find the exact point of impact with the plane
          LPoint := AStart + LF * LStartDir;
          LNormal := LFacePlanes[LFace].Normal;
          for LCorner := 0 to 2 do
          begin
            LTriangle[LCorner] := LIndexes[LIndex + LCorner];
            LDirs[LCorner] := LVerts[LTriangle[LCorner]] - LPoint;
          end;

          // see if the point is within the three edges; if radius > 0 the triangle is expanded with a circle in the
          // triangle plane
          if not OutsideEdge(LVerts, LTriangle, LDirs, LNormal, 0, LRadiusSqr) and
            not OutsideEdge(LVerts, LTriangle, LDirs, LNormal, 1, LRadiusSqr) and
            not OutsideEdge(LVerts, LTriangle, LDirs, LNormal, 2, LRadiusSqr) then
          begin
            // we hit it
            Result.Fraction := LF;
            Result.Normal := LNormal;
            Result.Point := LPoint;
            Result.Indexes[0] := LTriangle[0];
            Result.Indexes[1] := LTriangle[1];
            Result.Indexes[2] := LTriangle[2];
          end;
        end;
      end;
    end;
    Inc(LIndex, 3);
    Inc(LFace);
  end;
end;

end.
