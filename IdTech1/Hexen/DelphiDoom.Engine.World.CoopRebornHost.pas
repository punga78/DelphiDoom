{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the reborn of a player in Hexen            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.CoopRebornHost;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Thinkers.CoopReborn.Intf;

type
  /// <summary>
  ///   Hexen for G_DoReborn: the players, the saved hub position and the starting points of the
  ///   current hub position (RebornPosition of g_game, given as a pointer)
  /// </summary>
  TCoopRebornHost = class(TInterfacedObject, ICoopRebornHost)
  strict private
    FRebornPosition: PInteger;
    FConsolePlayer: PInteger;
  public
    /// <summary>The links to RebornPosition and to consoleplayer of g_game; they cannot be nil</summary>
    constructor Create(const ARebornPosition, AConsolePlayer: PInteger);

    /// <summary>Tells whether a saved hub position exists in the reborn slot of the Hexen save system</summary>
    function RebornSlotAvailable: Boolean;
    /// <summary>Requests the reload of the hub position (single reborn) when True, otherwise a new game</summary>
    procedure RequestGameAction(const ALoadHubPosition: Boolean);
    /// <summary>
    ///   Clears the player link of the old body of the player so the corpse no longer belongs to a player
    /// </summary>
    procedure DetachCorpse(const APlayer: Integer);
    /// <summary>Respawns the player at a deathmatch start through G_DeathMatchSpawnPlayer</summary>
    procedure SpawnDeathMatch(const APlayer: Integer);
    /// <summary>
    ///   Tells whether the player can be spawned at the given start of the current hub position, with the telefrag
    ///   check of G_CheckSpot
    /// </summary>
    function CheckSpot(const APlayer, AIndex: Integer): Boolean;
    /// <summary>Spawns the player at the given start of the current hub position</summary>
    procedure Spawn(const AIndex: Integer);
    /// <summary>Changes the thing type of the given start of the current hub position</summary>
    procedure SetSpotType(const AIndex, AType: Integer);
    /// <summary>Returns the key bit mask held by the player</summary>
    function Keys(const APlayer: Integer): Integer;
    /// <summary>Sets the key bit mask held by the player</summary>
    procedure SetKeys(const APlayer, AKeys: Integer);
    /// <summary>Returns the bit mask of the fourth-weapon pieces collected by the player</summary>
    function Pieces(const APlayer: Integer): Integer;
    /// <summary>Sets the bit mask of the fourth-weapon pieces collected by the player</summary>
    procedure SetPieces(const APlayer, APieces: Integer);
    /// <summary>Returns the number of weapon types of Hexen (NUMWEAPONS)</summary>
    function WeaponCount: Integer;
    /// <summary>Tells whether the player owns the given weapon</summary>
    function WeaponOwned(const APlayer, AWeapon: Integer): Boolean;
    /// <summary>Marks the given weapon as owned by the player</summary>
    procedure GiveWeapon(const APlayer, AWeapon: Integer);
    /// <summary>Sets both mana types of the player (blue and green) to the given amount</summary>
    procedure SetMana(const APlayer, AAmount: Integer);
    /// <summary>Sets the weapon the player will switch to</summary>
    procedure SetPendingWeapon(const APlayer, AWeapon: Integer);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Thinkers.SpawnSpot,
  DelphiDoom.Engine.World.PlayerRespawnHost,
  m_fixed,
  doomdef,
  doomdata,
  d_event,
  g_game,
  p_mobj,
  p_setup,
  sv_save;

{ TCoopRebornHost }

constructor TCoopRebornHost.Create(const ARebornPosition, AConsolePlayer: PInteger);
begin
  inherited Create;
  if not Assigned(ARebornPosition) then
    raise EArgumentNilException.Create('ARebornPosition');
  if not Assigned(AConsolePlayer) then
    raise EArgumentNilException.Create('AConsolePlayer');
  FRebornPosition := ARebornPosition;
  FConsolePlayer := AConsolePlayer;
end;

function TCoopRebornHost.RebornSlotAvailable: Boolean;
begin
  Result := THexenSaveRoutines.SV_RebornSlotAvailable;
end;

procedure TCoopRebornHost.RequestGameAction(const ALoadHubPosition: Boolean);
begin
  if ALoadHubPosition then
    TGameSession.GameAction := ga_singlereborn
  else
    TGameSession.GameAction := ga_newgame;
end;

procedure TCoopRebornHost.DetachCorpse(const APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo.player := nil;
end;

procedure TCoopRebornHost.SpawnDeathMatch(const APlayer: Integer);
begin
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayer);
end;

function TCoopRebornHost.CheckSpot(const APlayer, AIndex: Integer): Boolean;
var
  LThing: Pmapthing_t;
begin
  // G_CheckSpot of g_game
  LThing := @TSetupBaseRoutines.playerstarts[FRebornPosition^, AIndex];
  Result := TSpawnSpot.Check(TPlayerRespawnHost.Create(FConsolePlayer), APlayer,
    LThing.x * FRACUNIT, LThing.y * FRACUNIT, LThing.angle);
end;

procedure TCoopRebornHost.Spawn(const AIndex: Integer);
begin
  TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.playerstarts[FRebornPosition^, AIndex], @TSetupBaseRoutines.uplayerstarts[FRebornPosition^, AIndex]);
end;

procedure TCoopRebornHost.SetSpotType(const AIndex, AType: Integer);
begin
  TSetupBaseRoutines.playerstarts[FRebornPosition^, AIndex]._type := AType;
end;

function TCoopRebornHost.Keys(const APlayer: Integer): Integer;
begin
  Result := TGameSession.Players[APlayer].keys;
end;

procedure TCoopRebornHost.SetKeys(const APlayer, AKeys: Integer);
begin
  TGameSession.Players[APlayer].keys := AKeys;
end;

function TCoopRebornHost.Pieces(const APlayer: Integer): Integer;
begin
  Result := TGameSession.Players[APlayer].pieces;
end;

procedure TCoopRebornHost.SetPieces(const APlayer, APieces: Integer);
begin
  TGameSession.Players[APlayer].pieces := APieces;
end;

function TCoopRebornHost.WeaponCount: Integer;
begin
  Result := Ord(NUMWEAPONS);
end;

function TCoopRebornHost.WeaponOwned(const APlayer, AWeapon: Integer): Boolean;
begin
  Result := TGameSession.Players[APlayer].weaponowned[AWeapon];
end;

procedure TCoopRebornHost.GiveWeapon(const APlayer, AWeapon: Integer);
begin
  TGameSession.Players[APlayer].weaponowned[AWeapon] := True;
end;

procedure TCoopRebornHost.SetMana(const APlayer, AAmount: Integer);
begin
  TGameSession.Players[APlayer].mana[Ord(MANA_1)] := AAmount;
  TGameSession.Players[APlayer].mana[Ord(MANA_2)] := AAmount;
end;

procedure TCoopRebornHost.SetPendingWeapon(const APlayer, AWeapon: Integer);
begin
  TGameSession.Players[APlayer].pendingweapon := weapontype_t(AWeapon);
end;

end.
