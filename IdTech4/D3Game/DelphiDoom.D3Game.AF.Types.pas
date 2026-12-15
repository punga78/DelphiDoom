{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - types of the articulated figure           }
{  controller                                                                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\AF.h (jointConversion_t).                }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt). The repository as a whole is    }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Models.Anim.Blend.Types;

type
  /// <summary>jointConversion_t: the body that modifies a joint of the skeleton and the transform between them</summary>
  TD3AFJointMod = record
    /// <summary>The id of the body</summary>
    BodyId: Integer;
    /// <summary>The joint this body modifies</summary>
    JointHandle: Integer;
    /// <summary>Modify the axis, the origin or both</summary>
    JointMod: TAnimAfJointModType;
    /// <summary>The origin of the body relative to the joint</summary>
    JointBodyOrigin: TIdVec3;
    /// <summary>The axis of the body relative to the joint</summary>
    JointBodyAxis: TIdMat3;
  end;

implementation

end.
