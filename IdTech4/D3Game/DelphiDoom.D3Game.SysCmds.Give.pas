{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command give                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Give_f) and     }
{  game\Player.cpp (idPlayer::GiveItem( const char * )). The power ups         }
{  (berserk, invis), the PDAs and the videos are not ported.                   }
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
unit DelphiDoom.D3Game.SysCmds.Give;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Give_f: <c>give &lt;item&gt; [value]</c> gives the local player <c>all</c>, the weapons and items of an
  ///   entityDef (<c>weapon_*</c>, <c>item_*</c>, <c>ammo_*</c>, spawned with the player as owner), <c>health</c>,
  ///   <c>weapons</c>, <c>ammo</c>, <c>armor</c> or a stat of idPlayer::Give. A weapon (or <c>all</c>) on a map with
  ///   <c>no_Weapons</c> takes the rule away and has the player select its weapon of slot 1 half a second later.
  /// </summary>
  TD3GiveCommand = class sealed
  strict private
    class procedure GiveItem(const AGame: ID3EntityGame; const APlayer: TD3Entity; const AName: AnsiString); static;
    class procedure AllowWeapons(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
      const AEvents: TDoomScriptEventRegistry; const APlayer: TD3Entity); static;
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'give';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'gives one or more items';
    /// <summary>
    ///   Runs the command on that game; nothing before the local player is spawned, or for a dead player
    ///   (CheatsOk)
    /// </summary>
    class procedure Execute(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
      const AEvents: TDoomScriptEventRegistry; const AArgs: TIdCmdArgs); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Text.Strings, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Inventory;

const
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;
  SMustBeAlive = 'You must be alive to use this command.' + #10;
  SUnknownItem = 'unknown item' + #10;
  SNotPorted = 'give %s: not ported' + #10;
  SNoWeaponsKey = 'no_Weapons';
  SSelectWeaponEvent = 'selectWeapon';
  // the delay of EV_Player_SelectWeapon after a weapon on a map with no_Weapons
  SELECT_WEAPON_DELAY: Single = 0.5;

class procedure TD3GiveCommand.GiveItem(const AGame: ID3EntityGame; const APlayer: TD3Entity;
  const AName: AnsiString);
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  // idPlayer::GiveItem( itemname ): the item is spawned with the player as owner, who touches it at once
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AName);
    LArgs.SetValue('owner', APlayer.GetName);
    AGame.SpawnEntityDef(LArgs, LEntity);
  finally
    LArgs.Free;
  end;
end;

class procedure TD3GiveCommand.AllowWeapons(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
  const AEvents: TDoomScriptEventRegistry; const APlayer: TD3Entity);
var
  LWorldEntity: TD3Entity;
  LEvent: TDoomScriptEventDef;
begin
  LWorldEntity := AWorld.GetWorldEntity;
  if not (Assigned(LWorldEntity) and LWorldEntity.SpawnArgs.GetBool(SNoWeaponsKey)) then
    Exit;
  LWorldEntity.SpawnArgs.SetBool(SNoWeaponsKey, False);
  // gameLocal.numClients is one in single player: the local player
  LEvent := AEvents.Define(SSelectWeaponEvent, 's', #0);
  APlayer.PostEventSec(LEvent, SELECT_WEAPON_DELAY,
    [TDoomScriptConvert.StringArg(APlayer.SpawnArgs.GetString('def_weapon1'))]);
end;

class procedure TD3GiveCommand.Execute(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
  const AEvents: TDoomScriptEventRegistry; const AArgs: TIdCmdArgs);
var
  LEntity: TD3Entity;
  LPlayer: TD3Player;
  LName: AnsiString;
  LGiveAll: Boolean;
  LIndex: Integer;
begin
  if not (Assigned(AGame) and Assigned(AWorld) and Assigned(AEvents)) then
    Exit;
  LEntity := AGame.GetLocalPlayer;
  if not (LEntity is TD3Player) then
    Exit;
  LPlayer := TD3Player(LEntity);
  // CheatsOk: net_allowCheats and developer are not ported
  if AGame.IsMultiplayer then
  begin
    AGame.Printf(SNotInMultiplayer);
    Exit;
  end;
  if LPlayer.Health <= 0 then
  begin
    AGame.Printf(SMustBeAlive);
    Exit;
  end;

  LName := AArgs.Argv(1);
  LGiveAll := TIdStrings.Icmp(LName, 'all') = 0;

  if LGiveAll or (TIdStrings.Cmpn(LName, 'weapon', 6) = 0) then
    AllowWeapons(AGame, AWorld, AEvents, LPlayer);

  if (TIdStrings.Cmpn(LName, 'weapon_', 7) = 0) or (TIdStrings.Cmpn(LName, 'item_', 5) = 0) or
    (TIdStrings.Cmpn(LName, 'ammo_', 5) = 0) then
  begin
    GiveItem(AGame, LPlayer, LName);
    Exit;
  end;

  if LGiveAll or (TIdStrings.Icmp(LName, 'health') = 0) then
  begin
    LPlayer.FillHealth;
    if not LGiveAll then
      Exit;
  end;

  if LGiveAll or (TIdStrings.Icmp(LName, 'weapons') = 0) then
  begin
    LPlayer.Inventory.SetWeapons((1 shl D3_MAX_WEAPONS) - 1);
    // CacheWeapons only loads media
    if not LGiveAll then
      Exit;
  end;

  if LGiveAll or (TIdStrings.Icmp(LName, 'ammo') = 0) then
  begin
    for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
      LPlayer.Inventory.SetAmmoCount(LIndex,
        LPlayer.Inventory.MaxAmmoForAmmoClass(LPlayer.Inventory.AmmoName(LIndex)));
    if not LGiveAll then
      Exit;
  end;

  if LGiveAll or (TIdStrings.Icmp(LName, 'armor') = 0) then
  begin
    LPlayer.FillArmor;
    if not LGiveAll then
      Exit;
  end;

  if (TIdStrings.Icmp(LName, 'berserk') = 0) or (TIdStrings.Icmp(LName, 'invis') = 0) then
  begin
    AGame.Printf(AnsiString(Format(SNotPorted, [string(LName)])));
    Exit;
  end;

  if TIdStrings.Icmp(LName, 'pda') = 0 then
  begin
    LPlayer.GivePda(AArgs.Argv(2), nil);
    Exit;
  end;

  if TIdStrings.Icmp(LName, 'video') = 0 then
  begin
    LPlayer.GiveVideo(AArgs.Argv(2), nil);
    Exit;
  end;

  if (not LGiveAll) and not LPlayer.Give(AArgs.Argv(1), AArgs.Argv(2)) then
    AGame.Printf(SUnknownItem);
end;

end.
