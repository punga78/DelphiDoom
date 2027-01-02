{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idEntityFx (func_fx)                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Fx.h, Fx.cpp (idEntityFx).               }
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
unit DelphiDoom.D3Game.EntityFx;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Fx.Types, DelphiDoom.Decl.Fx.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.FxDecls.Intf,
  DelphiDoom.D3Game.FxRenderModels.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idEntityFx (<c>func_fx</c>): plays the actions of an effect declaration. Part of what is seen is not there
  ///   (lights, view shake, radius push, projectiles of <c>launch</c>); the decals go to idGameLocal::ProjectDecal;
  ///   the actions <c>model</c>, <c>particle</c> and <c>attachEntity</c> are entity definitions of the render world
  ///   (with the render models of the effects; without them nothing is presented); the times, the sounds and every
  ///   random number are at the same points as the original.
  /// </summary>
  TD3EntityFx = class(TD3Entity)
  strict private
    type
      /// <summary>idFXLocalAction: the state of one action while the effect plays</summary>
      TActionState = record
        Delay: Single;
        Start: Integer;
        SoundStarted: Boolean;
        DecalDropped: Boolean;
        /// <summary>modelDefHandle (-1 none) and renderEntity of the model actions</summary>
        ModelHandle: Integer;
        ModelParms: TD3RenderEntityParms;
        /// <summary>The name of the model gave no model (asked once until the next Setup)</summary>
        ModelMissing: Boolean;
      end;
  strict private
    FDecls: ID3FxDecls;
    FRenderModels: ID3FxRenderModels;
    FEffect: IDeclFx;
    FActions: TArray<TActionState>;
    FStarted: Integer;
    FNextTriggerTime: Integer;
    class function RandomDelay(const AAction: TFxAction; const ARandom: Single): Single; static;
    procedure SpawnFx;
    procedure Setup(const AName: AnsiString);
    procedure Start;
    procedure Stop;
    procedure CleanUp;
    procedure CleanUpSingleAction(const AAction: TFxAction; var AState: TActionState);
    procedure PresentModel(const AAction: TFxAction; const AIndex, ATime, AActualStart: Integer);
    procedure ApplyFade(const AAction: TFxAction; var AState: TActionState; const ATime, AActualStart: Integer);
    function Duration: Integer;
    function ChooseDelay(const AAction: TFxAction): Single;
    procedure Run(const ATime: Integer);
    procedure RunAction(const AIndex, ATime: Integer);
    procedure PerformAction(const AAction: TFxAction; const AIndex, ATime, AActualStart: Integer);
    procedure EventTrigger(const AActivator: TD3Entity);
    procedure EventClearFx;
  public
    /// <summary>An effect over the declarations and the render models of its actions (nil: none presented)</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels = nil);
    /// <summary>~idEntityFx: CleanUp (the entity definitions of the actions are freed)</summary>
    destructor Destroy; override;
    /// <summary>idEntityFx::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c> and <c>_killfx</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>
    ///   Declares <c>idEntityFx</c> (superclass <c>idEntity</c>) with its events. It is not in <c>TD3WorldClasses</c>,
    ///   so that the numbers of the types of the golden files stay: call it before <c>TD3ClassSystem.Init</c>. The
    ///   render models of the actions may be nil (no model or particle action is presented).
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal; const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels = nil); static;
    /// <summary>idEntityFx::Think: the actions, then the physics (it does not run idEntity::Think)</summary>
    procedure Think; override;
    /// <summary>idEntityFx::Joint: the joint the declaration asks for; empty for none</summary>
    function Joint: AnsiString;
    /// <summary>The time the effect started; -1 when it is not set up, 0 when it is set up and not started</summary>
    property Started: Integer read FStarted;
    /// <summary>
    ///   idEntityFx::Save (T33): started, nextTriggerTime, whether there is an effect (the one of the <c>fx</c> key)
    ///   and, for every action, delay, start, soundStarted, decalDropped, the missing model, and the place and the
    ///   shader parameters of the entity definition of a model action. The lights, the shake and the launch are not
    ///   ported.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idEntityFx::Restore: the definitions the restored map made go, those of the save are added again (no random
    ///   number is drawn)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True for idEntityFx itself: an effect of <c>startFx</c> is born after the map, its place, its binding and its
    ///   actions are in the save. The subclasses are not proven
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.Types;

