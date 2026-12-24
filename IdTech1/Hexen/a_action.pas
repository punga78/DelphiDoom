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

unit a_action;

{$I Doom32.inc}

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
  THexenActions = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // A_PotteryExplode
    //
    //==============================================================================
    /// <summary>Breaks a pot: spawns 4 to 7 pottery fragments of random shapes thrown with random momentum</summary>
    class procedure A_PotteryExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PotteryChooseBit
    //
    //==============================================================================
    /// <summary>Picks a random pottery fragment death state and a long random wait before it disappears</summary>
    class procedure A_PotteryChooseBit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PotteryCheck
    //
    //==============================================================================
    /// <summary>
    ///   Keeps a pottery fragment waiting while the console player is not looking at it; once seen it returns to the
    ///   previous state
    /// </summary>
    class procedure A_PotteryCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CorpseBloodDrip
    //
    //==============================================================================
    /// <summary>With about half chance per call spawns a drop of blood from the middle of the hanging corpse</summary>
    class procedure A_CorpseBloodDrip(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CorpseExplode
    //
    //==============================================================================
    /// <summary>Bursts a corpse into 4 to 7 corpse bits with random states and momentum</summary>
    class procedure A_CorpseExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafSpawn
    //
    //==============================================================================
    /// <summary>Spawns 1 to 4 random leaves around the actor at random heights, pushed in the actor direction</summary>
    class procedure A_LeafSpawn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafThrust
    //
    //==============================================================================
    /// <summary>Now and then gives a falling leaf a small upward push so it flutters</summary>
    class procedure A_LeafThrust(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LeafCheck
    //
    //==============================================================================
    /// <summary>
    ///   Counts the leaf lifetime and removes it after 20 calls; sometimes pushes it sideways when it does not move
    /// </summary>
    class procedure A_LeafCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeOrbit
    //
    //==============================================================================
    /// <summary>
    ///   Moves a bridge ball along its circular orbit around the bridge center; the ball goes away when the bridge is
    ///   removed
    /// </summary>
    class procedure A_BridgeOrbit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeInit
    //
    //==============================================================================
    /// <summary>
    ///   Creates the orbiting balls of a bridge (BRIDGEBALL) at different start angles, targeted to the bridge
    /// </summary>
    class procedure A_BridgeInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BridgeRemove
    //
    //==============================================================================
    /// <summary>
    ///   Removes the bridge: makes it non-solid and moves it to its free state, which tells the orbiting balls to
    ///   disappear
    /// </summary>
    class procedure A_BridgeRemove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_HideThing
    //
    //==============================================================================
    /// <summary>Makes the thing invisible with the don't draw flag</summary>
    class procedure A_HideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnHideThing
    //
    //==============================================================================
    /// <summary>Makes the thing visible again by clearing the don't draw flag</summary>
    class procedure A_UnHideThing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetShootable
    //
    //==============================================================================
    /// <summary>Makes the thing shootable by clearing the non-shootable flag and setting MF_SHOOTABLE</summary>
    class procedure A_SetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_UnSetShootable
    //
    //==============================================================================
    /// <summary>Makes the thing non-shootable by setting the non-shootable flag and clearing MF_SHOOTABLE</summary>
    class procedure A_UnSetShootable(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SetAltShadow
    //
    //==============================================================================
    /// <summary>Switches the thing from the normal shadow to the alternate shadow translucency</summary>
    class procedure A_SetAltShadow(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ContMobjSound
    //
    //==============================================================================
    /// <summary>
    ///   Plays the looping sound of a Serpent missile, hammer missile or earthquake focus, depending on its type
    /// </summary>
    class procedure A_ContMobjSound(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ESound
    //
    //==============================================================================
    /// <summary>Plays the ambient sound of an environment sound thing (wind for MT_SOUNDWIND)</summary>
    class procedure A_ESound(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // A_Summon
    //
    //==============================================================================
    /// <summary>
    ///   Summons a Maulotaur at the actor position; if it does not fit it is removed and the summon artifact is dropped
    ///   instead
    /// </summary>
    class procedure A_Summon(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FogSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a patch of fog (small, medium or large) at the generator, at the frequency given in its args
    /// </summary>
    class procedure A_FogSpawn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FogMove
    //
    //==============================================================================
    /// <summary>Moves a fog patch with a weaving path, counting down its lifetime until it dies</summary>
    class procedure A_FogMove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagInit
    //
    //==============================================================================
    /// <summary>Spawns the poison cloud of the Flechette at the bag position with its lifetime and size</summary>
    class procedure A_PoisonBagInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagCheck
    //
    //==============================================================================
    /// <summary>Counts down the lifetime of the poison cloud and ends it when time is over</summary>
    class procedure A_PoisonBagCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonBagDamage
    //
    //==============================================================================
    /// <summary>
    ///   Damages everything around the poison cloud with an explosion and makes the cloud bob on the float table
    /// </summary>
    class procedure A_PoisonBagDamage(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_PoisonShroom
    //
    //==============================================================================
    /// <summary>Sets a random long wait between two puffs of a poison mushroom</summary>
    class procedure A_PoisonShroom(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckThrowBomb
    //
    //==============================================================================
    /// <summary>
    ///   Stops the thrown bomb and turns it into a resting thing once it has almost stopped moving in its last bounce
    ///   state
    /// </summary>
    class procedure A_CheckThrowBomb(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_LocalQuake
    //
    //==============================================================================
    /// <summary>
    ///   Starts an earthquake on every thing with the given TID, spawning quake focus things with the settings taken
    ///   from args
    /// </summary>
    class function A_LocalQuake(AArgs: PByteArray; AActor: Pmobj_t): boolean; static;

    //==============================================================================
    //
    // A_Quake
    //
    //==============================================================================
    /// <summary>
    ///   Per-tic earthquake of the focus: shakes and damages the players inside the radius and ends after its duration
    /// </summary>
    class procedure A_Quake(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a Banishment Device effect of the given type that follows the actor path, with a lifetime counter, half
    ///   momentum and the same angle
    /// </summary>
    class procedure A_TeloSpawn(AActor: Pmobj_t; ATyp: integer); static;

    //==============================================================================
    //
    // A_TeloSpawnA
    //
    //==============================================================================
    /// <summary>Spawns the first (FX2) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnA(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnB
    //
    //==============================================================================
    /// <summary>Spawns the second (FX3) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnB(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnC
    //
    //==============================================================================
    /// <summary>Spawns the third (FX4) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnC(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TeloSpawnD
    //
    //==============================================================================
    /// <summary>Spawns the fourth (FX5) effect of the Banishment Device missile trail</summary>
    class procedure A_TeloSpawnD(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_CheckTeleRing
    //
    //==============================================================================
    /// <summary>
    ///   Counts down the lifetime of the Banishment Device ring effect and moves it to its death state at the end
    /// </summary>
    class procedure A_CheckTeleRing(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnDirt
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a random piece of dirt on a circle of the given radius around the actor, thrown up with random momentum
    /// </summary>
    class procedure P_SpawnDirt(AActor: Pmobj_t; ARadius: fixed_t); static;

    //==============================================================================
    //
    // A_ThrustInitUp
    //
    //==============================================================================
    /// <summary>Initial state of a thrust floor spike that starts raised: sets it solid and fully up</summary>
    class procedure A_ThrustInitUp(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustInitDn
    //
    //==============================================================================
    /// <summary>
    ///   Initial state of a thrust floor spike that starts lowered: hides it, clips it into the floor and spawns its
    ///   dirt clump
    /// </summary>
    class procedure A_ThrustInitDn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustRaise
    //
    //==============================================================================
    /// <summary>
    ///   Raises the thrust floor spike each tic and, when fully up, switches to its raised state (bloody variant if
    ///   flagged)
    /// </summary>
    class procedure A_ThrustRaise(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustLower
    //
    //==============================================================================
    /// <summary>
    ///   Lowers the thrust floor spike each tic and, when fully down, switches to its lowered state (bloody variant if
    ///   flagged)
    /// </summary>
    class procedure A_ThrustLower(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustBlock
    //
    //==============================================================================
    /// <summary>Makes the thrust floor spike solid so it blocks things</summary>
    class procedure A_ThrustBlock(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_ThrustImpale
    //
    //==============================================================================
    /// <summary>Impales (damages) the things that touch the thrust floor spike</summary>
    class procedure A_ThrustImpale(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_SoAExplode
    //
    //==============================================================================
    /// <summary>
    ///   Explodes the suit of armor decoration into ten armor chunks thrown at random positions and momentum
    /// </summary>
    class procedure A_SoAExplode(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BellReset1
    //
    //==============================================================================
    /// <summary>First reset of the bell after ringing: makes it float and quadruples the height</summary>
    class procedure A_BellReset1(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BellReset2
    //
    //==============================================================================
    /// <summary>Final reset of the bell: shootable again with 5 health, no longer a corpse</summary>
    class procedure A_BellReset2(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_FlameCheck
    //
    //==============================================================================
    /// <summary>Counts down the flame duration set in args[0] and removes the flame when it ends</summary>
    class procedure A_FlameCheck(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatSpawnInit
    //
    //==============================================================================
    /// <summary>Clears the frequency counter of the bat spawner</summary>
    class procedure A_BatSpawnInit(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatSpawn
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a bat missile at a random angle within the spread from args, at the rate given by the spawner frequency
    /// </summary>
    class procedure A_BatSpawn(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_BatMove
    //
    //==============================================================================
    /// <summary>Moves a bat with random turns left or right, dying when its time is up</summary>
    class procedure A_BatMove(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // A_TreeDeath
    //
    //==============================================================================
    /// <summary>
    ///   Breaks a dead tree: quadruples its height and makes it shootable again, or goes to the melee state if it is
    ///   burning
    /// </summary>
    class procedure A_TreeDeath(AActor: Pmobj_t); static;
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
class procedure THexenActions.A_PotteryExplode(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
begin
  LMo := nil;

  for LI := (TEngineRandomRoutines.P_Random and 3) + 3 downto 0 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_POTTERYBIT1));
    TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 5)));
    if Assigned(LMo) then
    begin
      LMo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
      LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;

  TSoundRoutines.S_StartSound(LMo, Ord(SFX_POTTERY_EXPLODE));

  if AActor.args[0] <> 0 then
  begin // Spawn an item
    if not TGameSession.NoMonsters or
       (TInfoRoutines.mobjinfo[Ord(TranslateThingType[AActor.args[0]])].flags and MF_COUNTKILL = 0) then
    begin // Only spawn monsters if not -nomonsters
      TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(TranslateThingType[AActor.args[0]]));
    end;
  end;
  TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_PotteryChooseBit
//
//==============================================================================
class procedure THexenActions.A_PotteryChooseBit(AActor: Pmobj_t);
begin
  TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate + (TEngineRandomRoutines.P_Random mod 5) + 1));
  AActor.tics := 256 + (TEngineRandomRoutines.P_Random * 2);
end;

//==============================================================================
//
// A_PotteryCheck
//
//==============================================================================
class procedure THexenActions.A_PotteryCheck(AActor: Pmobj_t);
var
  LI: integer;
  LPmo: Pmobj_t;
  LCheck: boolean;
  LRp: angle_t;
  LSt: integer;
begin
  if not TGameSession.NetGame then
  begin
    LPmo := TGameSession.Players[TGameSession.ConsolePlayer].mo;
    LRp := TRendererMain.R_PointToAngle2(LPmo.x, LPmo.y, AActor.x, AActor.y);
    if LRp > LPmo.angle then
      LCheck := LRp - LPmo.angle <= ANG45
    else
      LCheck := LPmo.angle - LRp <= ANG45;
    if LCheck and TSightRoutines.P_CheckSight(AActor, LPmo) then
    begin // Previous state (pottery bit waiting state)
      LSt := (NativeInt(AActor.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t);
      dec(LSt);
      TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LSt));
    end
    else
    begin
      exit;
    end;
  end
  else
  begin
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if not TGameSession.PlayerInGame[LI] then
      begin
        continue;
      end;
      LPmo := TGameSession.Players[LI].mo;
      LRp := TRendererMain.R_PointToAngle2(LPmo.x, LPmo.y, AActor.x, AActor.y);
      if LRp > LPmo.angle then
        LCheck := LRp - LPmo.angle <= ANG45
      else
        LCheck := LPmo.angle - LRp <= ANG45;
      if LCheck and TSightRoutines.P_CheckSight(AActor, LPmo) then
      begin // Previous state (pottery bit waiting state)
        LSt := (NativeInt(AActor.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t);
        dec(LSt);
        TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(LSt));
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
class procedure THexenActions.A_CorpseBloodDrip(AActor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random <= 128 then
    TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + AActor.height div 2, Ord(MT_CORPSEBLOODDRIP));
end;

//==============================================================================
//
// A_CorpseExplode
//
//==============================================================================
class procedure THexenActions.A_CorpseExplode(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
begin
  for LI := (TEngineRandomRoutines.P_Random and 3) + 3 downto 0 do
  begin
    LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_CORPSEBIT));
    TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + (TEngineRandomRoutines.P_Random mod 3)));
    if Assigned(LMo) then
    begin
      LMo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
      LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;
  // Spawn a skull
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_CORPSEBIT));
  TMobjBaseRoutines.P_SetMobjState(LMo, S_CORPSEBIT_4);
  if Assigned(LMo) then
  begin
    LMo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * (3 * FRACUNIT div 4);
    LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    TSoundRoutines.S_StartSound(LMo, Ord(SFX_FIRED_DEATH));
  end;
  TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_LeafSpawn
//
//==============================================================================
class procedure THexenActions.A_LeafSpawn(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
  LX, LY, LZ: fixed_t;
  LType: integer;
begin

  for LI := (TEngineRandomRoutines.P_Random and 3) + 1 downto 0 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LType := Ord(MT_LEAF1) + (TEngineRandomRoutines.P_Random and 1);
    LZ := AActor.z + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 14);
    LY := AActor.y + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 14);
    LX := AActor.x + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 14);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LType);
    if Assigned(LMo) then
    begin
      TCommonMovementActions.P_ThrustMobj(LMo, AActor.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + 3 * FRACUNIT);
      LMo.target := AActor;
      LMo.special1 := 0;
    end;
  end;
end;

//==============================================================================
//
// A_LeafThrust
//
//==============================================================================
class procedure THexenActions.A_LeafThrust(AActor: Pmobj_t);
begin
  if TEngineRandomRoutines.P_Random <= 96 then
    AActor.momz := AActor.momz + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
end;

//==============================================================================
//
// A_LeafCheck
//
//==============================================================================
class procedure THexenActions.A_LeafCheck(AActor: Pmobj_t);
begin
  inc(AActor.special1);
  if AActor.special1 >= 20 then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
    exit;
  end;
  if TEngineRandomRoutines.P_Random > 64 then
  begin
    if (AActor.momx = 0) and (AActor.momy = 0) then
      TCommonMovementActions.P_ThrustMobj(AActor, AActor.target.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT);
    exit;
  end;
  TMobjBaseRoutines.P_SetMobjState(AActor, S_LEAF1_8);
  AActor.momz := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
  TCommonMovementActions.P_ThrustMobj(AActor, AActor.target.angle, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + 2 * FRACUNIT);
  AActor.flags := AActor.flags or MF_MISSILE;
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
class procedure THexenActions.A_BridgeOrbit(AActor: Pmobj_t);
begin
  if AActor.target.special1 <> 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);

  AActor.args[0] := AActor.args[0] + 3;
  AActor.x := AActor.target.x + orbitTableX[AActor.args[0]];
  AActor.y := AActor.target.y + orbitTableY[AActor.args[0]];
  AActor.z := AActor.target.z;
end;

//==============================================================================
//
// A_BridgeInit
//
//==============================================================================
class procedure THexenActions.A_BridgeInit(AActor: Pmobj_t);
var
  LStartangle: byte;
  LBall1, LBall2, LBall3: Pmobj_t;
  LCx, LCy, LCz: fixed_t;
begin
//  GenerateOrbitTable;
  LCx := AActor.x;
  LCy := AActor.y;
  LCz := AActor.z;
  LStartangle := TEngineRandomRoutines.P_Random;
  AActor.special1 := 0;

  // Spawn triad into world
  LBall1 := TMobjBaseRoutines.P_SpawnMobj(LCx, LCy, LCz, Ord(MT_BRIDGEBALL));
  LBall1.args[0] := LStartangle;
  LBall1.target := AActor;

  LBall2 := TMobjBaseRoutines.P_SpawnMobj(LCx, LCy, LCz, Ord(MT_BRIDGEBALL));
  LBall2.args[0] := (LStartangle + 85) and 255;
  LBall2.target := AActor;

  LBall3 := TMobjBaseRoutines.P_SpawnMobj(LCx, LCy, LCz, Ord(MT_BRIDGEBALL));
  LBall3.args[0] := (LStartangle + 170) and 255;
  LBall3.target := AActor;

  A_BridgeOrbit(LBall1);
  A_BridgeOrbit(LBall2);
  A_BridgeOrbit(LBall3);
end;

//==============================================================================
//
// A_BridgeRemove
//
//==============================================================================
class procedure THexenActions.A_BridgeRemove(AActor: Pmobj_t);
begin
  AActor.special1 := 1; // Removing the bridge
  AActor.flags := AActor.flags and not MF_SOLID;
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREE_BRIDGE1);
end;

//==============================================================================
//
// A_HideThing
//
//==============================================================================
class procedure THexenActions.A_HideThing(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 or MF2_DONTDRAW;
end;

//==============================================================================
//
// A_UnHideThing
//
//==============================================================================
class procedure THexenActions.A_UnHideThing(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 and not MF2_DONTDRAW;
end;

//==============================================================================
//
// A_SetShootable
//
//==============================================================================
class procedure THexenActions.A_SetShootable(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 and not MF2_NONSHOOTABLE;
  AActor.flags := AActor.flags or MF_SHOOTABLE;
end;

//==============================================================================
//
// A_UnSetShootable
//
//==============================================================================
class procedure THexenActions.A_UnSetShootable(AActor: Pmobj_t);
begin
  AActor.flags2 := AActor.flags2 or MF2_NONSHOOTABLE;
  AActor.flags := AActor.flags and not MF_SHOOTABLE;
end;

//==============================================================================
//
// A_SetAltShadow
//
//==============================================================================
class procedure THexenActions.A_SetAltShadow(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags and not MF_SHADOW;
  AActor.flags := AActor.flags or MF_ALTSHADOW;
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
class procedure THexenActions.A_ContMobjSound(AActor: Pmobj_t);
begin
  case AActor._type of
    Ord(MT_SERPENTFX):
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_SERPENTFX_CONTINUOUS));
    Ord(MT_HAMMER_MISSILE):
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_FIGHTER_HAMMER_CONTINUOUS));
    Ord(MT_QUAKE_FOCUS):
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_EARTHQUAKE));
  end;
end;

//==============================================================================
//
// PROC A_ESound
//
//==============================================================================
class procedure THexenActions.A_ESound(AMo: Pmobj_t);
var
  LSound: integer;
begin
  if AMo._type = Ord(MT_SOUNDWIND) then
  begin
    LSound := Ord(SFX_WIND);
    TSoundRoutines.S_StartSound(AMo, LSound);
  end;
end;

//==============================================================================
// A_Summon
//
// Summon Minotaur -- see p_enemy for variable descriptions
//
//==============================================================================
class procedure THexenActions.A_Summon(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LMaster: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_MINOTAUR));
  if Assigned(LMo) then
  begin
    if not TMapBaseRoutines.P_TestMobjLocation(LMo) or (AActor.special1 = 0) then
    begin // Didn't fit - change back to artifact
      TMobjBaseRoutines.P_SetMobjState(LMo, S_NULL);
      LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_SUMMONMAULATOR));
      if Assigned(LMo) then
        LMo.flags2 := LMo.flags2 or MF2_DROPPED;
    end;

    TDelphiRoutines.memcpy(@LMo.args, @TTickState.LevelTime, SizeOf(TTickState.LevelTime));
    if AActor.special1 <> 0 then // JVAL
    begin
      LMaster := Pmobj_t(AActor.special1);
      if LMaster.flags and MF_CORPSE <> 0 then
      begin  // Master dead
        LMo.special1 := 0;    // No master
      end
      else
      begin
        LMo.special1 := AActor.special1;    // Pointer to master (mobj_t *)
        TInterRoutines.P_GivePower(LMaster.player, pw_minotaur);
      end;

      // Make smoke puff
      TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_MNTRSMOKE));
      TSoundRoutines.S_StartSound(AActor, Ord(SFX_MAULATOR_ACTIVE));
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
class procedure THexenActions.A_FogSpawn(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LDelta: byte;
begin
  if AActor.special1 > 1 then
  begin
    dec(AActor.special1);
    exit;
  end;

  LMo := nil;
  AActor.special1 := AActor.args[2];    // Reset frequency count

  case TEngineRandomRoutines.P_Random and 3 of
    0: LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_FOGPATCHS));
    1: LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_FOGPATCHM));
    2: LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_FOGPATCHL));
  end;

  if Assigned(LMo) then
  begin
    LDelta := AActor.args[1];
    if LDelta = 0 then
      LDelta := 1;
    LMo.angle := AActor.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random mod LDelta) - (LDelta div 2), 24);
    LMo.target := AActor;
    if AActor.args[0] < 1 then
      AActor.args[0] := 1;
    LMo.args[0] := (TEngineRandomRoutines.P_Random mod AActor.args[0]) + 1; // Random speed
    LMo.args[3] := AActor.args[3];                    // Set lifetime
    LMo.args[4] := 1;                                // Set to moving
    LMo.special2 := TEngineRandomRoutines.P_Random and 63;
  end;
