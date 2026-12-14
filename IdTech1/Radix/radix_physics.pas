//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Radix: the physics of Rad-X. The rules are the classes
//  DelphiDoom.Radix.Physics.* of IdTech1\Radix. Two parts:
//   - what runs from the thinkers of the level: a craft that hits a floor or
//     a ceiling, or lands (RX_PlaneHitFloor and the penalty of P_HitFloor of
//     Rad-X): sound, smoke, count of the hits of the debriefing; the missiles
//     that explode when they stand still (P_VelocityHandler of Rad-X,
//     A_IdleExplode);
//   - what the movement code of the engine asks for through
//     DelphiDoom.Engine.World.PhysicsExtension (the version of IdTech1\Radix\): a
//     craft that is blocked by a wall (RX_PlayerHitsWall) and the touch damage
//     of two things that overlap (RX_ThingTouched, PIT_CheckThing of Rad-X).
//  What is not hooked yet (the bounces, the force fields of the sectors, the
//  move in steps...) is listed in IdTech1\Radix\CLAUDE.md.
//
//------------------------------------------------------------------------------

unit radix_physics;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Radix.Physics.Impact,
  r_defs,
  d_player,
  m_fixed,
  p_mobj_h;

var
  // The part of radixwallhits of each craft that comes from the hits against floors and ceilings and
  // from the landings of this level (tics): for the log of the debriefing
  radiximpacttics: array[0..3] of integer;

//==============================================================================
//
// RX_PhysicsReset
// A level starts
//
//==============================================================================
procedure RX_PhysicsReset;

//==============================================================================
//
// RX_PilotImpacts
// To call at every tic for a living craft, after the engine has moved it
//
//==============================================================================
procedure RX_PilotImpacts(const APnum: integer; const AP: Pplayer_t);

//==============================================================================
//
// RX_IdleExplodeTick
// To call at every tic: the missiles that A_IdleExplode has marked explode
// when they are slow enough
//
//==============================================================================
procedure RX_IdleExplodeTick;

//==============================================================================
//
// RX_PlayerHitsWall
// The move of a craft was blocked by a wall and the engine has slid it along it
// (PIT_CheckLine and P_XYMovement of Rad-X: RX_PlaneHitWall): a hit for the
// score, the sound and, one time out of two, a puff of smoke. The place that
// was tried is tryx, tryy
//
//==============================================================================
procedure RX_PlayerHitsWall(const AP: Pplayer_t; const ATryx, ATryy: fixed_t);

