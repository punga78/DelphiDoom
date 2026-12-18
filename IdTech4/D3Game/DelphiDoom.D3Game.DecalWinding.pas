{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the winding of a decal and the planes of  }
{  an overlay                                                                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (the geometry of          }
{  idGameLocal::ProjectDecal) and game\Entity.cpp (the geometry of             }
{  idEntity::ProjectOverlay). The random angle, the render world and the       }
{  model handle stay with the callers.                                         }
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
unit DelphiDoom.D3Game.DecalWinding;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TexturedPoint,
  DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>
  ///   What idGameLocal::ProjectDecal gives idRenderWorld::ProjectDecalOntoWorld: the four points of the square
  ///   (with s and t from 1,1 to 1,0), the origin of the projection and the depth over which the decal fades
  /// </summary>
  TD3DecalProjection = record
    Winding: array[0..3] of TGeoTexturedPoint;
    ProjectionOrigin: TGeoVec3;
    FadeDepth: Single;
  end;

  /// <summary>
  ///   The geometry of idGameLocal::ProjectDecal and of idEntity::ProjectOverlay, without the random angle (the
  ///   caller draws it, so that the sequence of the game stays where the original has it), the render world or the
  ///   model of the entity. Every vector operation rounds to single precision. No state
  /// </summary>
  // stile-ok: S05 il record e' il risultato della classe
  TD3DecalWinding = class sealed
  strict private
    class procedure TurnedAxes(const ANormal: TGeoVec3; const AAngle: Single; out AAxis0, AAxis1: TGeoVec3); static;
  public
    /// <summary>
    ///   idGameLocal::ProjectDecal: a square of side <c>ASize</c> turned by <c>AAngle</c> (radians) around
    ///   <c>ADir</c>, <c>ADepth</c> in front of <c>AOrigin</c>; a parallel projection starts <c>ADepth</c> behind it
    /// </summary>
    class function Decal(const AOrigin, ADir: TGeoVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize, AAngle: Single): TD3DecalProjection; static;
    /// <summary>
    ///   idEntity::ProjectOverlay: the two texture planes of an overlay of side <c>ASize</c> at <c>AOrigin</c> seen
    ///   along <c>ADir</c>, turned by <c>AAngle</c>, in the space of an entity at <c>AEntityOrigin</c> with
    ///   <c>AEntityAxis</c>
    /// </summary>
    class function OverlayAxes(const AOrigin, ADir: TGeoVec3; const ASize, AAngle: Single;
      const AEntityOrigin: TGeoVec3; const AEntityAxis: TGeoMat3): TD3OverlayAxes; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Geometry.Plane;

// idMat3::operator*( const idVec3 & ): the rows weighted by the components of the vector
function AxisTimes(const AAxis0, AAxis1, AAxis2: TGeoVec3; const AX, AY, AZ: Single): TGeoVec3;
begin
  Result := AAxis0 * AX + AAxis1 * AY + AAxis2 * AZ;
end;

// idMat3::ProjectVector: the vector against every row
function ProjectVector(const AAxis: TGeoMat3; const AVector: TGeoVec3): TGeoVec3;
begin
  Result := TGeoVec3.Make(AVector.Dot(AAxis.Rows[0]), AVector.Dot(AAxis.Rows[1]), AVector.Dot(AAxis.Rows[2]));
end;

{ TD3DecalWinding }

class procedure TD3DecalWinding.TurnedAxes(const ANormal: TGeoVec3; const AAngle: Single;
  out AAxis0, AAxis1: TGeoVec3);
var
  LSin, LCos: Single;
  LTemp0, LTemp1: TGeoVec3;
begin
  TIdMath.SinCos16(AAngle, LSin, LCos);
  ANormal.NormalVectors(LTemp0, LTemp1);
  AAxis0 := LTemp0 * LCos + LTemp1 * -LSin;
  AAxis1 := LTemp0 * -LSin + LTemp1 * -LCos;
end;

class function TD3DecalWinding.Decal(const AOrigin, ADir: TGeoVec3; const ADepth: Single;
  const AParallel: Boolean; const ASize, AAngle: Single): TD3DecalProjection;
const
  // decalWinding: the corners of the square and their texture coordinates
  CORNER_X: array[0..3] of Single = (1, -1, -1, 1);
  CORNER_Y: array[0..3] of Single = (1, 1, -1, -1);
  CORNER_S: array[0..3] of Single = (1, 0, 0, 1);
  CORNER_T: array[0..3] of Single = (1, 1, 0, 0);
var
  LAxis0, LAxis1, LAxis2, LWindingOrigin: TGeoVec3;
  LHalfSize: Single;
  LIndex: Integer;
begin
  // winding orientation
  LAxis2 := ADir;
  LAxis2.NormalizeSelf;
  TurnedAxes(LAxis2, AAngle, LAxis0, LAxis1);

  LWindingOrigin := AOrigin + ADepth * LAxis2;
  if AParallel then
    Result.ProjectionOrigin := AOrigin - ADepth * LAxis2
  else
    Result.ProjectionOrigin := AOrigin;

  LHalfSize := ASize * Single(0.5);
  for LIndex := 0 to 3 do
    Result.Winding[LIndex] := TGeoTexturedPoint.Make(LWindingOrigin +
      AxisTimes(LAxis0, LAxis1, LAxis2, CORNER_X[LIndex], CORNER_Y[LIndex], 0) * LHalfSize, CORNER_S[LIndex],
      CORNER_T[LIndex]);
  Result.FadeDepth := ADepth * Single(0.5);
end;

class function TD3DecalWinding.OverlayAxes(const AOrigin, ADir: TGeoVec3; const ASize, AAngle: Single;
  const AEntityOrigin: TGeoVec3; const AEntityAxis: TGeoMat3): TD3OverlayAxes;
var
  LAxis0, LAxis1, LLocalOrigin, LLocalAxis0, LLocalAxis1: TGeoVec3;
  LScale: Single;
begin
  // the normal is the opposite of the direction, not normalised (as the original)
  TurnedAxes(-ADir, AAngle, LAxis0, LAxis1);

  LLocalOrigin := ProjectVector(AEntityAxis, AOrigin - AEntityOrigin);
  LLocalAxis0 := ProjectVector(AEntityAxis, LAxis0);
  LLocalAxis1 := ProjectVector(AEntityAxis, LAxis1);

  LScale := 1.0 / ASize;
  LLocalAxis0 := LLocalAxis0 * LScale;
  LLocalAxis1 := LLocalAxis1 * LScale;

  Result[0] := TGeoPlane.Make(LLocalAxis0.X, LLocalAxis0.Y, LLocalAxis0.Z,
    -LLocalOrigin.Dot(LLocalAxis0) + Single(0.5));
  Result[1] := TGeoPlane.Make(LLocalAxis1.X, LLocalAxis1.Y, LLocalAxis1.Z,
    -LLocalOrigin.Dot(LLocalAxis1) + Single(0.5));
end;

end.
