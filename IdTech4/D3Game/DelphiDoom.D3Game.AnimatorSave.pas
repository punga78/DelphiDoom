{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the save of an animator                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\anim\Anim_Blend.cpp (idAnimator::Save,   }
{  idAnimator::Restore, idAnimBlend::Save, idAnimBlend::Restore).              }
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
unit DelphiDoom.D3Game.AnimatorSave;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAnimator::Save and Restore over the save of the game: the library of the models has no save game, so the
  ///   state of the animator (<c>TAnimator.GetSaveState</c>) and the public fields of the blends of every channel are
  ///   written here, in the order of the original. The model and the entity are not written: the animator is the one
  ///   the spawn made on the same model (the entity writes the name of the model before, and sets it again if it
  ///   differs).
  /// </summary>
  TD3AnimatorSave = class sealed
  public
    /// <summary>idAnimator::Save without WriteModelDef and WriteObject( entity )</summary>
    class procedure SaveTo(const AAnimator: TAnimator; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idAnimator::Restore into an animator of the same model: no random number is drawn, the animations are put
    ///   back by number. A blend that names an animation the model does not have is an error.
    /// </summary>
    class procedure RestoreFrom(const AAnimator: TAnimator; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Quat, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Md5.JointQuat, DelphiDoom.Models.Md5.JointMat, DelphiDoom.Models.Anim.Types,
  DelphiDoom.Models.Anim.Blend, DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.Models.Anim.AnimatorState;

const
  SBadCount = 'idAnimator::Restore: bad count %d';
  SBadTransform = 'idAnimator::Restore: bad joint transform %d';
  SBadAfMod = 'idAnimator::Restore: bad articulated figure joint mod %d';
  SBadAnim = 'idAnimBlend::Restore: the model has no anim %d';
  SBadFrame = 'idAnimBlend::Restore: the anim %1:d has no frame %0:d';
  SBadState = 'idAnimator::Restore: %s';
  // more than the joints of any model: a count of a hostile file stops before the allocation
  MAX_SAVED_JOINTS = 4096;

class procedure TD3AnimatorSave.SaveTo(const AAnimator: TAnimator; const ASave: ID3SaveGame);
var
  LState: TAnimatorSaveState;
  LIndex: Integer;
  LValue: Integer;
  LChannel: Integer;
  LSlot: Integer;
  LBlend: PAnimBlend;
  LWeight: Integer;
begin
  LState := AAnimator.GetSaveState;
  ASave.WriteInt(Length(LState.JointMods));
  for LIndex := 0 to Length(LState.JointMods) - 1 do
  begin
    ASave.WriteInt(LState.JointMods[LIndex].JointNum);
    ASave.WriteMat3(LState.JointMods[LIndex].Mat);
    ASave.WriteVec3(LState.JointMods[LIndex].Pos);
    ASave.WriteInt(Ord(LState.JointMods[LIndex].TransformPos));
    ASave.WriteInt(Ord(LState.JointMods[LIndex].TransformAxis));
  end;
  ASave.WriteInt(Length(LState.Joints));
  for LIndex := 0 to Length(LState.Joints) - 1 do
    for LValue := 0 to 11 do
      ASave.WriteFloat(LState.Joints[LIndex].M[LValue]);
  ASave.WriteInt(LState.LastTransformTime);
  ASave.WriteBool(LState.StoppedAnimatingUpdate);
  ASave.WriteBool(LState.ForceUpdate);
  ASave.WriteBounds(LState.FrameBounds);
  ASave.WriteFloat(LState.AfPoseBlendWeight);
  ASave.WriteInt(Length(LState.AfPoseJoints));
  for LIndex := 0 to Length(LState.AfPoseJoints) - 1 do
    ASave.WriteInt(LState.AfPoseJoints[LIndex]);
  ASave.WriteInt(Length(LState.AfPoseJointMods));
  for LIndex := 0 to Length(LState.AfPoseJointMods) - 1 do
  begin
    ASave.WriteInt(Ord(LState.AfPoseJointMods[LIndex].Kind));
    ASave.WriteMat3(LState.AfPoseJointMods[LIndex].Axis);
    ASave.WriteVec3(LState.AfPoseJointMods[LIndex].Origin);
  end;
  ASave.WriteInt(Length(LState.AfPoseJointFrame));
  for LIndex := 0 to Length(LState.AfPoseJointFrame) - 1 do
  begin
    ASave.WriteFloat(LState.AfPoseJointFrame[LIndex].Q.X);
    ASave.WriteFloat(LState.AfPoseJointFrame[LIndex].Q.Y);
    ASave.WriteFloat(LState.AfPoseJointFrame[LIndex].Q.Z);
    ASave.WriteFloat(LState.AfPoseJointFrame[LIndex].Q.W);
    ASave.WriteVec3(LState.AfPoseJointFrame[LIndex].T);
  end;
  ASave.WriteBounds(LState.AfPoseBounds);
  ASave.WriteInt(LState.AfPoseTime);
  ASave.WriteBool(LState.RemoveOriginOffset);
  // idAnimBlend::Save of every blend of every channel
  for LChannel := 0 to ANIM_NUM_ANIM_CHANNELS - 1 do
    for LSlot := 0 to ANIM_MAX_ANIMS_PER_CHANNEL - 1 do
    begin
      LBlend := AAnimator.ChannelAnim(LChannel, LSlot);
      ASave.WriteInt(LBlend.StartTime);
      ASave.WriteInt(LBlend.EndTime);
      ASave.WriteInt(LBlend.TimeOffset);
      ASave.WriteFloat(LBlend.Rate);
      ASave.WriteInt(LBlend.BlendStartTime);
      ASave.WriteInt(LBlend.BlendDuration);
      ASave.WriteFloat(LBlend.BlendStartValue);
      ASave.WriteFloat(LBlend.BlendEndValue);
      for LWeight := 0 to ANIM_MAX_SYNCED_ANIMS - 1 do
        ASave.WriteFloat(LBlend.AnimWeights[LWeight]);
      ASave.WriteShort(LBlend.Cycle);
      ASave.WriteShort(LBlend.Frame);
      ASave.WriteShort(LBlend.AnimNum);
      ASave.WriteBool(LBlend.AllowMove);
      ASave.WriteBool(LBlend.AllowFrameCommands);
    end;
end;

class procedure TD3AnimatorSave.RestoreFrom(const AAnimator: TAnimator; const ARestore: ID3RestoreGame);

  function ReadCount: Integer;
  begin
    Result := ARestore.ReadInt;
    if (Result < 0) or (Result > MAX_SAVED_JOINTS) then
      ARestore.Error(AnsiString(Format(SBadCount, [Result])));
  end;

  function ReadTransform: TAnimJointModTransform;
  var
    LValue: Integer;
  begin
    LValue := ARestore.ReadInt;
    if (LValue < Ord(Low(TAnimJointModTransform))) or (LValue > Ord(High(TAnimJointModTransform))) then
      ARestore.Error(AnsiString(Format(SBadTransform, [LValue])));
    Result := TAnimJointModTransform(LValue);
  end;

var
  LState: TAnimatorSaveState;
  LIndex: Integer;
  LValue: Integer;
  LKind: Integer;
  LChannel: Integer;
  LSlot: Integer;
  LBlend: PAnimBlend;
  LWeight: Integer;
  LAnimNum: Integer;
  LFrame: Integer;
begin
  LState := Default(TAnimatorSaveState);
  SetLength(LState.JointMods, ReadCount);
  for LIndex := 0 to Length(LState.JointMods) - 1 do
  begin
    LState.JointMods[LIndex].JointNum := ARestore.ReadInt;
    LState.JointMods[LIndex].Mat := ARestore.ReadMat3;
    LState.JointMods[LIndex].Pos := ARestore.ReadVec3;
    LState.JointMods[LIndex].TransformPos := ReadTransform;
    LState.JointMods[LIndex].TransformAxis := ReadTransform;
  end;
  SetLength(LState.Joints, ReadCount);
  for LIndex := 0 to Length(LState.Joints) - 1 do
    for LValue := 0 to 11 do
      LState.Joints[LIndex].M[LValue] := ARestore.ReadFloat;
  LState.LastTransformTime := ARestore.ReadInt;
  LState.StoppedAnimatingUpdate := ARestore.ReadBool;
  LState.ForceUpdate := ARestore.ReadBool;
  LState.FrameBounds := ARestore.ReadBounds;
  LState.AfPoseBlendWeight := ARestore.ReadFloat;
  SetLength(LState.AfPoseJoints, ReadCount);
  for LIndex := 0 to Length(LState.AfPoseJoints) - 1 do
    LState.AfPoseJoints[LIndex] := ARestore.ReadInt;
  SetLength(LState.AfPoseJointMods, ReadCount);
  for LIndex := 0 to Length(LState.AfPoseJointMods) - 1 do
  begin
    LKind := ARestore.ReadInt;
    if (LKind < Ord(Low(TAnimAfJointModType))) or (LKind > Ord(High(TAnimAfJointModType))) then
      ARestore.Error(AnsiString(Format(SBadAfMod, [LKind])));
    LState.AfPoseJointMods[LIndex].Kind := TAnimAfJointModType(LKind);
    LState.AfPoseJointMods[LIndex].Axis := ARestore.ReadMat3;
    LState.AfPoseJointMods[LIndex].Origin := ARestore.ReadVec3;
  end;
  SetLength(LState.AfPoseJointFrame, ReadCount);
  for LIndex := 0 to Length(LState.AfPoseJointFrame) - 1 do
  begin
    LState.AfPoseJointFrame[LIndex].Q.X := ARestore.ReadFloat;
    LState.AfPoseJointFrame[LIndex].Q.Y := ARestore.ReadFloat;
    LState.AfPoseJointFrame[LIndex].Q.Z := ARestore.ReadFloat;
    LState.AfPoseJointFrame[LIndex].Q.W := ARestore.ReadFloat;
    LState.AfPoseJointFrame[LIndex].T := ARestore.ReadVec3;
  end;
  LState.AfPoseBounds := ARestore.ReadBounds;
  LState.AfPoseTime := ARestore.ReadInt;
  LState.RemoveOriginOffset := ARestore.ReadBool;
  try
    AAnimator.RestoreSaveState(LState);
  except
    on E: EAnimException do
      ARestore.Error(AnsiString(Format(SBadState, [E.Message])));
  end;
  for LChannel := 0 to ANIM_NUM_ANIM_CHANNELS - 1 do
    for LSlot := 0 to ANIM_MAX_ANIMS_PER_CHANNEL - 1 do
    begin
      LBlend := AAnimator.ChannelAnim(LChannel, LSlot);
      // idAnimBlend::Restore( savefile, modelDef ): the model of the animator
      LBlend.ModelDef := AAnimator.ModelDef;
      LBlend.StartTime := ARestore.ReadInt;
      LBlend.EndTime := ARestore.ReadInt;
      LBlend.TimeOffset := ARestore.ReadInt;
      LBlend.Rate := ARestore.ReadFloat;
      LBlend.BlendStartTime := ARestore.ReadInt;
      LBlend.BlendDuration := ARestore.ReadInt;
      LBlend.BlendStartValue := ARestore.ReadFloat;
      LBlend.BlendEndValue := ARestore.ReadFloat;
      for LWeight := 0 to ANIM_MAX_SYNCED_ANIMS - 1 do
        LBlend.AnimWeights[LWeight] := ARestore.ReadFloat;
      LBlend.Cycle := ARestore.ReadShort;
      LFrame := ARestore.ReadShort;
      LAnimNum := ARestore.ReadShort;
      // NumAnims counts the anim 0 (none): the numbers are 0 .. NumAnims - 1, only 0 without a model (the check of
      // the original, animNum > NumAnims(), lets one past the last through)
      if (LAnimNum < 0) or ((LAnimNum > 0) and (LAnimNum >= AAnimator.NumAnims)) then
        ARestore.Error(AnsiString(Format(SBadAnim, [LAnimNum])));
      // a still frame is one based (GetSingleFrame( frame - 1 )): 0 or a frame of the anim
      if (LFrame < 0) or (LFrame > AAnimator.NumFrames(LAnimNum)) then
        ARestore.Error(AnsiString(Format(SBadFrame, [LFrame, LAnimNum])));
      LBlend.Frame := LFrame;
      LBlend.AnimNum := LAnimNum;
      LBlend.AllowMove := ARestore.ReadBool;
      LBlend.AllowFrameCommands := ARestore.ReadBool;
    end;
end;

end.