//==============================================================================
//
// RX_ThingTouched
// A thing that moves (toucher) overlaps another one: the touch damage of each
// of the two (PIT_CheckThing of Rad-X), with the other as the inflictor
//
//==============================================================================
procedure RX_ThingTouched(const AThing, AToucher: Pmobj_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixPhysicsRoutines = class sealed
  strict private
    class procedure RX_ImpactSound(const APnum: integer; const APmo: Pmobj_t; const AImpact: TRadixImpact); static;
    class procedure RX_InitSmokeIds; static;
    class procedure RX_SpawnHitSmoke(const APmo: Pmobj_t; const AVelx, AVely: fixed_t; const ADir: integer;
      const ANum_hit_smokes: integer); static;
    class function RX_PlainFloor(const APmo: Pmobj_t): boolean; static;
    class function RX_InRadixSector(const ASec: Psector_t): boolean; static;
    class procedure RX_TouchDamageOf(const ATarget, AToucher: Pmobj_t); static;

  public
    /// <summary>A level starts</summary>
    class procedure RX_PhysicsReset; static;

    /// <summary>To call at every tic for a living craft, after the engine has moved it</summary>
    class procedure RX_PilotImpacts(const APnum: integer; const AP: Pplayer_t); static;

    /// <summary>
    ///   To call at every tic: the missiles that A_IdleExplode has marked explode
    ///   when they are slow enough
    /// </summary>
    class procedure RX_IdleExplodeTick; static;

    /// <summary>
    ///   The move of a craft was blocked by a wall and the engine has slid it along it
    ///   (PIT_CheckLine and P_XYMovement of Rad-X: RX_PlaneHitWall): a hit for the
    ///   score, the sound and, one time out of two, a puff of smoke. The place that
    ///   was tried is tryx, tryy
    /// </summary>
    class procedure RX_PlayerHitsWall(const AP: Pplayer_t; const ATryx, ATryy: fixed_t); static;

    /// <summary>
    ///   A thing that moves (toucher) overlaps another one: the touch damage of each
    ///   of the two (PIT_CheckThing of Rad-X), with the other as the inflictor
    /// </summary>
    class procedure RX_ThingTouched(const AThing, AToucher: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  d_think,
  doomdef,
  g_game,
  info_common,
  m_rnd,
  tables,
  p_local,
  p_maputl,
  p_mobj,
  p_inter,
  p_params,
  p_setup,
  p_slopes,
  p_tick,
  r_data,
  r_main,
  s_sound,
  radix_codepointers,
  radix_logic,
  radix_map_extra,
  radix_pickups,
  radix_pilot,
  radix_pilotsound,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.Physics.Contact,
  DelphiDoom.Radix.Physics.Damage,
  DelphiDoom.Radix.Physics.Movement;

const
  SND_SCRAPE = 'SndScrape';
  SND_PLANEHIT = 'SndPlaneHit';
  // a sound whose length is not known is asked again after a second
  UNKNOWNDURATIONTICS = TICRATE;

type
  // where a craft was at the end of the tic before
  pilotimpact_t = record  // stile-ok: S06 historic name of the record
    mo: Pmobj_t;
    x, y, z: fixed_t;
    planehittics: integer; // JVAL: 20200505 - For plane hit (sound duration)
  end;

  idlemissile_t = record  // stile-ok: S06 historic name of the record
    key: LongWord;
    x, y, z: fixed_t;
  end;
  idlemissile_tArray = array of idlemissile_t;

var
  pilotimpacts: array[0..MAXPLAYERS - 1] of pilotimpact_t;
  impactorigins: array[0..MAXPLAYERS - 1] of degenmobj_t;
  id_hitsmoke1: integer = -2;
  id_hitsmoke2: integer = -2;
  snd_scrape_id: integer = -2;
  snd_planehit_id: integer = -2;
  idlemissiles: idlemissile_tArray;
  numidlemissiles: integer = 0;
  previdlemissiles: idlemissile_tArray;
  numprevidlemissiles: integer = 0;

procedure RX_PhysicsReset;
begin
  TRadixPhysicsRoutines.RX_PhysicsReset;
end;

procedure RX_PilotImpacts(const APnum: integer; const AP: Pplayer_t);
begin
  TRadixPhysicsRoutines.RX_PilotImpacts(APnum, AP);
end;

procedure RX_IdleExplodeTick;
begin
  TRadixPhysicsRoutines.RX_IdleExplodeTick;
end;

procedure RX_PlayerHitsWall(const AP: Pplayer_t; const ATryx, ATryy: fixed_t);
begin
  TRadixPhysicsRoutines.RX_PlayerHitsWall(AP, ATryx, ATryy);
end;

procedure RX_ThingTouched(const AThing, AToucher: Pmobj_t);
begin
  TRadixPhysicsRoutines.RX_ThingTouched(AThing, AToucher);
end;

//==============================================================================
//
// RX_PhysicsReset
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_PhysicsReset;
begin
  TDelphiRoutines.ZeroMemory(@pilotimpacts, SizeOf(pilotimpacts));
  TDelphiRoutines.ZeroMemory(@radiximpacttics, SizeOf(radiximpacttics));
  numidlemissiles := 0;
  numprevidlemissiles := 0;
end;

//==============================================================================
//
// RX_ImpactSound
// The place of the sound follows the craft (no thing of the map is added, as
// the sound of the engine of radix_pilotsound)
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_ImpactSound(const APnum: integer; const APmo: Pmobj_t; const AImpact: TRadixImpact);
var
  LSndid: integer;
  LDuration: integer;
begin
  if snd_scrape_id = -2 then
  begin
    snd_scrape_id := RX_PilotSoundIndex(SND_SCRAPE);
    snd_planehit_id := RX_PilotSoundIndex(SND_PLANEHIT);
  end;

  if AImpact.Sound = TRadixImpactSound.PlaneHit then
    LSndid := snd_planehit_id
  else
    LSndid := snd_scrape_id;

  if (AImpact.Sound <> TRadixImpactSound.None) and (LSndid >= 0) then
  begin
    impactorigins[APnum].x := APmo.x;
    impactorigins[APnum].y := APmo.y;
    impactorigins[APnum].z := APmo.z;
    TSoundRoutines.S_StartSound(@impactorigins[APnum], RX_SoundName(LSndid));
  end;

  if AImpact.StartsSoundTimer then
  begin
    LDuration := RX_SoundDuration(LSndid);
    if LDuration <= 0 then
      LDuration := UNKNOWNDURATIONTICS;
    pilotimpacts[APnum].planehittics := LDuration;
  end;
end;

//==============================================================================
//
// RX_InitSmokeIds
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_InitSmokeIds;
begin
  if id_hitsmoke1 = -2 then
  begin
    id_hitsmoke1 := Info_GetMobjNumForName('MT_RADIXDRONEHITWALLSMOKE1');
    id_hitsmoke2 := Info_GetMobjNumForName('MT_RADIXDRONEHITWALLSMOKE2');
  end;
end;

//==============================================================================
//
// RX_SpawnHitSmoke
// _spawn_burner_smoke_floor of RX_PlaneHitFloor: a ring of smoke around the
// craft, on the floor (dir < 0) or under the ceiling
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_SpawnHitSmoke(const APmo: Pmobj_t; const AVelx, AVely: fixed_t; const ADir: integer;
  const ANum_hit_smokes: integer);
var
  LIndex: integer;
  LAn, LAn1: angle_t;
  LDist: fixed_t;
  LX, LY, LZ: fixed_t;
  LMomz: fixed_t;
  LPsec, LSec: Psector_t;
  LMo: Pmobj_t;
  LRnd: integer;
begin
  RX_InitSmokeIds;
  if (id_hitsmoke1 < 0) or (id_hitsmoke2 < 0) or (ANum_hit_smokes <= 0) then
    exit;

  LAn := APmo.angle;
  LAn1 := 0;
  LPsec := Psubsector_t(APmo.subsector).sector;
  for LIndex := 0 to ANum_hit_smokes - 1 do
  begin
    // one random number for each statement: the order must not depend on the compiler
    LRnd := TEngineRandomRoutines.Sys_Random;
    LDist := APmo.radius + LRnd * 1024;
    LX := APmo.x + TEngineFixedRoutines.FixedMul(LDist, finecosine[LAn shr ANGLETOFINESHIFT]);
    LY := APmo.y + TEngineFixedRoutines.FixedMul(LDist, finesine[LAn shr ANGLETOFINESHIFT]);
    LSec := TRendererMain.R_PointInSubsector(LX, LY).sector;
    if LSec = LPsec then
    begin
      LRnd := TEngineRandomRoutines.Sys_Random;
      if ADir < 0 then
      begin
        LZ := TSlopeRoutines.P_FloorHeight(LSec, LX, LY) + 4 * FRACUNIT;
        LMomz := FRACUNIT div 2 + LRnd * 64;
      end
      else
      begin
        LZ := TSlopeRoutines.P_CeilingHeight(LSec, LX, LY) - 4 * FRACUNIT;
        LMomz := -FRACUNIT div 2 - LRnd * 64;
      end;
      if TEngineRandomRoutines.Sys_Random < 128 then
        LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, id_hitsmoke1)
      else
        LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, id_hitsmoke2);
      LRnd := TEngineRandomRoutines.Sys_Random;
      LDist := LRnd * 64;
      LMo.momx := AVelx + TEngineFixedRoutines.FixedMul(LDist, finecosine[LAn1 shr ANGLETOFINESHIFT]);
      LMo.momy := AVely + TEngineFixedRoutines.FixedMul(LDist, finesine[LAn1 shr ANGLETOFINESHIFT]);
      LMo.momz := LMomz;
    end;
    LAn1 := LAn1 + ANGLE_MAX div LongWord(ANum_hit_smokes);
    LAn := LAn + ANGLE_MAX div LongWord(ANum_hit_smokes);
  end;
