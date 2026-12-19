{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idActor                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor: the EVENT lines).     }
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
unit DelphiDoom.D3Game.Actor.Events;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Actor;

type
  /// <summary>
  ///   The <c>EVENT</c> lines of idActor and their bodies: animations, states, pain, eyes, enemies (the list is always
  ///   empty here), footsteps and leg IK (nothing to do without the sound of the floor and the IK).
  /// </summary>
  TD3ActorEvents = class sealed
  strict private
    class function Threads(const AActor: TD3Actor): ID3ScriptThreads; static;
    class function AnimatorOf(const AActor: TD3Actor; const AChannel: Integer): TAnimator; static;
    class procedure PlayChannel(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString;
      const ACycle: Boolean); static;
    class procedure IdleChannel(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString); static;
    class procedure CheckAnim(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString); static;
    class procedure ReturnBlendFrames(const AActor: TD3Actor; const AChannel: Integer); static;
    class procedure ReturnChosenAnim(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString); static;
    class procedure ReturnAnimLength(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString); static;
    class procedure ReturnAnimDistance(const AActor: TD3Actor; const AChannel: Integer;
      const AName: AnsiString); static;
    class procedure DeclareAnimations(const AType: TD3TypeInfo;
      const ADefinitions: TDoomScriptEventRegistry); static;
    class procedure DeclareAnimationQueries(const AType: TD3TypeInfo;
      const ADefinitions: TDoomScriptEventRegistry); static;
    class procedure DeclareStates(const AType: TD3TypeInfo; const ADefinitions: TDoomScriptEventRegistry); static;
    class procedure DeclareOthers(const AType: TD3TypeInfo; const ADefinitions: TDoomScriptEventRegistry); static;
  public
    /// <summary>The handlers on the class <c>idActor</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ADefinitions: TDoomScriptEventRegistry); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.Models.Anim.Types, DelphiDoom.D3Game.AnimState, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AFAttachment;

const
  SMissingAnim = 'Can''t find anim ''%s'' for ''%s''';

class function TD3ActorEvents.Threads(const AActor: TD3Actor): ID3ScriptThreads;
begin
  Result := AActor.ScriptThreads;
end;

class function TD3ActorEvents.AnimatorOf(const AActor: TD3Actor; const AChannel: Integer): TAnimator;
var
  LHead: TD3AFAttachment;
begin
  LHead := AActor.GetHead;
  if AChannel <> ANIMCHANNEL_HEAD then
    Result := AActor.Animator
  else if Assigned(LHead) then
    Result := LHead.Animator
  else
    Result := nil;
end;

class procedure TD3ActorEvents.PlayChannel(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString;
  const ACycle: Boolean);
var
  LAnim: Integer;
begin
  LAnim := AActor.Anims.GetAnim(AChannel, AName);
  // the original tells the developer that the animation is missing
  if LAnim <> 0 then
  begin
    AActor.CheckAnimGroup(AChannel);
    AActor.Anims.Play(AChannel, LAnim, ACycle);
  end;
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnInteger(Ord(LAnim <> 0));
end;

class procedure TD3ActorEvents.IdleChannel(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString);
var
  LAnim: Integer;
begin
  LAnim := AActor.Anims.GetAnim(AChannel, AName);
  AActor.CheckAnimGroup(AChannel);
  if LAnim <> 0 then
    AActor.Anims.Idle(AChannel, LAnim)
  else
    AActor.Anims.StateOf(AChannel).BecomeIdle;
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnInteger(Ord(LAnim <> 0));
end;

class procedure TD3ActorEvents.CheckAnim(const AActor: TD3Actor; const AChannel: Integer; const AName: AnsiString);
var
  LName: AnsiString;
begin
  if AActor.Anims.GetAnim(AChannel, AName) <> 0 then
    Exit;
  LName := AName;
  if Length(AActor.Anims.Prefix) > 0 then
    LName := AActor.Anims.Prefix + '_' + AName;
  AActor.ScriptError(AnsiString(Format(SMissingAnim, [string(LName), string(AActor.GetName)])));
end;

class procedure TD3ActorEvents.ReturnBlendFrames(const AActor: TD3Actor; const AChannel: Integer);
begin
  AActor.CheckAnimGroup(AChannel);
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnInteger(AActor.Anims.StateOf(AChannel).BlendFrames);
end;

class procedure TD3ActorEvents.ReturnChosenAnim(const AActor: TD3Actor; const AChannel: Integer;
  const AName: AnsiString);
var
  LAnim: Integer;
  LAnimator: TAnimator;
  LResult: AnsiString;
begin
  LResult := '';
  LAnim := AActor.Anims.GetAnim(AChannel, AName);
  LAnimator := AnimatorOf(AActor, AChannel);
  if (LAnim <> 0) and Assigned(LAnimator) then
    LResult := LAnimator.AnimFullName(LAnim);
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnString(LResult);
end;

