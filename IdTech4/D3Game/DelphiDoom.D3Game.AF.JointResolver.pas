{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the joints of the pose of a figure        }
{                                                                              }
{  Port of Doom 3 (id Software): game\AF.cpp (the static function              }
{  GetJointTransform that idAF::Load gives to idDeclAF::Finish).               }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt). The repository as a whole is    }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.JointResolver;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.Models.Anim.Animator, DelphiDoom.Decl.ArticulatedFigure.Intf;

type
  /// <summary>
  ///   The joint of a name in the frame of joints that idAF::Load builds from the pose of the figure. The frame is a
  ///   copy, so the animator can go on.
  /// </summary>
  TD3AFJointResolver = class(TInterfacedObject, IAfJointResolver)
  strict private
    // not owned: the animator of the entity outlives the resolver, which lives for one call of Finish
    FAnimator: TAnimator;
    FJoints: TArray<TMd5JointMat>;
  public
    /// <summary>Creates the resolver over a frame of joints</summary>
    /// <param name="AAnimator">the animator, to find a joint by its name</param>
    /// <param name="AJoints">the frame of joints (absolute matrices)</param>
    constructor Create(const AAnimator: TAnimator; const AJoints: TArray<TMd5JointMat>);
    /// <summary>The place of the joint in the frame; false for a name the model does not have</summary>
    function GetJointTransform(const AJointName: AnsiString; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
  end;

implementation

constructor TD3AFJointResolver.Create(const AAnimator: TAnimator; const AJoints: TArray<TMd5JointMat>);
begin
  inherited Create;
  FAnimator := AAnimator;
  FJoints := AJoints;
end;

function TD3AFJointResolver.GetJointTransform(const AJointName: AnsiString; out AOrigin: TIdVec3;
  out AAxis: TIdMat3): Boolean;
var
  LJoint: Integer;
begin
  LJoint := FAnimator.GetJointHandle(AJointName);
  Result := (LJoint >= 0) and (LJoint < FAnimator.NumJoints) and (LJoint < Length(FJoints));
  if Result then
  begin
    AOrigin := FJoints[LJoint].ToVec3;
    AAxis := FJoints[LJoint].ToMat3;
  end;
end;

end.