end;

//==============================================================================
//
// RX_PlainFloor
// The tests of P_HitFloor before its penalty: the floor under the craft is the
// one of its sector
//
//==============================================================================
class function TRadixPhysicsRoutines.RX_PlainFloor(const APmo: Pmobj_t): boolean;
var
  LSs: Psubsector_t;
begin
  result := false;
  if APmo.flags2_ex and MF2_EX_NOHITFLOOR <> 0 then
    exit;
  if G_NeedsCompatibilityMode then
    exit;
  LSs := APmo.subsector;
  if LSs.flags and SSF_BRIDGE <> 0 then
    exit;
  if APmo.floorz <> LSs.sector.floorheight then
    exit;
  result := LSs.sector.heightsec = -1;
end;

//==============================================================================
//
// RX_InRadixSector
// The sector comes from RADIX.DAT (RSF_RADIXSECTOR): the hits make the sound of
// scraping there
//
//==============================================================================
class function TRadixPhysicsRoutines.RX_InRadixSector(const ASec: Psector_t): boolean;
var
  LSecid: integer;
begin
  LSecid := RX_SectorIndex(ASec);
  result := (LSecid >= 0) and (LSecid < Length(radixsectorinfo)) and
    (radixsectorinfo[LSecid].Flags and RSF_RADIXSECTOR <> 0);