class procedure TD3ActorEvents.ReturnAnimLength(const AActor: TD3Actor; const AChannel: Integer;
  const AName: AnsiString);
var
  LAnim: Integer;
  LAnimator: TAnimator;
  LResult: Single;
begin
  LResult := 0;
  LAnim := AActor.Anims.GetAnim(AChannel, AName);
  LAnimator := AnimatorOf(AActor, AChannel);
  if (LAnim <> 0) and Assigned(LAnimator) then
    // MS2SEC
    LResult := LAnimator.AnimLength(LAnim) * D3_MS2SEC;
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnFloat(LResult);
end;

class procedure TD3ActorEvents.ReturnAnimDistance(const AActor: TD3Actor; const AChannel: Integer;
  const AName: AnsiString);
var
  LAnim: Integer;
  LAnimator: TAnimator;
  LResult: Single;
begin
  LResult := 0;
  LAnim := AActor.Anims.GetAnim(AChannel, AName);
  LAnimator := AnimatorOf(AActor, AChannel);
  if (LAnim <> 0) and Assigned(LAnimator) then
    LResult := LAnimator.TotalMovementDelta(LAnim).Length;
  if Assigned(Threads(AActor)) then
    Threads(AActor).ReturnFloat(LResult);
end;

class procedure TD3ActorEvents.Declare(const AType: TD3TypeInfo; const ADefinitions: TDoomScriptEventRegistry);
begin
  DeclareAnimations(AType, ADefinitions);
  DeclareAnimationQueries(AType, ADefinitions);
  DeclareStates(AType, ADefinitions);
  DeclareOthers(AType, ADefinitions);
end;