end;

//==============================================================================
//
// A_FogMove
//
//==============================================================================
class procedure THexenActions.A_FogMove(AActor: Pmobj_t);
var
  LSpeed: integer;
  LAngle: angle_t;
  LWeaveindex: integer;
begin
  if AActor.args[4] = 0 then
    exit;

  if AActor.args[3] <= 0 then
  begin
    TMobjBaseRoutines.P_SetMobjStateNF(AActor, statenum_t(AActor.info.deathstate));
    exit;
  end;

  dec(AActor.args[3]);

  if AActor.args[3] mod 4 = 0 then
  begin
    LWeaveindex := AActor.special2;
    AActor.z := AActor.z + FloatBobOffsets[LWeaveindex] div 2;
    AActor.special2 := (LWeaveindex + 1) and 63;
  end;

  LSpeed := TDelphiRoutines._SHL(AActor.args[0], FRACBITS);

  LAngle := AActor.angle shr ANGLETOFINESHIFT;
  AActor.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAngle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAngle]);
end;

//==============================================================================
//
// A_PoisonBagInit
//
//==============================================================================
class procedure THexenActions.A_PoisonBagInit(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z + 28 * FRACUNIT, Ord(MT_POISONCLOUD));
  if not Assigned(LMo) then
    exit;

  LMo.momx := 1; // missile objects must move to impact other objects
  LMo.special1 := 24 + (TEngineRandomRoutines.P_Random and 7);
  LMo.special2 := 0;
  LMo.target := AActor.target;
  LMo.radius := 20 * FRACUNIT;
  LMo.height := 30 * FRACUNIT;
  LMo.flags := LMo.flags and not MF_NOCLIP;
