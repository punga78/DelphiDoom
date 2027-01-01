{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the frame commands of the animations      }
{                                                                              }
{  Port of Doom 3 (id Software): the switch of idAnim::CallFrameCommands       }
{  (game\anim\Anim_Blend.cpp).                                                 }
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
unit DelphiDoom.D3Game.FrameCommands;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Animation.Intf;

type
  /// <summary>
  ///   Runs a frame command on an entity. Not ported, and silently nothing here: <c>skin</c>, <c>fx</c>,
  ///   <c>recordDemo</c>, <c>aviGame</c>. <c>call</c> and <c>object_call</c> run a function of the program or of the
  ///   script object of the entity on a thread of their own. The commands of the attacks of a monster
  ///   (<c>begin_attack</c>, <c>end_attack</c>, <c>muzzle_flash</c>, <c>create_missile</c>, <c>launch_missile</c>,
  ///   <c>melee</c>, <c>fire_missile_at_target</c> with the name of its joint) and <c>triggerSmokeParticle</c> process
  ///   the events of idAI at once,
  ///   as the original (an entity without them does nothing). <c>direct_damage</c> does nothing: the original
  ///   gives its text to the entity argument of <c>directDamage</c> (no data uses it). The eye focus, gravity, clip
  ///   and IK do nothing.
  /// </summary>
  TD3FrameCommandRunner = class sealed
  strict private
    class procedure PlayFrameSound(const AEntity: TD3Entity; const AGame: ID3EntityGame; const AAnim: IAnim;
      const AFrame: Integer; const ACommand: TAnimFrameCommand); static;
    class procedure TriggerEntity(const AEntity: TD3Entity; const AGame: ID3EntityGame; const AAnim: IAnim;
      const AFrame: Integer; const ACommand: TAnimFrameCommand); static;
    class procedure SendEvent(const AEntity: TD3Entity; const AAnimation: ID3Animation;
      const AEventName: AnsiString); overload; static;
    class procedure SendEvent(const AEntity: TD3Entity; const AAnimation: ID3Animation;
      const AEventName, AText: AnsiString); overload; static;
    class procedure FireMissileAtTarget(const AEntity: TD3Entity; const AAnimation: ID3Animation;
      const AAnimator: TAnimator; const ACommand: TAnimFrameCommand); static;
  public
    /// <summary>
    ///   The command of the frame (zero based) of that animation; the animator of the entity gives the names of the
    ///   joints (nil: none)
    /// </summary>
    class procedure Run(const AEntity: TD3Entity; const AGame: ID3EntityGame; const AAnimation: ID3Animation;
      const AAnimator: TAnimator; const AAnim: IAnim; const AFrame: Integer; const ACommand: TAnimFrameCommand);
      static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SSoundNotFound = 'Framecommand ''%s'' on entity ''%s'', anim ''%s'', frame %d: Could not find sound ''%s''';
  SOUND_COMMANDS: array[fcSound..fcSoundChatter] of string = ('sound', 'sound_voice', 'sound_voice2', 'sound_body',
    'sound_body2', 'sound_body3', 'sound_weapon', 'sound_item', 'sound_global', 'sound_chatter');
  STriggerNotFound =
    'Framecommand ''trigger'' on entity ''%s'', anim ''%s'', frame %d: Could not find entity ''%s''';
  // SND_CHANNEL_VOICE, _VOICE2, _BODY3, _WEAPON of Game_local.h, SSF_GLOBAL of sound.h
  CHANNEL_VOICE = 1;
  CHANNEL_VOICE2 = 2;
  CHANNEL_BODY3 = 5;
  CHANNEL_WEAPON = 6;
  SOUND_GLOBAL = 8;

class procedure TD3FrameCommandRunner.Run(const AEntity: TD3Entity; const AGame: ID3EntityGame;
  const AAnimation: ID3Animation; const AAnimator: TAnimator; const AAnim: IAnim; const AFrame: Integer;
  const ACommand: TAnimFrameCommand);
begin
  case ACommand.CommandType of
    fcSound, fcSoundVoice, fcSoundVoice2, fcSoundBody, fcSoundBody2, fcSoundBody3, fcSoundWeapon, fcSoundItem,
      fcSoundGlobal, fcSoundChatter:
      PlayFrameSound(AEntity, AGame, AAnim, AFrame, ACommand);
    fcTrigger:
      TriggerEntity(AEntity, AGame, AAnim, AFrame, ACommand);
    fcScriptFunction:
      AAnimation.CallFrameFunction(ACommand.Text, TD3Entity.EntityArg(AEntity).IntValue);
    fcScriptFunctionObject:
      AAnimation.CallObjectFrameFunction(ACommand.Text, TD3Entity.EntityArg(AEntity).IntValue, AEntity.GetName);
    fcEventFunction:
      SendEvent(AEntity, AAnimation, ACommand.Text);
    fcFootstep:
      SendEvent(AEntity, AAnimation, 'footstep');
    fcLeftFoot:
      SendEvent(AEntity, AAnimation, 'leftFoot');
    fcRightFoot:
      SendEvent(AEntity, AAnimation, 'rightFoot');
    fcBeginAttack:
      SendEvent(AEntity, AAnimation, 'attackBegin', ACommand.Text);
    fcEndAttack:
      SendEvent(AEntity, AAnimation, 'attackEnd');
    fcMuzzleFlash:
      SendEvent(AEntity, AAnimation, 'muzzleFlash', ACommand.Text);
    fcCreateMissile:
      SendEvent(AEntity, AAnimation, 'createMissile', ACommand.Text);
    fcLaunchMissile:
      SendEvent(AEntity, AAnimation, 'attackMissile', ACommand.Text);
    fcTriggerSmokeParticle:
      SendEvent(AEntity, AAnimation, 'triggerParticles', ACommand.Text);
    fcMelee:
      SendEvent(AEntity, AAnimation, 'attackMelee', ACommand.Text);
    fcFireMissileAtTarget:
      FireMissileAtTarget(AEntity, AAnimation, AAnimator, ACommand);
  end;
