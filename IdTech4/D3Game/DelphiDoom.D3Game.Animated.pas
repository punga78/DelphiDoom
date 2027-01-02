{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAnimated                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idAnimated: Spawn,     }
{  LoadAF, StartRagdoll, PlayNextAnim, Event_Activate, Event_Start,            }
{  Event_StartRagdoll, Event_AnimDone, Event_Footstep); launchMissiles is in   }
{  Animated.Missiles. Not ported: the combat model, the sound transform of the }
{  sound joint.                                                                }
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
unit DelphiDoom.D3Game.Animated;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.AFEntity.Gibbable,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAnimated: plays <c>anim</c> (or <c>anim1</c>..<c>animN</c>) when activated; at the end of an animation it
  ///   goes on, removes itself and activates its targets as the keys say.
  /// </summary>
  TD3Animated = class(TD3AFEntityGibbable)
  strict private
    FAnimIndex: Integer;
    FNumAnims: Integer;
    FAnim: Integer;
    FBlendFrames: Integer;
    FSoundJoint: Integer;
    FActivated: Boolean;
    FActivator: TD3EntityPtr;
    procedure SpawnAnimated;
    function RequiredAnim(const AName: AnsiString): Integer;
    procedure StartCycle(const ACycle, AIndex: Integer);
    procedure FinishStart;
    procedure PlayNextAnim;
    procedure PostAnimDone(const AIndex: Integer);
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventStart;
    procedure EventAnimDone(const AIndex: Integer);
    procedure EventFootstep;
  protected
    /// <summary>idAnimated::LoadAF: the figure of the <c>ragdoll</c> key, not started; false without the key</summary>
    function LoadAF: Boolean; override;
  public
    /// <summary>
    ///   idAnimated::StartRagdoll: the figure starts from the current pose; true if it runs (it may have been started
    ///   before), false without a figure
    /// </summary>
    function StartRagdoll: Boolean;
    /// <summary>idAnimated::Spawn (the spawn of idEntity, which sets the model, runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ADefinitions: TDoomScriptEventRegistry); static;
    /// <summary>The animation of the keys, 0 for none</summary>
    property Anim: Integer read FAnim;
    /// <summary>The number of the animation of the list that plays, from 1</summary>
    property AnimIndex: Integer read FAnimIndex;
    /// <summary>Activated and not yet done (only without a list)</summary>
    property Activated: Boolean read FActivated;
    /// <summary>
    ///   idAnimated::Save (T33): the index and number of the anims, the anim, the blend frames, the joint of the sound,
    ///   the activator and activated (the figure is of idAFEntity_Base)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idAnimated::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Intf,
  DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.D3Game.Types;

const
  SCannotFindJoint = 'idAnimated ''%s'': cannot find joint ''%s'' for sound playback';
  SCannotFindAnim = 'idAnimated ''%s'': cannot find anim ''%s''';
  SMissingAnim = 'missing anim ''%s'' on %s';
  SStartRagdollEvent = 'startRagdoll';
  SStartEvent = '<start>';
  SAnimDoneEvent = '<AnimDone>';
  INVALID_JOINT = -1;
  // MS2SEC
  SECONDS_PER_MS: Single = 0.001;

class procedure TD3Animated.SpawnClass(const AInstance: TD3Class);
begin
  TD3Animated(AInstance).SpawnAnimated;
end;