end;

//==============================================================================
//
// A_PoisonBagCheck
//
//==============================================================================
class procedure THexenActions.A_PoisonBagCheck(AActor: Pmobj_t);
begin
  dec(AActor.special1); // JVAL SOS
  if AActor.special1 = 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, S_POISONCLOUD_X1);
end;

//==============================================================================
//
// A_PoisonBagDamage
//
//==============================================================================
class procedure THexenActions.A_PoisonBagDamage(AActor: Pmobj_t);
var
  LBobIndex: integer;
begin
  THexenMonsterActions.A_Explode(AActor);

  LBobIndex := AActor.special2;
  AActor.z := AActor.z + TDelphiRoutines._SHR(FloatBobOffsets[LBobIndex], 4);
  AActor.special2 := (LBobIndex + 1) and 63;
end;

//==============================================================================
//
// A_PoisonShroom
//
//==============================================================================
class procedure THexenActions.A_PoisonShroom(AActor: Pmobj_t);
begin
  AActor.tics := 128 + 2 * TEngineRandomRoutines.P_Random;
end;

//==============================================================================
//
// A_CheckThrowBomb
//
//==============================================================================
class procedure THexenActions.A_CheckThrowBomb(AActor: Pmobj_t);
begin
  if (abs(AActor.momx) < 3 * FRACUNIT div 2) and (abs(AActor.momy) < 3 * FRACUNIT div 2) and
     (AActor.momz < 2 * FRACUNIT) and
     (AActor.state = @TInfoRoutines.states[Ord(S_THROWINGBOMB6)]) then
  begin
    TMobjBaseRoutines.P_SetMobjState(AActor, S_THROWINGBOMB7);
    AActor.z := AActor.floorz;
    AActor.momz := 0;
    AActor.flags2 := AActor.flags2 and not MF2_FLOORBOUNCE;
    AActor.flags := AActor.flags and not MF_MISSILE;
  end;
  dec(AActor.health);
  if AActor.health <= 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));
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
class function THexenActions.A_LocalQuake(AArgs: PByteArray; AActor: Pmobj_t): boolean;
var
  LFocus, LTarget: Pmobj_t;
  LLastfound: integer;
