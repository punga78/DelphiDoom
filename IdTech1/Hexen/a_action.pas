//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit a_action;

interface

uses
  d_delphi,
  m_fixed,
  p_mobj_h,
  doomdef;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  THexenActionState = class sealed // stile-ok: S05 state of the unit, next to its historic types
  public
    class var
      localQuakeHappening: array[0..MAXPLAYERS - 1] of integer;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  THexenActions = class sealed
  public
    //==============================================================================
    //
    // A_PotteryExplode
    //
    //==============================================================================
    /// <summary>Breaks a pot: spawns 4 to 7 pottery fragments of random shapes thrown with random momentum</summary>
    class procedure A_PotteryExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PotteryChooseBit
    //
    //==============================================================================
    /// <summary>Picks a random pottery fragment death state and a long random wait before it disappears</summary>
    class procedure A_PotteryChooseBit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PotteryCheck
    //
    //==============================================================================
    /// <summary>
    ///   Keeps a pottery fragment waiting while the console player is not looking at it; once seen it returns to the
    ///   previous state
    /// </summary>
    class procedure A_PotteryCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CorpseBloodDrip
    //
    //==============================================================================
    /// <summary>With about half chance per call spawns a drop of blood from the middle of the hanging corpse</summary>
    class procedure A_CorpseBloodDrip(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CorpseExplode
    //
    //==============================================================================
    /// <summary>Bursts a corpse into 4 to 7 corpse bits with random states and momentum</summary>
    class procedure A_CorpseExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafSpawn
    //
    //==============================================================================
    /// <summary>Spawns 1 to 4 random leaves around the actor at random heights, pushed in the actor direction</summary>
    class procedure A_LeafSpawn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafThrust
    //
    //==============================================================================
    /// <summary>Now and then gives a falling leaf a small upward push so it flutters</summary>
    class procedure A_LeafThrust(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafCheck
    //
    //==============================================================================
    /// <summary>
    ///   Counts the leaf lifetime and removes it after 20 calls; sometimes pushes it sideways when it does not move
    /// </summary>
    class procedure A_LeafCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeOrbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves a bridge ball along its circular orbit around the bridge center; the ball goes away when the bridge is
    ///   removed
    /// </summary>
    class procedure A_BridgeOrbit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeInit
    //
    //==============================================================================
    /// <summary>
    ///   Creates the orbiting balls of a bridge (BRIDGEBALL) at different start angles, targeted to the bridge
    /// </summary>
    class procedure A_BridgeInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeRemove
    //
    //==============================================================================
    /// <summary>
    ///   Removes the bridge: makes it non-solid and moves it to its free state, which tells the orbiting balls to
    ///   disappear
    /// </summary>
    class procedure A_BridgeRemove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Makes the thing invisible with the don't draw flag</summary>
    class procedure A_HideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Makes the thing visible again by clearing the don't draw flag</summary>
    class procedure A_UnHideThing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Makes the thing shootable by clearing the non-shootable flag and setting MF_SHOOTABLE</summary>
    class procedure A_SetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Makes the thing non-shootable by setting the non-shootable flag and clearing MF_SHOOTABLE</summary>
    class procedure A_UnSetShootable(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetAltShadow
    //
    //==============================================================================
    /// <summary>Switches the thing from the normal shadow to the alternate shadow translucency</summary>
    class procedure A_SetAltShadow(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ContMobjSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays the looping sound of a Serpent missile, hammer missile or earthquake focus, depending on its type
    /// </summary>
    class procedure A_ContMobjSound(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ESound
    //
    //==============================================================================
    /// <summary>Plays the ambient sound of an environment sound thing (wind for MT_SOUNDWIND)</summary>
    class procedure A_ESound(mo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Summon
    //
    //==============================================================================
    /// <summary>
    ///   Summons a Maulotaur at the actor position; if it does not fit it is removed and the summon artifact is dropped
    ///   instead
    /// </summary>
    class procedure A_Summon(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FogSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a patch of fog (small, medium or large) at the generator, at the frequency given in its args
    /// </summary>
    class procedure A_FogSpawn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FogMove
    //
    //==============================================================================
    /// <summary>Moves a fog patch with a weaving path, counting down its lifetime until it dies</summary>
    class procedure A_FogMove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagInit
    //
    //==============================================================================
    /// <summary>Spawns the poison cloud of the Flechette at the bag position with its lifetime and size</summary>
    class procedure A_PoisonBagInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagCheck
    //
    //==============================================================================
    /// <summary>Counts down the lifetime of the poison cloud and ends it when time is over</summary>
    class procedure A_PoisonBagCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagDamage
    //
    //==============================================================================
    /// <summary>
    ///   Damages everything around the poison cloud with an explosion and makes the cloud bob on the float table
    /// </summary>
    class procedure A_PoisonBagDamage(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonShroom
    //
    //==============================================================================
    /// <summary>Sets a random long wait between two puffs of a poison mushroom</summary>
    class procedure A_PoisonShroom(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckThrowBomb
    //
    //==============================================================================
    /// <summary>
    ///   Stops the thrown bomb and turns it into a resting thing once it has almost stopped moving in its last bounce
    ///   state
    /// </summary>
    class procedure A_CheckThrowBomb(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LocalQuake
    //
    //==============================================================================
    /// <summary>
    ///   Starts an earthquake on every thing with the given TID, spawning quake focus things with the settings taken
    ///   from args
    /// </summary>
    class function A_LocalQuake(args: PByteArray; actor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // A_Quake
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic earthquake of the focus: shakes and damages the players inside the radius and ends after its duration
    /// </summary>
    class procedure A_Quake(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Banishment Device effect of the given type that follows the actor path, with a lifetime counter, half
    ///   momentum and the same angle
    /// </summary>
    class procedure A_TeloSpawn(actor: Pmobj_t; typ: integer); static;

    //==============================================================================
    //
    // A_TeloSpawnA
    //
    //==============================================================================
    /// <summary>Spawns the first (FX2) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnA(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnB
    //
    //==============================================================================
    /// <summary>Spawns the second (FX3) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnB(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnC
    //
    //==============================================================================
    /// <summary>Spawns the third (FX4) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnC(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnD
    //
    //==============================================================================
    /// <summary>Spawns the fourth (FX5) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnD(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTeleRing
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the lifetime of the Banishment Device ring effect and moves it to its death state at the end
    /// </summary>
    class procedure A_CheckTeleRing(actor: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnDirt
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a random piece of dirt on a circle of the given radius around the actor, thrown up with random momentum
    /// </summary>
    class procedure P_SpawnDirt(actor: Pmobj_t; radius: fixed_t); static;

    //==============================================================================
    //
    // A_ThrustInitUp
    //
    //==============================================================================
    /// <summary>Initial state of a thrust floor spike that starts raised: sets it solid and fully up</summary>
    class procedure A_ThrustInitUp(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustInitDn
    //
    //==============================================================================
    /// <summary>
    ///   Initial state of a thrust floor spike that starts lowered: hides it, clips it into the floor and spawns its
    ///   dirt clump
    /// </summary>
    class procedure A_ThrustInitDn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the thrust floor spike each tic and, when fully up, switches to its raised state (bloody variant if
    ///   flagged)
    /// </summary>
    class procedure A_ThrustRaise(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustLower
    //
    //==============================================================================
    /// <summary>
    ///   Lowers the thrust floor spike each tic and, when fully down, switches to its lowered state (bloody variant if
    ///   flagged)
    /// </summary>
    class procedure A_ThrustLower(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustBlock
    //
    //==============================================================================
    /// <summary>Makes the thrust floor spike solid so it blocks things</summary>
    class procedure A_ThrustBlock(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustImpale
    //
    //==============================================================================
    /// <summary>Impales (damages) the things that touch the thrust floor spike</summary>
    class procedure A_ThrustImpale(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SoAExplode
    //
    //==============================================================================
    /// <summary>
    ///   Explodes the suit of armor decoration into ten armor chunks thrown at random positions and momentum
    /// </summary>
    class procedure A_SoAExplode(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BellReset1
    //
    //==============================================================================
    /// <summary>First reset of the bell after ringing: makes it float and quadruples the height</summary>
    class procedure A_BellReset1(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BellReset2
    //
    //==============================================================================
    /// <summary>Final reset of the bell: shootable again with 5 health, no longer a corpse</summary>
    class procedure A_BellReset2(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameCheck
    //
    //==============================================================================
    /// <summary>Counts down the flame duration set in args[0] and removes the flame when it ends</summary>
    class procedure A_FlameCheck(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatSpawnInit
    //
    //==============================================================================
    /// <summary>Clears the frequency counter of the bat spawner</summary>
    class procedure A_BatSpawnInit(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a bat missile at a random angle within the spread from args, at the rate given by the spawner frequency
    /// </summary>
    class procedure A_BatSpawn(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatMove
    //
    //==============================================================================
    /// <summary>Moves a bat with random turns left or right, dying when its time is up</summary>
    class procedure A_BatMove(actor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TreeDeath
    //
    //==============================================================================
    /// <summary>
    ///   Breaks a dead tree: quadruples its height and makes it shootable again, or goes to the melee state if it is
    ///   burning
    /// </summary>
    class procedure A_TreeDeath(actor: Pmobj_t); static;
  end;


implementation

uses
  d_main,
  d_player,
  g_game,
  info_h,
  info,
  m_rnd,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_things,
  p_common,
  p_sight,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_tick,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_maputl,
  p_local,
  r_main,
  s_sound,
  sounddata,
  tables;

//--------------------------------------------------------------------------
//
// Environmental Action routines
//
//--------------------------------------------------------------------------

//==============================================================================
//
// A_PotteryExplode
//
//==============================================================================
class procedure THexenActions.A_PotteryExplode(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
begin
  mo := nil;

  for i := (TEngineRandomRoutines.P_Random and 3) + 3 downto 0 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_POTTERYBIT1));
    TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 5)));
    if mo <> nil then
    begin
      mo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
      mo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      mo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;

  TSoundRoutines.S_StartSound(mo, Ord(SFX_POTTERY_EXPLODE));

  if actor.args[0] <> 0 then
  begin // Spawn an item
    if not TGameSession.NoMonsters or
       (TInfoRoutines.mobjinfo[Ord(TranslateThingType[actor.args[0]])].flags and MF_COUNTKILL = 0) then
    begin // Only spawn monsters if not -nomonsters
      TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(TranslateThingType[actor.args[0]]));
    end;
  end;
  TMobjBaseRoutines.P_RemoveMobj(actor);
end;

//==============================================================================
//
// A_PotteryChooseBit
//
//==============================================================================
class procedure THexenActions.A_PotteryChooseBit(actor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate + (TEngineRandomRoutines.P_Random mod 5) + 1));
  actor.tics := 256 + (TEngineRandomRoutines.P_Random * 2);
end;

//==============================================================================
//
// A_PotteryCheck
//
//==============================================================================
class procedure THexenActions.A_PotteryCheck(actor: Pmobj_t);
var
  i: integer;
  pmo: Pmobj_t;
  check: boolean;
  rp: angle_t;
  st: integer;
begin
  if not TGameSession.NetGame then
  begin
    pmo := TGameSession.Players[TGameSession.ConsolePlayer].mo;
    rp := TRendererMain.R_PointToAngle2(pmo.x, pmo.y, actor.x, actor.y);
    if rp > pmo.angle then
      check := rp - pmo.angle <= ANG45
    else
      check := pmo.angle - rp <= ANG45;
    if check and TSightRoutines.P_CheckSight(actor, pmo) then
    begin // Previous state (pottery bit waiting state)
      st := (NativeInt(actor.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t);
      dec(st);
      TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(st));
    end
    else
    begin
      exit;
    end;
  end
  else
  begin
    for i := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[i] then
      begin
        continue;
      end;
      pmo := TGameSession.Players[i].mo;
      rp := TRendererMain.R_PointToAngle2(pmo.x, pmo.y, actor.x, actor.y);
      if rp > pmo.angle then
        check := rp - pmo.angle <= ANG45
      else
        check := pmo.angle - rp <= ANG45;
      if check and TSightRoutines.P_CheckSight(actor, pmo) then
      begin // Previous state (pottery bit waiting state)
        st := (NativeInt(actor.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t);
        dec(st);
        TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(st));
        exit;
      end
    end;
  end;
end;

//==============================================================================
//
// A_CorpseBloodDrip
//
//==============================================================================
class procedure THexenActions.A_CorpseBloodDrip(actor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random <= 128 then
    TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + actor.height div 2, Ord(MT_CORPSEBLOODDRIP));
end;

//==============================================================================
//
// A_CorpseExplode
//
//==============================================================================
class procedure THexenActions.A_CorpseExplode(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
begin
  for i := (TEngineRandomRoutines.P_Random and 3) + 3 downto 0 do
  begin
    mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_CORPSEBIT));
    TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
    if mo <> nil then
    begin
      mo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
      mo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      mo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;
  // Spawn a skull
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_CORPSEBIT));
  TMobjBaseRoutines.P_SetMobjState(mo, S_CORPSEBIT_4);
  if mo <> nil then
  begin
    mo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
    mo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    mo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    TSoundRoutines.S_StartSound(mo, Ord(SFX_FIRED_DEATH));
  end;
  TMobjBaseRoutines.P_RemoveMobj(actor);
end;

//==============================================================================
//
// A_LeafSpawn
//
//==============================================================================
class procedure THexenActions.A_LeafSpawn(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
  LX, LY, LZ: fixed_t;
  LType: integer;
begin

  for i := (TEngineRandomRoutines.P_Random and 3) + 1 downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LType := Ord(MT_LEAF1) + (TEngineRandomRoutines.P_Random and 1);
    LZ := actor.z + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 14);
    LY := actor.y + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 14);
    LX := actor.x + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 14);
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LType);
    if mo <> nil then
    begin
      TCommonMovementActions.P_ThrustMobj(mo, actor.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + 3 * FRACUNIT);
      mo.target := actor;
      mo.special1 := 0;
    end;
  end;
end;

//==============================================================================
//
// A_LeafThrust
//
//==============================================================================
class procedure THexenActions.A_LeafThrust(actor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random <= 96 then
    actor.momz := actor.momz + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
end;

//==============================================================================
//
// A_LeafCheck
//
//==============================================================================
class procedure THexenActions.A_LeafCheck(actor: Pmobj_t);
begin
  inc(actor.special1);
  if actor.special1 >= 20 then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
    exit;
  end;
  if TEngineRandomRoutines.P_Random > 64 then
  begin
    if (actor.momx = 0) and (actor.momy = 0) then
      TCommonMovementActions.P_ThrustMobj(actor, actor.target.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT);
    exit;
  end;
  TMobjBaseRoutines.P_SetMobjState(actor, S_LEAF1_8);
  actor.momz := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
  TCommonMovementActions.P_ThrustMobj(actor, actor.target.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + 2 * FRACUNIT);
  actor.flags := actor.flags or MF_MISSILE;
end;

const
  orbitTableX: array[0..255] of integer = (
    983025,  982725,  981825,  980340,  978255,  975600,  972330,  968490,
    964065,  959070,  953475,  947325,  940590,  933300,  925440,  917025,
    908055,  898545,  888495,  877905,  866775,  855135,  842985,  830310,
    817155,  803490,  789360,  774735,  759660,  744120,  728130,  711690,
    694845,  677565,  659880,  641805,  623340,  604500,  585285,  565725,
    545820,  525600,  505050,  484200,  463065,  441645,  419955,  398010,
    375840,  353430,  330810,  307995,  285000,  261825,  238485,  215010,
    191400,  167685,  143865,  119955,   95970,   71940,   47850,   23745,
      -375,  -24495,  -48600,  -72690,  -96720, -120705, -144600, -168420,
   -192150, -215745, -239220, -262545, -285720, -308715, -331530, -354135,
   -376530, -398700, -420630, -442320, -463725, -484860, -505695, -526230,
   -546450, -566340, -585885, -605085, -623925, -642375, -660435, -678105,
   -695370, -712215, -728625, -744600, -760125, -775200, -789795, -803925,
   -817575, -830715, -843375, -855510, -867135, -878235, -888810, -898845,
   -908340, -917295, -925695, -933540, -940815, -947520, -953670, -959235,
   -964215, -968625, -972450, -975690, -978330, -980400, -981870, -982740,
   -983025, -982725, -981825, -980340, -978255, -975600, -972330, -968490,
   -964065, -959070, -953475, -947325, -940590, -933300, -925440, -917025,
   -908055, -898545, -888495, -877905, -866775, -855135, -842985, -830310,
   -817155, -803490, -789360, -774735, -759660, -744120, -728130, -711690,
   -694845, -677565, -659880, -641805, -623340, -604485, -585285, -565725,
   -545820, -525600, -505050, -484200, -463065, -441645, -419955, -398010,
   -375840, -353430, -330810, -307995, -285000, -261825, -238485, -215010,
   -191400, -167685, -143865, -119955,  -95970,  -71940,  -47850,  -23745,
       375,   24495,   48600,   72690,   96720,  120705,  144600,  168420,
    192150,  215745,  239220,  262545,  285720,  308715,  331530,  354135,
    376530,  398700,  420630,  442320,  463725,  484860,  505695,  526230,
    546450,  566340,  585885,  605085,  623925,  642375,  660435,  678105,
    695370,  712215,  728625,  744600,  760125,  775200,  789795,  803925,
    817575,  830715,  843375,  855510,  867135,  878235,  888810,  898845,
    908340,  917295,  925695,  933540,  940815,  947520,  953670,  959235,
    964215,  968625,  972450,  975690,  978330,  980400,  981870,  982740
  );

  orbitTableY: array[0..255] of integer = (
         375,   24495,   48600,   72690,   96720,  120705,  144600,  168420,
      192150,  215745,  239220,  262545,  285720,  308715,  331530,  354135,
      376530,  398700,  420630,  442320,  463725,  484860,  505695,  526230,
      546450,  566340,  585885,  605085,  623925,  642375,  660435,  678105,
      695370,  712215,  728625,  744600,  760125,  775200,  789795,  803925,
      817575,  830715,  843375,  855510,  867135,  878235,  888810,  898845,
      908340,  917295,  925695,  933540,  940815,  947520,  953670,  959235,
      964215,  968625,  972450,  975690,  978330,  980400,  981870,  982740,
      983025,  982725,  981825,  980340,  978255,  975600,  972330,  968490,
      964065,  959070,  953475,  947325,  940590,  933300,  925440,  917025,
      908055,  898545,  888495,  877905,  866775,  855135,  842985,  830310,
      817155,  803490,  789360,  774735,  759660,  744120,  728130,  711690,
      694845,  677565,  659880,  641805,  623340,  604500,  585285,  565725,
      545820,  525600,  505050,  484200,  463065,  441645,  419955,  398010,
      375840,  353430,  330810,  307995,  285000,  261825,  238485,  215010,
      191400,  167685,  143865,  119955,   95970,   71940,   47850,   23745,
        -375,  -24495,  -48600,  -72690,  -96720, -120705, -144600, -168420,
     -192150, -215745, -239220, -262545, -285720, -308715, -331530, -354135,
     -376530, -398700, -420630, -442320, -463725, -484860, -505695, -526230,
     -546450, -566340, -585885, -605085, -623925, -642375, -660435, -678105,
     -695370, -712215, -728625, -744600, -760125, -775200, -789795, -803925,
     -817575, -830715, -843375, -855510, -867135, -878235, -888810, -898845,
     -908340, -917295, -925695, -933540, -940815, -947520, -953670, -959235,
     -964215, -968625, -972450, -975690, -978330, -980400, -981870, -982740,
     -983025, -982725, -981825, -980340, -978255, -975600, -972330, -968490,
     -964065, -959070, -953475, -947325, -940590, -933300, -925440, -917025,
     -908055, -898545, -888495, -877905, -866775, -855135, -842985, -830310,
     -817155, -803490, -789360, -774735, -759660, -744120, -728130, -711690,
     -694845, -677565, -659880, -641805, -623340, -604485, -585285, -565725,
     -545820, -525600, -505050, -484200, -463065, -441645, -419955, -398010,
     -375840, -353430, -330810, -307995, -285000, -261825, -238485, -215010,
     -191400, -167685, -143865, -119955, -95970, -71940, -47850, -23745
  );

//==============================================================================
// A_BridgeOrbit
//
// New bridge stuff
//  Parent
//    special1  true == removing from world
//
//  Child
//    target    pointer to center mobj
//    args[0]   angle of ball
//
//==============================================================================
class procedure THexenActions.A_BridgeOrbit(actor: Pmobj_t);
begin
  if actor.target.special1 <> 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);

  actor.args[0] := actor.args[0] + 3;
  actor.x := actor.target.x + orbitTableX[actor.args[0]];
  actor.y := actor.target.y + orbitTableY[actor.args[0]];
  actor.z := actor.target.z;
end;

//==============================================================================
//
// A_BridgeInit
//
//==============================================================================
class procedure THexenActions.A_BridgeInit(actor: Pmobj_t);
var
  startangle: byte;
  ball1, ball2, ball3: Pmobj_t;
  cx, cy, cz: fixed_t;
begin
//  GenerateOrbitTable;
  cx := actor.x;
  cy := actor.y;
  cz := actor.z;
  startangle := TEngineRandomRoutines.P_Random;
  actor.special1 := 0;

  // Spawn triad into world
  ball1 := TMobjBaseRoutines.P_SpawnMobj(cx, cy, cz, Ord(MT_BRIDGEBALL));
  ball1.args[0] := startangle;
  ball1.target := actor;

  ball2 := TMobjBaseRoutines.P_SpawnMobj(cx, cy, cz, Ord(MT_BRIDGEBALL));
  ball2.args[0] := (startangle + 85) and 255;
  ball2.target := actor;

  ball3 := TMobjBaseRoutines.P_SpawnMobj(cx, cy, cz, Ord(MT_BRIDGEBALL));
  ball3.args[0] := (startangle + 170) and 255;
  ball3.target := actor;

  A_BridgeOrbit(ball1);
  A_BridgeOrbit(ball2);
  A_BridgeOrbit(ball3);
end;

//==============================================================================
//
// A_BridgeRemove
//
//==============================================================================
class procedure THexenActions.A_BridgeRemove(actor: Pmobj_t);
begin
  actor.special1 := 1; // Removing the bridge
  actor.flags := actor.flags and not MF_SOLID;
  TMobjBaseRoutines.P_SetMobjState(actor, S_FREE_BRIDGE1);
end;

//==============================================================================
//
// A_HideThing
//
//==============================================================================
class procedure THexenActions.A_HideThing(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 or MF2_DONTDRAW;
end;

//==============================================================================
//
// A_UnHideThing
//
//==============================================================================
class procedure THexenActions.A_UnHideThing(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 and not MF2_DONTDRAW;
end;

//==============================================================================
//
// A_SetShootable
//
//==============================================================================
class procedure THexenActions.A_SetShootable(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 and not MF2_NONSHOOTABLE;
  actor.flags := actor.flags or MF_SHOOTABLE;
end;

//==============================================================================
//
// A_UnSetShootable
//
//==============================================================================
class procedure THexenActions.A_UnSetShootable(actor: Pmobj_t);
begin
  actor.flags2 := actor.flags2 or MF2_NONSHOOTABLE;
  actor.flags := actor.flags and not MF_SHOOTABLE;
end;

//==============================================================================
//
// A_SetAltShadow
//
//==============================================================================
class procedure THexenActions.A_SetAltShadow(actor: Pmobj_t);
begin
  actor.flags := actor.flags and not MF_SHADOW;
  actor.flags := actor.flags or MF_ALTSHADOW;
end;

//--------------------------------------------------------------------------
//
// Sound Action Routines
//
//--------------------------------------------------------------------------

//==============================================================================
//
// A_ContMobjSound
//
//==============================================================================
class procedure THexenActions.A_ContMobjSound(actor: Pmobj_t);
begin
  case actor._type of
    Ord(MT_SERPENTFX):
      TSoundRoutines.S_StartSound(actor, Ord(SFX_SERPENTFX_CONTINUOUS));
    Ord(MT_HAMMER_MISSILE):
      TSoundRoutines.S_StartSound(actor, Ord(SFX_FIGHTER_HAMMER_CONTINUOUS));
    Ord(MT_QUAKE_FOCUS):
      TSoundRoutines.S_StartSound(actor, Ord(SFX_EARTHQUAKE));
  end;
end;

//==============================================================================
//
// PROC A_ESound
//
//==============================================================================
class procedure THexenActions.A_ESound(mo: Pmobj_t);
var
  sound: integer;
begin
  if mo._type = Ord(MT_SOUNDWIND) then
  begin
    sound := Ord(SFX_WIND);
    TSoundRoutines.S_StartSound(mo, sound);
  end;
end;

//==============================================================================
// A_Summon
//
// Summon Minotaur -- see p_enemy for variable descriptions
//
//==============================================================================
class procedure THexenActions.A_Summon(actor: Pmobj_t);
var
  mo: Pmobj_t;
  master: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_MINOTAUR));
  if mo <> nil then
  begin
    if not TMapBaseRoutines.P_TestMobjLocation(mo) or (actor.special1 = 0) then
    begin // Didn't fit - change back to artifact
      TMobjBaseRoutines.P_SetMobjState(mo, S_NULL);
      mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_SUMMONMAULATOR));
      if mo <> nil then
        mo.flags2 := mo.flags2 or MF2_DROPPED;
    end;

    TDelphiRoutines.memcpy(@mo.args, @TTickState.LevelTime, SizeOf(TTickState.LevelTime));
    if actor.special1 <> 0 then // JVAL
    begin
      master := Pmobj_t(actor.special1);
      if master.flags and MF_CORPSE <> 0 then
      begin  // Master dead
        mo.special1 := 0;    // No master
      end
      else
      begin
        mo.special1 := actor.special1;    // Pointer to master (mobj_t *)
        TInterRoutines.P_GivePower(master.player, pw_minotaur);
      end;

      // Make smoke puff
      TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_MNTRSMOKE));
      TSoundRoutines.S_StartSound(actor, Ord(SFX_MAULATOR_ACTIVE));
    end;
  end;
end;

//==============================================================================
// A_FogSpawn
//
// Fog Variables:
//
//    args[0]    Speed (0..10) of fog
//    args[1]    Angle of spread (0..128)
//    args[2]    Frequency of spawn (1..10)
//    args[3]    Lifetime countdown
//    args[4]    Boolean: fog moving?
//    special1   Internal:  Counter for spawn frequency
//    special2   Internal:  Index into floatbob table
//
//==============================================================================
class procedure THexenActions.A_FogSpawn(actor: Pmobj_t);
var
  mo: Pmobj_t;
  delta: byte;
begin
  if actor.special1 > 1 then
  begin
    dec(actor.special1);
    exit;
  end;

  mo := nil;
  actor.special1 := actor.args[2];    // Reset frequency count

  case TEngineRandomRoutines.P_Random and 3 of
    0: mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_FOGPATCHS));
    1: mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_FOGPATCHM));
    2: mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_FOGPATCHL));
  end;

  if mo <> nil then
  begin
    delta := actor.args[1];
    if delta = 0 then
      delta := 1;
    mo.angle := actor.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random mod delta) - (delta div 2), 24);
    mo.target := actor;
    if actor.args[0] < 1 then
      actor.args[0] := 1;
    mo.args[0] := (TEngineRandomRoutines.P_Random mod actor.args[0]) + 1; // Random speed
    mo.args[3] := actor.args[3];                    // Set lifetime
    mo.args[4] := 1;                                // Set to moving
    mo.special2 := TEngineRandomRoutines.P_Random and 63;
  end;
end;

//==============================================================================
//
// A_FogMove
//
//==============================================================================
class procedure THexenActions.A_FogMove(actor: Pmobj_t);
var
  speed: integer;
  angle: angle_t;
  weaveindex: integer;
begin
  if actor.args[4] = 0 then
    exit;

  if actor.args[3] <= 0 then
  begin
    TMobjBaseRoutines.P_SetMobjStateNF(actor, statenum_t(actor.info.deathstate));
    exit;
  end;

  dec(actor.args[3]);

  if actor.args[3] mod 4 = 0 then
  begin
    weaveindex := actor.special2;
    actor.z := actor.z + FloatBobOffsets[weaveindex] div 2;
    actor.special2 := (weaveindex + 1) and 63;
  end;

  speed := TDelphiRoutines._SHL(actor.args[0], FRACBITS);

  angle := actor.angle shr ANGLETOFINESHIFT;
  actor.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[angle]);
  actor.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[angle]);
end;

//==============================================================================
//
// A_PoisonBagInit
//
//==============================================================================
class procedure THexenActions.A_PoisonBagInit(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z + 28 * FRACUNIT, Ord(MT_POISONCLOUD));
  if mo = nil then
    exit;

  mo.momx := 1; // missile objects must move to impact other objects
  mo.special1 := 24 + (TEngineRandomRoutines.P_Random and 7);
  mo.special2 := 0;
  mo.target := actor.target;
  mo.radius := 20 * FRACUNIT;
  mo.height := 30 * FRACUNIT;
  mo.flags := mo.flags and not MF_NOCLIP;
end;

//==============================================================================
//
// A_PoisonBagCheck
//
//==============================================================================
class procedure THexenActions.A_PoisonBagCheck(actor: Pmobj_t);
begin
  dec(actor.special1); // JVAL SOS
  if actor.special1 = 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, S_POISONCLOUD_X1);
