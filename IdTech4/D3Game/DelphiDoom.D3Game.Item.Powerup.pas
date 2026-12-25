{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idItemPowerup                             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idItemPowerup).        }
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
unit DelphiDoom.D3Game.Item.Powerup;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player;

type
  /// <summary>
  ///   idItemPowerup (<c>powerup_*</c>): picking it up gives the player the powerup of the <c>type</c> key for
  ///   <c>time</c> seconds (30 by default)
  /// </summary>
  TD3ItemPowerup = class(TD3Item)
  strict private
    FTime: Integer;
    FPowerUpType: Integer;
  public
    /// <summary>idItemPowerup::Spawn after idItem::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idItemPowerup::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idItemPowerup::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idItemPowerup</c> (superclass <c>idItem</c>); call it after <c>TD3Item.Declare</c> and before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>idItemPowerup::GiveToPlayer: nothing for a spectator, else the powerup and the item is taken</summary>
    function GiveToPlayer(const APlayer: TD3Player): Boolean; override;
    /// <summary>The seconds of the powerup</summary>
    property Time: Integer read FTime;
    /// <summary>The powerup (BERSERK, INVISIBILITY, MEGAHEALTH, ADRENALINE)</summary>
    property PowerUpType: Integer read FPowerUpType;
  end;

implementation

const
  SItemClass = 'idItem';
  SItemPowerupClass = 'idItemPowerup';
  MILLISECONDS_PER_SECOND = 1000;

class procedure TD3ItemPowerup.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  AClasses.Declare(SItemPowerupClass, SItemClass,
    function: TD3Class
    begin
      Result := TD3ItemPowerup.Create(LGame, LGame, LRegistry);
    end, TD3ItemPowerup.SpawnClass);
end;

class procedure TD3ItemPowerup.SpawnClass(const AInstance: TD3Class);
var
  LItem: TD3ItemPowerup;
begin
  // the spawn of idItem ran before (as CallSpawn of the original)
  LItem := TD3ItemPowerup(AInstance);
  LItem.FTime := LItem.SpawnArgs.GetInt('time', '30');
  LItem.FPowerUpType := LItem.SpawnArgs.GetInt('type', '0');
end;

function TD3ItemPowerup.GiveToPlayer(const APlayer: TD3Player): Boolean;
begin
  if not Assigned(APlayer) or APlayer.Spectating then
    Exit(False);
  APlayer.GivePowerUp(FPowerUpType, FTime * MILLISECONDS_PER_SECOND);
  Result := True;
end;

class procedure TD3ItemPowerup.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TD3ItemPowerup(AInstance).FTime);
  ASave.WriteInt(TD3ItemPowerup(AInstance).FPowerUpType);
end;

class procedure TD3ItemPowerup.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3ItemPowerup(AInstance).FTime := ARestore.ReadInt;
  TD3ItemPowerup(AInstance).FPowerUpType := ARestore.ReadInt;
end;

end.
