{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the map objects (p_mobj)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.MobjRules;

interface

// The same units, in the same order, as the old p_mobj.pas of the game: a name that two units
// declare is found where it was found before
uses
  d_delphi,
  p_mobj_h,
  tables,
// We need the WAD data structure for Map things,
// from the THINGS lump.
  doomdata,
// States are tied to finite states are
//  tied to animation frames.
// Needs precompiled tables/data structures.
  info_h,
  p_udmf,
  m_fixed,
  d_player,
  r_defs;

type
  /// <summary>
  ///   What Hexen does differently in the code of the map objects of p_mobj. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every thing at
  ///   every tic
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Hexen\p_mobj.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from. The methods
  ///   named after a routine of p_mobj (SpawnPuff, HitFloor...) are that routine of the game
  /// </remarks>
  TMobjGameRules = class sealed
  public
    const
      /// <summary>A seeker missile that does not move stops seeking (Hexen: it goes on turning)</summary>
      SeekerNeedsSpeed = False;
      /// <summary>The flags of a thing that the floor does not slow down</summary>
      NoFrictionFlags = MF_MISSILE or MF_SKULLFLY;
      /// <summary>A thing whose state ends goes on through the states of no tics in the same tic</summary>
      CyclesStatesWhileNoTics = True;
      /// <summary>The dead monsters respawn (Hexen: never)</summary>
      MonstersRespawn = False;
      /// <summary>P_ZMovement: the momentum under which a thing leaving a ladder stops</summary>
      LadderStopMomz = FRACUNIT div 8;

    /// <summary>P_SetMobjState: what the thing remembers of the state it leaves</summary>
    class procedure KeepPreviousState(mobj: Pmobj_t); static; inline;
    /// <summary>P_SetMobjStateNF: sets a state without calling its action</summary>
    class function SetMobjStateNF(mobj: Pmobj_t; state: statenum_t): boolean; static;
    /// <summary>The state of a missile that explodes</summary>
    class function DeathState(mo: Pmobj_t): statenum_t; static; inline;
    /// <summary>The tics of an exploding missile: shortened at random and never less than one, or not</summary>
    class procedure RandomizeExplosionTics(mo: Pmobj_t); static;
    /// <summary>The sound of a missile that explodes</summary>
    class procedure ExplosionSound(mo: Pmobj_t); static;
    /// <summary>What P_RemoveMobj does first: the queue of the items that respawn, the lists of the game</summary>
    class procedure BeforeRemove(mobj: Pmobj_t); static;
    /// <summary>Frees the list of the sectors touched by the last move (the games with the sector nodes of Boom)</summary>
    class procedure ReleaseSectorList; static;
    /// <summary>An item queued at this time does not respawn yet</summary>
    class function ItemRespawnWaits(const AQueuedTime: integer): boolean; static; inline;
    /// <summary>The fog and the sound of an item that respawns</summary>
    class procedure SpawnItemFog(x, y, z: fixed_t; mthing: Pmapthing_t); static;
    /// <summary>ONFLOORZ, ONCEILINGZ or the floating height a thing of this type is spawned at</summary>
    class function SpawnHeightOfType(const i: integer): fixed_t; static;
    /// <summary>The tics of a missile just spawned: shortened at random, or not</summary>
    class procedure RandomizeSpawnTics(th: Pmobj_t); static;
    /// <summary>A new missile moves half a step with "div 2" (true) or with a shift (false)</summary>
    class function HalvesMissileStepByDivision: boolean; static; inline;
    /// <summary>P_SpawnMissileAngleZSpeed keeps the random generator as it was (Hexen does not)</summary>
    class procedure SaveRandom; static; inline;
    /// <summary>Puts back what SaveRandom kept</summary>
    class procedure RestoreRandom; static; inline;
    /// <summary>The sound of a missile that is spawned</summary>
    class procedure MissileSeeSound(mo: Pmobj_t); static;
    /// <summary>The thing a seeker missile follows</summary>
    class function SeekerTarget(actor: Pmobj_t): Pmobj_t; static; inline;
    /// <summary>The speed a seeker missile turns with</summary>
    class function SeekerSpeed(actor: Pmobj_t): fixed_t; static; inline;
    /// <summary>The flat that gives the terrain under a thing</summary>
    class function TerrainFloorPic(thing: Pmobj_t): integer; static;
    /// <summary>spawnmobj: the word asks for the floating height</summary>
    class function IsFloatHeightName(const tmp: string): boolean; static;
    /// <summary>spawnmobj: the floating height</summary>
    class function FloatSpawnZ: fixed_t; static; inline;
    /// <summary>summon: the radius of the player that summons</summary>
    class function SummonerRadius: fixed_t; static;
    /// <summary>Rebuilds the list of the things with a TID (only Hexen has one)</summary>
    class procedure CreateTIDList; static;

    /// <summary>spawnmobj and summon are refused now (no level, a demo, a net game)</summary>
    class function ConsoleSpawnForbidden: boolean; static;
    /// <summary>P_SpawnPlayer of the game</summary>
    class function SpawnPlayer(mthing: Pmapthing_t; uthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>P_SpawnMapThing of the game</summary>
    class function SpawnMapThing(mthing: Pmapthing_t; uthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>P_SpawnPuff of the game</summary>
    class procedure SpawnPuff(x, y, z: fixed_t); static;
    /// <summary>P_SpawnMissile of the game</summary>
    class function SpawnMissile(source: Pmobj_t; dest: Pmobj_t; _type: integer): Pmobj_t; static;
    /// <summary>P_SpawnMissileXYZ of the game</summary>
    class function SpawnMissileXYZ(x, y, z: fixed_t; source: Pmobj_t; dest: Pmobj_t; _type: integer): Pmobj_t; static;
    /// <summary>P_SpawnPlayerMissile of the game</summary>
    class function SpawnPlayerMissile(source: Pmobj_t; _type: integer): Pmobj_t; static;
    /// <summary>P_HitFloor of the game</summary>
    class function HitFloor(thing: Pmobj_t): integer; static;
    /// <summary>P_XYMovement: the thing has no momentum (a monster thrown at its target stops here); true when there is nothing to move</summary>
    class function StoppedBeforeMoving(mo: Pmobj_t): boolean; static;
    /// <summary>P_XYMovement: the wind of the sector special pushes the thing; gives the special of the sector (0 where the game has no such winds)</summary>
    class function SectorWind(mo: Pmobj_t): integer; static;
    /// <summary>The thing is pushed by the wind of a sector</summary>
    class function HasWindThrust(mo: Pmobj_t): boolean; static; inline;
    /// <summary>A fast move backwards is done in two halves like a fast move forwards</summary>
    class function HalvesBackwardMoves: boolean; static; inline;
    /// <summary>P_XYMovement: the move was blocked (slide, bounce, explode, stop); true when the thing is gone or the movement is over</summary>
    class function BlockedMove(mo: Pmobj_t; ptryx, ptryy: fixed_t; var xmove, ymove: fixed_t): boolean; static;
    /// <summary>P_XYMovement: the friction of a thing in the air where the game has one (Strife); true when there is no more friction to apply</summary>
    class function AirborneFriction(mo: Pmobj_t; player: Pplayer_t; wasonfloorz, wasonslope: boolean; oldsector: Psector_t): boolean; static;
    /// <summary>P_XYMovement: the thing is in the air and gets no friction (unless it only left a sloped floor)</summary>
    class function FallsFree(mo: Pmobj_t; player: Pplayer_t): boolean; static; inline;
    /// <summary>P_XYMovement: a player that stops leaves the walking frames</summary>
    class procedure StopWalking(player: Pplayer_t); static;
    /// <summary>P_XYMovement: the friction of the floor (special is what SectorWind gave)</summary>
    class procedure ApplyFriction(mo: Pmobj_t; special: integer); static;
    /// <summary>P_MobjThinker: the thing is no more "just appeared"</summary>
    class procedure ClearJustAppeared(mobj: Pmobj_t); static; inline;
    /// <summary>P_MobjThinker: what is cleared before the thing moves (Hexen: the blocking thing)</summary>
    class procedure BeginThink; static; inline;
    /// <summary>P_MobjThinker: after a move the thing is still there (Strife: the feet sink in the terrain)</summary>
    class procedure AfterXYMovement(mobj: Pmobj_t); static;
    /// <summary>P_MobjThinker: the thing has no momentum (Hexen: it is no more "blasted")</summary>
    class procedure StandsStill(mobj: Pmobj_t); static;
    /// <summary>P_MobjThinker: floating bob, z movement and gravity, standing on things; false when the thing was removed</summary>
    class function ZPhase(mobj: Pmobj_t): boolean; static;
    /// <summary>P_MobjThinker: before the state of the thing ends (Strife: the stonecold cheat)</summary>
    class procedure BeforeStateCycle(mobj: Pmobj_t); static; inline;
    /// <summary>P_MobjThinker: a monster that waits to respawn does not respawn for a reason of the game (asked after the dice)</summary>
    class function NeverRespawns(mobj: Pmobj_t): boolean; static; inline;
    /// <summary>P_NightmareRespawn of the game</summary>
    class procedure NightmareRespawn(mobj: Pmobj_t); static;
    /// <summary>P_ZMovement: the player on a ladder and the smooth step up; gives the tics left on the ladder</summary>
    class function ZPrelude(mo: Pmobj_t): integer; static;
    /// <summary>P_ZMovement: what the game does after the height is adjusted (Strife: things standing on things)</summary>
    class procedure AfterZAdjust(mo: Pmobj_t); static;
    /// <summary>P_ZMovement: floating monsters go toward their target (the flying player bobs)</summary>
    class procedure ZFloat(mo: Pmobj_t); static;
    /// <summary>P_ZMovement: the thing is at or under the floor (landing, bounce, splash); false when P_ZMovement is over</summary>
    class function ZHitFloor(mo: Pmobj_t): boolean; static;
    /// <summary>P_ZMovement: the thing is in the air (gravity)</summary>
    class procedure ZGravity(mo: Pmobj_t); static;
    /// <summary>P_ZMovement: the height of the ceiling a thing hits</summary>
    class function CeilingLimit(mo: Pmobj_t): fixed_t; static;
    /// <summary>P_ZMovement: the thing hit the ceiling at this height</summary>
    class procedure ZHitCeiling(mo: Pmobj_t; ceilz: fixed_t); static;
    /// <summary>The tics a dead monster waits before it may respawn</summary>
    class function RespawnTime: integer; static; inline;
    /// <summary>P_SpawnMobj: the flags of the game, the "just appeared" flag and the fields only some games copy from the info</summary>
    class procedure InitGameFields(mobj: Pmobj_t; info: Pmobjinfo_t); static;
    /// <summary>P_SpawnMobj: where a floating thing starts to bob (a random draw, or nothing)</summary>
    class procedure InitBob(mobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the thing gets the reaction time of its type</summary>
    class function HasReactionTime: boolean; static; inline;
    /// <summary>P_SpawnMobj: what the thing remembers of its first state, and the list of the sectors it touches</summary>
    class procedure InitStateMemory(mobj: Pmobj_t; st: Pstate_t); static;
    /// <summary>P_SpawnMobj: a thing spawned on the floor (Strife: its feet sink in the terrain)</summary>
    class procedure SpawnedOnFloor(mobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the random part of the height of a floating thing in this space</summary>
    class function RandomFloatHeight(space: fixed_t): fixed_t; static;
    /// <summary>P_SpawnMobj: z is a height over the floor (the floating items of Hexen)</summary>
    class function SpawnZIsHeight(mobj: Pmobj_t): boolean; static; inline;
    /// <summary>P_SpawnMobj: the feet of a thing spawned in a sector with a 3d floor or a slope</summary>
    class procedure FootClipOnMidOrSlope(mobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the feet of a thing spawned in a plain sector</summary>
    class procedure FootClipOnFloor(mobj: Pmobj_t; sec: Psector_t); static;
  end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(tid: integer; searchPosition: PInteger): Pmobj_t; overload;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(tid: integer; searchPosition: PInteger; var mo: Pmobj_t): Pmobj_t; overload;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMobjRoutines = class sealed
  public
    class var
      PuffType: mobjtype_t;
      MissileMobj: Pmobj_t;
  public
    //==============================================================================
    //
    // P_FloorBounceMissile
    //
    //==============================================================================
    /// <summary>
    ///   Bounces a missile off the floor; on liquid it is removed or splashed unless it is a Heresiarch ball, otherwise
    ///   reverses its vertical momentum
    /// </summary>
    class procedure P_FloorBounceMissile(mo: Pmobj_t); static;

    //==============================================================================
    //
    // P_BlasterMobjThinker
    //
    //==============================================================================
    /// <summary>
    ///   Thinker that moves a fast missile in eight small steps per tic, checking collisions at each step, then applies
    ///   the normal thinker
    /// </summary>
    class procedure P_BlasterMobjThinker(mobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_PlayerLandedOnThing
    //
    //==============================================================================
    /// <summary>
    ///   Handles the player landing on another thing: view dip, falling damage on a hard fall, noise alert and the
    ///   grunt sound
    /// </summary>
    class procedure P_PlayerLandedOnThing(mo: Pmobj_t; onmobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_InsertMobjIntoTIDList
    //
    //==============================================================================
    /// <summary>Stores the mobj in the thing id (TID) table in the first free slot, giving it that tid</summary>
    class procedure P_InsertMobjIntoTIDList(mobj: Pmobj_t; tid: integer); static;

    //==============================================================================
    //
    // P_RemoveMobjFromTIDList
    //
    //==============================================================================
    /// <summary>Removes the mobj from the thing id (TID) table and clears its tid</summary>
    class procedure P_RemoveMobjFromTIDList(mobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_BloodSplatter
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood splatter at the point, colored as the originator blood, thrown in a random direction
    /// </summary>
    class procedure P_BloodSplatter(x, y, z: fixed_t; originator: Pmobj_t); static;

    //==============================================================================
    //
    // P_BloodSplatter2
    //
    //==============================================================================
    /// <summary>Spawns an axe blood puff at a random offset of the point, colored as the originator blood</summary>
    class procedure P_BloodSplatter2(x, y, z: fixed_t; originator: Pmobj_t); static;

    //==============================================================================
    //
    // P_RipperBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood object near the ripper missile with half of its momentum, a random offset and random lifetime
    /// </summary>
    class procedure P_RipperBlood(mo: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnMissileAngle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile fired at a given angle and vertical momentum, at a start height that depends on the missile
    ///   type
    /// </summary>
    class function P_SpawnMissileAngle(source: Pmobj_t; _type: integer; angle: angle_t;
      momz: fixed_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnMissileAngleSpeed
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile at the given angle, vertical momentum and speed, with the source as its target
    /// </summary>
    class function P_SpawnMissileAngleSpeed(source: Pmobj_t; _type: integer;
      angle: angle_t; momz: fixed_t; speed: fixed_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SPMAngle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a player missile with auto-aim: tries the angle and two nearby angles and then uses the player look
    ///   slope
    /// </summary>
    class function P_SPMAngle(source: Pmobj_t; _type: integer; angle: angle_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SPMAngleXYZ
    //
    //==============================================================================
    /// <summary>Same as P_SPMAngle but spawns the player missile at an explicit x, y and z</summary>
    class function P_SPMAngleXYZ(source: Pmobj_t; x, y, z: fixed_t; _type: integer;
      angle: angle_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnKoraxMissile
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile of Korax at the given position aimed at the destination, with a random error when the target
    ///   is invisible
    /// </summary>
    class function P_SpawnKoraxMissile(x, y, z: fixed_t; source: Pmobj_t; dest: Pmobj_t;
      _type: integer): Pmobj_t; static;
  end;


implementation

uses
  c_cmds,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  d_think,
  d_main,
  g_game,
  g_demo,
  i_system,
  z_zone,
  m_rnd,
  doomdef,
  p_playertrace,
  p_gravity,
  p_local,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_maputl,
  p_mobjlist,
  p_tick,
  p_pspr,
  p_setup,
  p_common,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_sounds,
  p_3dfloors, // JVAL: 3d floors
  p_slopes, // JVAL: Slopes
  po_man,
  p_spec_h,
  p_spec,
  p_params,
  p_ladder,
  p_musinfo,
  p_bouncing,
  r_sky,
  r_main,
  r_data,
  r_translations,
  hu_stuff,
  s_sound,
  sounddata,
  s_sndseq,
  sb_bar,
  info,
  info_rnd,
  info_common,
  p_mobj;

//==============================================================================
//
// FUNC P_SetMobjStateNF
//
// Same as P_SetMobjState, but does not call the state function.
//
//==============================================================================
class function TMobjGameRules.SetMobjStateNF(mobj: Pmobj_t; state: statenum_t): boolean;
begin
  result := TMobjBaseRoutines.P_SetMobjStateOnce(mobj, state);
end;


//
// P_XYMovement
//
const
  STOPSPEED = $1000;
  FRICTION_LOW = $f900;
  FRICTION_FLY = $eb00;
  windTab: array[0..2] of integer = (2048 * 5, 2048 * 10, 2048 * 25);


//==============================================================================
//
// PROC P_FloorBounceMissile
//
//==============================================================================
class procedure TMobjRoutines.P_FloorBounceMissile(mo: Pmobj_t);
begin

  if TMobjBaseRoutines.P_HitFloor(mo) >= FLOOR_LIQUID then
  begin

    case mo._type of

      Ord(MT_SORCFX1),
      Ord(MT_SORCBALL1),
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
        end;

    else
      begin
        TMobjBaseRoutines.P_RemoveMobj(mo);
        exit;
      end;
    end;

  end;

  case mo._type of

    Ord(MT_SORCFX1):
      begin
        mo.momz := -mo.momz;    // no energy absorbed
      end;

    Ord(MT_SGSHARD1),
    Ord(MT_SGSHARD2),
    Ord(MT_SGSHARD3),
    Ord(MT_SGSHARD4),
    Ord(MT_SGSHARD5),
    Ord(MT_SGSHARD6),
    Ord(MT_SGSHARD7),
    Ord(MT_SGSHARD8),
    Ord(MT_SGSHARD9),
    Ord(MT_SGSHARD0):
      begin
        mo.momz := TEngineFixedRoutines.FixedMul(mo.momz, -19661);
        if (mo.momz < FRACUNIT div 2) and (mo.momz > -FRACUNIT div 2) then
        begin
          TMobjBaseRoutines.P_SetMobjState(mo, S_NULL);
          exit;
        end;
      end;

  else
    mo.momz := TEngineFixedRoutines.FixedMul(mo.momz, -45875);
  end;

  mo.momx := 2 * mo.momx div 3;
  mo.momy := 2 * mo.momy div 3;
  if mo.info.seesound <> 0 then
  begin
    case mo._type of
      Ord(MT_SORCBALL1),
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
          if mo.args[0] = 0 then
            TMobjSoundRoutines.A_SeeSound(mo, mo);
        end;
    else
      TMobjSoundRoutines.A_SeeSound(mo, mo);
    end;
    //S_StartSound(mo, mo.info.seesound);
  end;
//  P_SetMobjState(mo, mobjinfo[mo.type].deathstate);
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMobjLocalRoutines = class sealed
  public
    class procedure P_MonsterFallingDamage(mo: Pmobj_t); static;
  end;

//==============================================================================
// P_MonsterFallingDamage
//
// Move this to p_inter ***
//
//==============================================================================
class procedure TMobjLocalRoutines.P_MonsterFallingDamage(mo: Pmobj_t);
var
  damage: integer;
  mom: integer;
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION206 then
    damage := 10000  // always kill 'em
  else
  begin
    mom := abs(mo.momz);
    if mom > 35 * FRACUNIT then
    begin // automatic death
      damage := 10000;
    end
    else
    begin
      damage := TEngineFixedRoutines.FixedInt((mom - (23 * FRACUNIT)) * 6);
    end;
  end;
  TInteractionRoutines.P_DamageMobj(mo, nil, nil, damage);
end;

//==============================================================================
//
// P_ZMovement
//
//==============================================================================
//==============================================================================
//
// P_ZMovement: the player on a ladder, the smooth step up; gives the tics left on the ladder
//
//==============================================================================
class function TMobjGameRules.ZPrelude(mo: Pmobj_t): integer;
var
  pl: Pplayer_t;
  laddertics: integer;
begin
  pl := mo.player;

  laddertics := 0;
  if pl <> nil then
    if pl.laddertics > 0 then
    begin
      Dec(pl.laddertics);
      laddertics := pl.laddertics;
      if laddertics = 0 then
        mo.momz := 0;
    end;

//
// check for smooth step up
//
  if (pl <> nil) and (mo.z < mo.floorz) and (laddertics = 0) then
  begin
    pl.viewheight := pl.viewheight - mo.floorz - mo.z;
    pl.deltaviewheight := TDelphiRoutines._SHR3(PVIEWHEIGHT - pl.crouchheight - pl.viewheight);
  end;
  result := laddertics;
end;

//==============================================================================
//
// P_ZMovement: after the height is adjusted (nothing in this game)
//
//==============================================================================
class procedure TMobjGameRules.AfterZAdjust(mo: Pmobj_t);
begin
end;

//==============================================================================
//
// P_ZMovement: floating monsters go toward their target
//
//==============================================================================
class procedure TMobjGameRules.ZFloat(mo: Pmobj_t);
var
  dist: integer;
  delta: integer;
begin
  if (mo.flags and MF_FLOAT <> 0) and (mo.target <> nil) then
  begin  // float down towards target if too close
    if (mo.flags and MF_SKULLFLY = 0) and (mo.flags and MF_INFLOAT = 0) then
    begin
      dist := TMapUtilRoutines.P_AproxDistance(mo.x - mo.target.x, mo.y - mo.target.y);
      delta := mo.target.z + TDelphiRoutines._SHR1(mo.height) - mo.z;
      if (delta < 0) and (dist < -(delta * 3)) then
        mo.z := mo.z - TCommonMovementActions.P_FloatSpeed(mo)
      else if (delta > 0) and (dist < (delta * 3)) then
        mo.z := mo.z + TCommonMovementActions.P_FloatSpeed(mo);
    end;
  end;
  if (mo.player <> nil) and
     (mo.flags2 and MF2_FLY <> 0) and
     (mo.z > mo.floorz) and
     (TTickState.LevelTime and 2 <> 0) then
  begin
    mo.z := mo.z + TEngineTableRoutines.finesine[(FINEANGLES div 20 * TDelphiRoutines._SHR2(TTickState.LevelTime)) and FINEMASK];
  end;
end;

//==============================================================================
//
// P_ZMovement: the thing is at or under the floor; false when the routine is over
//
//==============================================================================
class function TMobjGameRules.ZHitFloor(mo: Pmobj_t): boolean;
var
  pl: Pplayer_t;
  oldz: fixed_t;
begin
  result := false;
  pl := mo.player;
    if mo.flags and MF_MISSILE <> 0 then
    begin
      mo.z := mo.floorz;
      if (mo.flags2 and MF2_FLOORBOUNCE <> 0) and (mo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0) then
      begin
        TMobjRoutines.P_FloorBounceMissile(mo);
        exit;
      end
      else if mo._type = Ord(MT_HOLY_FX) then
      begin // The spirit struck the ground
        mo.momz := 0;
        TMobjBaseRoutines.P_HitFloor(mo);
        exit;
      end
      else if (mo._type = Ord(MT_MNTRFX2)) or (mo._type = Ord(MT_LIGHTNING_FLOOR)) then
      begin // Minotaur floor fire can go up steps
        exit;
      end
      else
      begin
        TMobjBaseRoutines.P_HitFloor(mo);
        TMobjBaseRoutines.P_ExplodeMissile(mo);
        exit;
      end;
    end;

    if mo.flags and MF_COUNTKILL <> 0 then  // Blasted mobj falling
    begin
      if mo.momz < -(23 * FRACUNIT) then
      begin
        TMobjLocalRoutines.P_MonsterFallingDamage(mo);
      end;
    end;

    if mo.z - mo.momz > mo.floorz then
    begin // Spawn splashes, etc.
      TMobjBaseRoutines.P_HitFloor(mo);
    end;

    oldz := mo.z;
    mo.z := mo.floorz;
    if mo.momz < 0 then
    begin
      if (mo.flags2 and MF2_ICEDAMAGE <> 0) and (mo.momz < -TGravityRoutines.P_GetMobjGravity(mo) * 8) then
      begin
        mo.tics := 1;
        mo.momx := 0;
        mo.momy := 0;
        mo.momz := 0;
        exit;
      end;
      if pl <> nil then
      begin
        pl.jumpTics := 7;// delay any jumping for a short time
        if (mo.momz < -TGravityRoutines.P_GetMobjGravity(mo) * 8) and (mo.flags2 and MF2_FLY = 0) then
        begin // squat down
          pl.deltaviewheight := TDelphiRoutines._SHR3(mo.momz);
          // JVAL: 20211101 - Crouch
          if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
            pl.deltaviewheight := TEngineFixedRoutines.FixedMul(pl.deltaviewheight, TEngineFixedRoutines.FixedDiv(mo.height, mo.info.height));
          if mo.momz < -23 * FRACUNIT then
          begin
            TInterRoutines.P_FallingDamage(mo.player);
            TEnemyBaseRoutines.P_NoiseAlert(mo, mo);
          end
          else if (mo.momz < -TGravityRoutines.P_GetMobjGravity(mo) * 12) and (pl.morphTics = 0) then
          begin
            TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_LAND));

            case pl._class of

              PCLASS_FIGHTER:
                begin
                  TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_FIGHTER_GRUNT));
                end;

              PCLASS_CLERIC:
                begin
                  TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_CLERIC_GRUNT));
                end;

              PCLASS_MAGE:

                begin
                  TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_MAGE_GRUNT));
                end;

            end;
          end
          else if (TMobjBaseRoutines.P_GetThingFloorType(mo) < FLOOR_LIQUID) and
                  (pl.morphTics = 0) then
          begin
            TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_LAND));
          end;
          pl.centering := true;
        end;
      end
      else if (mo._type >= Ord(MT_POTTERY1)) and
              (mo._type <= Ord(MT_POTTERY3)) then
      begin
        TInteractionRoutines.P_DamageMobj(mo, nil, nil, 25);
      end
      else if mo.flags and MF_COUNTKILL <> 0 then
      begin
        if mo.momz < -23 * FRACUNIT then
        begin
          // Doesn't get here
        end;
      end;
      if mo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0 then
      begin
        mo.momz := -mo.momz div 2;
        if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
          if mo.momz + oldz <= mo.floorz then
            mo.momz := 0;
      end
      else
        mo.momz := 0;
    end;

    if mo.flags and MF_SKULLFLY <> 0 then
    begin // The skull slammed into something
      mo.momz := -mo.momz;
    end;

    if (mo.info.crashstate <> 0) and
       (mo.flags and MF_CORPSE <> 0) and
       (mo.flags2 and MF2_ICEDAMAGE = 0) then
    begin
      TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.crashstate));
      exit;
    end;
  result := true;
end;

//==============================================================================
//
// P_ZMovement: the thing is in the air
//
//==============================================================================
class procedure TMobjGameRules.ZGravity(mo: Pmobj_t);
begin
  if (mo.flags2 and MF2_LOGRAV <> 0) or (mo.flags_ex and MF_EX_LOWGRAVITY <> 0) then
  begin
    if mo.momz = 0 then
      mo.momz := -(TGravityRoutines.P_GetMobjGravity(mo) div 4)
    else
      mo.momz := mo.momz - TGravityRoutines.P_GetMobjGravity(mo) div 8;
  end
  else if mo.flags2_ex and MF2_EX_MEDIUMGRAVITY <> 0 then
  begin
    if mo.momz = 0 then
      mo.momz := -(TGravityRoutines.P_GetMobjGravity(mo) div 2)
    else
      mo.momz := mo.momz - TGravityRoutines.P_GetMobjGravity(mo) div 4;
  end
  else if mo.flags and MF_NOGRAVITY = 0 then
  begin
    if mo.momz = 0 then
      mo.momz := -TGravityRoutines.P_GetMobjGravity(mo) * 2
    else
      mo.momz := mo.momz - TGravityRoutines.P_GetMobjGravity(mo);
  end;
end;

//==============================================================================
//
// P_ZMovement: the height of the ceiling a thing hits
//
//==============================================================================
class function TMobjGameRules.CeilingLimit(mo: Pmobj_t): fixed_t;
begin
  result := mo.ceilingz;
end;

//==============================================================================
//
// P_ZMovement: the thing hit the ceiling
//
//==============================================================================
class procedure TMobjGameRules.ZHitCeiling(mo: Pmobj_t; ceilz: fixed_t);
begin
    if mo.momz > 0 then
    begin
      if mo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0 then
        mo.momz := -mo.momz div 2
      else
        mo.momz := 0;
    end;
    mo.z := mo.ceilingz - mo.height;
    if mo.flags2 and MF2_FLOORBOUNCE <> 0 then
    begin
      // Maybe reverse momentum here for ceiling bounce
      // Currently won't happen
      TMobjSoundRoutines.A_SeeSound(mo, mo);
      exit;
    end;

    if mo.flags and MF_SKULLFLY <> 0 then
    begin  // the skull slammed into something
      mo.momz := -mo.momz;
    end;

    if mo.flags and MF_MISSILE <> 0 then
    begin
      if mo._type = Ord(MT_LIGHTNING_CEILING) then
      begin
        exit;
      end;

      if Psubsector_t(mo.subsector).sector.ceilingpic = TRendererSky.skyflatnum then
      begin
        if mo._type = Ord(MT_BLOODYSKULL) then
        begin
          mo.momx := 0;
          mo.momy := 0;
          mo.momz := -FRACUNIT;
        end
        else if mo._type = Ord(MT_HOLY_FX) then
        begin
          TMobjBaseRoutines.P_ExplodeMissile(mo);
        end
        else
        begin
          TMobjBaseRoutines.P_RemoveMobj(mo);
        end;
        exit;
      end;
      TMobjBaseRoutines.P_ExplodeMissile(mo);
      exit;
    end;
end;

//==============================================================================
//
// PROC P_BlasterMobjThinker
//
//==============================================================================
class procedure TMobjRoutines.P_BlasterMobjThinker(mobj: Pmobj_t);
var
  i: integer;
  xfrac: fixed_t;
  yfrac: fixed_t;
  zfrac: fixed_t;
  z: fixed_t;
  changexy: boolean;
  mo: Pmobj_t;
begin

  // Handle movement
  if (mobj.momx <> 0) or (mobj.momy <> 0) or
     (mobj.z <> mobj.floorz) or (mobj.momz <> 0) then
  begin
    xfrac := TDelphiRoutines._SHR3(mobj.momx);
    yfrac := TDelphiRoutines._SHR3(mobj.momy);
    zfrac := TDelphiRoutines._SHR3(mobj.momz);
    changexy := (xfrac <> 0) or (yfrac <> 0);

    for i := 0 to 7 do
    begin
      if changexy then
      begin
        if not TMapBaseRoutines.P_TryMove(mobj, mobj.x + xfrac, mobj.y + yfrac) then
        begin // Blocked move
          TMobjBaseRoutines.P_ExplodeMissile(mobj);
          exit;
        end;
      end;

      mobj.z := mobj.z + zfrac;
      if mobj.z <= mobj.floorz then
      begin // Hit the floor
        mobj.z := mobj.floorz;
        TMobjBaseRoutines.P_HitFloor(mobj);
        TMobjBaseRoutines.P_ExplodeMissile(mobj);
        exit;
      end;

      if mobj.z + mobj.height > mobj.ceilingz then
      begin // Hit the ceiling
        mobj.z := mobj.ceilingz - mobj.height;
        TMobjBaseRoutines.P_ExplodeMissile(mobj);
        exit;
      end;

      if changexy then
      begin
        if (mobj._type = Ord(MT_MWAND_MISSILE)) and (TEngineRandomRoutines.P_Random < 128) then
        begin
          z := mobj.z - 8 * FRACUNIT;
          if z < mobj.floorz then
          begin
            z := mobj.floorz;
          end;
          TMobjBaseRoutines.P_SpawnMobj(mobj.x, mobj.y, z, Ord(MT_MWANDSMOKE));
        end
        else
        begin
          if mobj.special1 = 0 then // JVAL SOS
          begin
            mobj.special1 := 4;
            z := mobj.z - 12 * FRACUNIT;
            if z < mobj.floorz then
            begin
              z := mobj.floorz;
            end;
            mo := TMobjBaseRoutines.P_SpawnMobj(mobj.x, mobj.y, z, Ord(MT_CFLAMEFLOOR));
            if mo <> nil then
            begin
              mo.angle := mobj.angle;
            end;
          end;
          dec(mobj.special1);
        end;
      end;
    end;
  end;
  // Advance the state
  if mobj.tics <> -1 then
  begin
    dec(mobj.tics);
    while mobj.tics = 0 do
    begin
      if not TMobjBaseRoutines.P_SetMobjState(mobj, mobj.state.nextstate) then
      begin // mobj was removed
        exit;
      end;
    end;
  end;
end;

//==============================================================================
//
// P_PlayerLandedOnThing
//
//==============================================================================
class procedure TMobjRoutines.P_PlayerLandedOnThing(mo: Pmobj_t; onmobj: Pmobj_t);
var
  pl: Pplayer_t;
begin
  pl := mo.player;
  if pl = nil then
    exit;

  pl.deltaviewheight := TDelphiRoutines._SHR3(mo.momz);
  if mo.momz < -23 * FRACUNIT then
  begin
    TInterRoutines.P_FallingDamage(mo.player);
    TEnemyBaseRoutines.P_NoiseAlert(mo, mo);
  end
  else if (mo.momz < -TGravityRoutines.P_GetMobjGravity(mo) * 12) and
          (pl.morphTics = 0) then
  begin
    TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_LAND));

    case pl._class of

      PCLASS_FIGHTER:
         begin
          TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_FIGHTER_GRUNT));
        end;

      PCLASS_CLERIC:
        begin
          TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_CLERIC_GRUNT));
        end;

      PCLASS_MAGE:
        begin
          TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_MAGE_GRUNT));
        end;

    end;
  end
  else if pl.morphTics = 0 then
  begin
    TSoundRoutines.S_StartSound(mo, Ord(SFX_PLAYER_LAND));
  end;

  pl.centering := true;
