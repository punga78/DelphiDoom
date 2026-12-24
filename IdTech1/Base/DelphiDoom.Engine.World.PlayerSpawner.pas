{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a player is spawned on the level (P_SpawnPlayer)       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerSpawner;

{$I Doom32.inc}

interface

uses
  doomdata,
  p_mobj_h,
  p_udmf;

type
  /// <summary>
  ///   P_SpawnPlayer for Doom, Heretic and Strife (issue #185, step 2c-3): the three copies were
  ///   one routine; what a game does differently is in TMobjGameRules of the game
  ///   (PlayerTranslation, ResetBreath, FinishPlayerSpawn). Hexen spawns its players with the
  ///   class and the colors of its own and keeps its method: its project does not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TMobjPlayerSpawner = class sealed
  public
    /// <summary>
    ///   Called when a player is spawned on the level. Most of the player structure stays
    ///   unchanged between levels. Gives nil when the player is not in the game
    /// </summary>
    class function Spawn(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  d_player,
  doomdef,
  tables,
  m_fixed,
  info_h,
  r_defs,
  p_setup,
  r_main,
  p_playertrace,
  p_local,
  p_tick,
  p_pspr,
  g_game,
  p_mobj,
  DelphiDoom.Engine.World.MapRules,
  DelphiDoom.Engine.World.MobjRules;

class function TMobjPlayerSpawner.Spawn(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
var
  LP: Pplayer_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LPlnum: integer;
  LSs: Psector_t;
begin
  // not playing?
  if not TGameSession.PlayerInGame[AMthing._type - 1] then
  begin
    result := nil;
    exit;
  end;

  LPlnum := AMthing._type - 1;
  LP := @TGameSession.Players[LPlnum];

  if LP.playerstate = PST_REBORN then
    TGameRoutines.G_PlayerReborn(LPlnum);

  if Assigned(AUthing) then
  begin
    LX := AUthing.x;
    LY := AUthing.y;
    if AUthing.extraflags and UDMF_TF_HASZ <> 0 then
      LZ := AUthing.z
    else
      LZ := ONFLOORZ;
  end
  else
  begin
    LX := AMthing.x * FRACUNIT;
    LY := AMthing.y * FRACUNIT;
    LZ := ONFLOORZ;
  end;

  // JVAL: 20191209 - 3d floors - Fixed Player spawned in 3d floor
  LSs := TMapGameRules.PointInSector(LX, LY);
  if LSs.midsec >= 0 then
    if AMthing.options and MTF_ONMIDSECTOR <> 0 then
      LZ := TSetupBaseRoutines.sectors[LSs.midsec].ceilingheight;

  result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER), @AMthing);

  // set color translations for player sprites
  if AMthing._type > 1 then
    result.flags := result.flags or TMobjGameRules.PlayerTranslation(LPlnum);

  if result.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    result.angle := ANG1 * AMthing.angle
  else
    result.angle := ANG45 * (AMthing.angle div 45);
  result.player := LP;
  result.health := LP.health;
  result.customparams := nil; // JVAL: Should keep the old params!

  LP.mo := result;
  LP.playerstate := PST_LIVE;
  LP.refire := 0;
  LP._message := '';
  LP.damagecount := 0;
  LP.bonuscount := 0;
  LP.extralight := 0;
  LP.fixedcolormap := 0;
  LP.viewheight := PVIEWHEIGHT;
  // JVAL: 20211117 - Reset extra player fields when spawning player
  TMobjGameRules.ResetBreath(LP);
  LP.laddertics := 0;
  LP.slopetics := 0;
  LP.teleporttics := 0;
  LP.nextoof := 0;
  LP.quakeintensity := 0;
  LP.quaketics := 0;
  LP.oldcrouch := 0;
  LP.lastongroundtime := 0;
  LP.lastautocrouchtime := 0;
  LP.crouchheight := 0;
  LP.plinetarget := nil;
  LP.pcrosstic := TTickState.LevelTime;
  // JVAL: 20211224 - Clear player history
  TPlayerTraceRoutines.P_ClearPlayerHistory(LP);
  LP.nextfire := 0;

  // JVAL: 20220123 - Gravity & Health from UDMF
  if Assigned(AUthing) then
  begin
    if AUthing.extraflags and UDMF_TF_HASGRAVITY <> 0 then
    begin
      if AUthing.gravity < 0.0 then
        LP.mo.gravity := -Round(AUthing.gravity * FRACUNIT)
      else
        LP.mo.gravity := Round(LP.mo.gravity * AUthing.gravity);
    end;
    if AUthing.extraflags and UDMF_TF_HASHEALTH <> 0 then
    begin
      if AUthing.health < 0.0 then
      begin
        LP.health := -Round(AUthing.health);
        LP.mo.health := LP.health;
      end
      else
      begin
        LP.health := Round(LP.health * AUthing.health);
        LP.mo.health := LP.health;
      end
    end;
    LP.mo.tid := AUthing.id;
  end;

  // setup gun psprite
  TPspriteRoutines.P_SetupPsprites(LP);

  TMobjGameRules.FinishPlayerSpawn(LP, LPlnum);
end;

end.