const
  // idPhysics_Static::GetGravity is ( 0, 0, -g_gravity ): its direction is down
  DECAL_DOWN: TIdVec3 = (X: 0; Y: 0; Z: -1);
  SEntityFxClass = 'idEntityFx';
  SFxKey = 'fx';
  SRestartKey = 'restart';
  SActionDelayKey = 'fxActionDelay';
  D3_FX_REMOVE_SECONDS = 0.1;
  D3_FX_MILLISECONDS = 1000;
  D3_SEC2MS = 1000;
  // MS2SEC( t ) is ( t ) * 0.001f: a float factor
  D3_MS2SEC: Single = 0.001;
  SSaveNoEffect = 'idEntityFx::Restore: the effect of ''%s'' is not found';
  SSaveActions = 'idEntityFx::Restore: %d actions do not fit the effect of ''%s''';

constructor TD3EntityFx.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels);
begin
  inherited Create(AWorld, AEventCanceller);
  FDecls := ADecls;
  FRenderModels := ARenderModels;
  FStarted := -1;
  FNextTriggerTime := -1;
end;

destructor TD3EntityFx.Destroy;
begin
  CleanUp;
  FEffect := nil;
  inherited Destroy;
end;

class procedure TD3EntityFx.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const ADecls: ID3FxDecls; const ARenderModels: ID3FxRenderModels);
var
  LGame: TD3GameLocal;
  LDecls: ID3FxDecls;
  LRenderModels: ID3FxRenderModels;
begin
  LGame := AGame;
  LDecls := ADecls;
  LRenderModels := ARenderModels;
  DeclareEvents(AClasses.Declare(SEntityFxClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3EntityFx.Create(LGame, LGame, LDecls, LRenderModels);
    end, TD3EntityFx.SpawnClass), AEvents);
end;