end;

//==============================================================================
//
// RX_PilotImpacts
// Rad-X called RX_PlaneHitFloor at the start of P_MobjThinker of the craft,
// with the height it had moved in the tic before; here the thinker of the
// pilots runs after the craft has moved: the numbers are the same
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_PilotImpacts(const APnum: integer; const AP: Pplayer_t);
var
  LLast: ^pilotimpact_t;
  LPmo: Pmobj_t;
  LSec: Psector_t;
  LVelx, LVely, LVelz: fixed_t;
  LOnfloor, LOnceiling: boolean;
  LRadixsector: boolean;
  LImpact: TRadixImpact;
  LPenalty: integer;
begin
  LLast := @pilotimpacts[APnum];
  LPmo := AP.mo;

  if LLast.mo <> LPmo then
  begin
    // a new body
    LLast.mo := LPmo;
    LLast.planehittics := 0;
  end
  else
  begin
    LLast.planehittics := TRadixCraftImpactRules.CountDown(LLast.planehittics);
    LVelx := LPmo.x - LLast.x;
    LVely := LPmo.y - LLast.y;
    LVelz := LPmo.z - LLast.z;
    LOnfloor := LPmo.z <= LPmo.floorz;
    LOnceiling := LPmo.z + LPmo.height >= LPmo.ceilingz;
    LSec := Psubsector_t(LPmo.subsector).sector;

    // JVAL: 20200428 - inc wall count to use in score
    LPenalty := TRadixCraftImpactRules.LandingPenalty(LLast.z > LPmo.floorz, LOnfloor, RX_PlainFloor(LPmo));

    LRadixsector := RX_InRadixSector(LSec);
    LImpact := TRadixCraftImpactRules.PlaneHit(LLast.planehittics,
      LOnfloor, TMobjBaseRoutines.P_GetThingFloorType(LPmo) = FLOOR_SOLID,
      LOnceiling, flats[LSec.ceilingpic].terraintype = FLOOR_SOLID,
      false, LRadixsector, LVelz);
    if LImpact.Hit then
    begin
      RX_ImpactSound(APnum, LPmo, LImpact);
      LPenalty := LPenalty + LImpact.Penalty;
      if LOnfloor and (TMobjBaseRoutines.P_GetThingFloorType(LPmo) = FLOOR_SOLID) then
        RX_SpawnHitSmoke(LPmo, LVelx, LVely, -1, LImpact.Smokes)
      else
        RX_SpawnHitSmoke(LPmo, LVelx, LVely, 1, LImpact.Smokes);
    end;
    inc(radixwallhits[APnum], LPenalty);
    inc(radiximpacttics[APnum], LPenalty);
  end;

  LLast.x := LPmo.x;
  LLast.y := LPmo.y;
  LLast.z := LPmo.z;
