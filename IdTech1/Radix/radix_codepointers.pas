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
//  Radix: the codepointers of the states that the engine of Doom does not have
//  and their registration (RX_RegisterActions). The ones of the weapons are in
//  radix_weapons; here are the ones of the actors: A_AmbientSound (radix_sounds
//  of Rad-X), the vertical fight (radix_vertical_fight) and the ones that Rad-X
//  added to p_common.
//
//  Rad-X added fields to mobj_t (bouncecnt, wallbouncefactor, idleexplodespeed)
//  and bits to flags3_ex (BOBING, CANSPAWNCHILDREN, NOSOUND, INACTIVE) that the
//  mobj_t of Doom does not have: where an action only wrote one of them, here it
//  writes a custom parameter of the mobj (they go into the savegames) and the
//  comment of the action says what the engine does not do with it yet.
//
//------------------------------------------------------------------------------

unit radix_codepointers;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

//==============================================================================
//
// RX_RegisterActions
// Adds the codepointers of Radix to the actions of the engine. To call after
// DEH_Init and before GAMEDEF and the ACTORDEF lumps are parsed
//
//==============================================================================
procedure RX_RegisterActions;

//==============================================================================
//
// RX_AmbientSound
// S_AmbientSound of Rad-X: a sound at a place of the map
//
//==============================================================================
function RX_AmbientSound(const AX, AY: fixed_t; const ASndname: string): Pmobj_t;

//==============================================================================
//
// RX_SpawnRadixBigExplosion
//
//==============================================================================
function RX_SpawnRadixBigExplosion(const AX, AY, AZ: fixed_t): Pmobj_t;

//==============================================================================
//
// A_AmbientSound(x, y, sound)
//
//==============================================================================
procedure A_AmbientSound(AActor: Pmobj_t);

//==============================================================================
//
// A_AmbientSoundFV(x, y, sound)
//
//==============================================================================
procedure A_AmbientSoundFV(AActor: Pmobj_t);

//==============================================================================
//
// A_VericalLookForPlayers(z1, z1, radius=128,[state=see])
//
//==============================================================================
procedure A_VericalLookForPlayers(AActor: Pmobj_t);

//==============================================================================
//
// A_VerticalMissileUp(missiletype: string, x, y, z, maxmomxy)
//
//==============================================================================
procedure A_VerticalMissileUp(AActor: Pmobj_t);

//==============================================================================
//
// A_VerticalMissileDown(missiletype: string, x, y, z, maxmomxy)
//
//==============================================================================
procedure A_VerticalMissileDown(AActor: Pmobj_t);

//==============================================================================
//
// A_SpawnChildEx
//
//==============================================================================
procedure A_SpawnChildEx(AActor: Pmobj_t);

//==============================================================================
//
// A_CanSpawnChildren
//
//==============================================================================
procedure A_CanSpawnChildren(AActor: Pmobj_t);

//==============================================================================
//
// A_NoCanSpawnChildren
//
//==============================================================================
procedure A_NoCanSpawnChildren(AActor: Pmobj_t);

//==============================================================================
//
// A_LimitBounceControl(numbounces: integer)
//
//==============================================================================
procedure A_LimitBounceControl(AActor: Pmobj_t);

//==============================================================================
//
// A_WallBounceFactor(factor: float)
//
//==============================================================================
procedure A_WallBounceFactor(AActor: Pmobj_t);

//==============================================================================
//
// A_NoBobing
//
//==============================================================================
procedure A_NoBobing(AActor: Pmobj_t);

//==============================================================================
//
// A_DropFarTarget(dist, propability)
//
//==============================================================================
procedure A_DropFarTarget(AActor: Pmobj_t);

//==============================================================================
//
// A_CheckPlayerAndExplode(mindist: float)
//
//==============================================================================
procedure A_CheckPlayerAndExplode(AActor: Pmobj_t);

//==============================================================================
//
// A_IdleExplode([minidlevelocity: float=1.0])
//
//==============================================================================
procedure A_IdleExplode(AActor: Pmobj_t);

//==============================================================================
//
// A_PlayerPain
//
//==============================================================================
procedure A_PlayerPain(AActor: Pmobj_t);

//==============================================================================
//
// A_PlayerFloorSlide(dist: float)
//
//==============================================================================
procedure A_PlayerFloorSlide(AActor: Pmobj_t);

//==============================================================================
//
// A_BarrelExplosion
//
//==============================================================================
procedure A_BarrelExplosion(AActor: Pmobj_t);

