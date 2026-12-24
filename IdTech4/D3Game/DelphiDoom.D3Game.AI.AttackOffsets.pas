{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - where the missiles of the attack          }
{  animations leave the monster                                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::CalculateAttackOffsets) }
{  and game\Entity.cpp (idAnimatedEntity::GetJointTransformForAnim, with the   }
{  pose of idGameEdit::ANIM_CreateAnimFrame of game\anim\Anim_Blend.cpp).      }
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
unit DelphiDoom.D3Game.AI.AttackOffsets;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Anim.Animator;

type
  /// <summary>
  ///   idAI::CalculateAttackOffsets: for every animation of the model, the position (in the space of the model, with
  ///   the translation of the origin joint) of the joint of its first <c>launch_missile</c> frame command, on that
  ///   frame. The pose is made in a frame of its own, as the original does on the stack: the joints of the animator
  ///   are not touched.
  /// </summary>
  TD3AIAttackOffsets = class sealed
  strict private
    class function JointOffsetForAnim(const AAnimator: TAnimator; const AJoint, AAnimNum, ATime: Integer;
      const AWarning: TProc<AnsiString>): TIdVec3; static;
  public
    /// <summary>
    ///   <c>missileLaunchOffset</c>: one entry for each animation and one more (the number 0 is no animation), every
    ///   one zero when the animation has no <c>launch_missile</c>; empty without a model
    /// </summary>
    /// <param name="AWarning">the warning of a model and an animation with a different number of joints</param>
    /// <param name="AError">gameLocal.Error: a joint of a command that the model has not</param>
    class function Calculate(const AAnimator: TAnimator; const AWarning, AError: TProc<AnsiString>): TArray<TIdVec3>;
      static;
  end;

implementation

uses
  DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Anim.Types,
  DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.Models.Md5.Intf, DelphiDoom.Models.Md5.Types,
  DelphiDoom.Models.Md5.JointMat;

const
  SInvalidJoint = 'Invalid joint ''%s'' on ''launch_missile'' frame command on frame %d of model ''%s''';
  SJointCountMismatch = 'Model ''%s'' has different # of joints than anim ''%s''';

class function TD3AIAttackOffsets.Calculate(const AAnimator: TAnimator; const AWarning,
  AError: TProc<AnsiString>): TArray<TIdVec3>;
var
  LModelDef: IModelDef;
  LAnim: IAnim;
  LCommand: TAnimFrameCommand;
  LCount, LIndex, LFrame, LJoint: Integer;
begin
  Result := nil;
  LModelDef := AAnimator.ModelDef;
  if not Assigned(LModelDef) then
    Exit;
  LCount := AAnimator.NumAnims;
  // anim number 0 is reserved for non-existant anims: one more entry, so that the number is the index
  SetLength(Result, LCount + 1);
  Result[0].Zero;
  for LIndex := 1 to LCount do
  begin
    Result[LIndex].Zero;
    LAnim := AAnimator.GetAnim(LIndex);
    if not Assigned(LAnim) then
      Continue;
    LFrame := LAnim.FindFrameForFrameCommand(fcLaunchMissile, LCommand);
    if LFrame < 0 then
      Continue;
    LJoint := AAnimator.GetJointHandle(LCommand.Text);
    if LJoint = MD5_INVALID_JOINT then
    begin
      AError(AnsiString(Format(SInvalidJoint, [string(LCommand.Text), LFrame, string(LModelDef.GetName)])));
      Continue;
    end;
    Result[LIndex] := JointOffsetForAnim(AAnimator, LJoint, LIndex, AnimFrameToMilliseconds(LFrame), AWarning);
  end;
end;

// GetJointTransformForAnim with RemoveOriginOffset( false ): the root keeps its translation, plus the visual offset
class function TD3AIAttackOffsets.JointOffsetForAnim(const AAnimator: TAnimator; const AJoint, AAnimNum,
  ATime: Integer; const AWarning: TProc<AnsiString>): TIdVec3;
var
  LModelDef: IModelDef;
  LModel: IMd5Model;
  LMd5Anim: IMd5Anim;
  LSkeleton: IMd5Skeleton;
  LJoints: TArray<TMd5JointMat>;
  LOffset: TIdVec3;
begin
  Result.Zero;
  LModelDef := AAnimator.ModelDef;
  LModel := LModelDef.GetModel;
  if (not Assigned(LModel)) or (LModel.NumJoints = 0) or (AJoint < 0) or (AJoint >= LModel.NumJoints) then
    Exit;
  LMd5Anim := AAnimator.GetAnim(AAnimNum).GetMd5Anim(0);
  if not Assigned(LMd5Anim) then
    Exit;
  LOffset := LModelDef.GetOffset;
  if LMd5Anim.NumJoints <> LModel.NumJoints then
  begin
    AWarning(AnsiString(Format(SJointCountMismatch, [string(LModel.Name), string(LMd5Anim.Name)])));
    // every joint is the identity at the offset
    Exit(LOffset);
  end;
  LSkeleton := LModel.Skeleton;
  LJoints := LSkeleton.ConvertToMatrices(LMd5Anim.GetInterpolatedFrame(LMd5Anim.ConvertTimeToFrame(ATime, 1), nil));
  // the first joint is always the root of the whole hierarchy
  LJoints[0].SetTranslation(LJoints[0].ToVec3 + LOffset);
  LSkeleton.TransformJoints(LJoints, 1, Length(LJoints) - 1);
  Result := LJoints[AJoint].ToVec3;
end;

end.