end;



//==============================================================================
//
// P_SpawnPlayer
//
// Called when a player is spawned on the level.  Most of the player
// structure stays unchanged between levels.
//
//==============================================================================
class function TMobjGameRules.SpawnPlayer(mthing: Pmapthing_t; uthing: Pextrathing_t): Pmobj_t;
var
  p: Pplayer_t;
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;
  ss: Psubsector_t;
begin
  result := nil;
  // not playing?
  if not TGameSession.PlayerInGame[mthing._type - 1] then
    exit;

  p := @TGameSession.Players[mthing._type - 1];
  if p.playerstate = PST_REBORN then
    TGameRoutines.G_PlayerReborn(mthing._type - 1);

  if uthing <> nil then
  begin
    x := uthing.x;
    y := uthing.y;
    if uthing.extraflags and UDMF_TF_HASZ <> 0 then
      z := uthing.z
    else
      z := ONFLOORZ;
  end
  else
  begin
    x := mthing.x * FRACUNIT;
    y := mthing.y * FRACUNIT;
    z := ONFLOORZ;
  end;

  // JVAL: 20191209 - 3d floors - Fixed Player spawned in 3d floor
  ss := TRendererMain.R_PointInSubsector(x, y);
  if ss.sector.midsec >= 0 then
    if mthing.options and MTF_ONMIDSECTOR <> 0 then
      z := TSetupBaseRoutines.sectors[ss.sector.midsec].ceilingheight;

  if TMainRoutines.randomclass and (TGameSession.DeathMatch <> 0) then
  begin
    p._class := Pclass_t(TEngineRandomRoutines.P_Random mod 3);
    if p._class = TGameSession.PlayerClass[mthing._type - 1] then
    begin
      p._class := Pclass_t((Ord(p._class) + 1) mod 3);
    end;
    TGameSession.PlayerClass[mthing._type - 1] := p._class;
    TStatusBarRoutines.SB_SetClassData;
  end
  else
  begin
    p._class := TGameSession.PlayerClass[mthing._type - 1];
  end;

  case p._class of
    PCLASS_FIGHTER:
      result := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_FIGHTER), @mthing);
    PCLASS_CLERIC:
      result := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_CLERIC), @mthing);
    PCLASS_MAGE:
      result := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_PLAYER_MAGE), @mthing);
  else
    begin
      I_Error('P_SpawnPlayer(): Unknown class type');
      result := nil;
    end;
  end;

  // Set translation table data
  if (p._class = PCLASS_FIGHTER) and ((mthing._type = 1) or (mthing._type = 3)) then
  begin
    // The first type should be blue, and the third should be the
    // Fighter's original gold color
    if mthing._type = 1 then
    begin
      result.flags := result.flags or (2 shl MF_TRANSSHIFT);
    end;
  end
  else if mthing._type > 1 then
  begin // Set color translation bits for player sprites
    result.flags := result.flags or TDelphiRoutines._SHL(mthing._type - 1, MF_TRANSSHIFT);
  end;

  if result.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
    result.angle := ANG1 * mthing.angle
  else
    result.angle := ANG45 * (mthing.angle div 45);
  result.player := p;
  result.health := p.health;
  result.customparams := nil; // JVAL: Should keep the old params!

  p.mo := result;
  p.playerstate := PST_LIVE;
  p.refire := 0;
  TInterRoutines.P_ClearMessage(p);
  p.damagecount := 0;
  p.bonuscount := 0;
  p.poisoncount := 0;
  p.morphTics := 0;
  p.extralight := 0;
  p.fixedcolormap := 0;
  p.viewheight := PVIEWHEIGHT;
  // JVAL: 20211117 - Reset extra player fields when spawning player
  p.laddertics := 0;
  p.slopetics := 0;
  p.teleporttics := 0;
  p.quakeintensity := 0;
  p.quaketics := 0;
  p.oldcrouch := 0;
  p.lastongroundtime := 0;
  p.lastautocrouchtime := 0;
  p.crouchheight := 0;
  p.plinetarget := nil;
  p.pcrosstic := TTickState.LevelTime;
  // JVAL: 20211224 - Clear player history
  TPlayerTraceRoutines.P_ClearPlayerHistory(p);
  p.nextfire := 0;

  // JVAL: 20220123 - Gravity & Health from UDMF
  if uthing <> nil then
  begin
    if uthing.extraflags and UDMF_TF_HASGRAVITY <> 0 then
    begin
      if uthing.gravity < 0.0 then
        p.mo.gravity := -Round(uthing.gravity * FRACUNIT)
      else
        p.mo.gravity := Round(p.mo.gravity * uthing.gravity);
    end;
    if uthing.extraflags and UDMF_TF_HASHEALTH <> 0 then
    begin
      if uthing.health < 0.0 then
      begin
        p.health := -Round(uthing.health);
        p.mo.health := p.health;
      end
      else
      begin
        p.health := Round(p.health * uthing.health);
        p.mo.health := p.health;
      end
    end;
  end;

  // setup gun psprite
  TPspriteRoutines.P_SetupPsprites(p);

  // give all cards in death match mode
  if TGameSession.DeathMatch <> 0 then
  begin
    p.keys := 2047;
  end;

  if mthing._type = 1 then
  begin
    // wake up the heads up text
    THudRoutines.HU_Start;

    TSetupBaseRoutines.p_justspawned := true;
  end;
