{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idVideoCDItem                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idVideoCDItem).        }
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
unit DelphiDoom.D3Game.Item.VideoCd;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player;

type
  /// <summary>idVideoCDItem (<c>item_videocd</c>): picking it up gives the player the video of the <c>video</c> key</summary>
  TD3VideoCdItem = class(TD3Item)
  public
    /// <summary>idVideoCDItem::GiveToPlayer: always true, the item is taken</summary>
    function GiveToPlayer(const APlayer: TD3Player): Boolean; override;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict;

function TD3VideoCdItem.GiveToPlayer(const APlayer: TD3Player): Boolean;
begin
  if Assigned(APlayer) then
    APlayer.GiveVideo(SpawnArgs.GetString('video'), SpawnArgs);
  Result := True;
end;

end.
