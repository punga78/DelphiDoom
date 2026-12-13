{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPDAItem                                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idPDAItem).            }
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
unit DelphiDoom.D3Game.Item.Pda;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player;

type
  /// <summary>idPDAItem (<c>item_pda</c>): picking it up gives the player a PDA and its security clearance</summary>
  TD3PdaItem = class(TD3Item)
  public
    /// <summary>idPDAItem::GiveToPlayer: always true, the item is taken</summary>
    function GiveToPlayer(const APlayer: TD3Player): Boolean; override;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict;

function TD3PdaItem.GiveToPlayer(const APlayer: TD3Player): Boolean;
begin
  if Assigned(APlayer) then
    APlayer.Journal.GivePda(SpawnArgs.GetString('pda_name'), SpawnArgs.GetString('inv_name'));
  Result := True;
end;

end.
