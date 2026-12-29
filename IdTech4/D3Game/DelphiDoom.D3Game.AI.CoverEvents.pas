{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of an AI that hides           }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_events.cpp                         }
{  (idAI::Event_MoveToCover,                                                   }
{  idAI::Event_GetClosestHiddenTarget).                                        }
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
unit DelphiDoom.D3Game.AI.CoverEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.AI;

type
  /// <summary>
  ///   The events with which an AI that lost its enemy goes out of its sight: <c>moveToCover</c> (the nearest area
  ///   the enemy cannot see) and <c>getClosestHiddenTarget</c> (the nearest of its targets of a type, the nodes
  ///   <c>ai_lostcombat</c> of the maps, that the enemy cannot see)
  /// </summary>
  TD3AICoverEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idAI</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>idAI::Event_GetClosestHiddenTarget; nil without an enemy or such a target</summary>
    class function GetClosestHiddenTarget(const AAI: TD3AI; const ATypeName: AnsiString): TD3Entity; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf;

class procedure TD3AICoverEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('moveToCover'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).MoveToCover;
    end);
  AType.AddEvent(ARegistry.Define('getClosestHiddenTarget', 's', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LNode: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LNode := GetClosestHiddenTarget(TD3AI(ATarget), AArgs[0].StringValue);
      if Assigned(LNode) then
        LThreads.ReturnEntity(LNode.EntityNumber)
      else
        LThreads.ReturnEntity(-1);
    end);
end;

class function TD3AICoverEvents.GetClosestHiddenTarget(const AAI: TD3AI; const ATypeName: AnsiString): TD3Entity;
var
  LEnemy: TD3Entity;
  LTarget: TD3Entity;
  LIndex: Integer;
  LTime, LBestTime: Single;
  LOrigin, LDestination: TIdVec3;
begin
  Result := nil;
  LEnemy := AAI.EnemyOf;
  // no enemy to hide from
  if not Assigned(LEnemy) then
    Exit;

  LOrigin := AAI.GetPhysics.GetOrigin;
  LBestTime := ID_INFINITY;
  for LIndex := 0 to AAI.NumTargets - 1 do
  begin
    LTarget := AAI.GetTarget(LIndex);
    if not Assigned(LTarget) or (LTarget.GetEntityDefName <> ATypeName) then
      Continue;
    LDestination := LTarget.GetPhysics.GetOrigin;
    // the only target is taken even if there is no way to it
    LTime := 0;
    if AAI.NumTargets > 1 then
      LTime := AAI.Movement.TravelDistance(LOrigin, LDestination);
    if (LTime >= 0) and (LTime < LBestTime) and
      not AAI.EntityCanSeePosition(LEnemy, AAI.Enemy.LastVisibleEnemyPos, LDestination) then
    begin
      Result := LTarget;
      LBestTime := LTime;
    end;
  end;
end;

end.
