{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of idAI on its combat   }
{  nodes                                                                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp (Event_GetCombatNode,   }
{  Event_EnemyInCombatCone, Event_FindEnemyInCombatNodes).                     }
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
unit DelphiDoom.D3Game.AI.CombatNodeEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idAI</c> on the combat nodes it targets (<c>ai_attackcone</c>): <c>getCombatNode</c>,
  ///   <c>enemyInCombatCone</c> and <c>findEnemyInCombatNodes</c>. A node is a target of the AI that is an
  ///   <c>idCombatNode</c>; the other targets are skipped.
  /// </summary>
  TD3AICombatNodeEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idAI::Event_GetCombatNode: the closest enabled node that sees the enemy where it was last seen and is closer
    ///   than the enemy; nil without nodes, without an enemy or when the position of the enemy is not valid
    /// </summary>
    class function GetCombatNode(const AAI: TObject): TObject; static;
    /// <summary>
    ///   idAI::Event_EnemyInCombatCone: whether the node sees the enemy, where it is now or where it was last seen;
    ///   false without nodes, without an enemy, or for an entity that is not a combat node
    /// </summary>
    class function EnemyInCombatCone(const AAI, ANode: TObject; const AUseCurrentEnemyLocation: Boolean): Boolean;
      static;
    /// <summary>
    ///   idAI::Event_FindEnemyInCombatNodes: the first living client the AI attacks on sight that one of its enabled
    ///   nodes sees where it is; nil outside the PVS of the players
    /// </summary>
    class function FindEnemyInCombatNodes(const AAI: TObject): TObject; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.AI.Enemy, DelphiDoom.D3Game.CombatNode;

// an entity of the answer: its number, -1 for none
function EntityNumberOf(const AEntity: TObject): Integer;
begin
  if AEntity is TD3Entity then
    Result := TD3Entity(AEntity).EntityNumber
  else
    Result := -1;
end;

// idCombatNode::EntityInView( actor, pos ): the health and the bounds (GetPhysics()->GetBounds()) of the actor
function NodeSees(const ANode: TD3CombatNode; const AActor: TD3Entity; const APosition: TIdVec3): Boolean;
var
  LMins, LMaxs: TIdVec3;
begin
  LMins.Zero;
  LMaxs.Zero;
  if AActor.GetPhysics.GetNumClipModels > 0 then
  begin
    LMins := TD3ClipConvert.ToId(AActor.GetPhysics.GetClipModel.Bounds.Mins);
    LMaxs := TD3ClipConvert.ToId(AActor.GetPhysics.GetClipModel.Bounds.Maxs);
  end;
  Result := ANode.EntityInView(AActor.Health, LMins, LMaxs, APosition);
end;

class procedure TD3AICombatNodeEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getCombatNode', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnEntity(EntityNumberOf(GetCombatNode(ATarget)));
    end);
  AType.AddEvent(ARegistry.Define('enemyInCombatCone', 'Ed', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LResult: Boolean;
    begin
      LResult := EnemyInCombatCone(ATarget, TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].IntValue <> 0);
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(LResult));
    end);
  AType.AddEvent(ARegistry.Define('findEnemyInCombatNodes', '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnEntity(EntityNumberOf(FindEnemyInCombatNodes(ATarget)));
    end);
end;

class function TD3AICombatNodeEvents.GetCombatNode(const AAI: TObject): TObject;
var
  LAI: TD3AI;
  LEnemy: TD3AIEnemy;
  LEnemyEntity: TObject;
  LIndex: Integer;
  LTarget: TD3Entity;
  LMyPos, LDelta: TIdVec3;
  LBestDist, LDist: Single;
begin
  Result := nil;
  LAI := AAI as TD3AI;
  // no combat nodes
  if LAI.NumTargets = 0 then
    Exit;
  LEnemy := LAI.Enemy;
  if not Assigned(LEnemy) then
    Exit;
  LEnemyEntity := LEnemy.GetEnemy;
  // don't return a combat node if we don't have an enemy or if we can see he's not in the last place we saw him
  if not (LEnemyEntity is TD3Entity) or not LEnemy.EnemyPositionValid then
    Exit;

  // find the closest attack node that can see our enemy and is closer than our enemy
  LMyPos := LAI.GetPhysics.GetOrigin;
  LDelta := LMyPos - LEnemy.LastVisibleEnemyPos;
  LBestDist := LDelta.LengthSqr;
  for LIndex := 0 to LAI.NumTargets - 1 do
  begin
    LTarget := LAI.GetTarget(LIndex);
    if not (LTarget is TD3CombatNode) then
      Continue;
    if not TD3CombatNode(LTarget).IsDisabled and
      NodeSees(TD3CombatNode(LTarget), TD3Entity(LEnemyEntity), LEnemy.LastVisibleEnemyPos) then
    begin
      LDelta := LMyPos - LTarget.GetPhysics.GetOrigin;
      LDist := LDelta.LengthSqr;
      if LDist < LBestDist then
      begin
        Result := LTarget;
        LBestDist := LDist;
      end;
    end;
  end;
end;

class function TD3AICombatNodeEvents.EnemyInCombatCone(const AAI, ANode: TObject;
  const AUseCurrentEnemyLocation: Boolean): Boolean;
var
  LAI: TD3AI;
  LEnemyEntity: TObject;
begin
  Result := False;
  LAI := AAI as TD3AI;
  // no combat nodes
  if (LAI.NumTargets = 0) or not Assigned(LAI.Enemy) then
    Exit;
  LEnemyEntity := LAI.Enemy.GetEnemy;
  // have to have an enemy
  if not (LEnemyEntity is TD3Entity) then
    Exit;
  // not a combat node
  if not (ANode is TD3CombatNode) then
    Exit;
  if AUseCurrentEnemyLocation then
    Result := NodeSees(TD3CombatNode(ANode), TD3Entity(LEnemyEntity), TD3Entity(LEnemyEntity).GetPhysics.GetOrigin)
  else
    Result := NodeSees(TD3CombatNode(ANode), TD3Entity(LEnemyEntity), LAI.Enemy.LastVisibleEnemyPos);
end;

class function TD3AICombatNodeEvents.FindEnemyInCombatNodes(const AAI: TObject): TObject;
var
  LAI: TD3AI;
begin
  LAI := AAI as TD3AI;
  if not Assigned(LAI.Enemy) then
    Exit(nil);
  Result := LAI.Enemy.FindEnemyInView(
    function(AActor: TObject): Boolean
    var
      LIndex: Integer;
      LTarget: TD3Entity;
      LActor: TD3Entity;
    begin
      Result := False;
      if not (AActor is TD3Entity) then
        Exit;
      LActor := TD3Entity(AActor);
      for LIndex := 0 to LAI.NumTargets - 1 do
      begin
        LTarget := LAI.GetTarget(LIndex);
        if (LTarget is TD3CombatNode) and not TD3CombatNode(LTarget).IsDisabled and
          NodeSees(TD3CombatNode(LTarget), LActor, LActor.GetPhysics.GetOrigin) then
          Exit(True);
      end;
    end);
end;

end.