end;

//==============================================================================
//
// RX_IdleExplodeTick
// P_VelocityHandler of Rad-X. The speed of a missile is how far it has really
// moved in the last tic; a missile that is seen for the first time is left
// alone (MF_JUSTAPPEARED of Rad-X)
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_IdleExplodeTick;
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
  LIndex: integer;
  LIdlespeed: fixed_t;
  LVelocity: fixed_t;
  LTmp: idlemissile_tArray;
begin
  numidlemissiles := 0;
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if LMo.flags and MF_MISSILE <> 0 then
      begin
        LIdlespeed := TMobjParamRoutines.P_GetMobjCustomParamValue(LMo, S_PARAM_IDLEEXPLODESPEED);
        if LIdlespeed > 0 then
        begin
          if numidlemissiles >= Length(idlemissiles) then
            SetLength(idlemissiles, numidlemissiles + 64);
          idlemissiles[numidlemissiles].key := LMo.key;
          idlemissiles[numidlemissiles].x := LMo.x;
          idlemissiles[numidlemissiles].y := LMo.y;
          idlemissiles[numidlemissiles].z := LMo.z;
          inc(numidlemissiles);

          for LIndex := 0 to numprevidlemissiles - 1 do
            if previdlemissiles[LIndex].key = LMo.key then
            begin
              LVelocity := TRadixMovementRules.ApproximateDistance(
                TRadixMovementRules.ApproximateDistance(LMo.x - previdlemissiles[LIndex].x, LMo.y - previdlemissiles[LIndex].y),
                LMo.z - previdlemissiles[LIndex].z);
              case TRadixMovementRules.IdleAction(LVelocity, LIdlespeed, LMo.info.speed) of
                TRadixIdleAction.Explode:
                  begin
                    // Explode in very low speeds
                    TMobjParamRoutines.P_SetMobjCustomParam(LMo, S_PARAM_IDLEEXPLODESPEED, 0);
                    dec(numidlemissiles);
                    TMobjBaseRoutines.P_ExplodeMissile(LMo);
                  end;
                TRadixIdleAction.Accelerate:
                  begin
                    // Accelerate in low (but not very low) speeds
                    LMo.momx := TRadixMovementRules.Accelerate(LMo.momx);
                    LMo.momy := TRadixMovementRules.Accelerate(LMo.momy);
                    LMo.momz := TRadixMovementRules.Accelerate(LMo.momz);
                  end;
              end;
              break;
            end;
        end;
      end;
    end;
    LThink := LThink.next;
  end;

  LTmp := previdlemissiles;
  previdlemissiles := idlemissiles;
  idlemissiles := LTmp;
  numprevidlemissiles := numidlemissiles;
  numidlemissiles := 0;
end;