end;

//==============================================================================
//
// A_PoisonBagDamage
//
//==============================================================================
class procedure THexenActions.A_PoisonBagDamage(actor: Pmobj_t);
var
  bobIndex: integer;
begin
  THexenMonsterActions.A_Explode(actor);

  bobIndex := actor.special2;
  actor.z := actor.z + TDelphiRoutines._SHR(FloatBobOffsets[bobIndex], 4);
  actor.special2 := (bobIndex + 1) and 63;
end;

//==============================================================================
//
// A_PoisonShroom
//
//==============================================================================
class procedure THexenActions.A_PoisonShroom(actor: Pmobj_t);
begin
  actor.tics := 128 + 2 * TEngineRandomRoutines.P_Random;
end;

//==============================================================================
//
// A_CheckThrowBomb
//
//==============================================================================
class procedure THexenActions.A_CheckThrowBomb(actor: Pmobj_t);
begin
  if (abs(actor.momx) < 3 * FRACUNIT div 2) and (abs(actor.momy) < 3 * FRACUNIT div 2) and
     (actor.momz < 2 * FRACUNIT) and
     (actor.state = @TInfoRoutines.states[Ord(S_THROWINGBOMB6)]) then
  begin
    TMobjBaseRoutines.P_SetMobjState(actor, S_THROWINGBOMB7);
    actor.z := actor.floorz;
    actor.momz := 0;
    actor.flags2 := actor.flags2 and not MF2_FLOORBOUNCE;
    actor.flags := actor.flags and not MF_MISSILE;
  end;
  dec(actor.health);
  if actor.health <= 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));