end;

//
// P_SpawnMapThing
//
// The fields of the mapthing should already be in host byte order.
//
const
  classFlags: array[0..2] of integer = (
    MTF_FIGHTER,
    MTF_CLERIC,
    MTF_MAGE
  );

//==============================================================================
//
// P_SpawnMapThing
//
//==============================================================================
class function TMobjGameRules.SpawnMapThing(mthing: Pmapthing_t; uthing: Pextrathing_t): Pmobj_t;
var
  i: integer;
  spawnMask: integer;
  bit: integer;
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;
  ss: Psubsector_t; // JVAL: 3d floors
  msec: Psector_t;  // JVAL: 3d floors
  isfloatbob: boolean;  // JVAL: 3d floors
  musinfoparam: integer;
begin
  result := nil;

  // Count deathmatch start positions
  if mthing._type = 11 then
  begin
    if TSetupBaseRoutines.deathmatch_p < MAX_DEATHMATCH_STARTS then
    begin
      TDelphiRoutines.memcpy(@TSetupBaseRoutines.deathmatchstarts[TSetupBaseRoutines.deathmatch_p], mthing, SizeOf(mthing^));
      if uthing <> nil then
        TDelphiRoutines.memcpy(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], uthing, SizeOf(uthing^))
      else
      begin
        TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], SizeOf(uthing^));
        if mthing.options and 1 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL1 or UDMF_TF_SKILL2;
        if mthing.options and 2 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL3;
        if mthing.options and 4 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL4 or UDMF_TF_SKILL5;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].x := mthing.x * FRACUNIT;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].y := mthing.y * FRACUNIT;
      end;
      inc(TSetupBaseRoutines.deathmatch_p);
    end;
    exit;
  end;

  if mthing._type = PO_ANCHOR_TYPE then
  begin // Polyobj Anchor Pt.
    exit;
  end
  else if (mthing._type = PO_SPAWN_TYPE) or
          (mthing._type = PO_SPAWNCRUSH_TYPE) then
  begin // Polyobj Anchor Pt.
    inc(TPolyobjRoutines.po_NumPolyobjs);
    exit;
  end;

  // check for players specially
  if mthing._type <= 4 then
  begin
    // save spots for respawning in network games
    TSetupBaseRoutines.playerstarts[mthing.arg1, mthing._type - 1] := mthing^;
    if uthing <> nil then
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1] := uthing^
    else
    begin
      TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1], SizeOf(extrathing_t));
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1].x := mthing.x * FRACUNIT;
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1].y := mthing.y * FRACUNIT;
    end;
    if (TGameSession.DeathMatch = 0) and (mthing.arg1 = 0) then
      result := TMobjBaseRoutines.P_SpawnPlayer(mthing, uthing);
    exit;
  end;

  // Check for player starts 5 to 8
  if (mthing._type >= 9100) and (mthing._type <= 9103) then
  begin
    mthing._type := 5 + mthing._type - 9100;  // Translate to 5 - 8
    TSetupBaseRoutines.playerstarts[mthing.arg1, mthing._type - 1] := mthing^;
    if uthing <> nil then
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1] := uthing^
    else
    begin
      TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1], SizeOf(extrathing_t));
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1].x := mthing.x * FRACUNIT;
      TSetupBaseRoutines.uplayerstarts[mthing.arg1, mthing._type - 1].y := mthing.y * FRACUNIT;
    end;
    if (TGameSession.DeathMatch = 0) and (mthing.arg1 = 0) then
      result := TMobjBaseRoutines.P_SpawnPlayer(mthing, uthing);
    exit;
  end;

  if (mthing._type >= 1400) and (mthing._type < 1410) then
  begin
    TRendererMain.R_PointInSubsector(mthing.x * FRACUNIT, mthing.y * FRACUNIT).sector.seqType := seqtype_t(mthing._type - 1400);
    exit;
  end;

  // Check current game type with spawn flags
  if not TGameSession.NetGame then
  begin
    spawnMask := MTF_GSINGLE;
  end
  else if TGameSession.DeathMatch <> 0 then
  begin
    spawnMask := MTF_GDEATHMATCH;
  end
  else
  begin
    spawnMask := MTF_GCOOP;
  end;

  if mthing.options and spawnMask = 0 then
    exit;

  if uthing <> nil then
  begin
    bit := TDelphiRoutines._SHL(1, Ord(TGameSession.GameSkill));
    if bit and uthing.extraflags = 0 then
    begin
      result := nil;
      exit;
    end;
  end
  else
  begin
    // Check current skill with spawn flags
    if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_easy) then
      spawnMask := MTF_EASY
    else if (TGameSession.GameSkill = sk_hard) or (TGameSession.GameSkill = sk_nightmare) then
      spawnMask := MTF_HARD
    else
      spawnMask := MTF_NORMAL;
    if mthing.options and spawnMask = 0 then
      exit;
  end;

  // Check current character classes with spawn flags
  if not TGameSession.NetGame then
  begin // Single player
    if mthing.options and classFlags[Ord(TGameSession.PlayerClass[0])] = 0 then
    begin // Not for current class
      exit;
    end;
  end
  else if TGameSession.DeathMatch = 0 then
  begin // Cooperative
    spawnMask := 0;
    for i := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[i] then
      begin
        spawnMask := spawnMask or classFlags[Ord(TGameSession.PlayerClass[i])];
      end;
    end;
    if mthing.options and spawnMask = 0 then
      exit;
  end;

  musinfoparam := -1;
  if (mthing._type >= MUSICCHANGER_LO) and (mthing._type <= MUSICCHANGER_HI) then
  begin
    musinfoparam := mthing._type - MUSICCHANGER_LO;
    mthing._type := MUSICCHANGER;
  end;

  // find which type to spawn
  i := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(mthing._type);
  if i < 0 then
  begin
    I_Warning('P_SpawnMapThing(): Unknown type %d at (%d, %d)'#13#10,
      [mthing._type, mthing.x, mthing.y]);
    i := TInfoCommonRoutines.Info_GetMobjNumForName('UNKNOWN');
    if i < 0 then
      exit;
  end;
  // don't spawn keycards and players in deathmatch
  if (TGameSession.DeathMatch <> 0) and (TInfoRoutines.mobjinfo[i].flags and MF_NOTDMATCH <> 0) then
    exit;

  // don't spawn any monsters if -nomonsters
  if TGameSession.NoMonsters and (TInfoRoutines.mobjinfo[i].flags and MF_COUNTKILL <> 0) then
    exit;

  // spawn it
  if uthing <> nil then
  begin
    x := uthing.x;
    y := uthing.y;
  end
  else
  begin
    x := mthing.x * FRACUNIT;
    y := mthing.y * FRACUNIT;
  end;

  // JVAL
  // Random map enemies
  if TMobjOptionsData.spawnrandommonsters and TInfoRandomRoutines.Info_IsMonster(i) then
    i := TInfoRandomRoutines.Info_SelectRandomMonster(i);

  isfloatbob := (TInfoRoutines.mobjinfo[i].flags2 and MF2_FLOATBOB <> 0) or (TInfoRoutines.mobjinfo[i].flags_ex and MF_EX_FLOATBOB <> 0);
  if TInfoRoutines.mobjinfo[i].flags and MF_SPAWNCEILING <> 0 then
    z := ONCEILINGZ
  else if (TInfoRoutines.mobjinfo[i].flags2 and MF2_SPAWNFLOAT <> 0) or (TInfoRoutines.mobjinfo[i].flags_ex and MF_EX_SPAWNFLOAT <> 0) then
    z := FLOATRANDZ
  else if isfloatbob then
    z := mthing.height * FRACUNIT
  else
    z := ONFLOORZ;

  if uthing <> nil then
    if uthing.extraflags and UDMF_TF_HASZ <> 0 then
      z := uthing.z;

