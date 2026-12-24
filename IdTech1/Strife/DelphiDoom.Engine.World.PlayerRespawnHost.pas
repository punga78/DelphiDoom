{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the respawn of a player in Strife          }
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
  /// <summary>G_NeedsCompatibilityMode of g_game: the unit cannot use g_game, so the function is given</summary>
  TNeedsCompatibilityMode = function: Boolean;

  /// <summary>What Strife does before the level is loaded again (G_LoadPath of the map)</summary>
  TBeforeReload = procedure;

  /// <summary>The pointer to gameaction of g_game</summary>
  PGameAction = ^gameaction_t;

  /// <summary>
  ///   Strife for G_DoReborn, G_DeathMatchSpawnPlayer and G_CheckSpot: the players, the starting
  ///   points and the objects of the engine
  /// </summary>
  /// <remarks>
  ///   Strife passes the extra data of the player starts (uplayerstarts) with the player starts,
  ///   keeps no PASSMOBJ flag, and loads the path of the hub before it reloads the level
  /// </remarks>
  TPlayerRespawnHost = class(TInterfacedObject, IPlayerRespawnHost, ISpawnSpotHost)
  strict private
    FConsolePlayer: PInteger;
    FGameAction: PGameAction;
    FNeedsCompatibilityMode: TNeedsCompatibilityMode;
    FBeforeReload: TBeforeReload;
  public
    /// <summary>The links to what g_game owns; only ABeforeReload may be nil (the hosts that never reload)</summary>
    constructor Create(const AConsolePlayer: PInteger; const AGameAction: PGameAction;
      const ANeedsCompatibilityMode: TNeedsCompatibilityMode; const ABeforeReload: TBeforeReload);

    // IPlayerRespawnHost
    /// <summary>
    ///   Runs the optional before-reload callback (Strife loads the hub path first) and sets the game action to reload
    ///   the level.
    /// </summary>
    procedure ReloadLevel;
    /// <summary>
    ///   Unlinks the player's old body from the player so the corpse becomes an ordinary mobj before respawning.
    /// </summary>
    procedure DetachCorpse(const APlayer: Integer);
    /// <summary>
    ///   Tests whether a player start or deathmatch start is free for the player, using the start's map coordinates and
    ///   angle.
    /// </summary>
    function CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
      const AIndex: Integer): Boolean;
    /// <summary>
    ///   Spawns the player at the given player start or deathmatch start, passing the extra UDMF start data as Strife
    ///   does.
    /// </summary>
    procedure Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
    /// <summary>
    ///   Overwrites the thing type of a player start or deathmatch start (used to mark a start as taken).
    /// </summary>
    procedure SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
    /// <summary>Returns the number of deathmatch starts loaded for the level.</summary>
    function DeathMatchSpotCount: Integer;
    /// <summary>Returns the next value of the engine's synchronized random generator (P_Random).</summary>
    function NextRandom: Integer;
    /// <summary>Stops the game with an error because fewer than four deathmatch starts exist.</summary>
    procedure TooFewDeathMatchSpots(const ACount: Integer);

    // ISpawnSpotHost
    /// <summary>Tells whether the player currently has a mobj body.</summary>
    function PlayerHasBody(const APlayer: Integer): Boolean;
    /// <summary>Returns the x coordinate of the player's body.</summary>
    function PlayerBodyX(const APlayer: Integer): Integer;
    /// <summary>Returns the y coordinate of the player's body.</summary>
    function PlayerBodyY(const APlayer: Integer): Integer;
    /// <summary>
    ///   Hook before testing a spot with the player's body; Strife does not change the body flags, so it does nothing.
    /// </summary>
    procedure BeginPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Hook after testing a spot with the player's body; Strife does not change the body flags, so it does nothing.
    /// </summary>
    procedure EndPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Returns the floor height at the point, or the ceiling of the middle sector (3D floor) when the player's body
    ///   was spawned on it.
    /// </summary>
    function SpotHeight(const APlayer, AX, AY: Integer): Integer;
    /// <summary>Tells whether the player's body can stand at the point, using the engine's position check.</summary>
    function PositionFree(const APlayer, AX, AY: Integer): Boolean;
    /// <summary>Adds the player's body to the player corpse queue, unless compatibility mode is needed.</summary>
    procedure FlushCorpse(const APlayer: Integer);
    /// <summary>
    ///   Spawns a teleport fog 20 units ahead of the spot at the given angle and plays the teleport sound unless it is
    ///   the first frame.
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
  r_defs,
  r_main,
  s_sound,
  sounddata;

{ TPlayerRespawnHost }

constructor TPlayerRespawnHost.Create(const AConsolePlayer: PInteger;
  const AGameAction: PGameAction; const ANeedsCompatibilityMode: TNeedsCompatibilityMode;
  const ABeforeReload: TBeforeReload);
begin
  inherited Create;
  if not Assigned(AConsolePlayer) then
    raise EArgumentNilException.Create('AConsolePlayer');
  if not Assigned(AGameAction) then
    raise EArgumentNilException.Create('AGameAction');
  FConsolePlayer := AConsolePlayer;
  if not Assigned(ANeedsCompatibilityMode) then
    raise EArgumentNilException.Create('ANeedsCompatibilityMode');
  FGameAction := AGameAction;
  FNeedsCompatibilityMode := ANeedsCompatibilityMode;
  FBeforeReload := ABeforeReload;
end;

procedure TPlayerRespawnHost.ReloadLevel;
begin
  if Assigned(FBeforeReload) then
    FBeforeReload;
  FGameAction^ := ga_loadlevel;
end;

procedure TPlayerRespawnHost.DetachCorpse(const APlayer: Integer);
begin
  if Assigned(TGameSession.Players[APlayer].mo) then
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
    TMobjBaseRoutines.P_SpawnPlayer(@TSetupBaseRoutines.playerstarts[AIndex], @TSetupBaseRoutines.uplayerstarts[AIndex])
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
  I_Error('G_DeathMatchSpawnPlayer(): Only %d deathmatch spots, at least 4 required', [ACount]);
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
  // Strife does not touch the flags of the body
end;

procedure TPlayerRespawnHost.EndPositionTest(const APlayer: Integer);
begin
  // Strife does not touch the flags of the body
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
  if not FNeedsCompatibilityMode then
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