end;

//==============================================================================
//
// A_LocalQuake
//
// Quake variables
//
//    args[0]    Intensity on richter scale (2..9)
//    args[1]    Duration in tics
//    args[2]    Radius for damage
//    args[3]    Radius for tremor
//    args[4]    TID of map thing for focus of quake
//
//==============================================================================
class function THexenActions.A_LocalQuake(args: PByteArray; actor: Pmobj_t): boolean;
var
  focus, target: Pmobj_t;
  lastfound: integer;
begin
  result := false;
  lastfound := 0;
  // Find all quake foci
  repeat
    target := P_FindMobjFromTID(args[4], @lastfound);
    if target <> nil then
    begin
      focus := TMobjBaseRoutines.P_SpawnMobj(target.x, target.y, target.z, Ord(MT_QUAKE_FOCUS));
      if focus <> nil then
      begin
        focus.args[0] := args[0];
        focus.args[1] := args[1] div 2;  // decremented every 2 tics
        focus.args[2] := args[2];
        focus.args[3] := args[3];
        focus.args[4] := args[4];
        result := true;
      end;
    end;
  until target = nil;
end;

//==============================================================================
//
// A_Quake
//
//==============================================================================
class procedure THexenActions.A_Quake(actor: Pmobj_t);
var
  an: angle_t;
  player: Pplayer_t;
  victim: Pmobj_t;
  richters: integer;
  playnum: integer;
  dist: fixed_t;
  rnd: Cardinal;
