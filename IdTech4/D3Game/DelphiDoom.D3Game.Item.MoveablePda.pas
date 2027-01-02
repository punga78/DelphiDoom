{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMoveablePDAItem                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idMoveablePDAItem).    }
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
unit DelphiDoom.D3Game.Item.MoveablePda;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.Item.Moveable,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.Player;

type
  /// <summary>idMoveablePDAItem: a moveable item that gives the player a PDA and its security clearance</summary>
  TD3MoveablePdaItem = class(TD3MoveableItem)
  public
    /// <summary>
    ///   Declares <c>idMoveablePDAItem</c> (superclass <c>idMoveableItem</c>, which has the spawn); call it after
    ///   <c>TD3MoveableItem.Declare</c> and before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels; const ASmokeEmitter: ID3SmokeEmitter = nil); static;
    /// <summary>idMoveablePDAItem::GiveToPlayer: always true, the item is taken</summary>
    function GiveToPlayer(const APlayer: TD3Player): Boolean; override;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Item;

const
  SMoveablePdaItemClass = 'idMoveablePDAItem';
  SMoveableItemClass = 'idMoveableItem';

class procedure TD3MoveablePdaItem.Declare(const AClasses: TD3ClassSystem;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
  const ACollisionModels: ID3CollisionModels; const ASmokeEmitter: ID3SmokeEmitter);
var
  LSmokeEmitter: ID3SmokeEmitter;
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  LSmokeEmitter := ASmokeEmitter;
  AClasses.Declare(SMoveablePdaItemClass, SMoveableItemClass,
    function: TD3Class
    begin
      Result := TD3MoveablePdaItem.Create(LGame, LRegistry, LGravity, LCollisionModels, LSmokeEmitter);
    end, TD3MoveableItem.SpawnClass);
end;

function TD3MoveablePdaItem.GiveToPlayer(const APlayer: TD3Player): Boolean;
begin
  // idPlayer::GivePDA( name, &spawnArgs ): the clearance is the key inv_name
  if Assigned(APlayer) then
    APlayer.GivePda(SpawnArgs.GetString('pda_name'), SpawnArgs);
  Result := True;
end;

end.