// JVAL: 3d floors
  ss := TRendererMain.R_PointInSubsector(x, y);
  if ss.sector.midsec >= 0 then
  begin
    msec := @TSetupBaseRoutines.sectors[ss.sector.midsec];
    if mthing.options and MTF_ONMIDSECTOR <> 0 then
    begin
      if isfloatbob then
        z := z + msec.ceilingheight
      else if z = FLOATRANDZ then
        z := (msec.ceilingheight + TSlopeRoutines.P_CeilingHeight(ss.sector, x, y)) div 2  // JVAL: Slopes
      else if z = ONFLOORZ then
        z := msec.ceilingheight;
    end
    else
    begin
      if isfloatbob then
        z := z + TSlopeRoutines.P_FloorHeight(ss.sector, x, y) // JVAL: Slopes
      else if z = FLOATRANDZ then
        z := (TSlopeRoutines.P_FloorHeight(ss.sector, x, y) + msec.floorheight) div 2 // JVAL: Slopes
      else if z = ONCEILINGZ then
        z := msec.floorheight;
    end;
    if i = Ord(MT_ZLYNCHED_NOHEART) then
      TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_BLOODPOOL));
  end
  else
  begin
  // Special stuff
    if i = Ord(MT_ZLYNCHED_NOHEART) then
      TMobjBaseRoutines.P_SpawnMobj(x, y, ONFLOORZ, Ord(MT_BLOODPOOL));
  end;

  result := TMobjBaseRoutines.P_SpawnMobj(x, y, z, i, mthing);
  result.spawnpoint := mthing^;

  if mthing.options and MTF_FRIEND <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_FRIEND;

  if z = ONFLOORZ then
    result.z := result.z + mthing.height * FRACUNIT
  else if z = ONCEILINGZ then
    result.z := result.z - mthing.height * FRACUNIT;

  result.tid := mthing.tid;
  result.special := mthing.special;
  result.args[0] := mthing.arg1;
  result.args[1] := mthing.arg2;
  result.args[2] := mthing.arg3;
  result.args[3] := mthing.arg4;
  result.args[4] := mthing.arg5;
  if (result.flags2 and MF2_FLOATBOB <> 0) or (result.flags_ex and MF_EX_FLOATBOB <> 0) then
  begin // Seed random starting index for bobbing motion
    result.health := TEngineRandomRoutines.P_Random;
    result.special1 := mthing.height * FRACUNIT;
  end;

  if musinfoparam >= 0 then
    TMobjParamRoutines.P_SetMobjCustomParam(result, S_MUSINFO_PARAM, musinfoparam);

  if result.tics > 0 then
    result.tics := 1 + (TEngineRandomRoutines.P_Random mod result.tics);
  if result.flags and MF_COUNTKILL <> 0 then
  begin
    // Quantize angle to 45 degree increments
    if result.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      result.angle := ANG1 * mthing.angle
    else
      result.angle := ANG45 * (mthing.angle div 45);
  end
  else
  begin
    // Scale angle correctly (source is 0..359)
    result.angle := TDelphiRoutines._SHL((mthing.angle * 256) div 360, 24);
  end;

  if mthing.options and MTF_DONOTTRIGGERSCRIPTS <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_DONTRUNSCRIPTS;

  if mthing.options and MTF_AMBUSH <> 0 then
    result.flags := result.flags or MF_AMBUSH;

  if mthing.options and MTF_DORMANT <> 0 then
  begin
    result.flags2 := result.flags2 or MF2_DORMANT;
    if result._type = Ord(MT_ICEGUY) then
      TMobjBaseRoutines.P_SetMobjState(result, S_ICEGUY_DORMANT);
    result.tics := -1;
  end;

  // JVAL: 20220123 - Gravity & Health from UDMF
  if uthing <> nil then
  begin
    if uthing.extraflags and UDMF_TF_HASGRAVITY <> 0 then
    begin
      if uthing.gravity < 0.0 then
        result.gravity := -Round(uthing.gravity * FRACUNIT)
      else
        result.gravity := Round(result.gravity * uthing.gravity);
    end;
    if uthing.extraflags and UDMF_TF_HASHEALTH <> 0 then
    begin
      if uthing.health < 0.0 then
        result.health := -Round(uthing.health)
      else
        result.health := Round(result.health * uthing.health);
    end;
  end;