class procedure TD3ActorEvents.DeclareAnimations(const AType: TD3TypeInfo;
  const ADefinitions: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ADefinitions.Define('stopAnim', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).CheckAnimGroup(AArgs[0].IntValue);
      TD3Actor(ATarget).Anims.StateOf(AArgs[0].IntValue).StopAnim(AArgs[1].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('playAnim', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      PlayChannel(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue, False);
    end);
  AType.AddEvent(ADefinitions.Define('playCycle', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      PlayChannel(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue, True);
    end);
  AType.AddEvent(ADefinitions.Define('idleAnim', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      IdleChannel(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue);
    end);
  AType.AddEvent(ADefinitions.Define('setSyncedAnimWeight', 'ddf'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).CheckAnimGroup(AArgs[0].IntValue);
      TD3Actor(ATarget).Anims.SetSyncedWeight(AArgs[0].IntValue, AArgs[1].IntValue, AArgs[2].FloatValue);
    end);
  AType.AddEvent(ADefinitions.Define('overrideAnim', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).CheckAnimGroup(AArgs[0].IntValue);
      TD3Actor(ATarget).Anims.OverrideChannel(AArgs[0].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('enableAnim', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).CheckAnimGroup(AArgs[0].IntValue);
      TD3Actor(ATarget).Anims.StateOf(AArgs[0].IntValue).Enable(AArgs[1].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('setBlendFrames', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LState: TD3AnimState;
    begin
      TD3Actor(ATarget).CheckAnimGroup(AArgs[0].IntValue);
      LState := TD3Actor(ATarget).Anims.StateOf(AArgs[0].IntValue);
      LState.BlendFrames := AArgs[1].IntValue;
      LState.LastBlendFrames := AArgs[1].IntValue;
    end);
  AType.AddEvent(ADefinitions.Define('setAnimPrefix', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).Anims.Prefix := AArgs[0].StringValue;
    end);
end;

class procedure TD3ActorEvents.DeclareAnimationQueries(const AType: TD3TypeInfo;
  const ADefinitions: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ADefinitions.Define('getBlendFrames', 'd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnBlendFrames(TD3Actor(ATarget), AArgs[0].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('animDone', 'dd', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor(ATarget);
      LActor.CheckAnimGroup(AArgs[0].IntValue);
      if Assigned(Threads(LActor)) then
        Threads(LActor).ReturnInteger(Ord(LActor.Anims.StateOf(AArgs[0].IntValue).AnimDone(AArgs[1].IntValue)));
    end);
  AType.AddEvent(ADefinitions.Define('hasAnim', 'ds', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor(ATarget);
      if Assigned(Threads(LActor)) then
        Threads(LActor).ReturnFloat(Ord(LActor.Anims.GetAnim(AArgs[0].IntValue, AArgs[1].StringValue) <> 0));
    end);
  AType.AddEvent(ADefinitions.Define('checkAnim', 'ds'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      CheckAnim(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue);
    end);
  AType.AddEvent(ADefinitions.Define('chooseAnim', 'ds', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnChosenAnim(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue);
    end);
  AType.AddEvent(ADefinitions.Define('animLength', 'ds', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnAnimLength(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue);
    end);
  AType.AddEvent(ADefinitions.Define('animDistance', 'ds', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ReturnAnimDistance(TD3Actor(ATarget), AArgs[0].IntValue, AArgs[1].StringValue);
    end);
end;

class procedure TD3ActorEvents.DeclareStates(const AType: TD3TypeInfo;
  const ADefinitions: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ADefinitions.Define('animState', 'dsd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).SetAnimState(AArgs[0].IntValue, AArgs[1].StringValue, AArgs[2].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('getAnimState', 'd', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor(ATarget);
      LActor.CheckAnimGroup(AArgs[0].IntValue);
      if Assigned(Threads(LActor)) then
        Threads(LActor).ReturnString(LActor.Anims.StateOf(AArgs[0].IntValue).State);
    end);
  AType.AddEvent(ADefinitions.Define('inAnimState', 'ds', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor(ATarget);
      LActor.CheckAnimGroup(AArgs[0].IntValue);
      if Assigned(Threads(LActor)) then
        Threads(LActor).ReturnInteger(Ord(LActor.Anims.StateOf(AArgs[0].IntValue).State = AArgs[1].StringValue));
    end);
  AType.AddEvent(ADefinitions.Define('finishAction', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if TD3Actor(ATarget).Anims.WaitState = AArgs[0].StringValue then
        TD3Actor(ATarget).Anims.WaitState := '';
    end);
  AType.AddEvent(ADefinitions.Define('setState', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).SetNextState(AArgs[0].StringValue, True);
    end);
  AType.AddEvent(ADefinitions.Define('setNextState', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).SetNextState(AArgs[0].StringValue, False);
    end);
  AType.AddEvent(ADefinitions.Define('getState', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(Threads(TD3Actor(ATarget))) then
        Threads(TD3Actor(ATarget)).ReturnString(TD3Actor(ATarget).ScriptState);
    end);
end;

class procedure TD3ActorEvents.DeclareOthers(const AType: TD3TypeInfo;
  const ADefinitions: TDoomScriptEventRegistry);
var
  LNothing, LNoEnemy: TD3EventHandler;
begin
  AType.AddEvent(ADefinitions.Define('getHead', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
    begin
      LActor := TD3Actor(ATarget);
      if Assigned(Threads(LActor)) then
        Threads(LActor).ReturnEntity(TD3Entity.EntityArg(LActor.GetHead).IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('stopSound', 'dd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LActor: TD3Actor;
      LHead: TD3AFAttachment;
    begin
      LActor := TD3Actor(ATarget);
      // the voice is the head's
      LHead := LActor.GetHead;
      if (AArgs[0].IntValue = D3_SND_CHANNEL_VOICE) and Assigned(LHead) then
        LHead.StopSound(AArgs[0].IntValue);
      LActor.StopSound(AArgs[0].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('preventPain', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).PreventPain(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ADefinitions.Define('disablePain'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).Anims.AllowPain := False;
    end);
  AType.AddEvent(ADefinitions.Define('enablePain'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).Anims.AllowPain := True;
    end);
  AType.AddEvent(ADefinitions.Define('getPainAnim', '', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LPainAnim: AnsiString;
    begin
      // idActor::Event_GetPainAnim: the animation of the last pain, 'pain' before the first
      LPainAnim := TD3Actor(ATarget).PainAnim;
      if LPainAnim = '' then
        LPainAnim := 'pain';
      if Assigned(Threads(TD3Actor(ATarget))) then
        Threads(TD3Actor(ATarget)).ReturnString(LPainAnim);
    end);
  AType.AddEvent(ADefinitions.Define('enableEyeFocus'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).EnableEyeFocus;
    end);
  AType.AddEvent(ADefinitions.Define('disableEyeFocus'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Actor(ATarget).DisableEyeFocus;
    end);
  AType.AddEvent(ADefinitions.Define('hasEnemies', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(Threads(TD3Actor(ATarget))) then
        Threads(TD3Actor(ATarget)).ReturnInteger(0);
    end);
  LNoEnemy :=
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(Threads(TD3Actor(ATarget))) then
        Threads(TD3Actor(ATarget)).ReturnEntity(TD3Entity.EntityArg(nil).IntValue);
    end;
  AType.AddEvent(ADefinitions.Define('nextEnemy', 'E', 'e'), LNoEnemy);
  AType.AddEvent(ADefinitions.Define('closestEnemyToPoint', 'v', 'e'), LNoEnemy);
  // no sound of the floor and no IK: the events are answered and do nothing
  LNothing :=
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
    end;
  AType.AddEvent(ADefinitions.Define('footstep'), LNothing);
  AType.AddEvent(ADefinitions.Define('leftFoot'), LNothing);
  AType.AddEvent(ADefinitions.Define('rightFoot'), LNothing);
  AType.AddEvent(ADefinitions.Define('EnableWalkIK'), LNothing);
  AType.AddEvent(ADefinitions.Define('DisableWalkIK'), LNothing);
  AType.AddEvent(ADefinitions.Define('EnableLegIK', 'd'), LNothing);
  AType.AddEvent(ADefinitions.Define('DisableLegIK', 'd'), LNothing);
end;

end.
