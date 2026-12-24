{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the state of an animator for a save game    }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software):                          }
{  game\anim\Anim_Blend.cpp (idAnimator::Save, idAnimator::Restore).           }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Anim.AnimatorState;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Md5.JointQuat,
  DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.Models.Anim.Blend.Types;

type
  /// <summary>
  ///   What idAnimator::Save writes besides the model, the entity and the channels: the joint modifications, the
  ///   matrices of the joints, the times and flags of the last frame and the pose of the articulated figure. The
  ///   library has no save game: whoever saves the game writes these fields (and the public fields of the blends of
  ///   <c>TAnimator.ChannelAnim</c>) in its own format.
  /// </summary>
  TAnimatorSaveState = record
    JointMods: TArray<TAnimJointMod>;
    Joints: TArray<TMd5JointMat>;
    LastTransformTime: Integer;
    StoppedAnimatingUpdate: Boolean;
    ForceUpdate: Boolean;
    FrameBounds: TGeoBounds;
    AfPoseBlendWeight: Single;
    AfPoseJoints: TArray<Integer>;
    AfPoseJointMods: TArray<TAnimAfPoseJointMod>;
    AfPoseJointFrame: TArray<TMd5JointQuat>;
    AfPoseBounds: TGeoBounds;
    AfPoseTime: Integer;
    RemoveOriginOffset: Boolean;
  end;

implementation

end.
