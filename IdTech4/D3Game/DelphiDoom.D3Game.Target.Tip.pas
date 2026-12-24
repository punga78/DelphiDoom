{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_Tip                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_Tip).     }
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
unit DelphiDoom.D3Game.Target.Tip;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idTarget_Tip: <c>activate</c> shows a tip to the player (or tries again in 5.1 seconds if one is up) and takes
  ///   it away when the player walks more than 96 units from where it was two seconds later
  /// </summary>
  TD3TargetTip = class(TD3Target)
  strict private
    FPlayerPosition: TIdVec3;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventGetPlayerPosition;
    procedure EventTipOff;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c>, <c>&lt;TipOff&gt;</c> and <c>&lt;getplayerpos&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idTarget_Tip::Save: playerPos</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idTarget_Tip::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Player;

const
  D3_TIP_RETRY_SECONDS = 5.1;
  D3_TIP_WATCH_DELAY = 2000;
  D3_TIP_WATCH_PERIOD = 100;
  D3_TIP_DISTANCE = 96.0;

class procedure TD3TargetTip.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteVec3(TD3TargetTip(AInstance).FPlayerPosition);
end;

class procedure TD3TargetTip.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3TargetTip(AInstance).FPlayerPosition := ARestore.ReadVec3;
end;

class procedure TD3TargetTip.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetTip(ATarget).EventActivate(TD3TargetTip(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.TipOff,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetTip(ATarget).EventTipOff;
    end);
  AType.AddEvent(AEvents.GetPlayerPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetTip(ATarget).EventGetPlayerPosition;
    end);
end;

procedure TD3TargetTip.EventActivate(const AActivator: TD3Entity);
var
  LPlayer: TD3Player;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  if LPlayer.Journal.TipVisible then
  begin
    PostEventSec(Game.GetEvents.Activate, D3_TIP_RETRY_SECONDS, [EntityArg(AActivator)]);
    Exit;
  end;
  LPlayer.ShowTip(SpawnArgs.GetString('text_title'), SpawnArgs.GetString('text_tip'), False);
  PostEventMS(Game.GetEvents.GetPlayerPos, D3_TIP_WATCH_DELAY);
end;

procedure TD3TargetTip.EventGetPlayerPosition;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  FPlayerPosition := Game.GetLocalPlayer.GetPhysics.GetOrigin;
  PostEventMS(Game.GetEvents.TipOff, D3_TIP_WATCH_PERIOD);
end;

procedure TD3TargetTip.EventTipOff;
var
  LPlayer: TD3Player;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  if (LPlayer.GetPhysics.GetOrigin - FPlayerPosition).Length > D3_TIP_DISTANCE then
    LPlayer.HideTip
  else
    PostEventMS(Game.GetEvents.TipOff, D3_TIP_WATCH_PERIOD);
end;

end.