end;

class procedure TD3FrameCommandRunner.FireMissileAtTarget(const AEntity: TD3Entity; const AAnimation: ID3Animation;
  const AAnimator: TAnimator; const ACommand: TAnimFrameCommand);
var
  LEvent: TDoomScriptEventDef;
  LArgs: TDoomScriptEventArgs;
  LJointName: AnsiString;
begin
  LEvent := AAnimation.FindEvent('fireMissileAtTarget');
  if not (Assigned(LEvent) and Assigned(AAnimator)) then
    Exit;
  // modelDef->GetJointName( command.index ): the joint the parser found
  LJointName := AAnimator.GetJointName(ACommand.Index);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TDoomScriptConvert.StringArg(LJointName);
  LArgs[1] := TDoomScriptConvert.StringArg(ACommand.Text);
  AEntity.ProcessEvent(LEvent, LArgs);
end;

class procedure TD3FrameCommandRunner.SendEvent(const AEntity: TD3Entity; const AAnimation: ID3Animation;
  const AEventName: AnsiString);
var
  LEvent: TDoomScriptEventDef;
begin
  LEvent := AAnimation.FindEvent(AEventName);
  if Assigned(LEvent) then
    AEntity.ProcessEvent(LEvent);
end;

class procedure TD3FrameCommandRunner.SendEvent(const AEntity: TD3Entity; const AAnimation: ID3Animation;
  const AEventName, AText: AnsiString);
var
  LEvent: TDoomScriptEventDef;
  LArgs: TDoomScriptEventArgs;
begin
  LEvent := AAnimation.FindEvent(AEventName);
  if not Assigned(LEvent) then
    Exit;
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TDoomScriptConvert.StringArg(AText);
  AEntity.ProcessEvent(LEvent, LArgs);
end;

class procedure TD3FrameCommandRunner.PlayFrameSound(const AEntity: TD3Entity; const AGame: ID3EntityGame;
  const AAnim: IAnim; const AFrame: Integer; const ACommand: TAnimFrameCommand);
var
  LChannel, LFlags, LLength: Integer;
begin
  LFlags := 0;
  case ACommand.CommandType of
    fcSoundVoice, fcSoundChatter:
      LChannel := CHANNEL_VOICE;
    fcSoundVoice2:
      LChannel := CHANNEL_VOICE2;
    fcSoundBody:
      LChannel := D3_SND_CHANNEL_BODY;
    fcSoundBody2:
      LChannel := D3_SND_CHANNEL_BODY2;
    fcSoundBody3:
      LChannel := CHANNEL_BODY3;
    fcSoundWeapon:
      LChannel := CHANNEL_WEAPON;
    fcSoundItem:
      LChannel := D3_SND_CHANNEL_ITEM;
  else
    LChannel := D3_SND_CHANNEL_ANY;
  end;
  if ACommand.CommandType = fcSoundGlobal then
    LFlags := SOUND_GLOBAL;

  // a key of the spawn arguments (snd_*) or the name of a sound shader
  if not ACommand.HasText then
    AEntity.StartSoundShader(ACommand.Text, LChannel, LFlags, LLength)
  else if not AEntity.StartSound(ACommand.Text, LChannel, LFlags, LLength) then
    AGame.Warning(AnsiString(Format(SSoundNotFound, [SOUND_COMMANDS[ACommand.CommandType], string(AEntity.GetName),
      string(AAnim.FullName), AFrame + 1, string(ACommand.Text)])));
end;

class procedure TD3FrameCommandRunner.TriggerEntity(const AEntity: TD3Entity; const AGame: ID3EntityGame;
  const AAnim: IAnim; const AFrame: Integer; const ACommand: TAnimFrameCommand);
var
  LTarget: TD3Entity;
  LArgs: TDoomScriptEventArgs;
begin
  LTarget := AGame.FindEntity(ACommand.Text);
  if not Assigned(LTarget) then
  begin
    AGame.Warning(AnsiString(Format(STriggerNotFound, [string(AEntity.GetName), string(AAnim.FullName), AFrame + 1,
      string(ACommand.Text)])));
    Exit;
  end;
  LTarget.Signal(D3_SIG_TRIGGER);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(AEntity);
  LTarget.ProcessEvent(AGame.GetEvents.Activate, LArgs);
  // target->TriggerGuis(), if the activation has not removed the target
  LTarget := AGame.FindEntity(ACommand.Text);
  if Assigned(LTarget) then
    LTarget.TriggerGuis;
end;

end.
