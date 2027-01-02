{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_LevelTrigger                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_LevelTrigger).                                                    }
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
unit DelphiDoom.D3Game.Target.LevelTrigger;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_LevelTrigger: <c>activate</c> leaves to the local player the entity <c>triggerName</c> to activate
  ///   when the map <c>levelName</c> starts (idPlayer::SetLevelTrigger); nothing without a player. No member of its own.
  /// </summary>
  TD3TargetLevelTrigger = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Player;

class procedure TD3TargetLevelTrigger.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetLevelTrigger(ATarget).EventActivate;
    end);
end;

procedure TD3TargetLevelTrigger.EventActivate;
begin
  if Game.GetLocalPlayer is TD3Player then
    TD3Player(Game.GetLocalPlayer).LevelTriggers.Add(SpawnArgs.GetString('levelName'),
      SpawnArgs.GetString('triggerName'));
end;

end.
