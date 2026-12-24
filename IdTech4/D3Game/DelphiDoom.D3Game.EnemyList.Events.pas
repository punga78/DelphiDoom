{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script events of the enemy list of    }
{  an actor                                                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (Event_HasEnemies,             }
{  Event_NextEnemy, Event_ClosestEnemyToPoint), on idActor and on idPlayer     }
{  (an idActor in the original).                                               }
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
unit DelphiDoom.D3Game.EnemyList.Events;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   <c>hasEnemies</c>, <c>nextEnemy</c> and <c>closestEnemyToPoint</c> on a type whose objects are entities of a
  ///   game: the enemy lists are those of the game (<c>ID3EnemyLists</c>); in a game without them the actor has no
  ///   enemies, as before the lists were ported.
  /// </summary>
  TD3EnemyListEvents = class sealed
  public
    /// <summary>
    ///   The handlers on the type (<c>idActor</c> or <c>idPlayer</c>) of the game (nil: no enemies, no answer)
    /// </summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: ID3EntityGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.AI.SightWorld,
  DelphiDoom.D3Game.EnemyList.Intf, DelphiDoom.D3Game.EnemyList.Rules;

const
  SCannotBeAnEnemy = '''%s'' cannot be an enemy';
  SNotInEnemyList = '''%s'' is not in ''%s'' enemy list';

// the senses and the lists of the game; false for no game
function WorldOf(const AGame: ID3EntityGame; out AEntities: ID3EntityWorld; out AWorld: ID3SightWorld;
  out ALists: ID3EnemyLists): Boolean;
begin
  AWorld := nil;
  ALists := nil;
  Result := Assigned(AGame) and Supports(AGame, ID3EntityWorld, AEntities);
  if not Result then
    Exit;
  AWorld := TD3GameSightWorld.Create(AGame, AEntities);
  if not Supports(AWorld, ID3EnemyLists, ALists) then
    ALists := nil;
end;

function NumberOf(const AEntity: TObject): Integer;
begin
  if AEntity is TD3Entity then
    Result := TD3Entity(AEntity).EntityNumber
  else
    Result := -1;
end;

function ThreadsOf(const AGame: ID3EntityGame): ID3ScriptThreads;
begin
  Result := nil;
  if Assigned(AGame) then
    Result := AGame.GetScriptThreads;
end;

class procedure TD3EnemyListEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: ID3EntityGame);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('hasEnemies', '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LSelf: TD3Entity;
      LEntities: ID3EntityWorld;
      LWorld: ID3SightWorld;
      LLists: ID3EnemyLists;
      LThreads: ID3ScriptThreads;
    begin
      LSelf := TD3Entity(ATarget);
      LThreads := ThreadsOf(LGame);
      if not Assigned(LThreads) then
        Exit;
      if WorldOf(LGame, LEntities, LWorld, LLists) then
        LThreads.ReturnInteger(Ord(TD3EnemyListRules.HasEnemies(LWorld, LLists, LSelf)))
      else
        LThreads.ReturnInteger(0);
    end);
  AType.AddEvent(ARegistry.Define('nextEnemy', 'E', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LSelf: TD3Entity;
      LEntity: TD3Entity;
      LEntities: ID3EntityWorld;
      LWorld: ID3SightWorld;
      LLists: ID3EnemyLists;
      LThreads: ID3ScriptThreads;
      LEnemy: TObject;
    begin
      LSelf := TD3Entity(ATarget);
      LEntity := LSelf.EntityFromArg(AArgs[0]);
      LThreads := ThreadsOf(LGame);
      LEnemy := nil;
      if WorldOf(LGame, LEntities, LWorld, LLists) then
        case TD3EnemyListRules.NextEnemy(LWorld, LLists, LSelf, LEntity, LEnemy) of
          TD3NextEnemyStatus.NotAnActor:
            LEntities.Error(AnsiString(Format(SCannotBeAnEnemy, [string(LEntity.GetName)])));
          TD3NextEnemyStatus.NotInList:
            LEntities.Error(AnsiString(Format(SNotInEnemyList, [string(LEntity.GetName),
              string(LSelf.GetName)])));
        end;
      if Assigned(LThreads) then
        LThreads.ReturnEntity(NumberOf(LEnemy));
    end);
  AType.AddEvent(ARegistry.Define('closestEnemyToPoint', 'v', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LSelf: TD3Entity;
      LEntities: ID3EntityWorld;
      LWorld: ID3SightWorld;
      LLists: ID3EnemyLists;
      LThreads: ID3ScriptThreads;
      LEnemy: TObject;
    begin
      LSelf := TD3Entity(ATarget);
      LThreads := ThreadsOf(LGame);
      LEnemy := nil;
      if WorldOf(LGame, LEntities, LWorld, LLists) then
        LEnemy := TD3EnemyListRules.ClosestEnemyToPoint(LWorld, LLists, LSelf, AArgs[0].VectorValue);
      if Assigned(LThreads) then
        LThreads.ReturnEntity(NumberOf(LEnemy));
    end);
end;

end.
