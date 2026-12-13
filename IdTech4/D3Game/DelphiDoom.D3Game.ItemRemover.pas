{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idItemRemover                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idItemRemover).        }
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
unit DelphiDoom.D3Game.ItemRemover;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

type
  /// <summary>
  ///   idItemRemover: <c>activate</c> by the player takes the item named by the <c>remove</c> key out of the inventory
  /// </summary>
  TD3ItemRemover = class(TD3Entity)
  strict private
    procedure EventActivate(const AActivator: TD3Entity);
  protected
    /// <summary>idItemRemover::RemoveItem</summary>
    procedure RemoveItem(const APlayer: TD3Player);
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict;

class procedure TD3ItemRemover.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ItemRemover(ATarget).EventActivate(TD3ItemRemover(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

procedure TD3ItemRemover.RemoveItem(const APlayer: TD3Player);
begin
  APlayer.RemoveInventoryItem(SpawnArgs.GetString('remove'));
end;

procedure TD3ItemRemover.EventActivate(const AActivator: TD3Entity);
begin
  if AActivator is TD3Player then
    RemoveItem(TD3Player(AActivator));
end;

end.