end;

//
// P_CreateTIDList
//

const
  MAX_TID_COUNT = 200;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TMobjRulesData = class sealed
  public
    class var
      TIDList: array[0..MAX_TID_COUNT] of integer; // +1 for termination marker
      TIDMobj: array[0..MAX_TID_COUNT] of Pmobj_t;
  end;

//==============================================================================
//
// P_CreateTIDList
//
//==============================================================================
class procedure TMobjGameRules.CreateTIDList;
var
  i: integer;
  mobj: Pmobj_t;
  t: Pthinker_t;
begin
  i := 0;
  t := TTickState.ThinkerCap.next;
  while t <> @TTickState.ThinkerCap do
  begin // Search all current thinkers
    if @t._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      t := t.next;
      continue;
    end;

    mobj := Pmobj_t(t);
    if mobj.tid <> 0 then
    begin // Add to list
      if i = MAX_TID_COUNT then
        I_Error('P_CreateTIDList(): MAX_TID_COUNT (%d) exceeded.', [MAX_TID_COUNT]);
      TMobjRulesData.TIDList[i] := mobj.tid;
      TMobjRulesData.TIDMobj[i] := mobj;
      inc(i);
    end;
    t := t.next;
  end;
  // Add termination marker
  TMobjRulesData.TIDList[i] := 0;
end;

//==============================================================================
//
// P_InsertMobjIntoTIDList
//
//==============================================================================
class procedure TMobjRoutines.P_InsertMobjIntoTIDList(mobj: Pmobj_t; tid: integer);
var
  i: integer;
  index: integer;
begin
  index := -1;
  i := 0;
  while TMobjRulesData.TIDList[i] <> 0 do
  begin
    if TMobjRulesData.TIDList[i] = -1 then
    begin // Found empty slot
      index := i;
      break;
    end;
    inc(i);
  end;

  if index = -1 then
  begin // Append required
    if i = MAX_TID_COUNT then
      I_Error('P_InsertMobjIntoTIDList(): MAX_TID_COUNT (%d) exceeded.', [MAX_TID_COUNT]);
    index := i;
    TMobjRulesData.TIDList[index + 1] := 0;
  end;
  mobj.tid := tid;
  TMobjRulesData.TIDList[index] := tid;
  TMobjRulesData.TIDMobj[index] := mobj;
end;

//==============================================================================
//
// P_RemoveMobjFromTIDList
//
//==============================================================================
class procedure TMobjRoutines.P_RemoveMobjFromTIDList(mobj: Pmobj_t);
var
  i: integer;
begin
  i := 0;
  while TMobjRulesData.TIDList[i] <> 0 do
  begin
    if TMobjRulesData.TIDMobj[i] = mobj then
    begin
      TMobjRulesData.TIDList[i] := -1;
      TMobjRulesData.TIDMobj[i] := nil;
      mobj.tid := 0;
      exit;
    end;
    inc(i);
  end;
  mobj.tid := 0;
end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(tid: integer; searchPosition: PInteger): Pmobj_t;
var
  i: integer;
begin
  i := searchPosition^ + 1;
  while TMobjRulesData.TIDList[i] <> 0 do
  begin
    if TMobjRulesData.TIDList[i] = tid then
    begin
      searchPosition^ := i;
      result := TMobjRulesData.TIDMobj[i];
      exit;
    end;
    inc(i);
  end;
  searchPosition^ := -1;
  result := nil;
end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(tid: integer; searchPosition: PInteger; var mo: Pmobj_t): Pmobj_t;
begin
  result := P_FindMobjFromTID(tid, searchPosition);
  mo := result;
end;

//
//
//            GAME SPAWN FUNCTIONS
//
//

//==============================================================================
//
// PROC P_SpawnPuff
//
//==============================================================================
class procedure TMobjGameRules.SpawnPuff(x, y, z: fixed_t);
var
  puff: Pmobj_t;
begin
  z := z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  puff := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(TMobjRoutines.PuffType));
  if (TMapAim.LineTarget <> nil) and (puff.info.seesound <> 0) then
  begin // Hit thing sound
    TMobjSoundRoutines.A_SeeSound(puff, puff);
  end
  else
    TMobjSoundRoutines.A_AttackSound(puff, puff);

  case TMobjRoutines.PuffType of
    MT_PUNCHPUFF:
      puff.momz := FRACUNIT;
    MT_HAMMERPUFF:
      puff.momz := 52429;
  end;

  TMapRoutines.PuffSpawned := puff;
end;

//==============================================================================
//
// PROC P_BloodSplatter
//
//==============================================================================
class procedure TMobjRoutines.P_BloodSplatter(x, y, z: fixed_t; originator: Pmobj_t);
var
  mo: Pmobj_t;
begin
  mo := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_BLOODSPLATTER));

  if originator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(mo, originator.bloodcolor);

  mo.target := originator;
  mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  mo.momz := 3 * FRACUNIT;
end;

//==============================================================================
//
//  P_BloodSplatter2
//
//==============================================================================
class procedure TMobjRoutines.P_BloodSplatter2(x, y, z: fixed_t; originator: Pmobj_t);
var
  mo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := y + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 11);
  LX := x + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 11);
  mo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, z, Ord(MT_AXEBLOOD));

  if originator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(mo, originator.bloodcolor);

  mo.target := originator;
end;

//==============================================================================
//
// PROC P_RipperBlood
//
//==============================================================================
class procedure TMobjRoutines.P_RipperBlood(mo: Pmobj_t);
var
  th: Pmobj_t;
  x, y, z: fixed_t;
begin
  x := mo.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  y := mo.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  z := mo.z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_BLOOD));
  th.momx := mo.momx div 2;
  th.momy := mo.momy div 2;
  th.tics := th.tics + TEngineRandomRoutines.P_Random mod 3;
end;

const
  SMALLSPLASHCLIP = 12 * FRACUNIT;

//==============================================================================
//
// P_HitFloor
//
//==============================================================================
class function TMobjGameRules.HitFloor(thing: Pmobj_t): integer;
var
  mo: Pmobj_t;
  smallsplash: boolean;
  ss: Psubsector_t;
begin
  // don't splash if has MF2_EX_NOHITFLOOR flag
  if thing.flags2_ex and MF2_EX_NOHITFLOOR <> 0 then
  begin
    result := FLOOR_SOLID;
    exit;
  end;

  ss := thing.subsector;
  if thing.floorz <> ss.sector.floorheight then
  begin // don't splash if landing on the edge above water/lava/etc....
    result := FLOOR_SOLID;
    exit;
  end;

  if ss.flags and SSF_BRIDGE <> 0 then
    if TGameRoutines.G_PlayingEngineVersion >= VERSION204 then
    begin
      result := FLOOR_SOLID;
      exit;
    end;

  // Things that don't splash go here
  case thing._type of
    Ord(MT_LEAF1),
    Ord(MT_LEAF2),
    Ord(MT_SPLASH),
    Ord(MT_SLUDGECHUNK):
      begin
        result := FLOOR_SOLID;
        exit;
      end;
  end;

  smallsplash := false;
  // Small splash for small masses
  if thing.mass < 10 then
    smallsplash := true;

  case TMobjBaseRoutines.P_GetThingFloorType(thing) of
    FLOOR_WATER:
      begin
        if smallsplash then
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SPLASHBASE));
          if mo <> nil then
            mo.floorclip := mo.floorclip + SMALLSPLASHCLIP;
          TSoundRoutines.S_StartSound(mo, Ord(SFX_AMBIENT10));  // small drip
        end
        else
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SPLASH));
          mo.target := thing;
          mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          mo.momz := 2 * FRACUNIT + TEngineRandomRoutines.P_Random * 256;
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SPLASHBASE));
          if thing.player <> nil then
            TEnemyBaseRoutines.P_NoiseAlert(thing, thing);
          TSoundRoutines.S_StartSound(mo, Ord(SFX_WATER_SPLASH));
        end;
        result := FLOOR_WATER;
        exit;
      end;
    FLOOR_LAVA:
      begin
        if smallsplash then
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_LAVASPLASH));
          if mo <> nil then
            mo.floorclip := mo.floorclip + SMALLSPLASHCLIP;
        end
        else
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_LAVASMOKE));
          mo.momz := FRACUNIT + TEngineRandomRoutines.P_Random * 128;
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_LAVASPLASH));
          if thing.player <> nil then
            TEnemyBaseRoutines.P_NoiseAlert(thing, thing);
        end;
        TSoundRoutines.S_StartSound(mo, Ord(SFX_LAVA_SIZZLE));
        if (thing.player <> nil) and (TTickState.LevelTime and 31 <> 0) then
          TInteractionRoutines.P_DamageMobj(thing, @TSpecHeaderState.LavaInflictor, nil, 5);
        result := FLOOR_LAVA;
        exit;
      end;
    FLOOR_SLUDGE:
      begin
        if smallsplash then
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SLUDGESPLASH));
          if mo <> nil then
            mo.floorclip := mo.floorclip + SMALLSPLASHCLIP;
        end
        else
        begin
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SLUDGECHUNK));
          mo.target := thing;
          mo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          mo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          mo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
          mo := TMobjBaseRoutines.P_SpawnMobj(thing.x, thing.y, ONFLOORZ, Ord(MT_SLUDGESPLASH));
          if thing.player <> nil then
            TEnemyBaseRoutines.P_NoiseAlert(thing, thing);
        end;
        TSoundRoutines.S_StartSound(mo, Ord(SFX_SLUDGE_GLOOP));
        result := FLOOR_SLUDGE;
        exit;
      end;
  end;
  result := FLOOR_SOLID;