//==============================================================================
//
// A_DroneExplosion
//
//==============================================================================
procedure A_DroneExplosion(AActor: Pmobj_t);

const
  // the custom parameters of a mobj that stand for the fields of the mobj_t of Rad-X
  S_PARAM_BOUNCECNT = 'RADIXBOUNCECNT';
  S_PARAM_WALLBOUNCEFACTOR = 'RADIXWALLBOUNCEFACTOR';
  S_PARAM_IDLEEXPLODESPEED = 'RADIXIDLEEXPLODESPEED';
  S_PARAM_NOSPAWNCHILDREN = 'RADIXNOSPAWNCHILDREN';

var
  // gameplay option of Rad-X (g_gameplay.pas)
  g_bigbarrelexplosion: boolean = false;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixCodePointersRoutines = class sealed
  strict private
    class function P_PtInMap(const AX, AY, AZ: fixed_t; const AStep: fixed_t): boolean; static;
    class function PIT_CheckVerticalSight(AThing: Pmobj_t): boolean; static;
    class function P_FindVericalPlayerTarget(AVthing: Pmobj_t; const AZ1, AZ2: fixed_t; const ARadius: fixed_t): Pmobj_t; static;
    class procedure P_VerticalMissile(AActor: Pmobj_t; const ADirection: integer); static;
    class procedure RX_ShortenExplosion(const AMo: Pmobj_t); static;

  public
    /// <summary>
    ///   Adds the codepointers of Radix to the actions of the engine. To call after
    ///   DEH_Init and before GAMEDEF and the ACTORDEF lumps are parsed
    /// </summary>
    class procedure RX_RegisterActions; static;

    /// <summary>S_AmbientSound of Rad-X: a sound at a place of the map</summary>
    class function RX_AmbientSound(const AX, AY: fixed_t; const ASndname: string): Pmobj_t; static;

    /// <summary>Spawns the big explosion of Radix around an actor</summary>
    class function RX_SpawnRadixBigExplosion(const AX, AY, AZ: fixed_t): Pmobj_t; static;

    /// <summary>A_AmbientSound(x, y, sound)</summary>
    class procedure A_AmbientSound(AActor: Pmobj_t); static;

    /// <summary>A_AmbientSoundFV(x, y, sound)</summary>
    class procedure A_AmbientSoundFV(AActor: Pmobj_t); static;

    /// <summary>A_VericalLookForPlayers(z1, z1, radius=128,[state=see])</summary>
    class procedure A_VericalLookForPlayers(AActor: Pmobj_t); static;

    /// <summary>A_VerticalMissileUp(missiletype: string, x, y, z, maxmomxy)</summary>
    class procedure A_VerticalMissileUp(AActor: Pmobj_t); static;

    /// <summary>A_VerticalMissileDown(missiletype: string, x, y, z, maxmomxy)</summary>
    class procedure A_VerticalMissileDown(AActor: Pmobj_t); static;

    /// <summary>
    ///   In Rad-X an actor spawned children while it had MF3_EX_CANSPAWNCHILDREN (a
    ///   flag of its definition) and A_NoCanSpawnChildren took it away. The flag does
    ///   not exist here: every actor can, until A_NoCanSpawnChildren says no.
    ///   Missing: the child does not get the actor as master (A_SpawnItemEx of the
    ///   engine does not return what it spawned) unless its flags ask for it
    /// </summary>
    class procedure A_SpawnChildEx(AActor: Pmobj_t); static;

    /// <summary>State action: lets the actor spawn children</summary>
    class procedure A_CanSpawnChildren(AActor: Pmobj_t); static;

    /// <summary>State action: stops the actor from spawning children</summary>
    class procedure A_NoCanSpawnChildren(AActor: Pmobj_t); static;

    /// <summary>A_LimitBounceControl(numbounces: integer)</summary>
    class procedure A_LimitBounceControl(AActor: Pmobj_t); static;

    /// <summary>A_WallBounceFactor(factor: float)</summary>
    class procedure A_WallBounceFactor(AActor: Pmobj_t); static;

    /// <summary>
    ///   Missing: MF3_EX_BOBING (the bobbing of Rad-X that P_MobjThinker applied) is
    ///   not in the engine, so there is no bobbing to stop: the action does nothing
    /// </summary>
    class procedure A_NoBobing(AActor: Pmobj_t); static;

    /// <summary>A_DropFarTarget(dist, propability)</summary>
    class procedure A_DropFarTarget(AActor: Pmobj_t); static;

    /// <summary>A_CheckPlayerAndExplode(mindist: float)</summary>
    class procedure A_CheckPlayerAndExplode(AActor: Pmobj_t); static;

    /// <summary>A_IdleExplode([minidlevelocity: float=1.0])</summary>
    class procedure A_IdleExplode(AActor: Pmobj_t); static;

    /// <summary>Missing: MF3_EX_NOSOUND of Rad-X (the sound is always played)</summary>
    class procedure A_PlayerPain(AActor: Pmobj_t); static;

    /// <summary>A_PlayerFloorSlide(dist: float)</summary>
    class procedure A_PlayerFloorSlide(AActor: Pmobj_t); static;

    /// <summary>
    ///   Missing: MF3_EX_NOSOUND of Rad-X (the explosion that is added plays its own
    ///   sound too); velz of Rad-X (the z the barrel really moved) is momz here
    /// </summary>
    class procedure A_BarrelExplosion(AActor: Pmobj_t); static;

    /// <summary>Missing: MF3_EX_NOSOUND of Rad-X, as A_BarrelExplosion</summary>
    class procedure A_DroneExplosion(AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  d_player,
  deh_base,
  g_game,
  i_system,
  info,
  info_h,
  info_common,
  m_rnd,
  p_common,
  p_local,
  p_maputl,
  p_mobj,
  p_params,
  p_setup,
  p_sounds,
  r_defs,
  r_main,
  s_sound,
  sc_states,
  radix_playerstate,
  radix_weapons;

var
  m_ambient: integer = -1;

const
  STR_AMBIENTSOUND = 'AMBIENTSOUND';

procedure RX_RegisterActions;
begin
  TRadixCodePointersRoutines.RX_RegisterActions;
end;

function RX_AmbientSound(const AX, AY: fixed_t; const ASndname: string): Pmobj_t;
begin
  Result := TRadixCodePointersRoutines.RX_AmbientSound(AX, AY, ASndname);
end;

function RX_SpawnRadixBigExplosion(const AX, AY, AZ: fixed_t): Pmobj_t;
begin
  Result := TRadixCodePointersRoutines.RX_SpawnRadixBigExplosion(AX, AY, AZ);
end;

procedure A_AmbientSound(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_AmbientSound(AActor);
end;

procedure A_AmbientSoundFV(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_AmbientSoundFV(AActor);
end;

procedure A_VericalLookForPlayers(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_VericalLookForPlayers(AActor);
end;

procedure A_VerticalMissileUp(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_VerticalMissileUp(AActor);
end;

procedure A_VerticalMissileDown(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_VerticalMissileDown(AActor);
end;

procedure A_SpawnChildEx(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_SpawnChildEx(AActor);
end;

procedure A_CanSpawnChildren(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_CanSpawnChildren(AActor);
end;

procedure A_NoCanSpawnChildren(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_NoCanSpawnChildren(AActor);
end;

procedure A_LimitBounceControl(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_LimitBounceControl(AActor);
end;

procedure A_WallBounceFactor(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_WallBounceFactor(AActor);
end;

procedure A_NoBobing(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_NoBobing(AActor);
end;

procedure A_DropFarTarget(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_DropFarTarget(AActor);
end;

procedure A_CheckPlayerAndExplode(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_CheckPlayerAndExplode(AActor);
end;

procedure A_IdleExplode(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_IdleExplode(AActor);
end;

procedure A_PlayerPain(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_PlayerPain(AActor);
end;

procedure A_PlayerFloorSlide(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_PlayerFloorSlide(AActor);
end;

procedure A_BarrelExplosion(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_BarrelExplosion(AActor);
end;

procedure A_DroneExplosion(AActor: Pmobj_t);
begin
  TRadixCodePointersRoutines.A_DroneExplosion(AActor);
end;

//==============================================================================
//
// RX_AmbientSound
//
//==============================================================================
class function TRadixCodePointersRoutines.RX_AmbientSound(const AX, AY: fixed_t; const ASndname: string): Pmobj_t;
begin
  if m_ambient = -1 then
    m_ambient := Info_GetMobjNumForName(STR_AMBIENTSOUND);

  if m_ambient = -1 then
  begin
    result := nil;
    exit;
  end;

  result := TMobjBaseRoutines.P_SpawnMobj(AX, AY, ONFLOATZ, m_ambient);
  TSoundRoutines.S_StartSound(result, ASndname);
end;

var
  radixbigexposion_id: integer = -1;

//==============================================================================
//
// RX_SpawnRadixBigExplosion
//
//==============================================================================
class function TRadixCodePointersRoutines.RX_SpawnRadixBigExplosion(const AX, AY, AZ: fixed_t): Pmobj_t;
begin
  if radixbigexposion_id < 0 then
    radixbigexposion_id := Info_GetMobjNumForName('MT_RADIXBIGEXPLOSION');

  if radixbigexposion_id < 0 then
  begin
    result := nil;
    exit;
  end;

  result := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, radixbigexposion_id);
end;

//==============================================================================
//
// A_AmbientSound
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_AmbientSound(AActor: Pmobj_t);
var
  LDx, LDy: fixed_t;
  LSnd: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  LDx := AActor.state.params.FixedVal[0];
  LDy := AActor.state.params.FixedVal[1];

  // JVAL: 20200304 -
  //  Hack! Allow zero string length sound inside RANDOMPICK to avoid playing the sound :)
  LSnd := AActor.state.params.StrVal[2];
  if LSnd <> '' then
    RX_AmbientSound(AActor.x + LDx, AActor.y + LDy, LSnd);
end;

//==============================================================================
//
// A_AmbientSoundFV
// The sound at full volume wherever the listener is. S_StartSound of Rad-X had
// a "full volume" flag; in the engine of today a sound without a place is at
// full volume: the thing of the sound is born as for A_AmbientSound (the state
// of the game stays the one of Rad-X) and the sound is played without a place
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_AmbientSoundFV(AActor: Pmobj_t);
var
  LDx, LDy: fixed_t;
  LSnd: string;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 3) then
    exit;

  LDx := AActor.state.params.FixedVal[0];
  LDy := AActor.state.params.FixedVal[1];

  LSnd := AActor.state.params.StrVal[2];
  if LSnd = '' then
    exit;

  if m_ambient = -1 then
    m_ambient := Info_GetMobjNumForName(STR_AMBIENTSOUND);
  if m_ambient <> -1 then
    TMobjBaseRoutines.P_SpawnMobj(AActor.x + LDx, AActor.y + LDy, ONFLOATZ, m_ambient);
  TSoundRoutines.S_StartSound(nil, LSnd);
end;

//==============================================================================
//
// P_PtInMap
// Checks if a given point is in map boundaries, also checks 3d floors
//
//==============================================================================
class function TRadixCodePointersRoutines.P_PtInMap(const AX, AY, AZ: fixed_t; const AStep: fixed_t): boolean;
var
  LS: Psubsector_t;
  LSec: Psector_t;
begin
  LS := TRendererMain.R_PointInSubsector(AX, AY);
  if LS.sector.midsec >= 0 then
  begin
    LSec := @sectors[LS.sector.midsec];
    result := (AZ >= LSec.floorheight - AStep) and (AZ <= LSec.ceilingheight + AStep);
  end
  else
    result := false;
  if not result then
    result := (AZ + AStep > LS.sector.floorheight) and (AZ - AStep < LS.sector.ceilingheight);
end;

var
  vsthing: Pmobj_t;
  vsz1, vsz2: fixed_t;
  vsradius: fixed_t;

const
  VSRADIUSSTEP = 32;

//==============================================================================
//
// PIT_CheckVerticalSight
//
//==============================================================================
class function TRadixCodePointersRoutines.PIT_CheckVerticalSight(AThing: Pmobj_t): boolean;
var
  LX1, LY1, LZ1: fixed_t;
  LX2, LY2, LZ2: fixed_t;
  LDx, LDy, LDz: integer;
  LMaxstep: integer;
  LIndex, LIters: integer;
begin
  result := true;

  if AThing = vsthing then
    exit; // Don't check against self

  if (abs(AThing.x - vsthing.x) >= vsradius) or (abs(AThing.y - vsthing.y) >= vsradius) then
    exit; // Don't see thing

  if AThing.z > TDelphiRoutines.MaxI(vsz1, vsz2) then
    exit
  else if AThing.z + AThing.height < TDelphiRoutines.MinI(vsz1, vsz2) then
    exit; // under thing

  // JVAL: 20200424 - Trace to catch 3d floors or  sector obstacles
  LX1 := AThing.x;
  LY1 := AThing.y;
  LZ1 := AThing.z;
  LX2 := vsthing.x;
  LY2 := vsthing.y;
  LZ2 := vsthing.z;
  LDx := LX2 - LX1;
  LDy := LY2 - LY1;
  LDz := LZ2 - LZ1;

  LMaxstep := TDelphiRoutines.Max3I(abs(LDx), abs(LDy), abs(LDz));
  LIters := (LMaxstep div VSRADIUSSTEP) div FRACUNIT + 1;
  LDx := LDx div LIters;
  LDy := LDy div LIters;
  LDz := LDz div LIters;

  for LIndex := 0 to LIters do
  begin
    LX2 := LX1 + LIndex * LDx;
    LY2 := LY1 + LIndex * LDy;
    LZ2 := LZ1 + LIndex * LDz;
    if not P_PtInMap(LX2, LY2, LZ2, VSRADIUSSTEP * FRACUNIT) then
      exit;
  end;

  result := false;
end;

//==============================================================================
//
// P_FindVericalPlayerTarget
//
//==============================================================================
class function TRadixCodePointersRoutines.P_FindVericalPlayerTarget(AVthing: Pmobj_t; const AZ1, AZ2: fixed_t; const ARadius: fixed_t): Pmobj_t;
var
  LIndex: integer;
begin
  vsthing := AVthing;
  vsz1 := AZ1;
  vsz2 := AZ2;
  vsradius := ARadius;
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      if Assigned(TGameSession.Players[LIndex].mo) then
        if not PIT_CheckVerticalSight(TGameSession.Players[LIndex].mo) then
        begin
          result := TGameSession.Players[LIndex].mo;
          exit;
        end;
  result := nil;
end;

//==============================================================================
//
// A_VericalLookForPlayers(z1, z1, radius=128,[state=see])
// Missing: the inactive (stub) enemies of Rad-X (MF3_EX_INACTIVE) look too
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_VericalLookForPlayers(AActor: Pmobj_t);
var
  LZ1, LZ2: fixed_t;
  LRadius: fixed_t;
  LTarg: Pmobj_t;
  LSt: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 2, CSP_AT_LEAST) then
    exit;

  LZ1 := AActor.state.params.FixedVal[0];
  LZ2 := AActor.state.params.FixedVal[1];
  if AActor.state.params.Count > 2 then
    LRadius := AActor.state.params.FixedVal[2]
  else
    LRadius := 128 * FRACUNIT;

  LTarg := P_FindVericalPlayerTarget(AActor, LZ1, LZ2, LRadius);
  if Assigned(LTarg) then
  begin
    AActor.threshold := 0;
    AActor.target := LTarg;

    if AActor.info.seesound <> 0 then
      TMobjSoundRoutines.A_SeeSound(AActor, AActor);

    if AActor.state.params.Count > 3 then
    begin
      LSt := TStateNamesRoutines.P_GetStateFromNameWithOffsetCheck(AActor, AActor.state.params.StrVal[3]);
      if @states[LSt] <> AActor.state then
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LSt));
    end
    else
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.seestate));
  end;
end;

//==============================================================================
//
// P_VerticalMissile
//
//==============================================================================
class procedure TRadixCodePointersRoutines.P_VerticalMissile(AActor: Pmobj_t; const ADirection: integer);
var
  LTarg, LTh: Pmobj_t;
  LMobj_no: integer;
  LX, LY, LZ: fixed_t;
  LSpeed: fixed_t;
  LTics: integer;
  LMaxmomxy: fixed_t;
  LDx, LDy, LDz: fixed_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 4, CSP_AT_LEAST) then
    exit;

  LTarg := AActor.target;
  if (not Assigned(LTarg)) or (LTarg = AActor) then
    exit;

  if AActor.state.params.IsComputed[0] then
    LMobj_no := AActor.state.params.IntVal[0]
  else
  begin
    LMobj_no := Info_GetMobjNumForName(AActor.state.params.StrVal[0]);
    AActor.state.params.IntVal[0] := LMobj_no;
  end;
  if LMobj_no = -1 then
  begin
    I_Warning('P_VerticalMissile(): Unknown missile %s'#13#10, [AActor.state.params.StrVal[0]]);
    exit;
  end;

  LX := AActor.x + AActor.state.params.FixedVal[1];
  LY := AActor.y + AActor.state.params.FixedVal[2];
  LZ := AActor.z + AActor.state.params.FixedVal[3];

  LDx := LTarg.x - LX;
  LDy := LTarg.y - LY;
  LDz := LTarg.z - LZ;

  // the target must be on the side the missile goes to (Isign of Rad-X: 0 has no side)
  if (LDz = 0) or ((LDz < 0) <> (ADirection < 0)) then
    exit;

  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LMobj_no);

  LSpeed := LTh.info.speed;
  if LSpeed < 2048 then
    LSpeed := LSpeed * FRACUNIT;
  if LSpeed = 0 then
    LSpeed := 12 * FRACUNIT;

  LTics := abs(LDz) div LSpeed;
  if LTics < 1 then
    LTics := 1;

  TMobjSoundRoutines.A_SeeSound(LTh, LTh);

  LTh.target := AActor;  // where it came from

  if AActor.state.params.Count >= 5 then
    LMaxmomxy := abs(AActor.state.params.FixedVal[4])
  else
    LMaxmomxy := LSpeed;
  // Limit speed (Rad-X matched the velocity of the target first and then overwrote it here)
  LTh.momx := TDelphiRoutines.GetIntegerInRange(LDx div LTics, -LMaxmomxy, LMaxmomxy);
  LTh.momy := TDelphiRoutines.GetIntegerInRange(LDy div LTics, -LMaxmomxy, LMaxmomxy);

  if LDz < 0 then
    LTh.momz := -LSpeed
  else
    LTh.momz := LSpeed;

  TMobjBaseRoutines.P_CheckMissileSpawn(LTh);
end;

//==============================================================================
//
// A_VerticalMissileUp
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_VerticalMissileUp(AActor: Pmobj_t);
begin
  P_VerticalMissile(AActor, 1);
end;

//==============================================================================
//
// A_VerticalMissileDown
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_VerticalMissileDown(AActor: Pmobj_t);
begin
  P_VerticalMissile(AActor, -1);
end;

//==============================================================================
//
// A_SpawnChildEx
// In Rad-X an actor spawned children while it had MF3_EX_CANSPAWNCHILDREN (a
// flag of its definition) and A_NoCanSpawnChildren took it away. The flag does
// not exist here: every actor can, until A_NoCanSpawnChildren says no.
// Missing: the child does not get the actor as master (A_SpawnItemEx of the
// engine does not return what it spawned) unless its flags ask for it
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_SpawnChildEx(AActor: Pmobj_t);
begin
  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_PARAM_NOSPAWNCHILDREN) = 0 then
    TCommonSpawnActions.A_SpawnItemEx(AActor);
end;

//==============================================================================
//
// A_CanSpawnChildren
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_CanSpawnChildren(AActor: Pmobj_t);
begin
  if TMobjParamRoutines.P_GetMobjCustomParamValue(AActor, S_PARAM_NOSPAWNCHILDREN) <> 0 then
    TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_NOSPAWNCHILDREN, 0);
end;

//==============================================================================
//
// A_NoCanSpawnChildren
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_NoCanSpawnChildren(AActor: Pmobj_t);
begin
  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_NOSPAWNCHILDREN, 1);
end;

//==============================================================================
//
// A_LimitBounceControl
// Missing: the count is kept but nothing reads it (in Rad-X P_XYMovement and
// P_ZMovement took a bounce away at every bounce and exploded the missile at 0)
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_LimitBounceControl(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_BOUNCECNT, AActor.state.params.IntVal[0]);
end;

//==============================================================================
//
// A_WallBounceFactor
// Missing: the factor is kept but nothing reads it (in Rad-X the bounce on a
// wall multiplied the momentum by it)
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_WallBounceFactor(AActor: Pmobj_t);
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1) then
    exit;

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_WALLBOUNCEFACTOR, AActor.state.params.FixedVal[0]);
end;

//==============================================================================
//
// A_NoBobing
// Missing: MF3_EX_BOBING (the bobbing of Rad-X that P_MobjThinker applied) is
// not in the engine, so there is no bobbing to stop: the action does nothing
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_NoBobing(AActor: Pmobj_t);
begin
end;

//==============================================================================
//
// A_DropFarTarget(dist, propability)
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_DropFarTarget(AActor: Pmobj_t);
var
  LDist: fixed_t;
  LPropability: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  if not Assigned(AActor.target) then
    exit;

  if AActor.state.params.Count > 1 then
  begin
    LPropability := AActor.state.params.IntVal[1];
    if TEngineRandomRoutines.N_Random < LPropability then
      exit;
  end;

  LDist := AActor.state.params.FixedVal[0];
  if TMapUtilRoutines.P_AproxDistance(AActor.x - AActor.target.x, AActor.y - AActor.target.y) > LDist then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.spawnstate));
end;

//==============================================================================
//
// A_CheckPlayerAndExplode
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_CheckPlayerAndExplode(AActor: Pmobj_t);
var
  LMindist: fixed_t;
  LDest: Pmobj_t;
  LIndex: integer;
  LNearest, LDistance: integer;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LMindist := AActor.state.params.FixedVal[0];

  LDest := nil;
  LNearest := MAXINT;

  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      if Assigned(TGameSession.Players[LIndex].mo) then
        if TGameSession.Players[LIndex].mo.health >= 0 then
        begin
          LDistance := TMapUtilRoutines.P_AproxDistance(TGameSession.Players[LIndex].mo.x - AActor.x, TGameSession.Players[LIndex].mo.y - AActor.y);
          if LDistance < LNearest then
          begin
            LNearest := LDistance;
            LDest := TGameSession.Players[LIndex].mo;
          end;
        end;

  if not Assigned(LDest) then
    exit;

  if LNearest > LMindist then
    exit;

  if abs(LDest.z - AActor.z) > LMindist then
    exit;

  TMobjBaseRoutines.P_ExplodeMissile(AActor);
end;

//==============================================================================
//
// A_IdleExplode
// Missing: the speed is kept but nothing reads it (in Rad-X P_MobjThinker
// exploded the missile that moved slower than it)
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_IdleExplode(AActor: Pmobj_t);
var
  LSpeed: fixed_t;
begin
  LSpeed := FRACUNIT;
  if Assigned(AActor.state.params) then
    if AActor.state.params.Count > 0 then
      LSpeed := AActor.state.params.FixedVal[0];

  TMobjParamRoutines.P_SetMobjCustomParam(AActor, S_PARAM_IDLEEXPLODESPEED, LSpeed);
end;

//==============================================================================
//
// A_PlayerPain
// Missing: MF3_EX_NOSOUND of Rad-X (the sound is always played)
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_PlayerPain(AActor: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AActor, 'radix/SndPlaneHit');
end;

//==============================================================================
//
// A_PlayerFloorSlide
// Missing: floorslidetics is set and counted down (RX_PilotWeaponsTick) but the
// movement of the player of Doom does not slide on floors and ceilings with it
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_PlayerFloorSlide(AActor: Pmobj_t);
var
  LIndex: integer;
  LDist: integer;
  LX1, LX2, LY1, LY2: integer;
  LPmo: Pmobj_t;
begin
  if not TCommonStateParamActions.P_CheckStateParams(AActor, 1, CSP_AT_LEAST) then
    exit;

  LDist := (AActor.state.params.FixedVal[0] div 2) + 1;
  LX1 := AActor.x - LDist;
  LX2 := AActor.x + LDist;
  LY1 := AActor.y - LDist;
  LY2 := AActor.y + LDist;
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LPmo := TGameSession.Players[LIndex].mo;
      if Assigned(LPmo) then
        if TDelphiRoutines.IsIntegerInRange(LPmo.x, LX1, LX2) and TDelphiRoutines.IsIntegerInRange(LPmo.y, LY1, LY2) then
          RX_PlayerState(@TGameSession.Players[LIndex]).floorslidetics := 2;
    end;
end;

//==============================================================================
//
// RX_ShortenExplosion
// A random part of the tics of an explosion that was just spawned
//
//==============================================================================
class procedure TRadixCodePointersRoutines.RX_ShortenExplosion(const AMo: Pmobj_t);
begin
  if AMo.tics > 0 then
    AMo.tics := TEngineRandomRoutines.P_Random mod AMo.tics
  else
    TEngineRandomRoutines.P_Random; // Rad-X always took a number here
  if AMo.tics = 0 then
    AMo.tics := 1;
end;

//==============================================================================
//
// A_BarrelExplosion
// Missing: MF3_EX_NOSOUND of Rad-X (the explosion that is added plays its own
// sound too); velz of Rad-X (the z the barrel really moved) is momz here
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_BarrelExplosion(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  if TGameSession.DemoPlayback or TGameSession.DemoRecording then
    exit;
  if AActor.momz < 0 then
    exit;
  if g_bigbarrelexplosion then
  begin
    LMo := RX_SpawnRadixBigExplosion(AActor.x, AActor.y, AActor.z);
    if Assigned(LMo) then
    begin
      LMo.momz := -FRACUNIT;
      RX_ShortenExplosion(LMo);
    end;
    RX_AmbientSound(AActor.x, AActor.y, 'radix/SndExplode');
  end;
end;

//==============================================================================
//
// A_DroneExplosion
// Missing: MF3_EX_NOSOUND of Rad-X, as A_BarrelExplosion
//
//==============================================================================
class procedure TRadixCodePointersRoutines.A_DroneExplosion(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LIndex: integer;
begin
  if TGameSession.DemoPlayback or TGameSession.DemoRecording then
    exit;
  if g_bigbarrelexplosion then
  begin
    for LIndex := 0 to 5 do
    begin
      LMo := RX_SpawnRadixBigExplosion(AActor.x, AActor.y, AActor.z);
      if not Assigned(LMo) then
        break;
      RX_ShortenExplosion(LMo);
      LMo.momx := 2 * FRACUNIT - TEngineRandomRoutines.P_Random * 1024;
      LMo.momy := 2 * FRACUNIT - TEngineRandomRoutines.P_Random * 1024;
    end;
    RX_AmbientSound(AActor.x, AActor.y, 'radix/SndExplode');
  end;
end;

//==============================================================================
//
// RX_RegisterActions
//
//==============================================================================
class procedure TRadixCodePointersRoutines.RX_RegisterActions;
begin
  // weapons (radix_weapons)
  DEH_AddAction(@A_RaiseRadixWeapon, 'A_RaiseRadixWeapon()');
  DEH_AddAction(@A_LowerRadixWeapon, 'A_LowerRadixWeapon()');
  DEH_AddAction(@A_FireRadixPlasma, 'A_FireRadixPlasma()');
  DEH_AddAction(@A_FireRadixStandardEPC, 'A_FireRadixStandardEPC()');
  DEH_AddAction(@A_FireRadixEnhancedEPC, 'A_FireRadixEnhancedEPC()');
  DEH_AddAction(@A_FireRadixSuperEPC1, 'A_FireRadixSuperEPC1()');
  DEH_AddAction(@A_FireRadixSuperEPC2, 'A_FireRadixSuperEPC2()');
  DEH_AddAction(@A_FireRadixPlasmaSpread, 'A_FireRadixPlasmaSpread()');
  DEH_AddAction(@A_FireRadixSeekingMissiles, 'A_FireRadixSeekingMissiles()');
  DEH_AddAction(@A_FireRadixNuke, 'A_FireRadixNuke()');
  DEH_AddAction(@A_FireRadixPhaseTorpedo, 'A_FireRadixPhaseTorpedo()');
  DEH_AddAction(@A_FireRadixGravityWave, 'A_FireRadixGravityWave()');
  DEH_AddAction(@A_PhaseTorpedoSplit, 'A_PhaseTorpedoSplit()');
  // actors
  DEH_AddAction(@A_PlayerPain, 'A_PlayerPain()');
  DEH_AddAction(@A_AmbientSound, 'A_AmbientSound(x: integer, y: integer, sound: string)');
  DEH_AddAction(@A_AmbientSoundFV, 'A_AmbientSoundFV(x: integer, y: integer, sound: string)');
  DEH_AddAction(@A_VericalLookForPlayers, 'A_VericalLookForPlayers(z1: float, z2: float, radius: float=128, state: state_t=see])');
  DEH_AddAction(@A_VerticalMissileUp, 'A_VerticalMissileUp(missiletype: string, x: float, y: float, z: float, [maxmomxy: fixed_t])');
  DEH_AddAction(@A_VerticalMissileDown, 'A_VerticalMissileDown(missiletype: string, x: float, y: float, z: float, [maxmomxy: fixed_t])');
  DEH_AddAction(@A_SpawnChildEx, 'A_SpawnChildEx(itemtype: string, [xofs: float], [yofs: float], [zofs: float], [momx: float], [momy: float], [momz: float], [ang: angle], [flags: integer], [chance: integer])');
  DEH_AddAction(@A_CanSpawnChildren, 'A_CanSpawnChildren()');
  DEH_AddAction(@A_NoCanSpawnChildren, 'A_NoCanSpawnChildren()');
  DEH_AddAction(@A_LimitBounceControl, 'A_LimitBounceControl(numbounces: integer)');
  DEH_AddAction(@A_WallBounceFactor, 'A_WallBounceFactor(factor: float)');
  DEH_AddAction(@A_NoBobing, 'A_NoBobing()');
  DEH_AddAction(@A_DropFarTarget, 'A_DropFarTarget(distance: integer; propability: integer)');
  DEH_AddAction(@A_CheckPlayerAndExplode, 'A_CheckPlayerAndExplode(mindist: float)');
  DEH_AddAction(@A_IdleExplode, 'A_IdleExplode([minidlevelocity: float=1.0])');
  DEH_AddAction(@A_PlayerFloorSlide, 'A_PlayerFloorSlide(dist: float)');
  DEH_AddAction(@A_BarrelExplosion, 'A_BarrelExplosion()');
  DEH_AddAction(@A_DroneExplosion, 'A_DroneExplosion()');
end;

end.
