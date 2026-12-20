{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of the missiles of idAI        }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_CreateMissile,   }
{  Event_AttackMissile, Event_FireMissileAtTarget, Event_LaunchMissile,        }
{  Event_MuzzleFlash, Event_BeginAttack, Event_EndAttack). The melee attacks   }
{  (attackMelee, meleeAttackToJoint, directDamage) are not ported.             }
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
unit DelphiDoom.D3Game.AI.MissileEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>
  ///   The events of the missiles of <c>idAI</c>: <c>createMissile</c>, <c>attackMissile</c> (at the enemy where it
  ///   was last seen; with no enemy along the view), <c>fireMissileAtTarget</c>, <c>launchMissile</c>,
  ///   <c>muzzleFlash</c>,
  ///   <c>attackBegin</c> and <c>attackEnd</c>
  /// </summary>
  TD3AIMissileEvents = class sealed
  strict private
    class procedure ReturnProjectile(const AGame: TD3GameLocal; const AProjectile: ID3MissileProjectile); static;
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.AI.Missile;

const
  SNotFound = 'Entity ''%s'' not found for ''fireMissileAtTarget''';

class procedure TD3AIMissileEvents.ReturnProjectile(const AGame: TD3GameLocal;
  const AProjectile: ID3MissileProjectile);
var
  LThreads: ID3ScriptThreads;
  LEntity: TObject;
begin
  LThreads := AGame.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  LEntity := nil;
  if Assigned(AProjectile) then
    LEntity := AProjectile.GetEntity;
  if LEntity is TD3Entity then
    LThreads.ReturnEntity(TD3Entity(LEntity).EntityNumber)
  else
    LThreads.ReturnEntity(-1);
end;

class procedure TD3AIMissileEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('createMissile', 's', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LMissile: TD3AIMissile;
    begin
      LMissile := TD3AI(ATarget).Missile;
      if Assigned(LMissile) then
        ReturnProjectile(LGame, LMissile.CreateMissile(AArgs[0].StringValue))
      else
        ReturnProjectile(LGame, nil);
    end);
  AType.AddEvent(ARegistry.Define('attackMissile', 's', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LMissile: TD3AIMissile;
      LEnemy: TD3Entity;
    begin
      // LaunchProjectile( jointname, enemy, true )
      LMissile := TD3AI(ATarget).Missile;
      LEnemy := nil;
      if Assigned(TD3AI(ATarget).Enemy) then
        LEnemy := TD3AI(ATarget).Enemy.GetEnemy;
      if Assigned(LMissile) then
        ReturnProjectile(LGame, LMissile.LaunchProjectile(AArgs[0].StringValue, LEnemy, True))
      else
        ReturnProjectile(LGame, nil);
    end);
  AType.AddEvent(ARegistry.Define('fireMissileAtTarget', 'ss', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LMissile: TD3AIMissile;
      LEntity: TD3Entity;
      LEntityGame: ID3EntityGame;
    begin
      LMissile := TD3AI(ATarget).Missile;
      if not Assigned(LMissile) then
      begin
        ReturnProjectile(LGame, nil);
        Exit;
      end;
      LEntity := LGame.FindEntity(AArgs[1].StringValue);
      if not Assigned(LEntity) then
      begin
        LEntityGame := LGame;
        LEntityGame.Warning(AnsiString(Format(SNotFound, [string(AArgs[1].StringValue)])));
      end;
      ReturnProjectile(LGame, LMissile.LaunchProjectile(AArgs[0].StringValue, LEntity, False));
    end);
  AType.AddEvent(ARegistry.Define('launchMissile', 'vv', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LMissile: TD3AIMissile;
    begin
      LMissile := TD3AI(ATarget).Missile;
      if Assigned(LMissile) then
        ReturnProjectile(LGame, LMissile.LaunchMissile(AArgs[0].VectorValue, AArgs[1].VectorValue))
      else
        ReturnProjectile(LGame, nil);
    end);
  AType.AddEvent(ARegistry.Define('muzzleFlash', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Missile) then
        TD3AI(ATarget).Missile.MuzzleFlash(AArgs[0].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('attackBegin', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Missile) then
        TD3AI(ATarget).Missile.BeginAttack(AArgs[0].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('attackEnd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      if Assigned(TD3AI(ATarget).Missile) then
        TD3AI(ATarget).Missile.EndAttack;
    end);
end;

end.