end;


//==============================================================================
//
// FUNC P_SpawnMissile
//
// Returns nil if the missile exploded immediately, otherwise returns
// a mobj_t pointer to the missile.
//
//==============================================================================
class function TMobjGameRules.SpawnMissile(source: Pmobj_t; dest: Pmobj_t; _type: integer): Pmobj_t;
var
  th: Pmobj_t;
  an: angle_t;
  dist: integer;
  z: fixed_t;
begin
  // JVAL: Prevent possible savegame bug
  if dest = nil then
  begin
    result := nil;
    exit;
  end;

  if source.info.missileheight = 0 then
  begin
    case _type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        z := source.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        z := ONFLOORZ + source.floorclip;
      Ord(MT_CENTAUR_FX):
        z := source.z + 45 * FRACUNIT;
      Ord(MT_ICEGUY_FX):
        z := source.z + 40 * FRACUNIT;
      Ord(MT_HOLY_MISSILE):
        z := source.z + 40 * FRACUNIT;
    else
      z := source.z + 32 * FRACUNIT;
    end;
  end
  else if source.info.missileheight < FRACUNIT div 2 then
    z := source.z + source.info.missileheight * FRACUNIT
  else
    z := source.z + source.info.missileheight;

  z := z - source.floorclip;

  th := TMobjBaseRoutines.P_SpawnMobj(source.x, source.y, z, _type);
  if th <> nil then
  begin
    TMobjSoundRoutines.A_SeeSound(th, th);
    th.target := source; // Originator
    an := TRendererMain.R_PointToAngle2(source.x, source.y, dest.x, dest.y);
    if dest.flags and MF_SHADOW <> 0 then
    begin // Invisible target
      an := an + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    end;
    th.angle := an;
    an := an shr ANGLETOFINESHIFT;
    th.momx := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finecosine[an]);
    th.momy := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finesine[an]);
    dist := TMapUtilRoutines.P_AproxDistance(dest.x - source.x, dest.y - source.y);
    if th.info.speed = 0 then
      dist := 1
    else
    begin
      dist := dist div th.info.speed;
      if dist < 1 then
        dist := 1;
    end;
    th.momz := (dest.z - source.z) div dist;
    if TMobjBaseRoutines.P_CheckMissileSpawn(th) then
      result := th
    else
      result := nil;
  end
  else
    result := nil;
end;

//==============================================================================
//
// FUNC P_SpawnMissileXYZ
//
// Returns nil if the missile exploded immediately, otherwise returns
// a mobj_t pointer to the missile.
//
//==============================================================================
class function TMobjGameRules.SpawnMissileXYZ(x, y, z: fixed_t; source: Pmobj_t; dest: Pmobj_t; _type: integer): Pmobj_t;
var
  flags_ex: integer;
  th: Pmobj_t;
  an: angle_t;
  dist: integer;
begin
  // JVAL: Prevent savegame bug
  if dest = nil then
  begin
    result := nil;
    exit;
  end;

  flags_ex := TInfoRoutines.mobjinfo[Ord(_type)].flags_ex;

  if flags_ex and MF_EX_FLOORHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      z := source.floorz
    else
      z := ONFLOORZ;
  end
  else if flags_ex and MF_EX_CEILINGHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      z := source.ceilingz
    else
      z := ONCEILINGZ;
  end
  else if z <> ONFLOORZ then
    z := z - source.floorclip;

  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, _type);
  TMobjSoundRoutines.A_SeeSound(th, th);
  th.target := source; // Originator
  an := TRendererMain.R_PointToAngle2(source.x, source.y, dest.x, dest.y);
  if dest.flags and MF_SHADOW <> 0 then
  begin // Invisible target
    an := an + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
  end;

  th.angle := an;
  an := an shr ANGLETOFINESHIFT;
  th.momx := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finecosine[an]);
  th.momy := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finesine[an]);
  dist := TMapUtilRoutines.P_AproxDistance(dest.x - source.x, dest.y - source.y);
  if th.info.speed = 0 then
    dist := 1
  else
  begin
    dist := dist div th.info.speed;
    if dist < 1 then
      dist := 1;
  end;
  if flags_ex and (MF_EX_FLOORHUGGER or MF_EX_CEILINGHUGGER) <> 0 then
    th.momz := 0
  else
    th.momz := (dest.z - source.z) div dist;
  if TMobjBaseRoutines.P_CheckMissileSpawn(th) then
    result := th
  else
    result := nil;
end;


//==============================================================================
//
// FUNC P_SpawnMissileAngle
//
// Returns nil if the missile exploded immediately, otherwise returns
// a mobj_t pointer to the missile.
//
//==============================================================================
class function TMobjRoutines.P_SpawnMissileAngle(source: Pmobj_t; _type: integer; angle: angle_t;
  momz: fixed_t): Pmobj_t;
var
  z: fixed_t;
  mo: Pmobj_t;
begin
  if source.info.missileheight = 0 then
  begin
    case _type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        z := source.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        z := ONFLOORZ + source.floorclip;
      Ord(MT_ICEGUY_FX2): // Secondary Projectiles of the Ice Guy
        z := source.z + 3 * FRACUNIT;
      Ord(MT_MSTAFF_FX2):
        z := source.z + 40 * FRACUNIT;
    else
      z := source.z + 32 * FRACUNIT;
    end;
  end
  else if source.info.missileheight < FRACUNIT div 2 then
    z := source.z + source.info.missileheight * FRACUNIT
  else
    z := source.z + source.info.missileheight;

  z := z - source.floorclip;

  mo := TMobjBaseRoutines.P_SpawnMobj(source.x, source.y, z, _type);
  if mo <> nil then
  begin
    TMobjSoundRoutines.A_SeeSound(mo, mo);
    mo.target := source; // Originator
    mo.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    mo.momx := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finecosine[angle]);
    mo.momy := TEngineFixedRoutines.FixedMul(mo.info.speed, TEngineTableRoutines.finesine[angle]);
    mo.momz := momz;
    if TMobjBaseRoutines.P_CheckMissileSpawn(mo) then
      result := mo
    else
      result := nil;
  end
  else
    result := nil;
end;

//==============================================================================
//
// FUNC P_SpawnMissileAngleSpeed
//
// Returns nil if the missile exploded immediately, otherwise returns
// a mobj_t pointer to the missile.
//
//==============================================================================
class function TMobjRoutines.P_SpawnMissileAngleSpeed(source: Pmobj_t; _type: integer;
  angle: angle_t; momz: fixed_t; speed: fixed_t): Pmobj_t;
var
  z: fixed_t;
  mo: Pmobj_t;
begin
  z := source.z;
  z := z - source.floorclip;
  mo := TMobjBaseRoutines.P_SpawnMobj(source.x, source.y, z, _type);
  if mo <> nil then
  begin
  //  A_SeeSound(mo, mo); JVAL SOS
    mo.target := source; // Originator
    mo.angle := angle;
    angle := angle shr ANGLETOFINESHIFT;
    mo.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[angle]);
    mo.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[angle]);
    mo.momz := momz;
    if TMobjBaseRoutines.P_CheckMissileSpawn(mo) then
      result := mo
    else
      result := nil;
  end
  else
    result := nil;
end;

//==============================================================================
//
// P_SpawnPlayerMissile
//
// Tries to aim at a nearby monster
//
//==============================================================================
class function TMobjGameRules.SpawnPlayerMissile(source: Pmobj_t; _type: integer): Pmobj_t;
var
  an: angle_t;
  x: fixed_t;
  y: fixed_t;
  z: fixed_t;
  slope: fixed_t;
begin
  // see which target is to be aimed at
  an := source.angle;
  slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);

  if TMapAim.LineTarget = nil then
  begin
    an := an + $4000000;
    slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);

    if TMapAim.LineTarget = nil then
    begin
      an := an - $8000000;
      slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);

      if TGameDefState.zaxisshift and (TMapAim.LineTarget = nil) then
      begin
        an := source.angle;
        slope := (Pplayer_t(source.player).lookdir * FRACUNIT) div 173;
      end;

    end;
  end;

  x := source.x;
  y := source.y;
  if _type = Ord(MT_LIGHTNING_FLOOR) then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      z := source.floorz
    else
      z := ONFLOORZ;
    slope := 0;
  end
  else if _type = Ord(MT_LIGHTNING_CEILING) then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      z := source.ceilingz
    else
      z := ONCEILINGZ;
    slope := 0;
  end
  else
  begin
  // Also z axis shift calculation
    if TGameDefState.zaxisshift then
      z := source.z + 4 * 8 * FRACUNIT + (Pplayer_t(source.player).lookdir * FRACUNIT) div 173
    else
      z := source.z + 4 * 8 * FRACUNIT;
    z := z - source.floorclip;
  end;

  TMobjRoutines.MissileMobj := TMobjBaseRoutines.P_SpawnMobj(x, y, z, _type);
  if TMobjRoutines.MissileMobj <> nil then
  begin
//    A_SeeSound(MissileMobj, MissileMobj); JVAL SOS
    TMobjRoutines.MissileMobj.target := source;
    TMobjRoutines.MissileMobj.angle := an;
    TMobjRoutines.MissileMobj.momx := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finecosine[an shr ANGLETOFINESHIFT]);
    TMobjRoutines.MissileMobj.momy := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finesine[an shr ANGLETOFINESHIFT]);
    TMobjRoutines.MissileMobj.momz := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, slope);
    if (TMobjRoutines.MissileMobj._type = Ord(MT_MWAND_MISSILE)) or (TMobjRoutines.MissileMobj._type = Ord(MT_CFLAME_MISSILE)) then
    begin // Ultra-fast ripper spawning missile
      TMobjRoutines.MissileMobj.x := TMobjRoutines.MissileMobj.x + TDelphiRoutines._SHR3(TMobjRoutines.MissileMobj.momx);
      TMobjRoutines.MissileMobj.y := TMobjRoutines.MissileMobj.y + TDelphiRoutines._SHR3(TMobjRoutines.MissileMobj.momy);
      TMobjRoutines.MissileMobj.z := TMobjRoutines.MissileMobj.z + TDelphiRoutines._SHR3(TMobjRoutines.MissileMobj.momz);
    end
    else
    begin // Normal missile
      TMobjRoutines.MissileMobj.x := TMobjRoutines.MissileMobj.x + TDelphiRoutines._SHR1(TMobjRoutines.MissileMobj.momx);
      TMobjRoutines.MissileMobj.y := TMobjRoutines.MissileMobj.y + TDelphiRoutines._SHR1(TMobjRoutines.MissileMobj.momy);
      TMobjRoutines.MissileMobj.z := TMobjRoutines.MissileMobj.z + TDelphiRoutines._SHR1(TMobjRoutines.MissileMobj.momz);
    end;
    if not TMapBaseRoutines.P_TryMove(TMobjRoutines.MissileMobj, TMobjRoutines.MissileMobj.x, TMobjRoutines.MissileMobj.y) then
    begin // Exploded immediately
      TMobjBaseRoutines.P_ExplodeMissile(TMobjRoutines.MissileMobj);
      result := nil;
    end
    else
      result := TMobjRoutines.MissileMobj;
  end
  else
    result := nil;
end;

//==============================================================================
//
// P_SPMAngle
//
//==============================================================================
class function TMobjRoutines.P_SPMAngle(source: Pmobj_t; _type: integer; angle: angle_t): Pmobj_t;
var
  th: Pmobj_t;
  an: angle_t;
  x, y, z, slope: fixed_t;