class procedure TD3Animated.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ADefinitions: TDoomScriptEventRegistry);
var
  LFootstep: TD3EventHandler;
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Animated(ATarget).EventActivate(TD3Animated(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ADefinitions.Define(SStartEvent),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Animated(ATarget).EventStart;
    end);
  AType.AddEvent(ADefinitions.Define(SAnimDoneEvent, 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Animated(ATarget).EventAnimDone(AArgs[0].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define(SStartRagdollEvent),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Animated(ATarget).StartRagdoll;
    end);
  LFootstep :=
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Animated(ATarget).EventFootstep;
    end;
  AType.AddEvent(ADefinitions.Define('footstep'), LFootstep);
  AType.AddEvent(ADefinitions.Define('leftFoot'), LFootstep);
  AType.AddEvent(ADefinitions.Define('rightFoot'), LFootstep);
end;

function TD3Animated.RequiredAnim(const AName: AnsiString): Integer;
begin
  Result := FindAnim(AName);
  if Result = 0 then
    World.Error(AnsiString(Format(SCannotFindAnim, [string(GetName), string(AName)])));
end;

function TD3Animated.LoadAF: Boolean;
var
  LFileName: AnsiString;
begin
  if not SpawnArgs.GetString('ragdoll', '*unknown*', LFileName) then
    Exit(False);
  if not CanLoadFigure then
    Exit(False);
  Result := LoadFigure(LFileName);
end;

function TD3Animated.StartRagdoll: Boolean;
begin
  // if no AF loaded
  if not (Assigned(AF) and AF.IsLoaded) then
    Exit(False);
  // if the AF is already active
  if AF.IsActive then
    Exit(True);
  // disable any collision model used
  GetPhysics.DisableClip;
  // the pose is placed where the entity is drawn now
  UpdateModelTransform;
  // start using the AF
  AF.StartFromCurrentPose(SpawnArgs.GetInt('velocityTime', '0'));
  Result := True;
end;

procedure TD3Animated.SpawnAnimated;
var
  LJoint, LAnimName: AnsiString;
  LWait: Single;
begin
  LJoint := SpawnArgs.GetString('sound_bone', 'origin');
  FSoundJoint := Animator.GetJointHandle(LJoint);
  if (FSoundJoint = INVALID_JOINT) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SCannotFindJoint, [string(GetName), string(LJoint)])));

  LoadAF;

  if SpawnArgs.GetBool('takeDamage', '0') then
    TakeDamage := True;

  FAnimIndex := 0;
  FNumAnims := SpawnArgs.GetInt('num_anims', '0');
  FBlendFrames := SpawnArgs.GetInt('blend_in');

  if FNumAnims <> 0 then
    LAnimName := SpawnArgs.GetString('anim1')
  else
    LAnimName := SpawnArgs.GetString('anim');
  FAnim := 0;
  if Length(LAnimName) > 0 then
    FAnim := RequiredAnim(LAnimName);

  if SpawnArgs.GetBool('hide') then
  begin
    Hide;
    if FNumAnims = 0 then
      FBlendFrames := 0;
  end
  else if SpawnArgs.GetString('start_anim', '', LAnimName) then
    Animator.CycleAnim(ANIMCHANNEL_ALL, RequiredAnim(LAnimName), Game.GetTime, 0)
  else if FAnim <> 0 then
  begin
    // init joints to the first frame of the animation
    Animator.SetFrame(ANIMCHANNEL_ALL, FAnim, 1, Game.GetTime, 0);
    if FNumAnims = 0 then
      FBlendFrames := 0;
  end;

  LWait := SpawnArgs.GetFloat('wait', '-1');
  if LWait >= 0 then
    PostEventSec(Game.GetEvents.Activate, LWait, [EntityArg(Self)]);
end;

procedure TD3Animated.PostAnimDone(const AIndex: Integer);
var
  LLength: Integer;
begin
  LLength := Animator.CurrentAnim(ANIMCHANNEL_ALL)^.PlayLength;
  if LLength < 0 then
    Exit;
  PostEventMS(Animation.FindEvent(SAnimDoneEvent), LLength, [TDoomScriptConvert.IntArg(AIndex)]);
end;

procedure TD3Animated.StartCycle(const ACycle, AIndex: Integer);
begin
  Animator.CycleAnim(ANIMCHANNEL_ALL, FAnim, Game.GetTime, AnimFrameToMilliseconds(FBlendFrames));
  Animator.CurrentAnim(ANIMCHANNEL_ALL)^.SetCycleCount(ACycle);
  PostAnimDone(AIndex);
end;

