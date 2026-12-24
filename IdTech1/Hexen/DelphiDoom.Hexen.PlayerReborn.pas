{******************************************************************************}
{                                                                              }
{  DelphiDoom: Hexen - the player record after a death (G_PlayerReborn)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Hexen.PlayerReborn;

{$I Doom32.inc}

interface

uses
  doomdef,
  tables,
  d_player;

type
  /// <summary>
  ///   What the engine decides outside of the record of the player in Hexen: the option to keep
  ///   the cheats, the class of the player and the health of every class, and the globals of the
  ///   earthquake, of the inventory and of the view that the rebirth resets
  /// </summary>
  THexenPlayerRebornSettings = record
    /// <summary>The cheats survive the rebirth (keepcheatsinplayerreborn, but not while a demo is prepared)</summary>
    KeepCheats: Boolean;
    /// <summary>The class chosen for the player (PlayerClass[player])</summary>
    PlayerClass: pclass_t;
    /// <summary>The health of a new fighter (the spawnhealth of MT_PLAYER_FIGHTER)</summary>
    FighterHealth: Integer;
    /// <summary>The health of a new cleric (the spawnhealth of MT_PLAYER_CLERIC)</summary>
    ClericHealth: Integer;
    /// <summary>The health of a new mage (the spawnhealth of MT_PLAYER_MAGE)</summary>
    MageHealth: Integer;
    /// <summary>The health of a player of an unknown class (p_maxmorphhealth)</summary>
    MorphHealth: Integer;
    /// <summary>localQuakeHappening[player]: the earthquake of the player stops; cannot be nil</summary>
    QuakeHappening: PInteger;
    /// <summary>The player is the one of the console: the inventory cursors and the view offset are reset</summary>
    IsConsolePlayer: Boolean;
    /// <summary>inv_ptr; can be nil when IsConsolePlayer is False</summary>
    InventoryPointer: PInteger;
    /// <summary>curpos; can be nil when IsConsolePlayer is False</summary>
    InventoryCursor: PInteger;
    /// <summary>viewangleoffset; can be nil when IsConsolePlayer is False</summary>
    ViewAngleOffset: PCardinal;
  end;

  /// <summary>
  ///   Hexen for G_PlayerReborn: clears the record of a player and gives the first weapon of the class,
  ///   keeping the frags, the counters of the level and the world timer
  /// </summary>
  /// <remarks>
  ///   The class works on the record and on the pointers it is given; the globals are read by the caller
  /// </remarks>
  THexenPlayerReborn = class // stile-ok: S05 nome storico condiviso con il progetto originale
  strict private
    FSettings: THexenPlayerRebornSettings;
  public
    /// <summary>Takes the settings that the caller read from the engine</summary>
    constructor Create(const ASettings: THexenPlayerRebornSettings);

    /// <summary>Clears the record and sets the state of a player who is born again; the record cannot be nil</summary>
    procedure Reborn(const APlayer: Pplayer_t);
  end;

implementation

uses
  System.SysUtils;

{ THexenPlayerReborn }

constructor THexenPlayerReborn.Create(const ASettings: THexenPlayerRebornSettings);
begin
  inherited Create;
  if not Assigned(ASettings.QuakeHappening) then
    raise EArgumentNilException.Create('ASettings.QuakeHappening');
  FSettings := ASettings;
end;

procedure THexenPlayerReborn.Reborn(const APlayer: Pplayer_t);
var
  LFrags: array[0..MAXPLAYERS - 1] of Integer;
  LKillCount: Integer;
  LItemCount: Integer;
  LSecretCount: Integer;
  LWorldTimer: Integer;
  LCheats: Integer;
begin
  if not Assigned(APlayer) then
    raise EArgumentNilException.Create('APlayer');

  Move(APlayer.frags, LFrags, SizeOf(LFrags));
  LKillCount := APlayer.killcount;
  LItemCount := APlayer.itemcount;
  LSecretCount := APlayer.secretcount;
  LWorldTimer := APlayer.worldTimer;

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
  APlayer.worldTimer := LWorldTimer;
  APlayer._class := FSettings.PlayerClass;

  APlayer.usedown := True;
  APlayer.attackdown := True;  // don't do anything immediately
  APlayer.playerstate := PST_LIVE;

  case APlayer._class of
    PCLASS_FIGHTER: APlayer.health := FSettings.FighterHealth;
    PCLASS_CLERIC: APlayer.health := FSettings.ClericHealth;
    PCLASS_MAGE: APlayer.health := FSettings.MageHealth;
  else
    APlayer.health := FSettings.MorphHealth;
  end;

  // Initial weapons
  APlayer.readyweapon := WP_FIRST;
  APlayer.pendingweapon := WP_FIRST;
  APlayer.weaponowned[Ord(WP_FIRST)] := True;

  FSettings.QuakeHappening^ := 0;

  if FSettings.IsConsolePlayer then
  begin
    FSettings.InventoryPointer^ := 0; // reset the inventory pointer
    FSettings.InventoryCursor^ := 0;
    FSettings.ViewAngleOffset^ := 0;
  end;
end;

end.