begin
  result := false;
  LLastfound := 0;
  // Find all quake foci
  repeat
    LTarget := P_FindMobjFromTID(AArgs[4], @LLastfound);
    if Assigned(LTarget) then
    begin
      LFocus := TMobjBaseRoutines.P_SpawnMobj(LTarget.x, LTarget.y, LTarget.z, Ord(MT_QUAKE_FOCUS));
      if Assigned(LFocus) then
      begin
        LFocus.args[0] := AArgs[0];
        LFocus.args[1] := AArgs[1] div 2;  // decremented every 2 tics
        LFocus.args[2] := AArgs[2];
        LFocus.args[3] := AArgs[3];
        LFocus.args[4] := AArgs[4];
        result := true;
      end;
    end;
  until not Assigned(LTarget);
end;

//==============================================================================
//
// A_Quake
//
//==============================================================================
class procedure THexenActions.A_Quake(AActor: Pmobj_t);
var
  LAn: angle_t;
  LPlayer: Pplayer_t;
  LVictim: Pmobj_t;
  LRichters: integer;
  LPlaynum: integer;
  LDist: fixed_t;
  LRnd: Cardinal;
begin
  LRichters := AActor.args[0];

  dec(AActor.args[1]);
  if AActor.args[1] > 0 then
  begin
    for LPlaynum := 0 to MAXPLAYERS - 1 do
    begin
      LPlayer := @TGameSession.Players[LPlaynum];
      if not TGameSession.PlayerInGame[LPlaynum] then
        continue;

      LVictim := LPlayer.mo;
      LDist := TDelphiRoutines._SHR(TMapUtilRoutines.P_AproxDistance(AActor.x - LVictim.x, AActor.y - LVictim.y), FRACBITS + 6);
      // Tested in tile units (64 pixels)
      if LDist < AActor.args[3] then    // In tremor radius
        THexenActionState.localQuakeHappening[LPlaynum] := LRichters;

      // Check if in damage radius
      if (LDist < AActor.args[2]) and (LVictim.z <= LVictim.floorz) then
      begin
        if TEngineRandomRoutines.P_Random < 50 then
          TInteractionRoutines.P_DamageMobj(LVictim, nil, nil, TEngineMapBlockRoutines.HITDICE(1));
        // Thrust player around
        LRnd := TEngineRandomRoutines.P_Random;
        LAn := LVictim.angle + ANG1 * LRnd;
        TCommonMovementActions.P_ThrustMobj(LVictim, LAn, TDelphiRoutines._SHL(LRichters, FRACBITS - 1));
      end;
    end;
  end
  else
  begin
    for LPlaynum := 0 to MAXPLAYERS - 1 do
      THexenActionState.localQuakeHappening[LPlaynum] := 0;
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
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
class procedure THexenActions.A_TeloSpawn(AActor: Pmobj_t; ATyp: integer);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, ATyp);
  if Assigned(LMo) then
  begin
    LMo.special1 := TELEPORT_LIFE;      // Lifetime countdown
    LMo.angle := AActor.angle;
    LMo.target := AActor.target;
    LMo.momx := AActor.momx div 2;
    LMo.momy := AActor.momy div 2;
    LMo.momz := AActor.momz div 2;
  end;