//==============================================================================
//
// RX_PlayerHitsWall
// RX_PlaneHitWall of Rad-X: one hit for the score; the sound when the one before
// has ended; one time out of two a puff of smoke between the craft and the place
// that was tried, with the speed the craft had in the tic before. A random
// number for each statement: the order must not depend on the compiler
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_PlayerHitsWall(const AP: Pplayer_t; const ATryx, ATryy: fixed_t);
var
  LPnum: integer;
  LPmo: Pmobj_t;
  LLast: ^pilotimpact_t;
  LImpact: TRadixImpact;
  LGate: integer;
  LKind: integer;
  LHeightrnd: integer;
  LFirst, LSecond: integer;
  LSmokeid: integer;
  LVelx, LVely, LVelz: fixed_t;
  LMo: Pmobj_t;
begin
  LPnum := TDelphiRoutines.pDiff(AP, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]));
  if (LPnum < 0) or (LPnum >= MAXPLAYERS) then
    exit;
  LPmo := AP.mo;
  if not Assigned(LPmo) then
    exit;

  LLast := @pilotimpacts[LPnum];
  if LLast.mo <> LPmo then
  begin
    // a new body: where it is now is where it was
    LLast.mo := LPmo;
    LLast.x := LPmo.x;
    LLast.y := LPmo.y;
    LLast.z := LPmo.z;
    LLast.planehittics := 0;
  end;

  LGate := TEngineRandomRoutines.Sys_Random;
  LImpact := TRadixCraftImpactRules.WallHit(LLast.planehittics, false,
    RX_InRadixSector(Psubsector_t(LPmo.subsector).sector), LGate);
  inc(radixwallhits[LPnum], LImpact.Penalty);
  RX_ImpactSound(LPnum, LPmo, LImpact);

  if LImpact.Smokes <= 0 then
    exit;
  RX_InitSmokeIds;
  if (id_hitsmoke1 < 0) or (id_hitsmoke2 < 0) then
    exit;

  LKind := TEngineRandomRoutines.Sys_Random;
  if LKind < 128 then
    LSmokeid := id_hitsmoke1
  else
    LSmokeid := id_hitsmoke2;
  LHeightrnd := TEngineRandomRoutines.Sys_Random;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LPmo.x div 2 + ATryx div 2, LPmo.y div 2 + ATryy div 2,
    LPmo.z + (LPmo.height div 256 * LHeightrnd), LSmokeid);
  LVelx := LPmo.x - LLast.x;
  LVely := LPmo.y - LLast.y;
  LVelz := LPmo.z - LLast.z;
  LFirst := TEngineRandomRoutines.Sys_Random;
  LSecond := TEngineRandomRoutines.Sys_Random;
  LMo.momx := LVelx + (LFirst - LSecond) * 64;
  LFirst := TEngineRandomRoutines.Sys_Random;
  LSecond := TEngineRandomRoutines.Sys_Random;
  LMo.momy := LVely + (LFirst - LSecond) * 64;
  LFirst := TEngineRandomRoutines.Sys_Random;
  LSecond := TEngineRandomRoutines.Sys_Random;
  LMo.momz := LVelz + (LFirst - LSecond) * 64;
end;

//==============================================================================
//
// RX_TouchDamageOf
// The touch damage that a thing takes from the one that touches it
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_TouchDamageOf(const ATarget, AToucher: Pmobj_t);
var
  LDamage: integer;
begin
  LDamage := TRadixDamageRules.TouchDamage(ATarget.flags and MF_SHOOTABLE <> 0, ATarget.health,
    RX_ActorTouchDamage(ATarget._type), false, Assigned(AToucher.player));
  if LDamage > 0 then
    TInteractionRoutines.P_DamageMobj(ATarget, AToucher, AToucher.target, LDamage);
end;

//==============================================================================
//
// RX_ThingTouched
//
//==============================================================================
class procedure TRadixPhysicsRoutines.RX_ThingTouched(const AThing, AToucher: Pmobj_t);
begin
  RX_TouchDamageOf(AThing, AToucher);
  // the damage above may have killed the toucher
  if AToucher.health > 0 then
    RX_TouchDamageOf(AToucher, AThing);
end;

end.