begin
  richters := actor.args[0];

  dec(actor.args[1]);
  if actor.args[1] > 0 then
  begin
    for playnum := 0 to MAXPLAYERS - 1 do
    begin
      player := @TGameSession.Players[playnum];
      if not TGameSession.PlayerInGame[playnum] then
        continue;

      victim := player.mo;
      dist := TDelphiRoutines._SHR(TMapUtilRoutines.P_AproxDistance(actor.x - victim.x, actor.y - victim.y), FRACBITS + 6);
      // Tested in tile units (64 pixels)
      if dist < actor.args[3] then    // In tremor radius
        THexenActionState.localQuakeHappening[playnum] := richters;

      // Check if in damage radius
      if (dist < actor.args[2]) and (victim.z <= victim.floorz) then
      begin
        if TEngineRandomRoutines.P_Random < 50 then
          TInteractionRoutines.P_DamageMobj(victim, nil, nil, TEngineMapBlockRoutines.HITDICE(1));
        // Thrust player around
        rnd := TEngineRandomRoutines.P_Random;
        an := victim.angle + ANG1 * rnd;
        TCommonMovementActions.P_ThrustMobj(victim, an, TDelphiRoutines._SHL(richters, FRACBITS - 1));
      end;
    end;
  end
  else
  begin
    for playnum := 0 to MAXPLAYERS - 1 do
      THexenActionState.localQuakeHappening[playnum] := 0;
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
  end;