end;

//==============================================================================
//
// A_TeloSpawnA
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnA(AActor: Pmobj_t);
begin
  A_TeloSpawn(AActor, Ord(MT_TELOTHER_FX2));
end;

//==============================================================================
//
// A_TeloSpawnB
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnB(AActor: Pmobj_t);
begin
  A_TeloSpawn(AActor, Ord(MT_TELOTHER_FX3));
end;

//==============================================================================
//
// A_TeloSpawnC
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnC(AActor: Pmobj_t);
begin
  A_TeloSpawn(AActor, Ord(MT_TELOTHER_FX4));
end;

//==============================================================================
//
// A_TeloSpawnD
//
//==============================================================================
class procedure THexenActions.A_TeloSpawnD(AActor: Pmobj_t);
begin
  A_TeloSpawn(AActor, Ord(MT_TELOTHER_FX5));
end;

//==============================================================================
//
// A_CheckTeleRing
//
//==============================================================================
class procedure THexenActions.A_CheckTeleRing(AActor: Pmobj_t);
begin
  dec(AActor.special1);
  if AActor.special1 <= 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));
end;

//==============================================================================
// P_SpawnDirt
//
// Dirt stuff
//
//==============================================================================
class procedure THexenActions.P_SpawnDirt(AActor: Pmobj_t; ARadius: fixed_t);
var
  LX, LY, LZ: fixed_t;
  LDtype: mobjtype_t;
  LMo: Pmobj_t;
  LAngle: angle_t;
