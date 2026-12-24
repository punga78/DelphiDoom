{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idObjective                               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idObjective).          }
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
unit DelphiDoom.D3Game.Objective;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Item,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idObjective (<c>item_objective</c>): hidden; <c>activate</c> gives the player the objective of its keys,
  ///   enables the <c>idObjectiveComplete</c> of the same title, and the window closes when the player walks away.
  ///   The screenshot (<c>&lt;camshot&gt;</c>) is not taken: there is no renderer.
  /// </summary>
  TD3Objective = class(TD3Item)
  strict private
    FPlayerPosition: TIdVec3;
    procedure SpawnObjective;
    function ScreenshotName: AnsiString;
    procedure EnableCompletion;
    procedure EventActivate;
    procedure EventGetPlayerPosition;
    procedure EventHideObjective;
  public
    /// <summary>idObjective::Spawn (the spawn of idItem runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   The <c>EVENT</c> lines: <c>activate</c>, <c>&lt;hideobjective&gt;</c>, <c>&lt;getplayerpos&gt;</c> and
    ///   <c>&lt;camshot&gt;</c>
    /// </summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idObjective::Save (T33): playerPos (the screenshot is not taken: nothing of it)</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idObjective::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.AnsiStrings, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.ObjectiveComplete;

const
  D3_CAMSHOT_DELAY = 250;
  D3_PLAYER_POSITION_DELAY = 2000;
  D3_OBJECTIVE_WATCH_PERIOD = 100;
  D3_OBJECTIVE_DISTANCE = 64.0;
  SScreenshotExtension = '.tga';

class procedure TD3Objective.SpawnClass(const AInstance: TD3Class);
begin
  TD3Objective(AInstance).SpawnObjective;
end;

class procedure TD3Objective.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Objective(ATarget).EventActivate;
    end);
  AType.AddEvent(AEvents.HideObjective,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Objective(ATarget).EventHideObjective;
    end);
  AType.AddEvent(AEvents.GetPlayerPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Objective(ATarget).EventGetPlayerPosition;
    end);
  AType.AddEvent(AEvents.CamShot,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
    end);
end;

procedure TD3Objective.SpawnObjective;
begin
  Hide;
  PostEventMS(Game.GetEvents.CamShot, D3_CAMSHOT_DELAY);
end;

function TD3Objective.ScreenshotName: AnsiString;
var
  LIndex: Integer;
begin
  Result := Game.GetMapName + '/' + SpawnArgs.GetString('screenshot');
  // idStr::SetFileExtension cuts at the last dot, wherever it is
  for LIndex := Length(Result) downto 1 do
    if Result[LIndex] = '.' then
    begin
      SetLength(Result, LIndex - 1);
      Break;
    end;
  Result := Result + SScreenshotExtension;
end;

procedure TD3Objective.EnableCompletion;
var
  LTitle: AnsiString;
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  LTitle := SpawnArgs.GetString('objectivetitle');
  // in the order of the entity numbers, as the original
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if (LEntity is TD3ObjectiveComplete)
      and System.AnsiStrings.SameText(LTitle, LEntity.SpawnArgs.GetString('objectivetitle')) then
    begin
      LEntity.SpawnArgs.SetValue('objEnabled', '1');
      Break;
    end;
  end;
end;

procedure TD3Objective.EventActivate;
var
  LFound: AnsiString;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  if not SpawnArgs.GetString('inv_objective', '', LFound) then
    Exit;
  TD3Player(Game.GetLocalPlayer).Journal.GiveObjective(SpawnArgs.GetString('objectivetitle'),
    SpawnArgs.GetString('objectivetext'), ScreenshotName);
  EnableCompletion;
  PostEventMS(Game.GetEvents.GetPlayerPos, D3_PLAYER_POSITION_DELAY);
end;

procedure TD3Objective.EventGetPlayerPosition;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  FPlayerPosition := Game.GetLocalPlayer.GetPhysics.GetOrigin;
  PostEventMS(Game.GetEvents.HideObjective, D3_OBJECTIVE_WATCH_PERIOD, [EntityArg(Game.GetLocalPlayer)]);
end;

procedure TD3Objective.EventHideObjective;
var
  LPlayer: TD3Player;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  if (LPlayer.GetPhysics.GetOrigin - FPlayerPosition).Length > D3_OBJECTIVE_DISTANCE then
  begin
    LPlayer.Journal.HideObjective;
    PostEventMS(Game.GetEvents.Remove, 0);
  end
  else
    PostEventMS(Game.GetEvents.HideObjective, D3_OBJECTIVE_WATCH_PERIOD, [EntityArg(LPlayer)]);
end;

class procedure TD3Objective.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteVec3(TD3Objective(AInstance).FPlayerPosition);
end;

class procedure TD3Objective.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3Objective(AInstance).FPlayerPosition := ARestore.ReadVec3;
end;

end.