end;

//
// Teleport other stuff
//

const
  TELEPORT_LIFE = 1;

//==============================================================================
//
// A_TeloSpawn
//
//==============================================================================
class procedure THexenActions.A_TeloSpawn(actor: Pmobj_t; typ: integer);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, typ);
  if mo <> nil then
  begin
    mo.special1 := TELEPORT_LIFE;      // Lifetime countdown
    mo.angle := actor.angle;
    mo.target := actor.target;
    mo.momx := actor.momx div 2;
    mo.momy := actor.momy div 2;
    mo.momz := actor.momz div 2;
  end;
end;

//==============================================================================
//
// A_TeloSpawnA
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnA(actor: Pmobj_t);
begin
  A_TeloSpawn(actor, Ord(MT_TELOTHER_FX2));
end;

//==============================================================================
//
// A_TeloSpawnB
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnB(actor: Pmobj_t);
begin
  A_TeloSpawn(actor, Ord(MT_TELOTHER_FX3));
end;

//==============================================================================
//
// A_TeloSpawnC
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnC(actor: Pmobj_t);
begin
  A_TeloSpawn(actor, Ord(MT_TELOTHER_FX4));
end;

//==============================================================================
//
// A_TeloSpawnD
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnD(actor: Pmobj_t);
begin
  A_TeloSpawn(actor, Ord(MT_TELOTHER_FX5));