begin
  LAngle := TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random, 5);    //  shl 24  shr 19
  LX := AActor.x + TEngineFixedRoutines.FixedMul(ARadius, TEngineTableRoutines.finecosine[LAngle]);
  LY := AActor.y + TEngineFixedRoutines.FixedMul(ARadius, TEngineTableRoutines.finesine[LAngle]);
  LZ := AActor.z + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 9) + FRACUNIT;
  case TEngineRandomRoutines.P_Random and 6 of
    0: LDtype := MT_DIRT1;
    1: LDtype := MT_DIRT2;
    2: LDtype := MT_DIRT3;
    3: LDtype := MT_DIRT4;
    4: LDtype := MT_DIRT5;
  else
    LDtype := MT_DIRT6;
  end;
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(LDtype));
  if Assigned(LMo) then
    LMo.momz := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 10);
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
class procedure THexenActions.A_ThrustInitUp(AActor: Pmobj_t);
begin
  AActor.special2 := 5;    // Raise speed
  AActor.args[0] := 1;    // Mark as up
  AActor.floorclip := 0;
  AActor.flags := MF_SOLID;
  AActor.flags2 := MF2_NOTELEPORT or MF2_FLOORCLIP;
  AActor.special1 := 0;
end;

//==============================================================================
//
// A_ThrustInitDn
//
//==============================================================================
class procedure THexenActions.A_ThrustInitDn(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  AActor.special2 := 5;    // Raise speed
  AActor.args[0] := 0;    // Mark as down
  AActor.floorclip := AActor.info.height;
  AActor.flags := 0;
  AActor.flags2 := MF2_NOTELEPORT or MF2_FLOORCLIP or MF2_DONTDRAW;
  LMo := TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(MT_DIRTCLUMP));
  AActor.special1 := NativeInt(LMo);
