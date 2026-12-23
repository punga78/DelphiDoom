{******************************************************************************}
{                                                                              }
{  DelphiDoom: Strife - the player record after a death (G_PlayerReborn)       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Strife.PlayerReborn;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_player;

type
  /// <summary>
  ///   What the engine decides outside of the record of the player in Strife: the option to keep
  ///   the cheats, the health and the ammo limits, the value of an empty inventory slot and the
  ///   text of the mission objective
  /// </summary>
  TStrifePlayerRebornSettings = record
    /// <summary>The cheats survive the rebirth (keepcheatsinplayerreborn, but not while a demo is prepared)</summary>
    KeepCheats: Boolean;
    /// <summary>The health of a new player (the spawnhealth of MT_PLAYER)</summary>
    SpawnHealth: Integer;
    /// <summary>The ammo limits to copy in the record (maxammo)</summary>
    MaxAmmo: array[0..Ord(NUMAMMO) - 1] of Integer;
    /// <summary>The type that marks an empty slot of the inventory (nummobjtypes)</summary>
    EmptySlotType: Integer;
    /// <summary>The default objective ("Find help", already translated by the DEHACKED strings)</summary>
    DefaultObjective: string;
    /// <summary>mission_objective; cannot be nil</summary>
    MissionObjective: PString;
  end;

  /// <summary>
  ///   Strife for G_PlayerReborn: clears the record of a player, gives the fist, empties the inventory
  ///   and sets the default objective, keeping the frags, the kills and the allegiance
  /// </summary>
  /// <remarks>
  ///   The class works on the record and on the pointer it is given; the globals are read by the caller
  /// </remarks>
  TStrifePlayerReborn = class // stile-ok: S05 nome storico condiviso con il progetto originale
  strict private
    FSettings: TStrifePlayerRebornSettings;
  public
    /// <summary>Takes the settings that the caller read from the engine</summary>
    constructor Create(const ASettings: TStrifePlayerRebornSettings);

    /// <summary>Clears the record and sets the state of a player who is born again; the record cannot be nil</summary>
    procedure Reborn(const APlayer: Pplayer_t);
  end;

implementation

uses
  System.SysUtils;

{ TStrifePlayerReborn }

constructor TStrifePlayerReborn.Create(const ASettings: TStrifePlayerRebornSettings);
begin
  inherited Create;
  if not Assigned(ASettings.MissionObjective) then
    raise EArgumentNilException.Create('ASettings.MissionObjective');
  FSettings := ASettings;
end;

procedure TStrifePlayerReborn.Reborn(const APlayer: Pplayer_t);
var
  LIndex: Integer;
  LFrags: array[0..MAXPLAYERS - 1] of Integer;
  LKillCount: Integer;
  LAllegiance: Integer;
  LCheats: Integer;
begin
  if not Assigned(APlayer) then
    raise EArgumentNilException.Create('APlayer');

  Move(APlayer.frags, LFrags, SizeOf(LFrags));
  LKillCount := APlayer.killcount;
  LAllegiance := APlayer.allegiance;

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
  APlayer.allegiance := LAllegiance;

  APlayer.usedown := True;
  APlayer.attackdown := True;  // don't do anything immediately
  APlayer.inventorydown := True;
  APlayer.playerstate := PST_LIVE;
  APlayer.health := FSettings.SpawnHealth;
  APlayer.readyweapon := wp_fist;
  APlayer.pendingweapon := wp_fist;
  APlayer.weaponowned[Ord(wp_fist)] := True;
  APlayer.cheats := CF_AUTOHEALTH;
  APlayer.centerview := True;

  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    APlayer.maxammo[LIndex] := FSettings.MaxAmmo[LIndex];

  // [STRIFE] clear inventory
  for LIndex := 0 to NUMINVENTORY - 1 do
    APlayer.inventory[LIndex]._type := FSettings.EmptySlotType;

  // villsa [STRIFE]: Default objective
  FSettings.MissionObjective^ := FSettings.DefaultObjective;
end;

end.
