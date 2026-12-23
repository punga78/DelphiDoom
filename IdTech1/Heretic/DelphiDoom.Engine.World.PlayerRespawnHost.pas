{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the respawn of a player in Heretic         }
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
  /// <summary>The pointer to gameaction of g_game</summary>
  PGameAction = ^gameaction_t;

  /// <summary>
  ///   Heretic for G_DoReborn, G_DeathMatchSpawnPlayer and G_CheckSpot: the players, the starting
  ///   points and the objects of the engine
  /// </summary>
  /// <remarks>
  ///   Heretic passes the extra data of the deathmatch starts (udeathmatchstarts) also with the
  ///   player starts, and stops with an error when the level has too few deathmatch spots
  /// </remarks>
  TPlayerRespawnHost = class(TInterfacedObject, IPlayerRespawnHost, ISpawnSpotHost)
  strict private
    FConsolePlayer: PInteger;
    FGameAction: PGameAction;
  public
    /// <summary>The links to what g_game owns; none can be nil</summary>
    constructor Create(const AConsolePlayer: PInteger; const AGameAction: PGameAction);

    // IPlayerRespawnHost
    /// <summary>Requests a full level reload by setting the game action to ga_loadlevel.</summary>
    procedure ReloadLevel;
    /// <summary>Unlinks the player's old body from the player structure so it becomes a normal corpse.</summary>
    procedure DetachCorpse(const APlayer: Integer);
    /// <summary>
    ///   Tests whether the player can spawn at the given player start or deathmatch start, using the thing position and
    ///   angle.
    /// </summary>
    function CheckSpot(const APlayer: Integer; const AKind: TPlayerSpotKind;
      const AIndex: Integer): Boolean;
    /// <summary>Spawns the player at the given player start or deathmatch start.</summary>
    procedure Spawn(const AKind: TPlayerSpotKind; const AIndex: Integer);
    /// <summary>Sets the thing type of the given player start or deathmatch start.</summary>
    procedure SetSpotType(const AKind: TPlayerSpotKind; const AIndex, AType: Integer);
    /// <summary>Returns how many deathmatch starts were loaded for the level.</summary>
    function DeathMatchSpotCount: Integer;
    /// <summary>Returns the next value of the game's random number generator.</summary>
    function NextRandom: Integer;
    /// <summary>Aborts with an engine error saying that at least four deathmatch spots are required.</summary>
    procedure TooFewDeathMatchSpots(const ACount: Integer);

    // ISpawnSpotHost
    /// <summary>Tells whether the player currently has a map object.</summary>
    function PlayerHasBody(const APlayer: Integer): Boolean;
    /// <summary>Returns the X coordinate of the player's body.</summary>
    function PlayerBodyX(const APlayer: Integer): Integer;
    /// <summary>Returns the Y coordinate of the player's body.</summary>
    function PlayerBodyY(const APlayer: Integer): Integer;
    /// <summary>Clears MF2_PASSMOBJ on the player's body so spot checks treat other things as blocking.</summary>
    procedure BeginPositionTest(const APlayer: Integer);
    /// <summary>Restores MF2_PASSMOBJ on the player's body after a spot check.</summary>
    procedure EndPositionTest(const APlayer: Integer);
    /// <summary>
    ///   Returns the floor height at the spot, or the ceiling of the middle sector when the player spawn is flagged for
    ///   it.
    /// </summary>
    function SpotHeight(const APlayer, AX, AY: Integer): Integer;
    /// <summary>Tells whether the player's body can occupy the given position without being blocked.</summary>
    function PositionFree(const APlayer, AX, AY: Integer): Boolean;
    /// <summary>Hands the player's old body to the world's player corpse queue so it can be recycled.</summary>
    procedure FlushCorpse(const APlayer: Integer);
    /// <summary>
    ///   Spawns teleport fog 20 units in front of the spot and plays the teleport sound, except on the first frame.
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
  const AGameAction: PGameAction);
begin
  inherited Create;
  if not Assigned(AConsolePlayer) then
    raise EArgumentNilException.Create('AConsolePlayer');
  if not Assigned(AGameAction) then
    raise EArgumentNilException.Create('AGameAction');
  FConsolePlayer := AConsolePlayer;
  FGameAction := AGameAction;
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
    TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));  // don't start sound on first frame
end;

end.