end;

//==============================================================================
//
// A_CheckTeleRing
//
//==============================================================================
class procedure THexenActions.A_CheckTeleRing(actor: Pmobj_t);
begin
  dec(actor.special1);
  if actor.special1 <= 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));
end;

//==============================================================================
// P_SpawnDirt
//
// Dirt stuff
//
//==============================================================================
class procedure THexenActions.P_SpawnDirt(actor: Pmobj_t; radius: fixed_t);
var
  x, y, z: fixed_t;
  dtype: mobjtype_t;
  mo: Pmobj_t;
  angle: angle_t;
begin
  angle := TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 5);    //  shl 24  shr 19
  x := actor.x + TEngineFixedRoutines.FixedMul(radius, TEngineTableRoutines.finecosine[angle]);
  y := actor.y + TEngineFixedRoutines.FixedMul(radius, TEngineTableRoutines.finesine[angle]);
  z := actor.z + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
  case TEngineRandomRoutines.P_Random and 6 of
    0: dtype := MT_DIRT1;
    1: dtype := MT_DIRT2;
    2: dtype := MT_DIRT3;
    3: dtype := MT_DIRT4;
    4: dtype := MT_DIRT5;
  else
    dtype := MT_DIRT6;
  end;
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(dtype));
  if mo <> nil then
    mo.momz := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 10);