begin
//
// see which target is to be aimed at
//
  an := angle;
  slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);
  if TMapAim.LineTarget = nil then
  begin
    an := an + $4000000;
    slope := TMapBaseRoutines.P_AimLineAttack (source, an, 16 * 64 * FRACUNIT);
    if TMapAim.LineTarget = nil then
    begin
      an := an - $8000000;
      slope := TMapBaseRoutines.P_AimLineAttack (source, an, 16 * 64 * FRACUNIT);
      if TGameDefState.zaxisshift and (TMapAim.LineTarget = nil) then
      begin
        an := angle;
        slope := (Pplayer_t(source.player).lookdir * FRACUNIT) div 173;
      end;
    end
  end;
  x := source.x;
  y := source.y;
  if TGameDefState.zaxisshift then
    z := source.z + 4 * 8 * FRACUNIT + (Pplayer_t(source.player).lookdir * FRACUNIT) div 173
  else
    z := source.z + 4 * 8 * FRACUNIT;
  z := z - source.floorclip;

  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, _type);
  if th <> nil then
  begin
  //  A_SeeSound(th, th); JVAL SOS

    th.target := source;
    th.angle := an;
    th.momx := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finecosine[an shr ANGLETOFINESHIFT]);
    th.momy := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finesine[an shr ANGLETOFINESHIFT]);
    th.momz := TEngineFixedRoutines.FixedMul(th.info.speed, slope);
    if TMobjBaseRoutines.P_CheckMissileSpawn(th) then
      result := th
    else
      result := nil;

  end
  else
    result := nil;
end;

//==============================================================================
//
// P_SPMAngleXYZ
//
//==============================================================================
class function TMobjRoutines.P_SPMAngleXYZ(source: Pmobj_t; x, y, z: fixed_t; _type: integer;
  angle: angle_t): Pmobj_t;
var
  th: Pmobj_t;
  an: angle_t;
  slope: fixed_t;
begin
//
// see which target is to be aimed at
//
  an := angle;
  slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);
  if TMapAim.LineTarget = nil then
  begin
    an := an + $4000000;
    slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);
    if TMapAim.LineTarget = nil then
    begin
      an := an - $8000000;
      slope := TMapBaseRoutines.P_AimLineAttack(source, an, 16 * 64 * FRACUNIT);
      if TGameDefState.zaxisshift and (TMapAim.LineTarget = nil) then
      begin
        an := angle;
        slope := (Pplayer_t(source.player).lookdir * FRACUNIT) div 173;
      end
    end;
  end;
  if TGameDefState.zaxisshift then
    z := source.z + 4 * 8 * FRACUNIT + (Pplayer_t(source.player).lookdir * FRACUNIT) div 173
  else
    z := source.z + 4 * 8 * FRACUNIT;
  z := z - source.floorclip;
  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, _type);
  if th <> nil then
  begin
//  if th.info.seesound)      // JVAL SOS
//  begin
//    S_StartSound(th, th.info.seesound);
//  end;
    th.target := source;
    th.angle := an;
    th.momx := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finecosine[an shr ANGLETOFINESHIFT]);
    th.momy := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finesine[an shr ANGLETOFINESHIFT]);
    th.momz := TEngineFixedRoutines.FixedMul(th.info.speed, slope);
    if TMobjBaseRoutines.P_CheckMissileSpawn(th) then
      result := th
    else
      result := nil;
  end
  else
    result := nil;
end;

//==============================================================================
//
// P_SpawnKoraxMissile
//
//==============================================================================
class function TMobjRoutines.P_SpawnKoraxMissile(x, y, z: fixed_t; source: Pmobj_t; dest: Pmobj_t;
  _type: integer): Pmobj_t;
var
  th: Pmobj_t;
  an: angle_t;
  dist: integer;
begin
  z := z - source.floorclip;
  th := TMobjBaseRoutines.P_SpawnMobj(x, y, z, _type);
  if th <> nil then
  begin
    TMobjSoundRoutines.A_SeeSound(th, th);
    th.target := source; // Originator
    an := TRendererMain.R_PointToAngle2(x, y, dest.x, dest.y);
    if dest.flags and MF_SHADOW <> 0 then
    begin // Invisible target
      an := an + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    end;
    th.angle := an;
    an := an shr ANGLETOFINESHIFT;
    th.momx := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finecosine[an]);
    th.momy := TEngineFixedRoutines.FixedMul(th.info.speed, TEngineTableRoutines.finesine[an]);
    dist := TMapUtilRoutines.P_AproxDistance(dest.x - x, dest.y - y);
    if th.info.speed = 0 then
      dist := 1
    else
    begin
      dist := dist div th.info.speed;
      if dist < 1 then
        dist := 1;
    end;
    th.momz := (dest.z - z + 30 * FRACUNIT) div dist;
    if TMobjBaseRoutines.P_CheckMissileSpawn(th) then
      result := th
    else
      result := nil;
  end
  else
    result := nil;
end;


{ TMobjGameRules }

class procedure TMobjGameRules.KeepPreviousState(mobj: Pmobj_t);
begin
end;

class function TMobjGameRules.DeathState(mo: Pmobj_t): statenum_t;
begin
  result := statenum_t(TInfoRoutines.mobjinfo[Ord(mo._type)].deathstate);
end;

class procedure TMobjGameRules.RandomizeExplosionTics(mo: Pmobj_t);
begin
end;

class procedure TMobjGameRules.ExplosionSound(mo: Pmobj_t);
begin
  case mo._type of
    Ord(MT_SORCBALL1),
    Ord(MT_SORCBALL2),
    Ord(MT_SORCBALL3):
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BIGBALLEXPLODE));
    Ord(MT_SORCFX1):
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_HEADSCREAM));
  else
    TMobjSoundRoutines.A_DeathSound(mo, mo);
  end;
end;

class procedure TMobjGameRules.BeforeRemove(mobj: Pmobj_t);
begin
  // Remove from creature queue
  if (mobj.flags and MF_COUNTKILL <> 0) and
     (mobj.flags and MF_CORPSE <> 0) then
  begin
    THexenMonsterActions.A_DeQueueCorpse(mobj);
  end;

  if mobj.tid <> 0 then
  begin // Remove from TID list
    TMobjRoutines.P_RemoveMobjFromTIDList(mobj);
  end;
end;

class procedure TMobjGameRules.ReleaseSectorList;
begin
end;

class function TMobjGameRules.ItemRespawnWaits(const AQueuedTime: integer): boolean;
begin
  // Hexen has no queue of items: nothing respawns
  result := true;
end;

class procedure TMobjGameRules.SpawnItemFog(x, y, z: fixed_t; mthing: Pmapthing_t);
begin
end;

class function TMobjGameRules.SpawnHeightOfType(const i: integer): fixed_t;
begin
  if TInfoRoutines.mobjinfo[i].flags and MF_SPAWNCEILING <> 0 then
    result := ONCEILINGZ
  else if TInfoRoutines.mobjinfo[i].flags2 and MF2_SPAWNFLOAT <> 0 then
    result := FLOATRANDZ
  else
    result := ONFLOORZ;
end;

class procedure TMobjGameRules.RandomizeSpawnTics(th: Pmobj_t);
begin
end;

class function TMobjGameRules.HalvesMissileStepByDivision: boolean;
begin
  result := true;
end;

class procedure TMobjGameRules.SaveRandom;
begin
end;

class procedure TMobjGameRules.RestoreRandom;
begin
end;

class procedure TMobjGameRules.MissileSeeSound(mo: Pmobj_t);
begin
  TMobjSoundRoutines.A_SeeSound(mo, mo);
end;

class function TMobjGameRules.SeekerTarget(actor: Pmobj_t): Pmobj_t;
begin
  result := Pmobj_t(actor.special1);
end;

class function TMobjGameRules.SeekerSpeed(actor: Pmobj_t): fixed_t;
begin
  result := actor.info.speed;
end;

class function TMobjGameRules.TerrainFloorPic(thing: Pmobj_t): integer;
var
  s: Psector_t;
begin
  s := Psubsector_t(thing.subsector).sector;
  // JVAL: 3d Floors
  if s.midsec >= 0 then
    if thing.z > TSetupBaseRoutines.sectors[s.midsec].floorheight then
      s := @TSetupBaseRoutines.sectors[s.midsec];
  result := s.floorpic;
end;

class function TMobjGameRules.IsFloatHeightName(const tmp: string): boolean;
begin
  result := (tmp = 'ONFLOATZ') or (tmp = 'FLOATZ') or (tmp = 'FLOATRANDZRAND') or (tmp = 'ONFLOATRANDZRAND');
end;

class function TMobjGameRules.FloatSpawnZ: fixed_t;
begin
  result := FLOATRANDZ;
end;

class function TMobjGameRules.SummonerRadius: fixed_t;
begin
  result := TGameSession.Players[TGameSession.ConsolePlayer].mo.info.radius;
end;

class function TMobjGameRules.ConsoleSpawnForbidden: boolean;
begin
  result := (TGameSession.GameState <> GS_LEVEL) or TGameSession.DemoPlayback or TGameSession.DemoRecording or TGameSession.NetGame;
end;

class function TMobjGameRules.StoppedBeforeMoving(mo: Pmobj_t): boolean;
begin
  result := false;
  if (mo.momx = 0) and (mo.momy = 0) then
  begin
    if mo.flags and MF_SKULLFLY <> 0 then
    begin
      // the skull slammed into something
      mo.flags := mo.flags and not MF_SKULLFLY;
      mo.momx := 0;
      mo.momy := 0;
      mo.momz := 0;

      TMobjBaseRoutines.P_SetMobjState(mo, statenum_t(mo.info.seestate));
    end;
    result := true;
  end;
end;

class function TMobjGameRules.SectorWind(mo: Pmobj_t): integer;
var
  special: integer;
begin
  special := Psubsector_t(mo.subsector).sector.special;
  if mo.flags2 and MF2_WINDTHRUST <> 0 then
  begin
    case special of
      40, 41, 42: // Wind_East
        TCommonMovementActions.P_ThrustMobj(mo, 0, windTab[special - 40]);
      43, 44, 45: // Wind_North
        TCommonMovementActions.P_ThrustMobj(mo, ANG90, windTab[special - 43]);
      46, 47, 48: // Wind_South
        TCommonMovementActions.P_ThrustMobj(mo, ANG270, windTab[special - 46]);
      49, 50, 51: // Wind_West
        TCommonMovementActions.P_ThrustMobj(mo, ANG180, windTab[special - 49]);
    end;
  end;
  result := special;
end;

class function TMobjGameRules.HasWindThrust(mo: Pmobj_t): boolean;
begin
  result := mo.flags2 and MF2_WINDTHRUST <> 0;
end;

class function TMobjGameRules.HalvesBackwardMoves: boolean;
begin
  result := false;
end;