end;

//==============================================================================
//
// A_ThrustRaise
//
//==============================================================================
class procedure THexenActions.A_ThrustRaise(AActor: Pmobj_t);
begin
  if THexenMonsterActions.A_RaiseMobj(AActor) then
  begin  // Reached it's target height
    AActor.args[0] := 1;
    if AActor.args[1] <> 0 then
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_BTHRUSTINIT2_1)
    else
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_THRUSTINIT2_1);
  end;

  // Lose the dirt clump
  if (AActor.floorclip < AActor.height) and (AActor.special1 <> 0) then
  begin
    TMobjBaseRoutines.P_RemoveMobj(Pmobj_t(AActor.special1));
    AActor.special1 := 0;
  end;

  // Spawn some dirt
  if TEngineRandomRoutines.P_Random < 40 then
    P_SpawnDirt(AActor, AActor.radius);
  inc(AActor.special2);              // Increase raise speed
end;

//==============================================================================
//
// A_ThrustLower
//
//==============================================================================
class procedure THexenActions.A_ThrustLower(AActor: Pmobj_t);
begin
  if THexenMonsterActions.A_SinkMobj(AActor) then
  begin
    AActor.args[0] := 0;
    if AActor.args[1] <> 0 then
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_BTHRUSTINIT1_1)
    else
      TMobjBaseRoutines.P_SetMobjStateNF(AActor, S_THRUSTINIT1_1);
  end;
end;