class procedure TD3EntityFx.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3EntityFx(ATarget).EventTrigger(TD3EntityFx(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.KillFx,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3EntityFx(ATarget).EventClearFx;
    end);
end;

class procedure TD3EntityFx.SpawnClass(const AInstance: TD3Class);
begin
  TD3EntityFx(AInstance).SpawnFx;
end;

procedure TD3EntityFx.SpawnFx;
begin
  FNextTriggerTime := 0;
  FEffect := nil;
  if SpawnArgs.GetBool('triggered') then
    Exit;
  Setup(SpawnArgs.GetString(SFxKey));
  if SpawnArgs.GetBool('test') or SpawnArgs.GetBool('start') or (SpawnArgs.GetFloat(SRestartKey) <> 0) then
    PostEventMS(Game.GetEvents.Activate, 0, [EntityArg(Self)]);
end;

class function TD3EntityFx.RandomDelay(const AAction: TFxAction; const ARandom: Single): Single;
begin
  // the original evaluates in extended precision and stores a float
  Result := Double(AAction.Random1) + Double(ARandom) * (Double(AAction.Random2) - Double(AAction.Random1));
end;

function TD3EntityFx.ChooseDelay(const AAction: TFxAction): Single;
begin
  if (AAction.Random1 <> 0) or (AAction.Random2 <> 0) then
    Result := RandomDelay(AAction, Game.RandomFloat)
  else
    Result := AAction.Delay;
end;

procedure TD3EntityFx.Setup(const AName: AnsiString);
var
  LIndex: Integer;
begin
  if FStarted >= 0 then
    Exit;
  FStarted := 0;
  FEffect := FDecls.FindFx(AName);
  if not Assigned(FEffect) then
    Exit;
  if Length(FActions) < FEffect.GetNumEvents then
    SetLength(FActions, FEffect.GetNumEvents);
  for LIndex := 0 to FEffect.GetNumEvents - 1 do
  begin
    FActions[LIndex].Delay := ChooseDelay(FEffect.GetEvent(LIndex));
    FActions[LIndex].Start := -1;
    FActions[LIndex].DecalDropped := False;
    FActions[LIndex].ModelHandle := -1;
    FActions[LIndex].ModelMissing := False;
  end;
end;

procedure TD3EntityFx.Start;
var
  LIndex: Integer;
begin
  if not Assigned(FEffect) then
    Exit;
  FStarted := Game.GetTime;
  for LIndex := 0 to FEffect.GetNumEvents - 1 do
  begin
    FActions[LIndex].Start := FStarted;
    FActions[LIndex].SoundStarted := False;
    FActions[LIndex].DecalDropped := False;
  end;
end;

procedure TD3EntityFx.CleanUp;
var
  LIndex: Integer;
begin
  if not Assigned(FEffect) then
    Exit;
  for LIndex := 0 to FEffect.GetNumEvents - 1 do
    CleanUpSingleAction(FEffect.GetEvent(LIndex), FActions[LIndex]);
end;

procedure TD3EntityFx.CleanUpSingleAction(const AAction: TFxAction; var AState: TActionState);
begin
  // the light definitions are not ported; a model of a sibling or of attachEntity is not freed, as the original
  if (AState.ModelHandle <> -1) and (AAction.Sibling = -1) and (AAction.ActionType <> FX_ATTACHENTITY) then
  begin
    if Assigned(FRenderModels) then
      FRenderModels.FreeEntityDef(AState.ModelHandle);
    AState.ModelHandle := -1;
  end;
  AState.Start := -1;
end;

procedure TD3EntityFx.Stop;
begin
  CleanUp;
  FStarted := -1;
end;

function TD3EntityFx.Duration: Integer;
var
  LIndex, LEnd: Integer;
  LAction: TFxAction;
begin
  Result := 0;
  if not Assigned(FEffect) then
    Exit;
  for LIndex := 0 to FEffect.GetNumEvents - 1 do
  begin
    LAction := FEffect.GetEvent(LIndex);
    LEnd := Trunc((Double(LAction.Delay) + Double(LAction.Duration)) * D3_FX_MILLISECONDS);
    if LEnd > Result then
      Result := LEnd;
  end;
end;

function TD3EntityFx.Joint: AnsiString;
begin
  Result := '';
  if Assigned(FEffect) then
    Result := FEffect.GetJoint;
end;

procedure TD3EntityFx.Think;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    Run(Game.GetTime);
  RunPhysics;
end;

procedure TD3EntityFx.Run(const ATime: Integer);
var
  LIndex: Integer;
begin
  if not Assigned(FEffect) then
    Exit;
  for LIndex := 0 to FEffect.GetNumEvents - 1 do
    RunAction(LIndex, ATime);
end;

procedure TD3EntityFx.RunAction(const AIndex, ATime: Integer);
var
  LAction: TFxAction;
  LStart, LActualStart, LOther, LUse: Integer;
  LDelay: Single;
  LPercent: Single;
  LDone: Boolean;
begin
  LStart := FActions[AIndex].Start;
  if LStart = -1 then
    Exit;
  // see if it is delayed
  LDelay := FActions[AIndex].Delay;
  if (LDelay <> 0) and (ATime < LStart + Double(LDelay) * D3_FX_MILLISECONDS) then
    Exit;

  LAction := FEffect.GetEvent(AIndex);
  LActualStart := LStart;
  if LDelay <> 0 then
    LActualStart := LStart + Trunc(Double(LDelay) * D3_FX_MILLISECONDS);
  // a duration of zero divides by zero in the original: infinite (done) after the start, not a number at it
  if LAction.Duration = 0 then
    LDone := ATime > LActualStart
  else
  begin
    LPercent := (ATime - LActualStart) / (D3_FX_MILLISECONDS * Double(LAction.Duration));
    LDone := LPercent >= 1.0;
  end;
  if LDone then
  begin
    FActions[AIndex].Start := -1;
    if LAction.Restart <> 0 then
    begin
      FActions[AIndex].Delay := ChooseDelay(LAction);
      FActions[AIndex].Start := ATime;
    end;
    Exit;
  end;

  if Length(LAction.Fire) > 0 then
    for LOther := 0 to FEffect.GetNumEvents - 1 do
      if System.AnsiStrings.SameText(FEffect.GetEvent(LOther).Name, LAction.Fire) then
        FActions[LOther].Delay := 0;

  if LAction.Sibling = -1 then
    LUse := AIndex
  else
    LUse := LAction.Sibling;
  PerformAction(LAction, LUse, ATime, LActualStart);
end;

procedure TD3EntityFx.PresentModel(const AAction: TFxAction; const AIndex, ATime, AActualStart: Integer);
var
  LParms: TD3RenderEntityParms;
  LAxis: TIdMat3;
begin
  if not Assigned(FRenderModels) then
    Exit;
  if AAction.ExplicitAxis then
    LAxis := AAction.Axis
  else
    LAxis := GetPhysics.GetAxis;
  if FActions[AIndex].ModelHandle = -1 then
  begin
    if FActions[AIndex].ModelMissing then
      Exit;
    LParms := Default(TD3RenderEntityParms);
    LParms.Origin := GetPhysics.GetOrigin + AAction.Offset;
    LParms.Axis := LAxis;
    LParms.Model := FRenderModels.FindModel(AAction.Data);
    LParms.ShaderParms[D3_SHADERPARM_RED] := 1.0;
    LParms.ShaderParms[D3_SHADERPARM_GREEN] := 1.0;
    LParms.ShaderParms[D3_SHADERPARM_BLUE] := 1.0;
    LParms.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := -(ATime * D3_MS2SEC);
    LParms.ShaderParms[D3_SHADERPARM_ALPHA] := 1.0;
    LParms.ShaderParms[D3_SHADERPARM_ACTIVE] := 0.0;
    // the original always has a model (the default one for a name it cannot find): here nothing is added
    if not Assigned(LParms.Model) then
    begin
      FActions[AIndex].ModelMissing := True;
      Exit;
    end;
    // renderEntity.bounds: the world takes the bounds of a model without a callback from the model itself
    LParms.Bounds := LParms.Model.Bounds;
    FActions[AIndex].ModelParms := LParms;
    FActions[AIndex].ModelHandle := FRenderModels.AddEntityDef(LParms);
  end
  else if AAction.TrackOrigin then
  begin
    // as the original: the origin follows, the definition is updated only by a fade
    FActions[AIndex].ModelParms.Origin := GetPhysics.GetOrigin + AAction.Offset;
    FActions[AIndex].ModelParms.Axis := LAxis;
  end;
  ApplyFade(AAction, FActions[AIndex], ATime, AActualStart);
end;

procedure TD3EntityFx.ApplyFade(const AAction: TFxAction; var AState: TActionState; const ATime,
  AActualStart: Integer);
var
  LFadeTime: Single;
  LPercent: Single;
  LValue: Single;
begin
  if (AAction.FadeInTime = 0) and (AAction.FadeOutTime = 0) then
    Exit;
  if AAction.FadeInTime <> 0 then
    LFadeTime := AAction.FadeInTime
  else
    LFadeTime := AAction.FadeOutTime;
  // the original divides in extended precision and stores a float
  LPercent := (ATime - AActualStart) / (Double(D3_FX_MILLISECONDS) * Double(LFadeTime));
  if LPercent > 1.0 then
    LPercent := 1.0;
  if AState.ModelHandle = -1 then
    Exit;
  if AAction.FadeInTime <> 0 then
    LValue := LPercent
  else
    LValue := 1.0 - LPercent;
  AState.ModelParms.ShaderParms[D3_SHADERPARM_RED] := LValue;
  AState.ModelParms.ShaderParms[D3_SHADERPARM_GREEN] := LValue;
  AState.ModelParms.ShaderParms[D3_SHADERPARM_BLUE] := LValue;
  FRenderModels.UpdateEntityDef(AState.ModelHandle, AState.ModelParms);
end;

procedure TD3EntityFx.PerformAction(const AAction: TFxAction; const AIndex, ATime, AActualStart: Integer);
var
  LLength: Integer;
begin
  case AAction.ActionType of
    FX_ATTACHENTITY, FX_PARTICLE, FX_MODEL:
      PresentModel(AAction, AIndex, ATime, AActualStart);
    FX_SOUND:
      if not FActions[AIndex].SoundStarted then
      begin
        FActions[AIndex].SoundStarted := True;
        StartSoundShader(AAction.Data, D3_SND_CHANNEL_ANY, 0, LLength);
      end;
    FX_DECAL:
      if not FActions[AIndex].DecalDropped then
      begin
        FActions[AIndex].DecalDropped := True;
        // along the gravity of the static physics, which ProjectDecal normalises to straight down
        Game.ProjectDecal(GetPhysics.GetOrigin, DECAL_DOWN, 8.0, True, AAction.Size, AAction.Data, 0);
      end;
  end;
end;

procedure TD3EntityFx.EventTrigger(const AActivator: TD3Entity);
var
  LName: AnsiString;
  LDelay: Single;
  LMilliseconds: Single;
begin
  if Game.GetTime < FNextTriggerTime then
    Exit;
  if SpawnArgs.GetString(SFxKey, '', LName) then
  begin
    Setup(LName);
    Start;
    PostEventMS(Game.GetEvents.KillFx, Duration);
    BecomeActive(D3_TH_THINK);
  end;
  LDelay := SpawnArgs.GetFloat(SActionDelayKey);
  if LDelay <> 0 then
  begin
    // SEC2MS: idMath::FtoiFast rounds to the nearest
    LMilliseconds := LDelay * D3_SEC2MS;
    FNextTriggerTime := Game.GetTime + Round(LMilliseconds);
  end
  else
    // prevent multiple triggers on the same frame
    FNextTriggerTime := Game.GetTime + 1;
  PostEventSec(Game.GetEvents.FxAction, LDelay, [EntityArg(AActivator)]);
end;

procedure TD3EntityFx.EventClearFx;
var
  LRest: Single;
begin
  Stop;
  CleanUp;
  BecomeInactive(D3_TH_THINK);
  if SpawnArgs.GetBool('test') then
  begin
    PostEventMS(Game.GetEvents.Activate, 0, [EntityArg(Self)]);
    Exit;
  end;
  if (SpawnArgs.GetFloat(SRestartKey) = 0) and SpawnArgs.GetBool('triggered') then
    Exit;
  LRest := SpawnArgs.GetFloat(SRestartKey, '0');
  if LRest = 0 then
    PostEventSec(Game.GetEvents.Remove, D3_FX_REMOVE_SECONDS)
  else
  begin
    LRest := LRest * Game.RandomFloat;
    PostEventSec(Game.GetEvents.Activate, LRest, [EntityArg(Self)]);
  end;
end;

class procedure TD3EntityFx.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LFx: TD3EntityFx;
  LIndex: Integer;
  LParm: Integer;
  LState: TActionState;
begin
  LFx := TD3EntityFx(AInstance);
  ASave.WriteInt(LFx.FStarted);
  ASave.WriteInt(LFx.FNextTriggerTime);
  ASave.WriteBool(Assigned(LFx.FEffect));
  ASave.WriteInt(Length(LFx.FActions));
  for LIndex := 0 to Length(LFx.FActions) - 1 do
  begin
    LState := LFx.FActions[LIndex];
    ASave.WriteFloat(LState.Delay);
    ASave.WriteInt(LState.Start);
    ASave.WriteBool(LState.SoundStarted);
    ASave.WriteBool(LState.DecalDropped);
    ASave.WriteBool(LState.ModelMissing);
    ASave.WriteBool(LState.ModelHandle <> -1);
    if LState.ModelHandle <> -1 then
    begin
      ASave.WriteVec3(LState.ModelParms.Origin);
      ASave.WriteMat3(LState.ModelParms.Axis);
      for LParm := Low(LState.ModelParms.ShaderParms) to High(LState.ModelParms.ShaderParms) do
        ASave.WriteFloat(LState.ModelParms.ShaderParms[LParm]);
    end;
  end;
end;

class procedure TD3EntityFx.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LFx: TD3EntityFx;
  LHasEffect: Boolean;
  LCount: Integer;
  LExpected: Integer;
  LIndex: Integer;
  LParm: Integer;
  LParms: TD3RenderEntityParms;
  LAction: TFxAction;
begin
  LFx := TD3EntityFx(AInstance);
  // the definitions of the restored map go first (CleanUp of the effect it set up)
  LFx.CleanUp;
  LFx.FStarted := ARestore.ReadInt;
  LFx.FNextTriggerTime := ARestore.ReadInt;
  LHasEffect := ARestore.ReadBool;
  LFx.FEffect := nil;
  if LHasEffect then
  begin
    LFx.FEffect := LFx.FDecls.FindFx(LFx.SpawnArgs.GetString(SFxKey));
    if not Assigned(LFx.FEffect) then
      ARestore.Error(AnsiString(Format(SSaveNoEffect, [string(LFx.GetName)])));
  end;
  // the actions of the spawn, grown by Setup to the events of the effect of the key fx if it has more: exactly that
  LExpected := Length(LFx.FActions);
  if Assigned(LFx.FEffect) and (LFx.FEffect.GetNumEvents > LExpected) then
    LExpected := LFx.FEffect.GetNumEvents;
  LCount := ARestore.ReadInt;
  if LCount <> LExpected then
    ARestore.Error(AnsiString(Format(SSaveActions, [LCount, string(LFx.GetName)])));
  SetLength(LFx.FActions, LCount);
  for LIndex := 0 to LCount - 1 do
  begin
    LFx.FActions[LIndex].Delay := ARestore.ReadFloat;
    LFx.FActions[LIndex].Start := ARestore.ReadInt;
    LFx.FActions[LIndex].SoundStarted := ARestore.ReadBool;
    LFx.FActions[LIndex].DecalDropped := ARestore.ReadBool;
    LFx.FActions[LIndex].ModelMissing := ARestore.ReadBool;
    LFx.FActions[LIndex].ModelHandle := -1;
    if not ARestore.ReadBool then
      Continue;
    LParms := Default(TD3RenderEntityParms);
    LParms.Origin := ARestore.ReadVec3;
    LParms.Axis := ARestore.ReadMat3;
    for LParm := Low(LParms.ShaderParms) to High(LParms.ShaderParms) do
      LParms.ShaderParms[LParm] := ARestore.ReadFloat;
    // the definition of a model action: the model is found again by the name of the action
    if (not Assigned(LFx.FEffect)) or (LIndex >= LFx.FEffect.GetNumEvents) then
      ARestore.Error(AnsiString(Format(SSaveActions, [LCount, string(LFx.GetName)])));
    LAction := LFx.FEffect.GetEvent(LIndex);
    if Assigned(LFx.FRenderModels) then
      LParms.Model := LFx.FRenderModels.FindModel(LAction.Data);
    LFx.FActions[LIndex].ModelParms := LParms;
    if Assigned(LParms.Model) then
    begin
      LParms.Bounds := LParms.Model.Bounds;
      LFx.FActions[LIndex].ModelParms := LParms;
      LFx.FActions[LIndex].ModelHandle := LFx.FRenderModels.AddEntityDef(LParms);
    end;
  end;
end;

function TD3EntityFx.RespawnsForRestore: Boolean;
begin
  Result := ClassType = TD3EntityFx;
end;

end.