class function TMobjGameRules.BlockedMove(mo: Pmobj_t; ptryx, ptryy: fixed_t; var xmove, ymove: fixed_t): boolean;
var
  angle: angle_t;
  speed: fixed_t;
  skip: boolean;
  rnd: Cardinal;

  function SkyExplode: boolean;
  begin
    // Explode a missile
    if (TMapCheck.CeilingLine <> nil) and
       (TMapCheck.CeilingLine.backsector <> nil) and
       (TMapCheck.CeilingLine.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin // Hack to prevent missiles exploding against the sky
      if mo._type = Ord(MT_BLOODYSKULL) then
      begin
        mo.momx := 0;
        mo.momy := 0;
        mo.momz := -FRACUNIT;
      end
      else if mo._type = Ord(MT_HOLY_FX) then
      begin
        TMobjBaseRoutines.P_ExplodeMissile(mo);
      end
      else
      begin
        TMobjBaseRoutines.P_RemoveMobj(mo);
      end;
      result := true;
      exit;
    end;
    TMobjBaseRoutines.P_ExplodeMissile(mo);
    result := false;
  end;

begin
  result := false;
  // Blocked move
  if (mo.flags and MF_SLIDEONWALLS <> 0) or (mo.flags2 and MF2_SLIDE <> 0) or (mo.flags3_ex and MF3_EX_SLIDING <> 0) then
  begin // Try to slide along it
    if TMapRoutines.BlockingMobj = nil then
    begin
      if not TLadderRoutines.P_LadderMove(mo) then
        TMapBaseRoutines.P_SlideMove(mo); // try to slide along it
    end
    else
    begin // Slide against mobj
      //if(P_TryMove(mo, mo.x, mo.y+mo.momy))
      if TMapBaseRoutines.P_TryMove(mo, mo.x, ptryy) then
      begin
        mo.momx := 0;
      end
      //else if P_TryMove(mo, mo.x+mo.momx, mo.y))
      else if TMapBaseRoutines.P_TryMove(mo, ptryx, mo.y) then
      begin
        mo.momy := 0;
      end
      else
      begin
        mo.momx := 0;
        mo.momy := 0;
      end;
    end;
  end
  else if mo.flags and MF_MISSILE <> 0 then
  begin
    // JVAL: 20211121 - New bounch on walls mechanics
    if (TGameRoutines.G_PlayingEngineVersion >= VERSION207) and (mo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) and (TMapCheck.BounceLine <> nil) and
      (mo.flags2 and MF2_FLOORBOUNCE = 0) and (TMapRoutines.BlockingMobj = nil) then
    begin
      TBouncingRoutines.P_WallBounceMobj(mo, TMapCheck.BounceLine);
      xmove := 0;
      ymove := 0;
    end
    else if (mo.flags2 and MF2_FLOORBOUNCE <> 0) or (mo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) then
    begin
      if TMapRoutines.BlockingMobj <> nil then
      begin
        if (TMapRoutines.BlockingMobj.flags2_ex and MF2_EX_REFLECTIVE <> 0) or
          ((TMapRoutines.BlockingMobj.player = nil) and
           (TMapRoutines.BlockingMobj.flags and MF_COUNTKILL = 0)) then
        begin
          rnd := TEngineRandomRoutines.P_Random;
          angle := TRendererMain.R_PointToAngle2(TMapRoutines.BlockingMobj.x, TMapRoutines.BlockingMobj.y, mo.x, mo.y) +
                       ANG1 * ((rnd mod 16) - 8);
          speed := TMapUtilRoutines.P_AproxDistance(mo.momx, mo.momy);
          speed := TEngineFixedRoutines.FixedMul(speed, 3 * FRACUNIT div 4);
          mo.angle := angle;
          angle := angle shr ANGLETOFINESHIFT;
          mo.momx := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finecosine[angle]);
          mo.momy := TEngineFixedRoutines.FixedMul(speed, TEngineTableRoutines.finesine[angle]);
          TMobjSoundRoutines.A_SeeSound(mo, mo);
          begin
            result := true;
            exit;
          end;
        end
        else
        begin // Struck a player/creature
           TMobjBaseRoutines.P_ExplodeMissile(mo);
        end;
      end
      else
      begin // Struck a wall
        TMapRoutines.P_BounceWall(mo);
        case mo._type of
          Ord(MT_SORCBALL1),
          Ord(MT_SORCBALL2),
          Ord(MT_SORCBALL3),
          Ord(MT_SORCFX1):
            begin
            end;
        else
          TMobjSoundRoutines.A_SeeSound(mo, mo);
        end;
        begin
          result := true;
          exit;
        end;
      end;
    end;

    skip := false;
    if (TMapRoutines.BlockingMobj <> nil) and
       (TMapRoutines.BlockingMobj.flags2_ex and MF2_EX_REFLECTIVE <> 0) then
    begin
      angle := TRendererMain.R_PointToAngle2(TMapRoutines.BlockingMobj.x, TMapRoutines.BlockingMobj.y, mo.x, mo.y);

      // Change angle for delflection/reflection
      case TMapRoutines.BlockingMobj._type of
        Ord(MT_CENTAUR),
        Ord(MT_CENTAURLEADER):
          begin
            if (angle - TMapRoutines.BlockingMobj.angle > ANG45) and (angle - TMapRoutines.BlockingMobj.angle < ANG315) then
            begin
              if SkyExplode then
                begin
                  result := true;
                  exit;
                end;
              skip := true;
            end
            else if mo._type = Ord(MT_HOLY_FX) then
            begin
              if SkyExplode then
                begin
                  result := true;
                  exit;
                end;
              skip := true;
            end;
            // Drop through to sorcerer full reflection
          end;
        Ord(MT_SORCBOSS):
          begin
            // Deflection
            if TEngineRandomRoutines.P_Random < 128 then
              angle := angle + ANG45
            else
              angle := angle - ANG45;
          end;
      else
        begin
          // Reflection
          rnd := TEngineRandomRoutines.P_Random;
          angle := angle + ANG1 * ((rnd mod 16) - 8);
        end;
      end;

      if not skip then
      begin
        // Reflect the missile along angle
        mo.angle := angle;
        angle := angle shr ANGLETOFINESHIFT;
        mo.momx := TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(mo.info.speed), TEngineTableRoutines.finecosine[angle]);
        mo.momy := TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(mo.info.speed), TEngineTableRoutines.finesine[angle]);
        if mo.flags2 and MF2_SEEKERMISSILE <> 0 then
        begin
          mo.special1 := NativeInt(mo.target);
        end;
        mo.target := TMapRoutines.BlockingMobj;
        begin
          result := true;
          exit;
        end;
      end;
    end;

    if SkyExplode then
      begin
        result := true;
        exit;
      end;
  end
  //else if mo.info.crashstate)
  //begin
  //  mo.momx := mo.momy := 0;
  //  P_SetMobjState(mo, mo.info.crashstate);
  //  return;
  //end;
  else
  begin
    mo.momx := 0;
    mo.momy := 0;
  end;
end;

class function TMobjGameRules.AirborneFriction(mo: Pmobj_t; player: Pplayer_t; wasonfloorz, wasonslope: boolean; oldsector: Psector_t): boolean;
begin
  result := false;
end;

class function TMobjGameRules.FallsFree(mo: Pmobj_t; player: Pplayer_t): boolean;
begin
  // No friction when falling
  result := (mo.z > mo.floorz) and (mo.flags2 and MF2_FLY = 0) and (mo.flags2 and MF2_ONMOBJ = 0) and
    (mo._type <> Ord(MT_BLASTEFFECT));
end;

class procedure TMobjGameRules.StopWalking(player: Pplayer_t);
begin
  // If in a walking frame, stop moving
  if player <> nil then
  begin
    if (NativeInt(player.mo.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t) - Ord(PStateRun[Ord(player._class)]) < 4 then // JVAL SOS
      TMobjBaseRoutines.P_SetMobjState(player.mo, statenum_t(PStateNormal[Ord(player._class)]));
  end;
end;

class procedure TMobjGameRules.ApplyFriction(mo: Pmobj_t; special: integer);
begin
  if (mo.flags2 and MF2_FLY <> 0) and (mo.z >= mo.floorz) and
     (mo.flags2 and MF2_ONMOBJ = 0) then
  begin
    mo.momx := TEngineFixedRoutines.FixedMul(mo.momx, FRICTION_FLY);
    mo.momy := TEngineFixedRoutines.FixedMul(mo.momy, FRICTION_FLY);
  end
  else if TMobjBaseRoutines.P_GetThingFloorType(mo) = FLOOR_ICE then
  begin
    mo.momx := TEngineFixedRoutines.FixedMul(mo.momx, FRICTION_LOW);
    mo.momy := TEngineFixedRoutines.FixedMul(mo.momy, FRICTION_LOW);
  end
  else
  begin
    mo.momx := TEngineFixedRoutines.FixedMul(mo.momx, mo.friction);
    mo.momy := TEngineFixedRoutines.FixedMul(mo.momy, mo.friction);
  end;
end;

class procedure TMobjGameRules.ClearJustAppeared(mobj: Pmobj_t);
begin
  mobj.flags2_ex := mobj.flags2_ex and not MF2_EX_JUSTAPPEARED;
end;

class procedure TMobjGameRules.BeginThink;
begin
  TMapRoutines.BlockingMobj := nil;
end;

class procedure TMobjGameRules.AfterXYMovement(mobj: Pmobj_t);
begin
end;

class procedure TMobjGameRules.StandsStill(mobj: Pmobj_t);
begin
  if mobj.flags2 and MF2_BLASTED <> 0 then
  begin // Reset to not blasted when momentums are gone
    TUserRoutines.P_ResetBlasted(mobj);
  end;
end;

class function TMobjGameRules.ZPhase(mobj: Pmobj_t): boolean;
var
  onmo: Pmobj_t;
  pl: Pplayer_t;
begin
  if (mobj.flags2 and MF2_FLOATBOB <> 0) or (mobj.flags_ex and MF_EX_FLOATBOB <> 0) then
  begin // Floating item bobbing motion (special1 is height)
    mobj.z := mobj.floorz +
              mobj.special1 +
              FloatBobOffsets[(mobj.health) and 63];
    inc(mobj.health);
  end
  else if (mobj.z <> mobj.floorz) or (mobj.momz <> 0) or (TMapRoutines.BlockingMobj <> nil) then
  begin  // Handle Z momentum and gravity
    if ((mobj.player <> nil) and (TGameRoutines.G_PlayingEngineVersion >= VERSION207)) or (mobj.flags2 and MF2_PASSMOBJ <> 0) then
    begin
      onmo := TMapBaseRoutines.P_CheckOnmobj(mobj);
      if onmo = nil then
      begin
        TMobjBaseRoutines.P_ZMovement(mobj);
        if (mobj.player <> nil) and (mobj.flags and MF2_ONMOBJ <> 0) then
        begin
          mobj.flags2 := mobj.flags2 and not MF2_ONMOBJ;
        end;
      end
      else
      begin
        pl := mobj.player;
        if pl <> nil then
        begin
          if (mobj.momz < -TGravityRoutines.P_GetMobjGravity(mobj) * 8) and (mobj.flags2 and MF2_FLY = 0) then
          begin
            TMobjRoutines.P_PlayerLandedOnThing(mobj, onmo);
          end;
          if onmo.z + onmo.height - mobj.z <= 24 * FRACUNIT then
          begin
            pl.viewheight := pl.viewheight - onmo.z + onmo.height - mobj.z;
            pl.deltaviewheight := TDelphiRoutines._SHR3(PVIEWHEIGHT - pl.viewheight);
            mobj.z := onmo.z + onmo.height;
            mobj.flags2 := mobj.flags2 or MF2_ONMOBJ;
            mobj.momz := 0;
          end
          else
          begin // hit the bottom of the blocking mobj
            mobj.momz := 0;
          end;
        end;
      end;
    end
    else
      TMobjBaseRoutines.P_ZMovement(mobj);

    if TTickRoutines.P_ThinkerIsRemoved(@mobj.thinker) then
      begin // mobj was removed
        result := false;
        exit;
      end;
  end;

  result := true;
end;

class procedure TMobjGameRules.BeforeStateCycle(mobj: Pmobj_t);
begin
end;

class function TMobjGameRules.NeverRespawns(mobj: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMobjGameRules.NightmareRespawn(mobj: Pmobj_t);
begin
end;

class function TMobjGameRules.RespawnTime: integer;
begin
  result := 0;
end;

class procedure TMobjGameRules.InitGameFields(mobj: Pmobj_t; info: Pmobjinfo_t);
begin
  mobj.flags2 := info.flags2;
  // JVAL: Set MF_JUSTAPPEARED flag
  mobj.flags2_ex := info.flags2_ex or MF2_EX_JUSTAPPEARED;
  mobj.flags4_ex := info.flags4_ex;
  mobj.damage := info.damage;
end;

class procedure TMobjGameRules.InitBob(mobj: Pmobj_t);
begin
end;

class function TMobjGameRules.HasReactionTime: boolean;
begin
  result := TGameSession.GameSkill <> sk_nightmare;
end;

class procedure TMobjGameRules.InitStateMemory(mobj: Pmobj_t; st: Pstate_t);
begin
end;

class procedure TMobjGameRules.SpawnedOnFloor(mobj: Pmobj_t);
begin
end;

class function TMobjGameRules.RandomFloatHeight(space: fixed_t): fixed_t;
begin
  result := TDelphiRoutines._SHR8(space * TEngineRandomRoutines.P_Random);
end;

class function TMobjGameRules.SpawnZIsHeight(mobj: Pmobj_t): boolean;
begin
  result := (mobj.flags2 and MF2_FLOATBOB <> 0) or (mobj.flags_ex and MF_EX_FLOATBOB <> 0);
end;

class procedure TMobjGameRules.FootClipOnMidOrSlope(mobj: Pmobj_t);
begin
  if (mobj.flags2_ex and MF2_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(mobj) > FLOOR_SOLID) and
     (mobj.z = mobj.floorz) then
    mobj.floorclip := FOOTCLIPSIZE
  else
    mobj.floorclip := 0;
end;

class procedure TMobjGameRules.FootClipOnFloor(mobj: Pmobj_t; sec: Psector_t);
begin
  if (mobj.flags2_ex and MF2_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(mobj) > FLOOR_SOLID) and
     (mobj.z = sec.floorheight) then
    mobj.floorclip := FOOTCLIPSIZE
  else
    mobj.floorclip := 0;
end;

end.
