{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - where a model goes                          }
{                                                                              }
{  The matrix of idMat3 (Matrix.h) applied to a point, as the renderer of      }
{  Doom 3 applies the axis of an entity. Based on the Doom 3 GPL Source Code   }
{  (id Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media     }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt).                          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Placement;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>Origin and axes of an entity: what moves a model from its own coordinates into the world</summary>
  TD3ViewPlacement = record
    Origin: TIdVec3;
    /// <summary>The first row of the matrix of the entity (idMat3): where its X goes</summary>
    AxisX: TIdVec3;
    AxisY: TIdVec3;
    AxisZ: TIdVec3;
    /// <summary>A model that stays where it is</summary>
    class function Identity: TD3ViewPlacement; static;
    /// <summary>A direction of the model in the world</summary>
    function Rotate(const AVector: TIdVec3): TIdVec3;
    /// <summary>A point of the model in the world</summary>
    function Apply(const APoint: TIdVec3): TIdVec3;
  end;

implementation

class function TD3ViewPlacement.Identity: TD3ViewPlacement;
begin
  Result.Origin := TIdVec3.Create(0, 0, 0);
  Result.AxisX := TIdVec3.Create(1, 0, 0);
  Result.AxisY := TIdVec3.Create(0, 1, 0);
  Result.AxisZ := TIdVec3.Create(0, 0, 1);
end;

function TD3ViewPlacement.Rotate(const AVector: TIdVec3): TIdVec3;
begin
  Result := AxisX * AVector.X + AxisY * AVector.Y + AxisZ * AVector.Z;
end;

function TD3ViewPlacement.Apply(const APoint: TIdVec3): TIdVec3;
begin
  Result := Origin + Rotate(APoint);
end;

end.
