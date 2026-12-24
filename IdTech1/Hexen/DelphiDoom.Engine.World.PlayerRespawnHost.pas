{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the respawn of a player in Hexen           }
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
  DelphiDoom.Thinkers.PlayerRespawn.Intf,
  DelphiDoom.Thinkers.SpawnSpot;

type
  /// <summary>
  ///   Hexen for G_DeathMatchSpawnPlayer and G_CheckSpot: the players, the starting
  ///   points and the objects of the engine
  /// </summary>
  /// <remarks>
  ///   Hexen keeps its own G_DoReborn (it carries keys and weapons over), so only the deathmatch
  ///   respawn uses this host: ReloadLevel, DetachCorpse and the player start spots are not supported.
  ///   The fallback of a deathmatch respawn passes the row playernum of the 2D table playerstarts (its first
  ///   column): a defect of the old code, kept
  /// </remarks>
  TPlayerRespawnHost = class(TInterfacedObject, IPlayerRespawnHost, ISpawnSpotHost)
  strict private
    FConsolePlayer: PInteger;
  public
    /// <summary>The link to consoleplayer of g_game; it cannot be nil</summary>
    constructor Create(const AConsolePlayer: PInteger);

    // IPlayerRespawnHost
    /// <summary>
    ///   Not supported: raises ENotSupportedException because Hexen keeps its own G_DoReborn outside the class
    /// </summary>
    procedure ReloadLevel;
    /// <summary>
    ///   Not supported: raises ENotSupportedException because Hexen keeps its own G_DoReborn outside the class
    /// </summary>
    procedure DetachCorpse(const APlayer: Integer);
    /// <summary>
    ///   Tells whether the player fits on the given deathmatch start (telefrag test); player starts are not supported
    ///   and raise an exception
    /// </summary>
    function CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
      const AIndex: Integer): Boolean;
    /// <summary>Spawns the player at the given player start or deathmatch start of the map</summary>
    procedure Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
    /// <summary>
    ///   Changes the thing type of a deathmatch start; player starts are not supported and raise an exception
    /// </summary>
    procedure SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
    /// <summary>Returns the number of deathmatch starts loaded from the map</summary>
    function DeathMatchSpotCount: Integer;
    /// <summary>Returns the next number of the engine random generator (P_Random) for the choice of the spot</summary>
    function NextRandom: Integer;
    /// <summary>Stops the game with the error that fewer than 4 deathmatch starts exist</summary>
    procedure TooFewDeathMatchSpots(const ACount: Integer);

    // ISpawnSpotHost
    /// <summary>Tells whether the player currently has a mobj in the world</summary>
    function PlayerHasBody(const APlayer: Integer): Boolean;
    /// <summary>Returns the x position of the player mobj</summary>
    function PlayerBodyX(const APlayer: Integer): Integer;
    /// <summary>Returns the y position of the player mobj</summary>
    function PlayerBodyY(const APlayer: Integer): Integer;
    /// <summary>Clears MF2_PASSMOBJ on the player mobj so that the position test sees other things as solid</summary>
    procedure BeginPositionTest(const APlayer: Integer);
    /// <summary>Restores MF2_PASSMOBJ on the player mobj after the position test</summary>
    procedure EndPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Returns the floor height at the point, or the ceiling of the mid-sector when the player start is flagged to be
    ///   on it
    /// </summary>
    function SpotHeight(const APlayer, AX, AY: Integer): Integer;
    /// <summary>Tells whether the player mobj can stand at the given point, with P_CheckPosition</summary>
    function PositionFree(const APlayer, AX, AY: Integer): Boolean;
    /// <summary>
    ///   Hands the current player mobj to the world list of player corpses before the player is respawned
    /// </summary>
    procedure FlushCorpse(const APlayer: Integer);
    /// <summary>
    ///   Spawns the teleport fog 20 units in front of the spot and plays the teleport sound, except on the first frame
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
  udmf_telept,
  r_defs,
  r_main,
  s_sound,
  sounddata;