end;

//==============================================================================
// A_ThrustInitUp
//
// Thrust floor stuff
//
// Thrust Spike Variables
//    special1    pointer to dirt clump mobj
//    special2    speed of raise
//    args[0]    0 := lowered,  1 := raised
//    args[1]    0 := normal,   1 := bloody
//
//==============================================================================
class procedure THexenActions.A_ThrustInitUp(actor: Pmobj_t);
begin
  actor.special2 := 5;    // Raise speed
  actor.args[0] := 1;    // Mark as up
  actor.floorclip := 0;
  actor.flags := MF_SOLID;
  actor.flags2 := MF2_NOTELEPORT or MF2_FLOORCLIP;
  actor.special1 := 0;
end;

//==============================================================================
//
// A_ThrustInitDn
//
//==============================================================================
class procedure THexenActions.A_ThrustInitDn(actor: Pmobj_t);
var
  mo: Pmobj_t;
begin
  actor.special2 := 5;    // Raise speed
  actor.args[0] := 0;    // Mark as down
  actor.floorclip := actor.info.height;
  actor.flags := 0;
  actor.flags2 := MF2_NOTELEPORT or MF2_FLOORCLIP or MF2_DONTDRAW;
  mo := TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(MT_DIRTCLUMP));
  actor.special1 := NativeInt(mo);
end;

//==============================================================================
//
// A_ThrustRaise
//
//==============================================================================
class procedure THexenActions.A_ThrustRaise(actor: Pmobj_t);
begin
  if THexenMonsterActions.A_RaiseMobj(actor) then
  begin  // Reached it's target height
    actor.args[0] := 1;
    if actor.args[1] <> 0 then
      TMobjBaseRoutines.P_SetMobjStateNF(actor, S_BTHRUSTINIT2_1)
    else
      TMobjBaseRoutines.P_SetMobjStateNF(actor, S_THRUSTINIT2_1);
  end;

  // Lose the dirt clump
  if (actor.floorclip < actor.height) and (actor.special1 <> 0) then
  begin
    TMobjBaseRoutines.P_RemoveMobj(Pmobj_t(actor.special1));
    actor.special1 := 0;
  end;

  // Spawn some dirt
  if TEngineRandomRoutines.P_Random < 40 then
    P_SpawnDirt(actor, actor.radius);
  inc(actor.special2);              // Increase raise speed
end;

//==============================================================================
//
// A_ThrustLower
//
//==============================================================================
class procedure THexenActions.A_ThrustLower(actor: Pmobj_t);
begin
  if THexenMonsterActions.A_SinkMobj(actor) then
  begin
    actor.args[0] := 0;
    if actor.args[1] <> 0 then
      TMobjBaseRoutines.P_SetMobjStateNF(actor, S_BTHRUSTINIT1_1)
    else
      TMobjBaseRoutines.P_SetMobjStateNF(actor, S_THRUSTINIT1_1);
  end;
end;

