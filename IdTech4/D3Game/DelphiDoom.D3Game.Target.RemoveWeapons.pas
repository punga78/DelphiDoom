{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_RemoveWeapons                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_RemoveWeapons).                                                   }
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
unit DelphiDoom.D3Game.Target.RemoveWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_RemoveWeapons: <c>activate</c> takes from the local player the weapon of each key <c>weapon...</c>
  ///   (its value is the name of a key of the player, as <c>def_weapon1</c>) with its ammo, then the fists are the
  ///   ideal weapon; nothing without a player. No member of its own.
  /// </summary>
  TD3TargetRemoveWeapons = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Player;

class procedure TD3TargetRemoveWeapons.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetRemoveWeapons(ATarget).EventActivate;
    end);
end;

procedure TD3TargetRemoveWeapons.EventActivate;
var
  LPlayer: TD3Player;
  LIndex: Integer;
  LPair: TIdKeyValue;
begin
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  LIndex := SpawnArgs.MatchPrefix('weapon');
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
      LPlayer.RemoveWeapon(LPair.Value);
    LIndex := SpawnArgs.MatchPrefix('weapon', LIndex);
  end;
  LPlayer.Weapons.SelectWeapon(LPlayer.Weapons.FistsSlot, True);
end;

end.
