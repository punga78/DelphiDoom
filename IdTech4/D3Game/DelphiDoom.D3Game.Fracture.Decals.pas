{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the decals on the shards of a pane        }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.cpp                      }
{  (the geometry of idBrittleFracture::ProjectDecal).                          }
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
unit DelphiDoom.D3Game.Fracture.Decals;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Game.Fracture.Shard;

type
  /// <summary>
  ///   The decal of a hit on the shards of a pane: the texture is projected along the normal of the hit and every
  ///   shard that the square of the decal touches gets a copy of its winding with the coordinates of the projection
  /// </summary>
  TD3FractureDecals = class
  strict private
    FAxisS: TGeoPlane;
    FAxisT: TGeoPlane;
    function ProjectOn(const AShard: TD3FractureShard): Boolean;
    class function OutsideBits(const ASCoord, ATCoord: Single): Integer; static;
  public
    /// <summary>
    ///   The projection at a point against a direction (the normal of the surface), turned by an angle in radians,
    ///   of a square of that size
    /// </summary>
    constructor Create(const APoint, ADir: TIdVec3; const ASize, AAngle: Single);
    /// <summary>Adds the decal to every shard it touches (the dropped ones too, as the original) and counts them</summary>
    function Project(const AShards: TList<TD3FractureShard>): Integer;
  end;

implementation

uses
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.Geometry.TexturedWinding;

constructor TD3FractureDecals.Create(const APoint, ADir: TIdVec3; const ASize, AAngle: Single);
var
  LNormal, LLeft, LDown, LAxisS, LAxisT: TIdVec3;
  LCos, LSin, LScale: Single;
begin
  inherited Create;
  LCos := Cos(AAngle);
  LSin := -Sin(AAngle);
  LNormal := -ADir;
  LNormal.Normalize;
  LNormal.NormalVectors(LLeft, LDown);
  LScale := 1.0 / ASize;
  LAxisS := (LLeft * LCos + LDown * LSin) * LScale;
  LAxisT := (LLeft * LSin + LDown * -LCos) * LScale;
  // the point of the hit is the middle of the texture
  FAxisS := TGeoPlane.Make(LAxisS.X, LAxisS.Y, LAxisS.Z, 0.5 - APoint * LAxisS);
  FAxisT := TGeoPlane.Make(LAxisT.X, LAxisT.Y, LAxisT.Z, 0.5 - APoint * LAxisT);
end;

class function TD3FractureDecals.OutsideBits(const ASCoord, ATCoord: Single): Integer;
begin
  Result := 0;
  if ASCoord < 0 then
    Result := Result or 1;
  if 1.0 - ASCoord < 0 then
    Result := Result or 2;
  if ATCoord < 0 then
    Result := Result or 4;
  if 1.0 - ATCoord < 0 then
    Result := Result or 8;
end;

function TD3FractureDecals.ProjectOn(const AShard: TD3FractureShard): Boolean;
var
  LDecal: TGeoTexturedWinding;
  LPoint: TGeoTexturedPoint;
  LWorld: TIdVec3;
  LIndex, LClipBits: Integer;
begin
  LClipBits := -1;
  LDecal := TGeoTexturedWinding.Create;
  try
    LDecal.Assign(AShard.Winding);
    for LIndex := 0 to LDecal.NumPoints - 1 do
    begin
      LPoint := LDecal[LIndex];
      LWorld := AShard.Origin + LPoint.Xyz * AShard.Axis;
      LPoint.S := FAxisS.Distance(LWorld);
      LPoint.T := FAxisT.Distance(LWorld);
      LDecal[LIndex] := LPoint;
      LClipBits := LClipBits and OutsideBits(LPoint.S, LPoint.T);
    end;
    // every point is beyond the same side of the square
    Result := LClipBits = 0;
    if Result then
    begin
      AShard.Decals.Add(LDecal);
      LDecal := nil;
    end;
  finally
    LDecal.Free;
  end;
end;

function TD3FractureDecals.Project(const AShards: TList<TD3FractureShard>): Integer;
var
  LShard: TD3FractureShard;
begin
  Result := 0;
  for LShard in AShards do
    if ProjectOn(LShard) then
      Inc(Result);
end;

end.
