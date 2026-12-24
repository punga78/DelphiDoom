{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom - the player record after a death (G_PlayerReborn)         }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom.PlayerReborn;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_player;

type
  /// <summary>
  ///   What the engine decides outside of the record of the player: the option to keep the cheats,
  ///   the health and the ammo that Doom (and Radix and Speed, which take its code) gives at the start
  /// </summary>
  TDoomPlayerRebornSettings = record
    /// <summary>The cheats survive the rebirth (keepcheatsinplayerreborn, but not while a demo is prepared)</summary>
    KeepCheats: Boolean;
    /// <summary>The health of a new player (the spawnhealth of MT_PLAYER)</summary>
    SpawnHealth: Integer;
    /// <summary>The bullets of the pistol at the start (p_initialbullets)</summary>
    InitialBullets: Integer;
    /// <summary>The ammo limits to copy in the record (maxammo)</summary>
    MaxAmmo: array[0..Ord(NUMAMMO) - 1] of Integer;
  end;

  /// <summary>
  ///   Doom for G_PlayerReborn: clears the record of a player and gives the first weapons,
  ///   keeping the frags and the counters of the level
  /// </summary>
  /// <remarks>
  ///   The class works on the record it is given; the globals of the engine are read by the caller
  /// </remarks>
  TDoomPlayerReborn = class
  strict private
    FSettings: TDoomPlayerRebornSettings;
  public
    /// <summary>Takes the settings that the caller read from the engine</summary>
    constructor Create(const ASettings: TDoomPlayerRebornSettings);

    /// <summary>Clears the record and sets the state of a player who is born again; the record cannot be nil</summary>
    procedure Reborn(const APlayer: Pplayer_t);
  end;

implementation

uses
  System.SysUtils;

{ TDoomPlayerReborn }

constructor TDoomPlayerReborn.Create(const ASettings: TDoomPlayerRebornSettings);
begin
  inherited Create;
  FSettings := ASettings;
end;

procedure TDoomPlayerReborn.Reborn(const APlayer: Pplayer_t);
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
  APlayer.readyweapon := wp_pistol;
  APlayer.pendingweapon := wp_pistol;
  APlayer.weaponowned[Ord(wp_fist)] := 1;
  APlayer.weaponowned[Ord(wp_pistol)] := 1;
  APlayer.ammo[Ord(am_clip)] := FSettings.InitialBullets;

  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    APlayer.maxammo[LIndex] := FSettings.MaxAmmo[LIndex];
end;

end.