const
  SReloadLevelGDoRebornOfHexenIsNotInTheClass = 'ReloadLevel: G_DoReborn of Hexen is not in the class';
  SDetachCorpseGDoRebornOfHexenIsNotInTheClass = 'DetachCorpse: G_DoReborn of Hexen is not in the class';
  SCheckSpotThePlayerStartsOfHexenAreNotInTheClass = 'CheckSpot: the player starts of Hexen are not in the class';
  SSetSpotTypeThePlayerStartsOfHexenAreNotInTheClass = 'SetSpotType: the player starts of Hexen are not in the class';

{ TPlayerRespawnHost }

constructor TPlayerRespawnHost.Create(const AConsolePlayer: PInteger);
begin
  inherited Create;
  if not Assigned(AConsolePlayer) then
    raise EArgumentNilException.Create('AConsolePlayer');
  FConsolePlayer := AConsolePlayer;
end;

procedure TPlayerRespawnHost.ReloadLevel;
begin
  raise ENotSupportedException.Create(SReloadLevelGDoRebornOfHexenIsNotInTheClass);
end;

procedure TPlayerRespawnHost.DetachCorpse(const APlayer: Integer);
begin
  raise ENotSupportedException.Create(SDetachCorpseGDoRebornOfHexenIsNotInTheClass);
end;

function TPlayerRespawnHost.CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
  const AIndex: Integer): Boolean;
var
  LThing: Pmapthing_t;
begin
  if AKind = pskPlayerStart then
    raise ENotSupportedException.Create(SCheckSpotThePlayerStartsOfHexenAreNotInTheClass);
  LThing := @TSetupBaseRoutines.deathmatchstarts[AIndex];
  Result := TSpawnSpot.Check(Self, APlayer, LThing.x * FRACUNIT, LThing.y * FRACUNIT, LThing.angle);
end;

procedure TPlayerRespawnHost.Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
begin
  if AKind = pskPlayerStart then
    TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.playerstarts[AIndex], @TSetupBaseRoutines.uplayerstarts[AIndex])
  else
    TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.deathmatchstarts[AIndex], @TSetupBaseRoutines.udeathmatchstarts[AIndex]);
end;

procedure TPlayerRespawnHost.SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
begin
  if AKind = pskPlayerStart then
    raise ENotSupportedException.Create(SSetSpotTypeThePlayerStartsOfHexenAreNotInTheClass);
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
  I_Error('G_DeathMatchSpawnPlayer(): Only %d deathmatch spots, 4 required', [ACount]);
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
  TGameSession.Players[APlayer].mo.flags2 := TGameSession.Players[APlayer].mo.flags2 and not MF2_PASSMOBJ;
end;

procedure TPlayerRespawnHost.EndPositionTest(const APlayer: Integer);
begin
  TGameSession.Players[APlayer].mo.flags2 := TGameSession.Players[APlayer].mo.flags2 or MF2_PASSMOBJ;
end;

function TPlayerRespawnHost.SpotHeight(const APlayer, AX, AY: Integer): Integer;
var
  LSubsector: Psubsector_t;
begin
  // JVAL: 3d floors
  LSubsector := TRendererMain.R_PointInSubsector(AX, AY);
  Result := LSubsector.sector.floorheight;
  if LSubsector.sector.midsec >= 0 then
    if TGameSession.Players[APlayer].mo.spawnpoint.options and MTF_ONMIDSECTOR <> 0 then
      Result := TSetupBaseRoutines.sectors[LSubsector.sector.midsec].ceilingheight;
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
    AHeight + TELEFOGHEIGHT, Ord(MT_TFOG));

  if TGameSession.Players[FConsolePlayer^].viewz <> 1 then
    TSoundRoutines.S_StartSound(LFog, Ord(SFX_TELEPORT));  // don't start sound on first frame
end;

end.