//==============================================================================
//
// A_ThrustBlock
//
//==============================================================================
class procedure THexenActions.A_ThrustBlock(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_ThrustImpale
//
//==============================================================================
class procedure THexenActions.A_ThrustImpale(actor: Pmobj_t);
begin
  // Impale all shootables in radius
  TMapRoutines.PIT_ThrustSpike(actor);
end;

//==============================================================================
//
// A_SoAExplode - Suit of Armor Explode
//
//==============================================================================
class procedure THexenActions.A_SoAExplode(actor: Pmobj_t);
var
  mo: Pmobj_t;
  i: integer;
  LX, LY, LZ: fixed_t;
begin
  for i := 0 to 9 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := actor.z + (TEngineRandomRoutines.P_Random * actor.height div 256);
    LY := actor.y + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 12);
    LX := actor.x + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 12);
    mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ZARMORCHUNK));
    TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.spawnstate + i));
    if mo <> nil then
    begin
      mo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * FRACUNIT;
      mo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      mo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;

  if actor.args[0] <> 0 then
  begin // Spawn an item
    if not TGameSession.NoMonsters or (TInfoRoutines.mobjinfo[Ord(TranslateThingType[actor.args[0]])].flags and MF_COUNTKILL = 0) then
    begin // Only spawn monsters if not -nomonsters
      TMobjBaseRoutines.P_SpawnMobj(actor.x, actor.y, actor.z, Ord(TranslateThingType[actor.args[0]]));
    end;
  end;
  TSoundRoutines.S_StartSound(mo, Ord(SFX_SUITOFARMOR_BREAK));
  TMobjBaseRoutines.P_RemoveMobj(actor);
end;

//==============================================================================
//
// A_BellReset1
//
//==============================================================================
class procedure THexenActions.A_BellReset1(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_NOGRAVITY;
  actor.height := actor.height * 4;
end;

//==============================================================================
//
// A_BellReset2
//
//==============================================================================
class procedure THexenActions.A_BellReset2(actor: Pmobj_t);
begin
  actor.flags := actor.flags or MF_SHOOTABLE;
  actor.flags := actor.flags and not MF_CORPSE;
  actor.health := 5;
end;

//==============================================================================
//
// A_FlameCheck
//
//==============================================================================
class procedure THexenActions.A_FlameCheck(actor: Pmobj_t);
begin
  dec(actor.args[0]);
  if actor.args[0] <= 0 then // Called every 8 tics // JVAL SOS
    TMobjBaseRoutines.P_SetMobjState(actor, S_NULL);
end;

//==============================================================================
// A_BatSpawnInit
//
// Bat Spawner Variables
//  special1  frequency counter
//  special2
//  args[0]    frequency of spawn (1=fastest, 10=slowest)
//  args[1]    spread angle (0..255)
//  args[2]
//  args[3]    duration of bats (in octics)
//  args[4]    turn amount per move (in degrees)
//
// Bat Variables
//  special2  lifetime counter
//  args[4]   turn amount per move (in degrees)
//
//==============================================================================
class procedure THexenActions.A_BatSpawnInit(actor: Pmobj_t);
begin
  actor.special1 := 0;  // Frequency count
end;

//==============================================================================
//
// A_BatSpawn
//
//==============================================================================
class procedure THexenActions.A_BatSpawn(actor: Pmobj_t);
var
  mo: Pmobj_t;
  delta: integer;
  angle: byte;
begin
  // Countdown until next spawn
  dec(actor.special1);
  if actor.special1 > 0 then
    exit;
  actor.special1 := actor.args[0];    // Reset frequency count

  delta := actor.args[1];
  if delta = 0 then
    delta := 1;
  angle := actor.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random mod delta) - (delta div 2), 24);
  mo := TMobjRoutines.P_SpawnMissileAngle(actor, Ord(MT_BAT), angle, 0);
  if mo <> nil then
  begin
    mo.args[0] := TEngineRandomRoutines.P_Random and 63;      // floatbob index
    mo.args[4] := actor.args[4];        // turn degrees
    mo.special2 := actor.args[3] * 8;   // Set lifetime
    mo.target := actor;
  end;
end;

//==============================================================================
//
// A_BatMove
//
//==============================================================================
class procedure THexenActions.A_BatMove(actor: Pmobj_t);
var
  newangle: angle_t;
  speed: fixed_t;
begin
  if actor.special2 < 0 then
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.deathstate));

  dec(actor.special2, 2);    // Called every 2 tics

  if TEngineRandomRoutines.P_Random < 128 then
    newangle := actor.angle + ANG1 * actor.args[4]
  else
    newangle := actor.angle - ANG1 * actor.args[4];

  // Adjust momentum vector to new direction
  newangle := newangle shr ANGLETOFINESHIFT;
  speed := TEngineFixedRoutines.FixedMul(actor.info.speed, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 10));
  actor.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[newangle]);
  actor.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[newangle]);

  if TEngineRandomRoutines.P_Random < 15 then
    TSoundRoutines.S_StartSound(actor, Ord(SFX_BAT_SCREAM));

  // Handle Z movement
  actor.z := actor.target.z + 2 * FloatBobOffsets[actor.args[0]];
  actor.args[0] := (actor.args[0] + 3) and 63;
end;

//==============================================================================
//
// A_TreeDeath
//
//==============================================================================
class procedure THexenActions.A_TreeDeath(actor: Pmobj_t);
begin
  if actor.flags2 and MF2_FIREDAMAGE = 0 then
  begin
    actor.height := actor.height * 4;
    actor.flags := actor.flags or MF_SHOOTABLE;
    actor.flags := actor.flags and not (MF_CORPSE + MF_DROPOFF);
    actor.health := 35;
  end
  else
    TMobjBaseRoutines.P_SetMobjState(actor, statenum_t(actor.info.meleestate));
end;

end.

