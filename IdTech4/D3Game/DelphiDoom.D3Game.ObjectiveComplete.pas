{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idObjectiveComplete                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idObjectiveComplete).  }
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
unit DelphiDoom.D3Game.ObjectiveComplete;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.ItemRemover, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idObjectiveComplete (<c>item_objectivecomplete</c>): hidden until an <c>idObjective</c> of the same title has
  ///   been given; then <c>activate</c> completes the objective, and the window closes when the player walks away
  /// </summary>
  TD3ObjectiveComplete = class(TD3ItemRemover)
  strict private
    FPlayerPosition: TIdVec3;
    procedure SpawnObjectiveComplete;
    procedure EventActivate;
    procedure EventGetPlayerPosition;
    procedure EventHideObjective;
  public
    /// <summary>idObjectiveComplete::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c>, <c>&lt;hideobjective&gt;</c> and <c>&lt;getplayerpos&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idObjectiveComplete::Save (T33): playerPos</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idObjectiveComplete::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Player;

const
  D3_PLAYER_POSITION_DELAY = 2000;
  D3_OBJECTIVE_WATCH_PERIOD = 100;
  D3_OBJECTIVE_DISTANCE = 64.0;
  SEnabledKey = 'objEnabled';

class procedure TD3ObjectiveComplete.SpawnClass(const AInstance: TD3Class);
begin
  TD3ObjectiveComplete(AInstance).SpawnObjectiveComplete;
end;

class procedure TD3ObjectiveComplete.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ObjectiveComplete(ATarget).EventActivate;
    end);
  AType.AddEvent(AEvents.HideObjective,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ObjectiveComplete(ATarget).EventHideObjective;
    end);
  AType.AddEvent(AEvents.GetPlayerPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ObjectiveComplete(ATarget).EventGetPlayerPosition;
    end);
end;

procedure TD3ObjectiveComplete.SpawnObjectiveComplete;
begin
  SpawnArgs.SetValue(SEnabledKey, '0');
  Hide;
end;

procedure TD3ObjectiveComplete.EventActivate;
var
  LPlayer: TD3Player;
  LFound: AnsiString;
begin
  if not SpawnArgs.GetBool(SEnabledKey) then
    Exit;
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  RemoveItem(LPlayer);
  if SpawnArgs.GetString('inv_objective', '', LFound) then
  begin
    LPlayer.Journal.CompleteObjective(SpawnArgs.GetString('objectivetitle'));
    PostEventMS(Game.GetEvents.GetPlayerPos, D3_PLAYER_POSITION_DELAY);
  end;
end;

procedure TD3ObjectiveComplete.EventGetPlayerPosition;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  FPlayerPosition := Game.GetLocalPlayer.GetPhysics.GetOrigin;
  PostEventMS(Game.GetEvents.HideObjective, D3_OBJECTIVE_WATCH_PERIOD, [EntityArg(Game.GetLocalPlayer)]);
end;

procedure TD3ObjectiveComplete.EventHideObjective;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  if (Game.GetLocalPlayer.GetPhysics.GetOrigin - FPlayerPosition).Length > D3_OBJECTIVE_DISTANCE then
    PostEventMS(Game.GetEvents.Remove, 0)
  else
    PostEventMS(Game.GetEvents.HideObjective, D3_OBJECTIVE_WATCH_PERIOD, [EntityArg(Game.GetLocalPlayer)]);
end;

class procedure TD3ObjectiveComplete.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteVec3(TD3ObjectiveComplete(AInstance).FPlayerPosition);
end;

class procedure TD3ObjectiveComplete.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3ObjectiveComplete(AInstance).FPlayerPosition := ARestore.ReadVec3;
end;

end.
