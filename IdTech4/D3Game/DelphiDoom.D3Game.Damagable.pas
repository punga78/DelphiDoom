{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idDamagable                               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idDamagable).          }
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
unit DelphiDoom.D3Game.Damagable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idDamagable (<c>func_damagable</c>): a solid thing that breaks when its health is gone or when it is activated:
  ///   it takes the next state of its shader (<c>numstates</c>, <c>cycle</c>, <c>forcestate</c>), activates its
  ///   targets and, with <c>hideWhenBroken</c>, hides until <c>wait</c> is over. It breaks <c>count</c> times (0: for
  ///   ever), then takes no more damage.
  ///   <para>Difference: the model of the key <c>broken</c> is neither checked nor shown (as the one of
  ///   idMoveable); no map of the game has the key on this class.</para>
  /// </summary>
  TD3Damagable = class(TD3Entity)
  strict private
    FCount: Integer;
    FNextTriggerTime: Integer;
    FRestoreEvent: TDoomScriptEventDef;
    procedure SpawnDamagable;
    procedure BecomeBroken(const AActivator: TD3Entity);
    procedure NextState;
    procedure EventRestore;
  public
    /// <summary>An entity of the world; the event is <c>&lt;RestoreDamagable&gt;</c></summary>
    constructor Create(const AGame: TD3GameLocal; const ARestoreEvent: TDoomScriptEventDef);
    /// <summary>idDamagable::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idDamagable</c> (superclass <c>idEntity</c>) with <c>activate</c> and
    ///   <c>&lt;RestoreDamagable&gt;</c>; call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idDamagable::Killed: it breaks; before <c>wait</c> is over the damage is given back</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>idDamagable::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idDamagable::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>count: how many times it can still break; 0 when it is over, or from the start for ever</summary>
    property Count: Integer read FCount;
    /// <summary>nextTriggerTime: it does not break again before this time</summary>
    property NextTriggerTime: Integer read FNextTriggerTime;
  end;

implementation

uses
  DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types;

const
  SDamagableClass = 'idDamagable';
  SRestoreDamagable = '<RestoreDamagable>';
  SHealthKey = 'health';
  SDefaultHealth = '5';
  D3_SEC2MS: Single = 1000;

constructor TD3Damagable.Create(const AGame: TD3GameLocal; const ARestoreEvent: TDoomScriptEventDef);
begin
  inherited Create(AGame, AGame);
  FRestoreEvent := ARestoreEvent;
end;

class procedure TD3Damagable.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRestoreEvent: TDoomScriptEventDef;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LRestoreEvent := ARegistry.Define(SRestoreDamagable);
  LType := AClasses.Declare(SDamagableClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Damagable.Create(LGame, LRestoreEvent);
    end, TD3Damagable.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Damagable(ATarget).BecomeBroken(TD3Damagable(ATarget).EntityFromArg(AArgs[0]));
    end);
  LType.AddEvent(LRestoreEvent,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Damagable(ATarget).EventRestore;
    end);
end;

class procedure TD3Damagable.SpawnClass(const AInstance: TD3Class);
begin
  TD3Damagable(AInstance).SpawnDamagable;
end;

procedure TD3Damagable.SpawnDamagable;
begin
  ChangeHealth(SpawnArgs.GetInt(SHealthKey, SDefaultHealth));
  FCount := SpawnArgs.GetInt('count', '1');
  FNextTriggerTime := 0;

  TakeDamage := True;
  GetPhysics.SetContents(CONTENTS_SOLID);
end;

procedure TD3Damagable.BecomeBroken(const AActivator: TD3Entity);
begin
  if Game.GetTime < FNextTriggerTime then
    Exit;

  FNextTriggerTime := Game.GetTime + Round(SpawnArgs.GetFloat('wait', '0.1') * D3_SEC2MS);
  if FCount > 0 then
  begin
    Dec(FCount);
    if FCount = 0 then
      TakeDamage := False
    else
      ChangeHealth(SpawnArgs.GetInt(SHealthKey, SDefaultHealth));
  end;

  NextState;
  // offset the start time of the shader to sync it to the time of the game
  SetShaderParm(D3_SHADERPARM_TIMEOFFSET, -(Game.GetTime * D3_MS2SEC));

  ActivateTargets(AActivator);

  if SpawnArgs.GetBool('hideWhenBroken') then
  begin
    Hide;
    PostEventMS(FRestoreEvent, FNextTriggerTime - Game.GetTime);
    BecomeActive(D3_TH_THINK);
  end;
end;

procedure TD3Damagable.NextState;
var
  LNumStates: Integer;
  LForceState: Single;
  LState: Single;
begin
  LNumStates := SpawnArgs.GetInt('numstates', '1');
  LForceState := SpawnArgs.GetFloat('forcestate', '0');
  if SpawnArgs.GetInt('cycle', '0') <> 0 then
  begin
    LState := GetShaderParm(D3_SHADERPARM_MODE) + 1;
    if LState > LNumStates then
      LState := 0;
  end
  else if LForceState <> 0 then
    LState := LForceState
  else
    LState := Game.RandomInt(LNumStates) + 1;
  SetShaderParm(D3_SHADERPARM_MODE, LState);
end;

procedure TD3Damagable.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer);
begin
  if Game.GetTime < FNextTriggerTime then
  begin
    ChangeHealth(Health + ADamage);
    Exit;
  end;
  BecomeBroken(AAttacker);
end;

procedure TD3Damagable.EventRestore;
begin
  ChangeHealth(SpawnArgs.GetInt(SHealthKey, SDefaultHealth));
  Show;
end;

class procedure TD3Damagable.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LDamagable: TD3Damagable;
begin
  LDamagable := TD3Damagable(AInstance);
  ASave.WriteInt(LDamagable.FCount);
  ASave.WriteInt(LDamagable.FNextTriggerTime);
end;

class procedure TD3Damagable.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LDamagable: TD3Damagable;
begin
  LDamagable := TD3Damagable(AInstance);
  LDamagable.FCount := ARestore.ReadInt;
  LDamagable.FNextTriggerTime := ARestore.ReadInt;
end;

end.