procedure TD3Animated.FinishStart;
begin
  // offset the start time of the shader to sync it to the game time
  SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -(Game.GetTime * SECONDS_PER_MS));
  Animator.ForceUpdate;
  UpdateAnimation;
  UpdateVisuals;
  Present;
end;

procedure TD3Animated.PlayNextAnim;
var
  LName: AnsiString;
  LCycle: Integer;
begin
  if FAnimIndex >= FNumAnims then
  begin
    Hide;
    if SpawnArgs.GetBool('remove') then
      PostEventMS(Game.GetEvents.Remove, 0)
    else
      FAnimIndex := 0;
    Exit;
  end;

  Show;
  Inc(FAnimIndex);

  if not SpawnArgs.GetString(AnsiString(Format('anim%d', [FAnimIndex])), '', LName) then
  begin
    FAnim := 0;
    Animator.Clear(ANIMCHANNEL_ALL, Game.GetTime, AnimFrameToMilliseconds(FBlendFrames));
    Exit;
  end;

  FAnim := FindAnim(LName);
  if FAnim = 0 then
  begin
    Game.Warning(AnsiString(Format(SMissingAnim, [string(LName), string(GetName)])));
    Exit;
  end;

  LCycle := SpawnArgs.GetInt('cycle', '1');
  if (FAnimIndex = FNumAnims) and SpawnArgs.GetBool('loop_last_anim') then
    LCycle := -1;

  StartCycle(LCycle, FAnimIndex);
  FinishStart;
end;

procedure TD3Animated.EventActivate(const AActivator: TD3Entity);
begin
  if FNumAnims <> 0 then
  begin
    PlayNextAnim;
    FActivator := TD3EntityPtr.Make(Game, AActivator);
    Exit;
  end;

  // already activated
  if FActivated then
    Exit;
  FActivated := True;
  FActivator := TD3EntityPtr.Make(Game, AActivator);
  ProcessEvent(Animation.FindEvent(SStartEvent));
end;

procedure TD3Animated.EventStart;
begin
  Show;

  if FNumAnims <> 0 then
  begin
    PlayNextAnim;
    Exit;
  end;

  if FAnim <> 0 then
    StartCycle(SpawnArgs.GetInt('cycle', '1'), 1);
  FinishStart;
end;

procedure TD3Animated.EventAnimDone(const AIndex: Integer);
begin
  if (AIndex >= FNumAnims) and SpawnArgs.GetBool('remove') then
  begin
    Hide;
    PostEventMS(Game.GetEvents.Remove, 0);
  end
  else if SpawnArgs.GetBool('auto_advance') then
    PlayNextAnim
  else
    FActivated := False;

  ActivateTargets(FActivator.GetEntity(Game));
end;

procedure TD3Animated.EventFootstep;
var
  LLength: Integer;
begin
  StartSound('snd_footstep', D3_SND_CHANNEL_BODY, 0, LLength);
end;

class procedure TD3Animated.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LAnimated: TD3Animated;
begin
  LAnimated := TD3Animated(AInstance);
  ASave.WriteInt(LAnimated.FAnimIndex);
  ASave.WriteInt(LAnimated.FNumAnims);
  ASave.WriteInt(LAnimated.FAnim);
  ASave.WriteInt(LAnimated.FBlendFrames);
  ASave.WriteJoint(LAnimated.FSoundJoint);
  ASave.WriteInt(LAnimated.FActivator.Value);
  ASave.WriteBool(LAnimated.FActivated);
end;

class procedure TD3Animated.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LAnimated: TD3Animated;
begin
  LAnimated := TD3Animated(AInstance);
  LAnimated.FAnimIndex := ARestore.ReadInt;
  LAnimated.FNumAnims := ARestore.ReadInt;
  LAnimated.FAnim := ARestore.ReadInt;
  LAnimated.FBlendFrames := ARestore.ReadInt;
  LAnimated.FSoundJoint := ARestore.ReadJoint;
  LAnimated.FActivator := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LAnimated.FActivated := ARestore.ReadBool;
end;

end.
