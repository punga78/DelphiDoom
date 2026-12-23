{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the respawn of a player in Doom            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerRespawnHost;

{$I Doom32.inc}

interface

uses
  d_event,
  DelphiDoom.Thinkers.PlayerRespawn.Intf,
  DelphiDoom.Thinkers.SpawnSpot;

type
  /// <summary>G_PlayingEngineVersion of g_game: the unit cannot use g_game, so the function is given</summary>
  TPlayingEngineVersion = function: Integer;

  /// <summary>The pointer to gameaction of g_game</summary>
  PGameAction = ^gameaction_t;

  /// <summary>
  ///   Doom (and Radix and Speed, which take its code) for G_DoReborn, G_DeathMatchSpawnPlayer and
  ///   G_CheckSpot: the players, the starting points and the objects of the engine
  /// </summary>
  /// <remarks>
  ///   Doom passes the extra data of the deathmatch starts (udeathmatchstarts) also with the player
  ///   starts; the old code did so and it is kept
  /// </remarks>
  TPlayerRespawnHost = class(TInterfacedObject, IPlayerRespawnHost, ISpawnSpotHost)
  strict private
    FConsolePlayer: PInteger;
    FGameAction: PGameAction;
    FEngineVersion: TPlayingEngineVersion;
  public
    /// <summary>The links to what g_game owns; none can be nil</summary>
    constructor Create(const AConsolePlayer: PInteger; const AGameAction: PGameAction;
      const AEngineVersion: TPlayingEngineVersion);

    // IPlayerRespawnHost
    /// <summary>
    ///   Asks the game to reload the current level (sets the game action to ga_loadlevel), used when a single player
    ///   respawns.
    /// </summary>
    procedure ReloadLevel;
    /// <summary>
    ///   Cuts the link between the dead body of a player and the player record, so the body becomes an ordinary corpse.
    /// </summary>
    procedure DetachCorpse(const APlayer: Integer);
    /// <summary>
    ///   Tells whether a player can be spawned at the given player start or deathmatch start (checks the spot for
    ///   blocking things through the shared spawn-spot test).
    /// </summary>
    function CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
      const AIndex: Integer): Boolean;
    /// <summary>
    ///   Spawns the player at the given player start or deathmatch start with P_SpawnPlayer, passing the extra data of
    ///   the deathmatch starts.
    /// </summary>
    procedure Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
    /// <summary>
    ///   Rewrites the thing type of a start (used by the respawn code to mark the player start it picked).
    /// </summary>
    procedure SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
    /// <summary>Returns how many deathmatch starts the map has.</summary>
    function DeathMatchSpotCount: Integer;
    /// <summary>
    ///   Returns the next number of the play simulation random generator (P_Random), used to pick a deathmatch start.
    /// </summary>
    function NextRandom: Integer;
    /// <summary>Warns that the map has fewer than the four deathmatch starts required.</summary>
    procedure TooFewDeathMatchSpots(const ACount: Integer);

    // ISpawnSpotHost
    /// <summary>Tells whether the player still has a map object (body) in the level.</summary>
    function PlayerHasBody(const APlayer: Integer): Boolean;
    /// <summary>Returns the X coordinate (fixed point) of the body of the player.</summary>
    function PlayerBodyX(const APlayer: Integer): Integer;
    /// <summary>Returns the Y coordinate (fixed point) of the body of the player.</summary>
    function PlayerBodyY(const APlayer: Integer): Integer;
    /// <summary>
    ///   Prepares the body for a position test by clearing the pass-through-monsters flag (MF2_EX_PASSMO), so that the
    ///   check sees monsters as solid.
    /// </summary>
    procedure BeginPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Ends the position test, putting back the pass-through-monsters flag when the playing engine version is later
    ///   than 1.20.
    /// </summary>
    procedure EndPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Returns the floor height at the spot, or the ceiling height of the mid sector when the player spawnpoint is
    ///   flagged to stand on it.
    /// </summary>
    function SpotHeight(const APlayer, AX, AY: Integer): Integer;
    /// <summary>Tells whether the body of the player fits at the given position (P_CheckPosition).</summary>
    function PositionFree(const APlayer, AX, AY: Integer): Boolean;
    /// <summary>Queues the old body of the player to be removed from the level (AddPlayerCorpse).</summary>
    procedure FlushCorpse(const APlayer: Integer);
    /// <summary>
    ///   Spawns the teleport fog 20 units in front of the spot at the given fine angle and, unless it is the first
    ///   frame, plays the teleport sound.
    /// </summary>
    procedure SpawnFog(const AX, AY, AHeight, AFineAngle: Integer);
  end;

implementation

uses
  g_game,
  System.SysUtils,
  m_fixed,
  tables,
  doomdef,
  doomdata,
  info_h,
  i_system,
  m_rnd,
  p_setup,
  p_tick,
  p_mobj_h,
  p_mobj,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  r_defs,
  s_sound,
  sounddata;

{ TPlayerRespawnHost }

