{******************************************************************************}
{                                                                              }
{  DelphiDoom: Heretic - the player record after a death (G_PlayerReborn)      }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Heretic.PlayerReborn;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_player;

type
  /// <summary>
  ///   What the engine decides outside of the record of the player in Heretic: the option to keep
  ///   the cheats, the health and the ammo limits, and the globals of the status bar and of the
  ///   inventory that the console player resets
  /// </summary>
  THereticPlayerRebornSettings = record
    /// <summary>The cheats survive the rebirth (keepcheatsinplayerreborn, but not while a demo is prepared)</summary>
    KeepCheats: Boolean;
    /// <summary>The health of a new player (the spawnhealth of MT_PLAYER)</summary>
    SpawnHealth: Integer;
    /// <summary>The ammo limits to copy in the record (maxammo)</summary>
    MaxAmmo: array[0..Ord(NUMAMMO) - 1] of Integer;
    /// <summary>The player is the one of the console: the status bar and the inventory cursors are reset</summary>
    IsConsolePlayer: Boolean;
    /// <summary>SB_state; can be nil when IsConsolePlayer is False</summary>
    StatusBarState: PInteger;
    /// <summary>inv_ptr; can be nil when IsConsolePlayer is False</summary>
    InventoryPointer: PInteger;
    /// <summary>curpos; can be nil when IsConsolePlayer is False</summary>
    InventoryCursor: PInteger;
  end;

  /// <summary>
  ///   Heretic for G_PlayerReborn: clears the record of a player, gives the staff and the gold wand,
  ///   keeping the frags and the counters of the level
  /// </summary>
  /// <remarks>
  ///   The class works on the record and on the pointers it is given; the globals are read by the caller
  /// </remarks>
  THereticPlayerReborn = class
  strict private
    FSettings: THereticPlayerRebornSettings;
  public
    /// <summary>Takes the settings that the caller read from the engine</summary>
    constructor Create(const ASettings: THereticPlayerRebornSettings);

    /// <summary>Clears the record and sets the state of a player who is born again; the record cannot be nil</summary>
    procedure Reborn(const APlayer: Pplayer_t);
  end;

implementation

uses
  System.SysUtils;

const
  /// <summary>The ammo of the gold wand at the start</summary>
  InitialGoldWandAmmo = 50;

{ THereticPlayerReborn }

constructor THereticPlayerReborn.Create(const ASettings: THereticPlayerRebornSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

procedure THereticPlayerReborn.Reborn(const APlayer: Pplayer_t);
var
  LIndex: Integer;
  LFrags: array[0..MAXPLAYERS - 1] of Integer;
  LKillCount: Integer;
  LItemCount: Integer;
  LSecretCount: Integer;
  LCheats: Integer;
begin
  if not Assigned(APlayer) then
    raise EArgumentNilException.Create('APlayer');

  Move(APlayer.frags, LFrags, SizeOf(LFrags));
  LKillCount := APlayer.killcount;
  LItemCount := APlayer.itemcount;
  LSecretCount := APlayer.secretcount;

  // JVAL: added option to keep cheats
  if FSettings.KeepCheats then
  begin
    LCheats := APlayer.cheats;
    FillChar(APlayer^, SizeOf(player_t), 0);
    APlayer.cheats := LCheats;
  end
  else
    FillChar(APlayer^, SizeOf(player_t), 0);

  Move(LFrags, APlayer.frags, SizeOf(LFrags));
  APlayer.killcount := LKillCount;
  APlayer.itemcount := LItemCount;
  APlayer.secretcount := LSecretCount;

  APlayer.usedown := True;
  APlayer.attackdown := True;  // don't do anything immediately
  APlayer.playerstate := PST_LIVE;
  APlayer.health := FSettings.SpawnHealth;

  // Initial weapons
  APlayer.readyweapon := wp_goldwand;
  APlayer.pendingweapon := wp_goldwand;
  APlayer.weaponowned[Ord(wp_staff)] := 1;
  APlayer.weaponowned[Ord(wp_goldwand)] := 1;
  APlayer.ammo[Ord(am_goldwand)] := InitialGoldWandAmmo;

  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    APlayer.maxammo[LIndex] := FSettings.MaxAmmo[LIndex];

  if FSettings.IsConsolePlayer then
  begin
    FSettings.StatusBarState^ := -1; // refresh the status bar
    FSettings.InventoryPointer^ := 0; // reset the inventory pointer
    FSettings.InventoryCursor^ := 0;
  end;
end;

end.