//==============================================================================
//
// A_ThrustBlock
//
//==============================================================================
class procedure THexenActions.A_ThrustBlock(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SOLID;
end;

//==============================================================================
//
// A_ThrustImpale
//
//==============================================================================
class procedure THexenActions.A_ThrustImpale(AActor: Pmobj_t);
begin
  // Impale all shootables in radius
  TMapRoutines.PIT_ThrustSpike(AActor);
end;

//==============================================================================
//
// A_SoAExplode - Suit of Armor Explode
//
//==============================================================================
class procedure THexenActions.A_SoAExplode(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LI: integer;
  LX, LY, LZ: fixed_t;
begin
  for LI := 0 to 9 do
  begin
    // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
    LZ := AActor.z + (TEngineRandomRoutines.P_Random * AActor.height div 256);
    LY := AActor.y + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 12);
    LX := AActor.x + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 12);
    LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_ZARMORCHUNK));
    TMobjBaseRoutines.P_SetMobjState(LMo, statenum_t(LMo.info.spawnstate + LI));
    if Assigned(LMo) then
    begin
      LMo.momz := ((TEngineRandomRoutines.P_Random and 7) + 5) * FRACUNIT;
      LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
      LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, FRACBITS - 6);
    end;
  end;

  if AActor.args[0] <> 0 then
  begin // Spawn an item
    if not TGameSession.NoMonsters or (TInfoRoutines.mobjinfo[Ord(TranslateThingType[AActor.args[0]])].flags and MF_COUNTKILL = 0) then
    begin // Only spawn monsters if not -nomonsters
      TMobjBaseRoutines.P_SpawnMobj(AActor.x, AActor.y, AActor.z, Ord(TranslateThingType[AActor.args[0]]));
    end;
  end;
  TSoundRoutines.S_StartSound(LMo, Ord(SFX_SUITOFARMOR_BREAK));
  TMobjBaseRoutines.P_RemoveMobj(AActor);
end;

//==============================================================================
//
// A_BellReset1
//
//==============================================================================
class procedure THexenActions.A_BellReset1(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_NOGRAVITY;
  AActor.height := AActor.height * 4;
end;

//==============================================================================
//
// A_BellReset2
//
//==============================================================================
class procedure THexenActions.A_BellReset2(AActor: Pmobj_t);
begin
  AActor.flags := AActor.flags or MF_SHOOTABLE;
  AActor.flags := AActor.flags and not MF_CORPSE;
  AActor.health := 5;
end;

//==============================================================================
//
// A_FlameCheck
//
//==============================================================================
class procedure THexenActions.A_FlameCheck(AActor: Pmobj_t);
begin
  dec(AActor.args[0]);
  if AActor.args[0] <= 0 then // Called every 8 tics // JVAL SOS
    TMobjBaseRoutines.P_SetMobjState(AActor, S_NULL);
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
class procedure THexenActions.A_BatSpawnInit(AActor: Pmobj_t);
begin
  AActor.special1 := 0;  // Frequency count
end;

//==============================================================================
//
// A_BatSpawn
//
//==============================================================================
class procedure THexenActions.A_BatSpawn(AActor: Pmobj_t);
var
  LMo: Pmobj_t;
  LDelta: integer;
  LAngle: byte;
begin
  // Countdown until next spawn
  dec(AActor.special1);
  if AActor.special1 > 0 then
    exit;
  AActor.special1 := AActor.args[0];    // Reset frequency count

  LDelta := AActor.args[1];
  if LDelta = 0 then
    LDelta := 1;
  LAngle := AActor.angle + TDelphiRoutines._SHLW((TEngineRandomRoutines.P_Random mod LDelta) - (LDelta div 2), 24);
  LMo := TMobjRoutines.P_SpawnMissileAngle(AActor, Ord(MT_BAT), LAngle, 0);
  if Assigned(LMo) then
  begin
    LMo.args[0] := TEngineRandomRoutines.P_Random and 63;      // floatbob index
    LMo.args[4] := AActor.args[4];        // turn degrees
    LMo.special2 := AActor.args[3] * 8;   // Set lifetime
    LMo.target := AActor;
  end;
end;

//==============================================================================
//
// A_BatMove
//
//==============================================================================
class procedure THexenActions.A_BatMove(AActor: Pmobj_t);
var
  LNewangle: angle_t;
  LSpeed: fixed_t;
begin
  if AActor.special2 < 0 then
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.deathstate));

  dec(AActor.special2, 2);    // Called every 2 tics

  if TEngineRandomRoutines.P_Random < 128 then
    LNewangle := AActor.angle + ANG1 * AActor.args[4]
  else
    LNewangle := AActor.angle - ANG1 * AActor.args[4];

  // Adjust momentum vector to new direction
  LNewangle := LNewangle shr ANGLETOFINESHIFT;
  LSpeed := TEngineFixedRoutines.FixedMul(AActor.info.speed, TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random, 10));
  AActor.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LNewangle]);
  AActor.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LNewangle]);

  if TEngineRandomRoutines.P_Random < 15 then
    TSoundRoutines.S_StartSound(AActor, Ord(SFX_BAT_SCREAM));

  // Handle Z movement
  AActor.z := AActor.target.z + 2 * FloatBobOffsets[AActor.args[0]];
  AActor.args[0] := (AActor.args[0] + 3) and 63;
end;

//==============================================================================
//
// A_TreeDeath
//
//==============================================================================
class procedure THexenActions.A_TreeDeath(AActor: Pmobj_t);
begin
  if AActor.flags2 and MF2_FIREDAMAGE = 0 then
  begin
    AActor.height := AActor.height * 4;
    AActor.flags := AActor.flags or MF_SHOOTABLE;
    AActor.flags := AActor.flags and not (MF_CORPSE + MF_DROPOFF);
    AActor.health := 35;
  end
  else
    TMobjBaseRoutines.P_SetMobjState(AActor, statenum_t(AActor.info.meleestate));
end;

end.