constructor TPlayerRespawnHost.Create(const AConsolePlayer: PInteger;
  const AGameAction: PGameAction; const AEngineVersion: TPlayingEngineVersion);
begin
  inherited Create;
  if not Assigned(AConsolePlayer) then
    raise EArgumentNilException.Create('AConsolePlayer');
  if not Assigned(AGameAction) then
    raise EArgumentNilException.Create('AGameAction');
  if not Assigned(AEngineVersion) then
    raise EArgumentNilException.Create('AEngineVersion');
  FConsolePlayer := AConsolePlayer;
  FGameAction := AGameAction;
  FEngineVersion := AEngineVersion;
end;

procedure TPlayerRespawnHost.ReloadLevel;
begin
  FGameAction^ := ga_loadlevel;
end;

procedure TPlayerRespawnHost.DetachCorpse(const APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo.player := nil;
end;

function TPlayerRespawnHost.CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
  const AIndex: Integer): Boolean;
var
  LThing: Pmapthing_t;
begin
  if AKind = pskPlayerStart then
    LThing := @TSetupBaseRoutines.playerstarts[AIndex]
  else
    LThing := @TSetupBaseRoutines.deathmatchstarts[AIndex];
  Result := TSpawnSpot.Check(Self, APlayer, LThing.x * FRACUNIT, LThing.y * FRACUNIT, LThing.angle);
end;

procedure TPlayerRespawnHost.Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
begin
  if AKind = pskPlayerStart then
    TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.playerstarts[AIndex], @TSetupBaseRoutines.udeathmatchstarts[AIndex])
  else
    TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.deathmatchstarts[AIndex], @TSetupBaseRoutines.udeathmatchstarts[AIndex]);
end;

procedure TPlayerRespawnHost.SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
begin
  if AKind = pskPlayerStart then
    TSetupBaseRoutines.playerstarts[AIndex]._type := AType
  else
    TSetupBaseRoutines.deathmatchstarts[AIndex]._type := AType;
end;

function TPlayerRespawnHost.DeathMatchSpotCount: Integer;
begin
  Result := TSetupBaseRoutines.deathmatch_p; // JVAL - deathmatchstarts;
end;

function TPlayerRespawnHost.NextRandom: Integer;
begin
  Result := TEngineRandomRoutines.P_Random;
end;

procedure TPlayerRespawnHost.TooFewDeathMatchSpots(const ACount: Integer);
begin
  I_Warning('G_DeathMatchSpawnPlayer(): Only %d deathmatch spots, 4 required', [ACount]);
end;

function TPlayerRespawnHost.PlayerHasBody(const APlayer: Integer): Boolean;
begin
  Result := Assigned(TGameSession.Players[APlayer].mo);
end;

function TPlayerRespawnHost.PlayerBodyX(const APlayer: Integer): Integer;
begin
  Result := TGameSession.Players[APlayer].mo.x;
end;

function TPlayerRespawnHost.PlayerBodyY(const APlayer: Integer): Integer;
begin
  Result := TGameSession.Players[APlayer].mo.y;
end;

procedure TPlayerRespawnHost.BeginPositionTest(const APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo.flags2_ex := TGameSession.Players[APlayer].mo.flags2_ex and not MF2_EX_PASSMOBJ;
end;

procedure TPlayerRespawnHost.EndPositionTest(const APlayer: Integer);
begin
  if FEngineVersion > VERSION120 then
    TGameSession.Players[APlayer].mo.flags2_ex := TGameSession.Players[APlayer].mo.flags2_ex or MF2_EX_PASSMOBJ;
end;

function TPlayerRespawnHost.SpotHeight(const APlayer, AX, AY: Integer): Integer;
var
  LSector: Psector_t;
begin
  // JVAL: 3d floors
  LSector := TMapRoutines.P_PointInSector(AX, AY);
  Result := LSector.floorheight;
  if LSector.midsec >= 0 then
    if TGameSession.Players[APlayer].mo.spawnpoint.options and MTF_ONMIDSECTOR <> 0 then
      Result := TSetupBaseRoutines.sectors[LSector.midsec].ceilingheight;
end;

function TPlayerRespawnHost.PositionFree(const APlayer, AX, AY: Integer): Boolean;
begin
  Result := TMapBaseRoutines.P_CheckPosition(TGameSession.Players[APlayer].mo, AX, AY);
end;

procedure TPlayerRespawnHost.FlushCorpse(const APlayer: Integer);
begin
  TTickRoutines.P_World.AddPlayerCorpse(TGameSession.Players[APlayer].mo);
end;

procedure TPlayerRespawnHost.SpawnFog(const AX, AY, AHeight, AFineAngle: Integer);
var
  LFog: Pmobj_t;
begin
  LFog := TMobjBaseRoutines.P_SpawnMobj(AX + 20 * TEngineTableRoutines.finecosine[AFineAngle], AY + 20 * TEngineTableRoutines.finesine[AFineAngle],
    AHeight, Ord(MT_TFOG));

  if TGameSession.Players[FConsolePlayer^].viewz <> 1 then
    TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));  // don't start sound on first frame
end;

end.
