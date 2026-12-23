{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for the map objects (p_mobj)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.MobjRules;

{$I Doom32.inc}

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
    class procedure KeepPreviousState(AMobj: Pmobj_t); static; inline;
    /// <summary>P_SetMobjStateNF: sets a state without calling its action</summary>
    class function SetMobjStateNF(AMobj: Pmobj_t; AState: statenum_t): boolean; static;
    /// <summary>The state of a missile that explodes</summary>
    class function DeathState(AMo: Pmobj_t): statenum_t; static; inline;
    /// <summary>The tics of an exploding missile: shortened at random and never less than one, or not</summary>
    class procedure RandomizeExplosionTics(AMo: Pmobj_t); static;
    /// <summary>The sound of a missile that explodes</summary>
    class procedure ExplosionSound(AMo: Pmobj_t); static;
    /// <summary>What P_RemoveMobj does first: the queue of the items that respawn, the lists of the game</summary>
    class procedure BeforeRemove(AMobj: Pmobj_t); static;
    /// <summary>Frees the list of the sectors touched by the last move (the games with the sector nodes of Boom)</summary>
    class procedure ReleaseSectorList; static;
    /// <summary>An item queued at this time does not respawn yet</summary>
    class function ItemRespawnWaits(const AQueuedTime: integer): boolean; static; inline;
    /// <summary>The fog and the sound of an item that respawns</summary>
    class procedure SpawnItemFog(AX, AY, AZ: fixed_t; AMthing: Pmapthing_t); static;
    /// <summary>ONFLOORZ, ONCEILINGZ or the floating height a thing of this type is spawned at</summary>
    class function SpawnHeightOfType(const AI: integer): fixed_t; static;
    /// <summary>The tics of a missile just spawned: shortened at random, or not</summary>
    class procedure RandomizeSpawnTics(ATh: Pmobj_t); static;
    /// <summary>A new missile moves half a step with "div 2" (true) or with a shift (false)</summary>
    class function HalvesMissileStepByDivision: boolean; static; inline;
    /// <summary>P_SpawnMissileAngleZSpeed keeps the random generator as it was (Hexen does not)</summary>
    class procedure SaveRandom; static; inline;
    /// <summary>Puts back what SaveRandom kept</summary>
    class procedure RestoreRandom; static; inline;
    /// <summary>The sound of a missile that is spawned</summary>
    class procedure MissileSeeSound(AMo: Pmobj_t); static;
    /// <summary>The thing a seeker missile follows</summary>
    class function SeekerTarget(AActor: Pmobj_t): Pmobj_t; static; inline;
    /// <summary>The speed a seeker missile turns with</summary>
    class function SeekerSpeed(AActor: Pmobj_t): fixed_t; static; inline;
    /// <summary>The flat that gives the terrain under a thing</summary>
    class function TerrainFloorPic(AThing: Pmobj_t): integer; static;
    /// <summary>spawnmobj: the word asks for the floating height</summary>
    class function IsFloatHeightName(const ATmp: string): boolean; static;
    /// <summary>spawnmobj: the floating height</summary>
    class function FloatSpawnZ: fixed_t; static; inline;
    /// <summary>summon: the radius of the player that summons</summary>
    class function SummonerRadius: fixed_t; static;
    /// <summary>Rebuilds the list of the things with a TID (only Hexen has one)</summary>
    class procedure CreateTIDList; static;

    /// <summary>spawnmobj and summon are refused now (no level, a demo, a net game)</summary>
    class function ConsoleSpawnForbidden: boolean; static;
    /// <summary>P_SpawnPlayer of the game</summary>
    class function SpawnPlayer(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>P_SpawnMapThing of the game</summary>
    class function SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>P_SpawnPuff of the game</summary>
    class procedure SpawnPuff(AX, AY, AZ: fixed_t); static;
    /// <summary>P_SpawnMissile of the game</summary>
    class function SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnMissileXYZ of the game</summary>
    class function SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnPlayerMissile of the game</summary>
    class function SpawnPlayerMissile(ASource: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_HitFloor of the game</summary>
    class function HitFloor(AThing: Pmobj_t): integer; static;
    /// <summary>P_XYMovement: the thing has no momentum (a monster thrown at its target stops here); true when there is nothing to move</summary>
    class function StoppedBeforeMoving(AMo: Pmobj_t): boolean; static;
    /// <summary>P_XYMovement: the wind of the sector special pushes the thing; gives the special of the sector (0 where the game has no such winds)</summary>
    class function SectorWind(AMo: Pmobj_t): integer; static;
    /// <summary>The thing is pushed by the wind of a sector</summary>
    class function HasWindThrust(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>A fast move backwards is done in two halves like a fast move forwards</summary>
    class function HalvesBackwardMoves: boolean; static; inline;
    /// <summary>P_XYMovement: the move was blocked (slide, bounce, explode, stop); true when the thing is gone or the movement is over</summary>
    class function BlockedMove(AMo: Pmobj_t; APtryx, APtryy: fixed_t; var AXmove, AYmove: fixed_t): boolean; static;
    /// <summary>P_XYMovement: the friction of a thing in the air where the game has one (Strife); true when there is no more friction to apply</summary>
    class function AirborneFriction(AMo: Pmobj_t; APlayer: Pplayer_t; AWasonfloorz, AWasonslope: boolean; AOldsector: Psector_t): boolean; static;
    /// <summary>P_XYMovement: the thing is in the air and gets no friction (unless it only left a sloped floor)</summary>
    class function FallsFree(AMo: Pmobj_t; APlayer: Pplayer_t): boolean; static; inline;
    /// <summary>P_XYMovement: a player that stops leaves the walking frames</summary>
    class procedure StopWalking(APlayer: Pplayer_t); static;
    /// <summary>P_XYMovement: the friction of the floor (special is what SectorWind gave)</summary>
    class procedure ApplyFriction(AMo: Pmobj_t; ASpecial: integer); static;
    /// <summary>P_MobjThinker: the thing is no more "just appeared"</summary>
    class procedure ClearJustAppeared(AMobj: Pmobj_t); static; inline;
    /// <summary>P_MobjThinker: what is cleared before the thing moves (Hexen: the blocking thing)</summary>
    class procedure BeginThink; static; inline;
    /// <summary>P_MobjThinker: after a move the thing is still there (Strife: the feet sink in the terrain)</summary>
    class procedure AfterXYMovement(AMobj: Pmobj_t); static;
    /// <summary>P_MobjThinker: the thing has no momentum (Hexen: it is no more "blasted")</summary>
    class procedure StandsStill(AMobj: Pmobj_t); static;
    /// <summary>P_MobjThinker: floating bob, z movement and gravity, standing on things; false when the thing was removed</summary>
    class function ZPhase(AMobj: Pmobj_t): boolean; static;
    /// <summary>P_MobjThinker: before the state of the thing ends (Strife: the stonecold cheat)</summary>
    class procedure BeforeStateCycle(AMobj: Pmobj_t); static; inline;
    /// <summary>P_MobjThinker: a monster that waits to respawn does not respawn for a reason of the game (asked after the dice)</summary>
    class function NeverRespawns(AMobj: Pmobj_t): boolean; static; inline;
    /// <summary>P_NightmareRespawn of the game</summary>
    class procedure NightmareRespawn(AMobj: Pmobj_t); static;
    /// <summary>P_ZMovement: the player on a ladder and the smooth step up; gives the tics left on the ladder</summary>
    class function ZPrelude(AMo: Pmobj_t): integer; static;
    /// <summary>P_ZMovement: what the game does after the height is adjusted (Strife: things standing on things)</summary>
    class procedure AfterZAdjust(AMo: Pmobj_t); static;
    /// <summary>P_ZMovement: floating monsters go toward their target (the flying player bobs)</summary>
    class procedure ZFloat(AMo: Pmobj_t); static;
    /// <summary>P_ZMovement: the thing is at or under the floor (landing, bounce, splash); false when P_ZMovement is over</summary>
    class function ZHitFloor(AMo: Pmobj_t): boolean; static;
    /// <summary>P_ZMovement: the thing is in the air (gravity)</summary>
    class procedure ZGravity(AMo: Pmobj_t); static;
    /// <summary>P_ZMovement: the height of the ceiling a thing hits</summary>
    class function CeilingLimit(AMo: Pmobj_t): fixed_t; static;
    /// <summary>P_ZMovement: the thing hit the ceiling at this height</summary>
    class procedure ZHitCeiling(AMo: Pmobj_t; ACeilz: fixed_t); static;
    /// <summary>The tics a dead monster waits before it may respawn</summary>
    class function RespawnTime: integer; static; inline;
    /// <summary>P_SpawnMobj: the flags of the game, the "just appeared" flag and the fields only some games copy from the info</summary>
    class procedure InitGameFields(AMobj: Pmobj_t; AInfo: Pmobjinfo_t); static;
    /// <summary>P_SpawnMobj: where a floating thing starts to bob (a random draw, or nothing)</summary>
    class procedure InitBob(AMobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the thing gets the reaction time of its type</summary>
    class function HasReactionTime: boolean; static; inline;
    /// <summary>P_SpawnMobj: what the thing remembers of its first state, and the list of the sectors it touches</summary>
    class procedure InitStateMemory(AMobj: Pmobj_t; ASt: Pstate_t); static;
    /// <summary>P_SpawnMobj: a thing spawned on the floor (Strife: its feet sink in the terrain)</summary>
    class procedure SpawnedOnFloor(AMobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the random part of the height of a floating thing in this space</summary>
    class function RandomFloatHeight(ASpace: fixed_t): fixed_t; static;
    /// <summary>P_SpawnMobj: z is a height over the floor (the floating items of Hexen)</summary>
    class function SpawnZIsHeight(AMobj: Pmobj_t): boolean; static; inline;
    /// <summary>P_SpawnMobj: the feet of a thing spawned in a sector with a 3d floor or a slope</summary>
    class procedure FootClipOnMidOrSlope(AMobj: Pmobj_t); static;
    /// <summary>P_SpawnMobj: the feet of a thing spawned in a plain sector</summary>
    class procedure FootClipOnFloor(AMobj: Pmobj_t; ASec: Psector_t); static;
  end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(ATid: integer; ASearchPosition: PInteger): Pmobj_t; overload;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(ATid: integer; ASearchPosition: PInteger; var AMo: Pmobj_t): Pmobj_t; overload;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMobjRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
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
    class procedure P_FloorBounceMissile(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_BlasterMobjThinker
    //
    //==============================================================================
    /// <summary>
    ///   Thinker that moves a fast missile in eight small steps per tic, checking collisions at each step, then applies
    ///   the normal thinker
    /// </summary>
    class procedure P_BlasterMobjThinker(AMobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_PlayerLandedOnThing
    //
    //==============================================================================
    /// <summary>
    ///   Handles the player landing on another thing: view dip, falling damage on a hard fall, noise alert and the
    ///   grunt sound
    /// </summary>
    class procedure P_PlayerLandedOnThing(AMo: Pmobj_t; AOnmobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_InsertMobjIntoTIDList
    //
    //==============================================================================
    /// <summary>Stores the mobj in the thing id (TID) table in the first free slot, giving it that tid</summary>
    class procedure P_InsertMobjIntoTIDList(AMobj: Pmobj_t; ATid: integer); static;

    //==============================================================================
    //
    // P_RemoveMobjFromTIDList
    //
    //==============================================================================
    /// <summary>Removes the mobj from the thing id (TID) table and clears its tid</summary>
    class procedure P_RemoveMobjFromTIDList(AMobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_BloodSplatter
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood splatter at the point, colored as the originator blood, thrown in a random direction
    /// </summary>
    class procedure P_BloodSplatter(AX, AY, AZ: fixed_t; AOriginator: Pmobj_t); static;

    //==============================================================================
    //
    // P_BloodSplatter2
    //
    //==============================================================================
    /// <summary>Spawns an axe blood puff at a random offset of the point, colored as the originator blood</summary>
    class procedure P_BloodSplatter2(AX, AY, AZ: fixed_t; AOriginator: Pmobj_t); static;

    //==============================================================================
    //
    // P_RipperBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood object near the ripper missile with half of its momentum, a random offset and random lifetime
    /// </summary>
    class procedure P_RipperBlood(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnMissileAngle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile fired at a given angle and vertical momentum, at a start height that depends on the missile
    ///   type
    /// </summary>
    class function P_SpawnMissileAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t;
      AMomz: fixed_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnMissileAngleSpeed
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile at the given angle, vertical momentum and speed, with the source as its target
    /// </summary>
    class function P_SpawnMissileAngleSpeed(ASource: Pmobj_t; A_type: integer;
      AAngle: angle_t; AMomz: fixed_t; ASpeed: fixed_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SPMAngle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a player missile with auto-aim: tries the angle and two nearby angles and then uses the player look
    ///   slope
    /// </summary>
    class function P_SPMAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SPMAngleXYZ
    //
    //==============================================================================
    /// <summary>Same as P_SPMAngle but spawns the player missile at an explicit x, y and z</summary>
    class function P_SPMAngleXYZ(ASource: Pmobj_t; AX, AY, AZ: fixed_t; A_type: integer;
      AAngle: angle_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnKoraxMissile
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile of Korax at the given position aimed at the destination, with a random error when the target
    ///   is invisible
    /// </summary>
    class function P_SpawnKoraxMissile(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t;
      A_type: integer): Pmobj_t; static;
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
class function TMobjGameRules.SetMobjStateNF(AMobj: Pmobj_t; AState: statenum_t): boolean;
begin
  result := TMobjBaseRoutines.P_SetMobjStateOnce(AMobj, AState);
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
class procedure TMobjRoutines.P_FloorBounceMissile(AMo: Pmobj_t);
begin

  if TMobjBaseRoutines.P_HitFloor(AMo) >= FLOOR_LIQUID then
  begin

    case AMo._type of

      Ord(MT_SORCFX1),
      Ord(MT_SORCBALL1),
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
        end;

    else
      begin
        TMobjBaseRoutines.P_RemoveMobj(AMo);
        exit;
      end;
    end;

  end;

  case AMo._type of

    Ord(MT_SORCFX1):
      begin
        AMo.momz := -AMo.momz;    // no energy absorbed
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
        AMo.momz := TEngineFixedRoutines.FixedMul(AMo.momz, -19661);
        if (AMo.momz < FRACUNIT div 2) and (AMo.momz > -FRACUNIT div 2) then
        begin
          TMobjBaseRoutines.P_SetMobjState(AMo, S_NULL);
          exit;
        end;
      end;

  else
    AMo.momz := TEngineFixedRoutines.FixedMul(AMo.momz, -45875);
  end;

  AMo.momx := 2 * AMo.momx div 3;
  AMo.momy := 2 * AMo.momy div 3;
  if AMo.info.seesound <> 0 then
  begin
    case AMo._type of
      Ord(MT_SORCBALL1),
      Ord(MT_SORCBALL2),
      Ord(MT_SORCBALL3):
        begin
          if AMo.args[0] = 0 then
            TMobjSoundRoutines.A_SeeSound(AMo, AMo);
        end;
    else
      TMobjSoundRoutines.A_SeeSound(AMo, AMo);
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
    class procedure P_MonsterFallingDamage(AMo: Pmobj_t); static;
  end;

//==============================================================================
// P_MonsterFallingDamage
//
// Move this to p_inter ***
//
//==============================================================================
class procedure TMobjLocalRoutines.P_MonsterFallingDamage(AMo: Pmobj_t);
var
  LDamage: integer;
  LMom: integer;
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION206 then
    LDamage := 10000  // always kill 'em
  else
  begin
    LMom := abs(AMo.momz);
    if LMom > 35 * FRACUNIT then
    begin // automatic death
      LDamage := 10000;
    end
    else
    begin
      LDamage := TEngineFixedRoutines.FixedInt((LMom - (23 * FRACUNIT)) * 6);
    end;
  end;
  TInteractionRoutines.P_DamageMobj(AMo, nil, nil, LDamage);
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
class function TMobjGameRules.ZPrelude(AMo: Pmobj_t): integer;
var
  LPl: Pplayer_t;
  LLaddertics: integer;
begin
  LPl := AMo.player;

  LLaddertics := 0;
  if Assigned(LPl) then
    if LPl.laddertics > 0 then
    begin
      Dec(LPl.laddertics);
      LLaddertics := LPl.laddertics;
      if LLaddertics = 0 then
        AMo.momz := 0;
    end;

//
// check for smooth step up
//
  if (Assigned(LPl)) and (AMo.z < AMo.floorz) and (LLaddertics = 0) then
  begin
    LPl.viewheight := LPl.viewheight - AMo.floorz - AMo.z;
    LPl.deltaviewheight := TDelphiRoutines._SHR3(PVIEWHEIGHT - LPl.crouchheight - LPl.viewheight);
  end;
  result := LLaddertics;
end;

//==============================================================================
//
// P_ZMovement: after the height is adjusted (nothing in this game)
//
//==============================================================================
class procedure TMobjGameRules.AfterZAdjust(AMo: Pmobj_t);
begin
end;

//==============================================================================
//
// P_ZMovement: floating monsters go toward their target
//
//==============================================================================
class procedure TMobjGameRules.ZFloat(AMo: Pmobj_t);
var
  LDist: integer;
  LDelta: integer;
begin
  if (AMo.flags and MF_FLOAT <> 0) and (Assigned(AMo.target)) then
  begin  // float down towards target if too close
    if (AMo.flags and MF_SKULLFLY = 0) and (AMo.flags and MF_INFLOAT = 0) then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AMo.x - AMo.target.x, AMo.y - AMo.target.y);
      LDelta := AMo.target.z + TDelphiRoutines._SHR1(AMo.height) - AMo.z;
      if (LDelta < 0) and (LDist < -(LDelta * 3)) then
        AMo.z := AMo.z - TCommonMovementActions.P_FloatSpeed(AMo)
      else if (LDelta > 0) and (LDist < (LDelta * 3)) then
        AMo.z := AMo.z + TCommonMovementActions.P_FloatSpeed(AMo);
    end;
  end;
  if (Assigned(AMo.player)) and
     (AMo.flags2 and MF2_FLY <> 0) and
     (AMo.z > AMo.floorz) and
     (TTickState.LevelTime and 2 <> 0) then
  begin
    AMo.z := AMo.z + TEngineTableRoutines.finesine[(FINEANGLES div 20 * TDelphiRoutines._SHR2(TTickState.LevelTime)) and FINEMASK];
  end;
end;

//==============================================================================
//
// P_ZMovement: the thing is at or under the floor; false when the routine is over
//
//==============================================================================
class function TMobjGameRules.ZHitFloor(AMo: Pmobj_t): boolean;
var
  LPl: Pplayer_t;
  LOldz: fixed_t;
begin
  result := false;
  LPl := AMo.player;
    if AMo.flags and MF_MISSILE <> 0 then
    begin
      AMo.z := AMo.floorz;
      if (AMo.flags2 and MF2_FLOORBOUNCE <> 0) and (AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0) then
      begin
        TMobjRoutines.P_FloorBounceMissile(AMo);
        exit;
      end
      else if AMo._type = Ord(MT_HOLY_FX) then
      begin // The spirit struck the ground
        AMo.momz := 0;
        TMobjBaseRoutines.P_HitFloor(AMo);
        exit;
      end
      else if (AMo._type = Ord(MT_MNTRFX2)) or (AMo._type = Ord(MT_LIGHTNING_FLOOR)) then
      begin // Minotaur floor fire can go up steps
        exit;
      end
      else
      begin
        TMobjBaseRoutines.P_HitFloor(AMo);
        TMobjBaseRoutines.P_ExplodeMissile(AMo);
        exit;
      end;
    end;

    if AMo.flags and MF_COUNTKILL <> 0 then  // Blasted mobj falling
    begin
      if AMo.momz < -(23 * FRACUNIT) then
      begin
        TMobjLocalRoutines.P_MonsterFallingDamage(AMo);
      end;
    end;

    if AMo.z - AMo.momz > AMo.floorz then
    begin // Spawn splashes, etc.
      TMobjBaseRoutines.P_HitFloor(AMo);
    end;

    LOldz := AMo.z;
    AMo.z := AMo.floorz;
    if AMo.momz < 0 then
    begin
      if (AMo.flags2 and MF2_ICEDAMAGE <> 0) and (AMo.momz < -TGravityRoutines.P_GetMobjGravity(AMo) * 8) then
      begin
        AMo.tics := 1;
        AMo.momx := 0;
        AMo.momy := 0;
        AMo.momz := 0;
        exit;
      end;
      if Assigned(LPl) then
      begin
        LPl.jumpTics := 7;// delay any jumping for a short time
        if (AMo.momz < -TGravityRoutines.P_GetMobjGravity(AMo) * 8) and (AMo.flags2 and MF2_FLY = 0) then
        begin // squat down
          LPl.deltaviewheight := TDelphiRoutines._SHR3(AMo.momz);
          // JVAL: 20211101 - Crouch
          if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
            LPl.deltaviewheight := TEngineFixedRoutines.FixedMul(LPl.deltaviewheight, TEngineFixedRoutines.FixedDiv(AMo.height, AMo.info.height));
          if AMo.momz < -23 * FRACUNIT then
          begin
            TInterRoutines.P_FallingDamage(AMo.player);
            TEnemyBaseRoutines.P_NoiseAlert(AMo, AMo);
          end
          else if (AMo.momz < -TGravityRoutines.P_GetMobjGravity(AMo) * 12) and (LPl.morphTics = 0) then
          begin
            TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_LAND));

            case LPl._class of

              PCLASS_FIGHTER:
                begin
                  TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_FIGHTER_GRUNT));
                end;

              PCLASS_CLERIC:
                begin
                  TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_CLERIC_GRUNT));
                end;

              PCLASS_MAGE:

                begin
                  TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_MAGE_GRUNT));
                end;

            end;
          end
          else if (TMobjBaseRoutines.P_GetThingFloorType(AMo) < FLOOR_LIQUID) and
                  (LPl.morphTics = 0) then
          begin
            TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_LAND));
          end;
          LPl.centering := true;
        end;
      end
      else if (AMo._type >= Ord(MT_POTTERY1)) and
              (AMo._type <= Ord(MT_POTTERY3)) then
      begin
        TInteractionRoutines.P_DamageMobj(AMo, nil, nil, 25);
      end
      else if AMo.flags and MF_COUNTKILL <> 0 then
      begin
        if AMo.momz < -23 * FRACUNIT then
        begin
          // Doesn't get here
        end;
      end;
      if AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0 then
      begin
        AMo.momz := -AMo.momz div 2;
        if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
          if AMo.momz + LOldz <= AMo.floorz then
            AMo.momz := 0;
      end
      else
        AMo.momz := 0;
    end;

    if AMo.flags and MF_SKULLFLY <> 0 then
    begin // The skull slammed into something
      AMo.momz := -AMo.momz;
    end;

    if (AMo.info.crashstate <> 0) and
       (AMo.flags and MF_CORPSE <> 0) and
       (AMo.flags2 and MF2_ICEDAMAGE = 0) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(AMo.info.crashstate));
      exit;
    end;
  result := true;
end;

//==============================================================================
//
// P_ZMovement: the thing is in the air
//
//==============================================================================
class procedure TMobjGameRules.ZGravity(AMo: Pmobj_t);
begin
  if (AMo.flags2 and MF2_LOGRAV <> 0) or (AMo.flags_ex and MF_EX_LOWGRAVITY <> 0) then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 4)
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 8;
  end
  else if AMo.flags2_ex and MF2_EX_MEDIUMGRAVITY <> 0 then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 2)
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 4;
  end
  else if AMo.flags and MF_NOGRAVITY = 0 then
  begin
    if AMo.momz = 0 then
      AMo.momz := -TGravityRoutines.P_GetMobjGravity(AMo) * 2
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo);
  end;
end;

//==============================================================================
//
// P_ZMovement: the height of the ceiling a thing hits
//
//==============================================================================
class function TMobjGameRules.CeilingLimit(AMo: Pmobj_t): fixed_t;
begin
  result := AMo.ceilingz;
end;

//==============================================================================
//
// P_ZMovement: the thing hit the ceiling
//
//==============================================================================
class procedure TMobjGameRules.ZHitCeiling(AMo: Pmobj_t; ACeilz: fixed_t);
begin
    if AMo.momz > 0 then
    begin
      if AMo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0 then
        AMo.momz := -AMo.momz div 2
      else
        AMo.momz := 0;
    end;
    AMo.z := AMo.ceilingz - AMo.height;
    if AMo.flags2 and MF2_FLOORBOUNCE <> 0 then
    begin
      // Maybe reverse momentum here for ceiling bounce
      // Currently won't happen
      TMobjSoundRoutines.A_SeeSound(AMo, AMo);
      exit;
    end;

    if AMo.flags and MF_SKULLFLY <> 0 then
    begin  // the skull slammed into something
      AMo.momz := -AMo.momz;
    end;

    if AMo.flags and MF_MISSILE <> 0 then
    begin
      if AMo._type = Ord(MT_LIGHTNING_CEILING) then
      begin
        exit;
      end;

      if Psubsector_t(AMo.subsector).sector.ceilingpic = TRendererSky.skyflatnum then
      begin
        if AMo._type = Ord(MT_BLOODYSKULL) then
        begin
          AMo.momx := 0;
          AMo.momy := 0;
          AMo.momz := -FRACUNIT;
        end
        else if AMo._type = Ord(MT_HOLY_FX) then
        begin
          TMobjBaseRoutines.P_ExplodeMissile(AMo);
        end
        else
        begin
          TMobjBaseRoutines.P_RemoveMobj(AMo);
        end;
        exit;
      end;
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
      exit;
    end;
end;

//==============================================================================
//
// PROC P_BlasterMobjThinker
//
//==============================================================================
class procedure TMobjRoutines.P_BlasterMobjThinker(AMobj: Pmobj_t);
var
  LI: integer;
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LZfrac: fixed_t;
  LZ: fixed_t;
  LChangexy: boolean;
  LMo: Pmobj_t;
begin

  // Handle movement
  if (AMobj.momx <> 0) or (AMobj.momy <> 0) or
     (AMobj.z <> AMobj.floorz) or (AMobj.momz <> 0) then
  begin
    LXfrac := TDelphiRoutines._SHR3(AMobj.momx);
    LYfrac := TDelphiRoutines._SHR3(AMobj.momy);
    LZfrac := TDelphiRoutines._SHR3(AMobj.momz);
    LChangexy := (LXfrac <> 0) or (LYfrac <> 0);

    for LI := 0 to 7 do
    begin
      if LChangexy then
      begin
        if not TMapBaseRoutines.P_TryMove(AMobj, AMobj.x + LXfrac, AMobj.y + LYfrac) then
        begin // Blocked move
          TMobjBaseRoutines.P_ExplodeMissile(AMobj);
          exit;
        end;
      end;

      AMobj.z := AMobj.z + LZfrac;
      if AMobj.z <= AMobj.floorz then
      begin // Hit the floor
        AMobj.z := AMobj.floorz;
        TMobjBaseRoutines.P_HitFloor(AMobj);
        TMobjBaseRoutines.P_ExplodeMissile(AMobj);
        exit;
      end;

      if AMobj.z + AMobj.height > AMobj.ceilingz then
      begin // Hit the ceiling
        AMobj.z := AMobj.ceilingz - AMobj.height;
        TMobjBaseRoutines.P_ExplodeMissile(AMobj);
        exit;
      end;

      if LChangexy then
      begin
        if (AMobj._type = Ord(MT_MWAND_MISSILE)) and (TEngineRandomRoutines.P_Random < 128) then
        begin
          LZ := AMobj.z - 8 * FRACUNIT;
          if LZ < AMobj.floorz then
          begin
            LZ := AMobj.floorz;
          end;
          TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, LZ, Ord(MT_MWANDSMOKE));
        end
        else
        begin
          if AMobj.special1 = 0 then // JVAL SOS
          begin
            AMobj.special1 := 4;
            LZ := AMobj.z - 12 * FRACUNIT;
            if LZ < AMobj.floorz then
            begin
              LZ := AMobj.floorz;
            end;
            LMo := TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, LZ, Ord(MT_CFLAMEFLOOR));
            if Assigned(LMo) then
            begin
              LMo.angle := AMobj.angle;
            end;
          end;
          dec(AMobj.special1);
        end;
      end;
    end;
  end;
  // Advance the state
  if AMobj.tics <> -1 then
  begin
    dec(AMobj.tics);
    while AMobj.tics = 0 do
    begin
      if not TMobjBaseRoutines.P_SetMobjState(AMobj, AMobj.state.nextstate) then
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
class procedure TMobjRoutines.P_PlayerLandedOnThing(AMo: Pmobj_t; AOnmobj: Pmobj_t);
var
  LPl: Pplayer_t;
begin
  LPl := AMo.player;
  if not Assigned(LPl) then
    exit;

  LPl.deltaviewheight := TDelphiRoutines._SHR3(AMo.momz);
  if AMo.momz < -23 * FRACUNIT then
  begin
    TInterRoutines.P_FallingDamage(AMo.player);
    TEnemyBaseRoutines.P_NoiseAlert(AMo, AMo);
  end
  else if (AMo.momz < -TGravityRoutines.P_GetMobjGravity(AMo) * 12) and
          (LPl.morphTics = 0) then
  begin
    TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_LAND));

    case LPl._class of

      PCLASS_FIGHTER:
         begin
          TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_FIGHTER_GRUNT));
        end;

      PCLASS_CLERIC:
        begin
          TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_CLERIC_GRUNT));
        end;

      PCLASS_MAGE:
        begin
          TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_MAGE_GRUNT));
        end;

    end;
  end
  else if LPl.morphTics = 0 then
  begin
    TSoundRoutines.S_StartSound(AMo, Ord(SFX_PLAYER_LAND));
  end;

  LPl.centering := true;
end;



//==============================================================================
//
// P_SpawnPlayer
//
// Called when a player is spawned on the level.  Most of the player
// structure stays unchanged between levels.
//
//==============================================================================
class function TMobjGameRules.SpawnPlayer(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
var
  LP: Pplayer_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSs: Psubsector_t;
begin
  result := nil;
  // not playing?
  if not TGameSession.PlayerInGame[AMthing._type - 1] then
    exit;

  LP := @TGameSession.Players[AMthing._type - 1];
  if LP.playerstate = PST_REBORN then
    TGameRoutines.G_PlayerReborn(AMthing._type - 1);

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
  LSs := TRendererMain.R_PointInSubsector(LX, LY);
  if LSs.sector.midsec >= 0 then
    if AMthing.options and MTF_ONMIDSECTOR <> 0 then
      LZ := TSetupBaseRoutines.sectors[LSs.sector.midsec].ceilingheight;

  if TMainRoutines.randomclass and (TGameSession.DeathMatch <> 0) then
  begin
    LP._class := Pclass_t(TEngineRandomRoutines.P_Random mod 3);
    if LP._class = TGameSession.PlayerClass[AMthing._type - 1] then
    begin
      LP._class := Pclass_t((Ord(LP._class) + 1) mod 3);
    end;
    TGameSession.PlayerClass[AMthing._type - 1] := LP._class;
    TStatusBarRoutines.SB_SetClassData;
  end
  else
  begin
    LP._class := TGameSession.PlayerClass[AMthing._type - 1];
  end;

  case LP._class of
    PCLASS_FIGHTER:
      result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_FIGHTER), @AMthing);
    PCLASS_CLERIC:
      result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_CLERIC), @AMthing);
    PCLASS_MAGE:
      result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_PLAYER_MAGE), @AMthing);
  else
    begin
      I_Error('P_SpawnPlayer(): Unknown class type');
      result := nil;
    end;
  end;

  // Set translation table data
  if (LP._class = PCLASS_FIGHTER) and ((AMthing._type = 1) or (AMthing._type = 3)) then
  begin
    // The first type should be blue, and the third should be the
    // Fighter's original gold color
    if AMthing._type = 1 then
    begin
      result.flags := result.flags or (2 shl MF_TRANSSHIFT);
    end;
  end
  else if AMthing._type > 1 then
  begin // Set color translation bits for player sprites
    result.flags := result.flags or TDelphiRoutines._SHL(AMthing._type - 1, MF_TRANSSHIFT);
  end;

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
  TInterRoutines.P_ClearMessage(LP);
  LP.damagecount := 0;
  LP.bonuscount := 0;
  LP.poisoncount := 0;
  LP.morphTics := 0;
  LP.extralight := 0;
  LP.fixedcolormap := 0;
  LP.viewheight := PVIEWHEIGHT;
  // JVAL: 20211117 - Reset extra player fields when spawning player
  LP.laddertics := 0;
  LP.slopetics := 0;
  LP.teleporttics := 0;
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
  end;

  // setup gun psprite
  TPspriteRoutines.P_SetupPsprites(LP);

  // give all cards in death match mode
  if TGameSession.DeathMatch <> 0 then
  begin
    LP.keys := 2047;
  end;

  if AMthing._type = 1 then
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
class function TMobjGameRules.SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
var
  LI: integer;
  LSpawnMask: integer;
  LBit: integer;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSs: Psubsector_t; // JVAL: 3d floors
  LMsec: Psector_t;  // JVAL: 3d floors
  LIsfloatbob: boolean;  // JVAL: 3d floors
  LMusinfoparam: integer;
begin
  result := nil;

  // Count deathmatch start positions
  if AMthing._type = 11 then
  begin
    if TSetupBaseRoutines.deathmatch_p < MAX_DEATHMATCH_STARTS then
    begin
      TDelphiRoutines.memcpy(@TSetupBaseRoutines.deathmatchstarts[TSetupBaseRoutines.deathmatch_p], AMthing, SizeOf(AMthing^));
      if Assigned(AUthing) then
        TDelphiRoutines.memcpy(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], AUthing, SizeOf(AUthing^))
      else
      begin
        TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p], SizeOf(AUthing^));
        if AMthing.options and 1 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL1 or UDMF_TF_SKILL2;
        if AMthing.options and 2 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL3;
        if AMthing.options and 4 <> 0 then
          TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags :=
            TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].extraflags or UDMF_TF_SKILL4 or UDMF_TF_SKILL5;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].x := AMthing.x * FRACUNIT;
        TSetupBaseRoutines.udeathmatchstarts[TSetupBaseRoutines.deathmatch_p].y := AMthing.y * FRACUNIT;
      end;
      inc(TSetupBaseRoutines.deathmatch_p);
    end;
    exit;
  end;

  if AMthing._type = PO_ANCHOR_TYPE then
  begin // Polyobj Anchor Pt.
    exit;
  end
  else if (AMthing._type = PO_SPAWN_TYPE) or
          (AMthing._type = PO_SPAWNCRUSH_TYPE) then
  begin // Polyobj Anchor Pt.
    inc(TPolyobjRoutines.po_NumPolyobjs);
    exit;
  end;

  // check for players specially
  if AMthing._type <= 4 then
  begin
    // save spots for respawning in network games
    TSetupBaseRoutines.playerstarts[AMthing.arg1, AMthing._type - 1] := AMthing^;
    if Assigned(AUthing) then
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1] := AUthing^
    else
    begin
      TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1], SizeOf(extrathing_t));
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1].x := AMthing.x * FRACUNIT;
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1].y := AMthing.y * FRACUNIT;
    end;
    if (TGameSession.DeathMatch = 0) and (AMthing.arg1 = 0) then
      result := TMobjBaseRoutines.P_SpawnPlayer(AMthing, AUthing);
    exit;
  end;

  // Check for player starts 5 to 8
  if (AMthing._type >= 9100) and (AMthing._type <= 9103) then
  begin
    AMthing._type := 5 + AMthing._type - 9100;  // Translate to 5 - 8
    TSetupBaseRoutines.playerstarts[AMthing.arg1, AMthing._type - 1] := AMthing^;
    if Assigned(AUthing) then
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1] := AUthing^
    else
    begin
      TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1], SizeOf(extrathing_t));
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1].x := AMthing.x * FRACUNIT;
      TSetupBaseRoutines.uplayerstarts[AMthing.arg1, AMthing._type - 1].y := AMthing.y * FRACUNIT;
    end;
    if (TGameSession.DeathMatch = 0) and (AMthing.arg1 = 0) then
      result := TMobjBaseRoutines.P_SpawnPlayer(AMthing, AUthing);
    exit;
  end;

  if (AMthing._type >= 1400) and (AMthing._type < 1410) then
  begin
    TRendererMain.R_PointInSubsector(AMthing.x * FRACUNIT, AMthing.y * FRACUNIT).sector.seqType := seqtype_t(AMthing._type - 1400);
    exit;
  end;

  // Check current game type with spawn flags
  if not TGameSession.NetGame then
  begin
    LSpawnMask := MTF_GSINGLE;
  end
  else if TGameSession.DeathMatch <> 0 then
  begin
    LSpawnMask := MTF_GDEATHMATCH;
  end
  else
  begin
    LSpawnMask := MTF_GCOOP;
  end;

  if AMthing.options and LSpawnMask = 0 then
    exit;

  if Assigned(AUthing) then
  begin
    LBit := TDelphiRoutines._SHL(1, Ord(TGameSession.GameSkill));
    if LBit and AUthing.extraflags = 0 then
    begin
      result := nil;
      exit;
    end;
  end
  else
  begin
    // Check current skill with spawn flags
    if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_easy) then
      LSpawnMask := MTF_EASY
    else if (TGameSession.GameSkill = sk_hard) or (TGameSession.GameSkill = sk_nightmare) then
      LSpawnMask := MTF_HARD
    else
      LSpawnMask := MTF_NORMAL;
    if AMthing.options and LSpawnMask = 0 then
      exit;
  end;

  // Check current character classes with spawn flags
  if not TGameSession.NetGame then
  begin // Single player
    if AMthing.options and classFlags[Ord(TGameSession.PlayerClass[0])] = 0 then
    begin // Not for current class
      exit;
    end;
  end
  else if TGameSession.DeathMatch = 0 then
  begin // Cooperative
    LSpawnMask := 0;
    for LI := 0 to MAXPLAYERS - 1 do
    begin
      if TGameSession.PlayerInGame[LI] then
      begin
        LSpawnMask := LSpawnMask or classFlags[Ord(TGameSession.PlayerClass[LI])];
      end;
    end;
    if AMthing.options and LSpawnMask = 0 then
      exit;
  end;

  LMusinfoparam := -1;
  if (AMthing._type >= MUSICCHANGER_LO) and (AMthing._type <= MUSICCHANGER_HI) then
  begin
    LMusinfoparam := AMthing._type - MUSICCHANGER_LO;
    AMthing._type := MUSICCHANGER;
  end;

  // find which type to spawn
  LI := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(AMthing._type);
  if LI < 0 then
  begin
    I_Warning('P_SpawnMapThing(): Unknown type %d at (%d, %d)'#13#10,
      [AMthing._type, AMthing.x, AMthing.y]);
    LI := TInfoCommonRoutines.Info_GetMobjNumForName('UNKNOWN');
    if LI < 0 then
      exit;
  end;
  // don't spawn keycards and players in deathmatch
  if (TGameSession.DeathMatch <> 0) and (TInfoRoutines.mobjinfo[LI].flags and MF_NOTDMATCH <> 0) then
    exit;

  // don't spawn any monsters if -nomonsters
  if TGameSession.NoMonsters and (TInfoRoutines.mobjinfo[LI].flags and MF_COUNTKILL <> 0) then
    exit;

  // spawn it
  if Assigned(AUthing) then
  begin
    LX := AUthing.x;
    LY := AUthing.y;
  end
  else
  begin
    LX := AMthing.x * FRACUNIT;
    LY := AMthing.y * FRACUNIT;
  end;

  // JVAL
  // Random map enemies
  if TMobjOptionsData.spawnrandommonsters and TInfoRandomRoutines.Info_IsMonster(LI) then
    LI := TInfoRandomRoutines.Info_SelectRandomMonster(LI);

  LIsfloatbob := (TInfoRoutines.mobjinfo[LI].flags2 and MF2_FLOATBOB <> 0) or (TInfoRoutines.mobjinfo[LI].flags_ex and MF_EX_FLOATBOB <> 0);
  if TInfoRoutines.mobjinfo[LI].flags and MF_SPAWNCEILING <> 0 then
    LZ := ONCEILINGZ
  else if (TInfoRoutines.mobjinfo[LI].flags2 and MF2_SPAWNFLOAT <> 0) or (TInfoRoutines.mobjinfo[LI].flags_ex and MF_EX_SPAWNFLOAT <> 0) then
    LZ := FLOATRANDZ
  else if LIsfloatbob then
    LZ := AMthing.height * FRACUNIT
  else
    LZ := ONFLOORZ;

  if Assigned(AUthing) then
    if AUthing.extraflags and UDMF_TF_HASZ <> 0 then
      LZ := AUthing.z;

// JVAL: 3d floors
  LSs := TRendererMain.R_PointInSubsector(LX, LY);
  if LSs.sector.midsec >= 0 then
  begin
    LMsec := @TSetupBaseRoutines.sectors[LSs.sector.midsec];
    if AMthing.options and MTF_ONMIDSECTOR <> 0 then
    begin
      if LIsfloatbob then
        LZ := LZ + LMsec.ceilingheight
      else if LZ = FLOATRANDZ then
        LZ := (LMsec.ceilingheight + TSlopeRoutines.P_CeilingHeight(LSs.sector, LX, LY)) div 2  // JVAL: Slopes
      else if LZ = ONFLOORZ then
        LZ := LMsec.ceilingheight;
    end
    else
    begin
      if LIsfloatbob then
        LZ := LZ + TSlopeRoutines.P_FloorHeight(LSs.sector, LX, LY) // JVAL: Slopes
      else if LZ = FLOATRANDZ then
        LZ := (TSlopeRoutines.P_FloorHeight(LSs.sector, LX, LY) + LMsec.floorheight) div 2 // JVAL: Slopes
      else if LZ = ONCEILINGZ then
        LZ := LMsec.floorheight;
    end;
    if LI = Ord(MT_ZLYNCHED_NOHEART) then
      TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BLOODPOOL));
  end
  else
  begin
  // Special stuff
    if LI = Ord(MT_ZLYNCHED_NOHEART) then
      TMobjBaseRoutines.P_SpawnMobj(LX, LY, ONFLOORZ, Ord(MT_BLOODPOOL));
  end;

  result := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, LI, AMthing);
  result.spawnpoint := AMthing^;

  if AMthing.options and MTF_FRIEND <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_FRIEND;

  if LZ = ONFLOORZ then
    result.z := result.z + AMthing.height * FRACUNIT
  else if LZ = ONCEILINGZ then
    result.z := result.z - AMthing.height * FRACUNIT;

  result.tid := AMthing.tid;
  result.special := AMthing.special;
  result.args[0] := AMthing.arg1;
  result.args[1] := AMthing.arg2;
  result.args[2] := AMthing.arg3;
  result.args[3] := AMthing.arg4;
  result.args[4] := AMthing.arg5;
  if (result.flags2 and MF2_FLOATBOB <> 0) or (result.flags_ex and MF_EX_FLOATBOB <> 0) then
  begin // Seed random starting index for bobbing motion
    result.health := TEngineRandomRoutines.P_Random;
    result.special1 := AMthing.height * FRACUNIT;
  end;

  if LMusinfoparam >= 0 then
    TMobjParamRoutines.P_SetMobjCustomParam(result, S_MUSINFO_PARAM, LMusinfoparam);

  if result.tics > 0 then
    result.tics := 1 + (TEngineRandomRoutines.P_Random mod result.tics);
  if result.flags and MF_COUNTKILL <> 0 then
  begin
    // Quantize angle to 45 degree increments
    if result.flags2_ex and MF2_EX_PRECISESPAWNANGLE <> 0 then
      result.angle := ANG1 * AMthing.angle
    else
      result.angle := ANG45 * (AMthing.angle div 45);
  end
  else
  begin
    // Scale angle correctly (source is 0..359)
    result.angle := TDelphiRoutines._SHL((AMthing.angle * 256) div 360, 24);
  end;

  if AMthing.options and MTF_DONOTTRIGGERSCRIPTS <> 0 then
    result.flags2_ex := result.flags2_ex or MF2_EX_DONTRUNSCRIPTS;

  if AMthing.options and MTF_AMBUSH <> 0 then
    result.flags := result.flags or MF_AMBUSH;

  if AMthing.options and MTF_DORMANT <> 0 then
  begin
    result.flags2 := result.flags2 or MF2_DORMANT;
    if result._type = Ord(MT_ICEGUY) then
      TMobjBaseRoutines.P_SetMobjState(result, S_ICEGUY_DORMANT);
    result.tics := -1;
  end;

  // JVAL: 20220123 - Gravity & Health from UDMF
  if Assigned(AUthing) then
  begin
    if AUthing.extraflags and UDMF_TF_HASGRAVITY <> 0 then
    begin
      if AUthing.gravity < 0.0 then
        result.gravity := -Round(AUthing.gravity * FRACUNIT)
      else
        result.gravity := Round(result.gravity * AUthing.gravity);
    end;
    if AUthing.extraflags and UDMF_TF_HASHEALTH <> 0 then
    begin
      if AUthing.health < 0.0 then
        result.health := -Round(AUthing.health)
      else
        result.health := Round(result.health * AUthing.health);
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
  LI: integer;
  LMobj: Pmobj_t;
  LT: Pthinker_t;
begin
  LI := 0;
  LT := TTickState.ThinkerCap.next;
  while LT <> @TTickState.ThinkerCap do
  begin // Search all current thinkers
    if @LT._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin // Not a mobj thinker
      LT := LT.next;
      continue;
    end;

    LMobj := Pmobj_t(LT);
    if LMobj.tid <> 0 then
    begin // Add to list
      if LI = MAX_TID_COUNT then
        I_Error('P_CreateTIDList(): MAX_TID_COUNT (%d) exceeded.', [MAX_TID_COUNT]);
      TMobjRulesData.TIDList[LI] := LMobj.tid;
      TMobjRulesData.TIDMobj[LI] := LMobj;
      inc(LI);
    end;
    LT := LT.next;
  end;
  // Add termination marker
  TMobjRulesData.TIDList[LI] := 0;
end;

//==============================================================================
//
// P_InsertMobjIntoTIDList
//
//==============================================================================
class procedure TMobjRoutines.P_InsertMobjIntoTIDList(AMobj: Pmobj_t; ATid: integer);
var
  LI: integer;
  LIndex: integer;
begin
  LIndex := -1;
  LI := 0;
  while TMobjRulesData.TIDList[LI] <> 0 do
  begin
    if TMobjRulesData.TIDList[LI] = -1 then
    begin // Found empty slot
      LIndex := LI;
      break;
    end;
    inc(LI);
  end;

  if LIndex = -1 then
  begin // Append required
    if LI = MAX_TID_COUNT then
      I_Error('P_InsertMobjIntoTIDList(): MAX_TID_COUNT (%d) exceeded.', [MAX_TID_COUNT]);
    LIndex := LI;
    TMobjRulesData.TIDList[LIndex + 1] := 0;
  end;
  AMobj.tid := ATid;
  TMobjRulesData.TIDList[LIndex] := ATid;
  TMobjRulesData.TIDMobj[LIndex] := AMobj;
end;

//==============================================================================
//
// P_RemoveMobjFromTIDList
//
//==============================================================================
class procedure TMobjRoutines.P_RemoveMobjFromTIDList(AMobj: Pmobj_t);
var
  LI: integer;
begin
  LI := 0;
  while TMobjRulesData.TIDList[LI] <> 0 do
  begin
    if TMobjRulesData.TIDMobj[LI] = AMobj then
    begin
      TMobjRulesData.TIDList[LI] := -1;
      TMobjRulesData.TIDMobj[LI] := nil;
      AMobj.tid := 0;
      exit;
    end;
    inc(LI);
  end;
  AMobj.tid := 0;
end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(ATid: integer; ASearchPosition: PInteger): Pmobj_t;
var
  LI: integer;
begin
  LI := ASearchPosition^ + 1;
  while TMobjRulesData.TIDList[LI] <> 0 do
  begin
    if TMobjRulesData.TIDList[LI] = ATid then
    begin
      ASearchPosition^ := LI;
      result := TMobjRulesData.TIDMobj[LI];
      exit;
    end;
    inc(LI);
  end;
  ASearchPosition^ := -1;
  result := nil;
end;

//==============================================================================
//
// P_FindMobjFromTID
//
//==============================================================================
function P_FindMobjFromTID(ATid: integer; ASearchPosition: PInteger; var AMo: Pmobj_t): Pmobj_t;
begin
  result := P_FindMobjFromTID(ATid, ASearchPosition);
  AMo := result;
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
class procedure TMobjGameRules.SpawnPuff(AX, AY, AZ: fixed_t);
var
  LPuff: Pmobj_t;
begin
  AZ := AZ + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LPuff := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(TMobjRoutines.PuffType));
  if (Assigned(TMapAim.LineTarget)) and (LPuff.info.seesound <> 0) then
  begin // Hit thing sound
    TMobjSoundRoutines.A_SeeSound(LPuff, LPuff);
  end
  else
    TMobjSoundRoutines.A_AttackSound(LPuff, LPuff);

  case TMobjRoutines.PuffType of
    MT_PUNCHPUFF:
      LPuff.momz := FRACUNIT;
    MT_HAMMERPUFF:
      LPuff.momz := 52429;
  end;

  TMapRoutines.PuffSpawned := LPuff;
end;

//==============================================================================
//
// PROC P_BloodSplatter
//
//==============================================================================
class procedure TMobjRoutines.P_BloodSplatter(AX, AY, AZ: fixed_t; AOriginator: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_BLOODSPLATTER));

  if AOriginator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(LMo, AOriginator.bloodcolor);

  LMo.target := AOriginator;
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  LMo.momz := 3 * FRACUNIT;
end;

//==============================================================================
//
//  P_BloodSplatter2
//
//==============================================================================
class procedure TMobjRoutines.P_BloodSplatter2(AX, AY, AZ: fixed_t; AOriginator: Pmobj_t);
var
  LMo: Pmobj_t;
  LX, LY: fixed_t;
begin
  // the arguments are evaluated from right to left by the 32 bit compiler: keep that order at 64 bit
  LY := AY + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 11);
  LX := AX + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - 128, 11);
  LMo := TMobjBaseRoutines.P_SpawnMobj(LX, LY, AZ, Ord(MT_AXEBLOOD));

  if AOriginator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(LMo, AOriginator.bloodcolor);

  LMo.target := AOriginator;
end;

//==============================================================================
//
// PROC P_RipperBlood
//
//==============================================================================
class procedure TMobjRoutines.P_RipperBlood(AMo: Pmobj_t);
var
  LTh: Pmobj_t;
  LX, LY, LZ: fixed_t;
begin
  LX := AMo.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  LY := AMo.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  LZ := AMo.z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 4096;
  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BLOOD));
  LTh.momx := AMo.momx div 2;
  LTh.momy := AMo.momy div 2;
  LTh.tics := LTh.tics + TEngineRandomRoutines.P_Random mod 3;
end;

const
  SMALLSPLASHCLIP = 12 * FRACUNIT;

//==============================================================================
//
// P_HitFloor
//
//==============================================================================
class function TMobjGameRules.HitFloor(AThing: Pmobj_t): integer;
var
  LMo: Pmobj_t;
  LSmallsplash: boolean;
  LSs: Psubsector_t;
begin
  // don't splash if has MF2_EX_NOHITFLOOR flag
  if AThing.flags2_ex and MF2_EX_NOHITFLOOR <> 0 then
  begin
    result := FLOOR_SOLID;
    exit;
  end;

  LSs := AThing.subsector;
  if AThing.floorz <> LSs.sector.floorheight then
  begin // don't splash if landing on the edge above water/lava/etc....
    result := FLOOR_SOLID;
    exit;
  end;

  if LSs.flags and SSF_BRIDGE <> 0 then
    if TGameRoutines.G_PlayingEngineVersion >= VERSION204 then
    begin
      result := FLOOR_SOLID;
      exit;
    end;

  // Things that don't splash go here
  case AThing._type of
    Ord(MT_LEAF1),
    Ord(MT_LEAF2),
    Ord(MT_SPLASH),
    Ord(MT_SLUDGECHUNK):
      begin
        result := FLOOR_SOLID;
        exit;
      end;
  end;

  LSmallsplash := false;
  // Small splash for small masses
  if AThing.mass < 10 then
    LSmallsplash := true;

  case TMobjBaseRoutines.P_GetThingFloorType(AThing) of
    FLOOR_WATER:
      begin
        if LSmallsplash then
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SPLASHBASE));
          if Assigned(LMo) then
            LMo.floorclip := LMo.floorclip + SMALLSPLASHCLIP;
          TSoundRoutines.S_StartSound(LMo, Ord(SFX_AMBIENT10));  // small drip
        end
        else
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SPLASH));
          LMo.target := AThing;
          LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momz := 2 * FRACUNIT + TEngineRandomRoutines.P_Random * 256;
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SPLASHBASE));
          if Assigned(AThing.player) then
            TEnemyBaseRoutines.P_NoiseAlert(AThing, AThing);
          TSoundRoutines.S_StartSound(LMo, Ord(SFX_WATER_SPLASH));
        end;
        result := FLOOR_WATER;
        exit;
      end;
    FLOOR_LAVA:
      begin
        if LSmallsplash then
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_LAVASPLASH));
          if Assigned(LMo) then
            LMo.floorclip := LMo.floorclip + SMALLSPLASHCLIP;
        end
        else
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_LAVASMOKE));
          LMo.momz := FRACUNIT + TEngineRandomRoutines.P_Random * 128;
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_LAVASPLASH));
          if Assigned(AThing.player) then
            TEnemyBaseRoutines.P_NoiseAlert(AThing, AThing);
        end;
        TSoundRoutines.S_StartSound(LMo, Ord(SFX_LAVA_SIZZLE));
        if (Assigned(AThing.player)) and (TTickState.LevelTime and 31 <> 0) then
          TInteractionRoutines.P_DamageMobj(AThing, @TSpecHeaderState.LavaInflictor, nil, 5);
        result := FLOOR_LAVA;
        exit;
      end;
    FLOOR_SLUDGE:
      begin
        if LSmallsplash then
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SLUDGESPLASH));
          if Assigned(LMo) then
            LMo.floorclip := LMo.floorclip + SMALLSPLASHCLIP;
        end
        else
        begin
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SLUDGECHUNK));
          LMo.target := AThing;
          LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
          LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
          LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, ONFLOORZ, Ord(MT_SLUDGESPLASH));
          if Assigned(AThing.player) then
            TEnemyBaseRoutines.P_NoiseAlert(AThing, AThing);
        end;
        TSoundRoutines.S_StartSound(LMo, Ord(SFX_SLUDGE_GLOOP));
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
class function TMobjGameRules.SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
  LZ: fixed_t;
begin
  // JVAL: Prevent possible savegame bug
  if not Assigned(ADest) then
  begin
    result := nil;
    exit;
  end;

  if ASource.info.missileheight = 0 then
  begin
    case A_type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        LZ := ASource.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        LZ := ONFLOORZ + ASource.floorclip;
      Ord(MT_CENTAUR_FX):
        LZ := ASource.z + 45 * FRACUNIT;
      Ord(MT_ICEGUY_FX):
        LZ := ASource.z + 40 * FRACUNIT;
      Ord(MT_HOLY_MISSILE):
        LZ := ASource.z + 40 * FRACUNIT;
    else
      LZ := ASource.z + 32 * FRACUNIT;
    end;
  end
  else if ASource.info.missileheight < FRACUNIT div 2 then
    LZ := ASource.z + ASource.info.missileheight * FRACUNIT
  else
    LZ := ASource.z + ASource.info.missileheight;

  LZ := LZ - ASource.floorclip;

  LTh := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, LZ, A_type);
  if Assigned(LTh) then
  begin
    TMobjSoundRoutines.A_SeeSound(LTh, LTh);
    LTh.target := ASource; // Originator
    LAn := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, ADest.x, ADest.y);
    if ADest.flags and MF_SHADOW <> 0 then
    begin // Invisible target
      LAn := LAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    end;
    LTh.angle := LAn;
    LAn := LAn shr ANGLETOFINESHIFT;
    LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn]);
    LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn]);
    LDist := TMapUtilRoutines.P_AproxDistance(ADest.x - ASource.x, ADest.y - ASource.y);
    if LTh.info.speed = 0 then
      LDist := 1
    else
    begin
      LDist := LDist div LTh.info.speed;
      if LDist < 1 then
        LDist := 1;
    end;
    LTh.momz := (ADest.z - ASource.z) div LDist;
    if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
      result := LTh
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
class function TMobjGameRules.SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t;
var
  LFlags_ex: integer;
  LTh: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
begin
  // JVAL: Prevent savegame bug
  if not Assigned(ADest) then
  begin
    result := nil;
    exit;
  end;

  LFlags_ex := TInfoRoutines.mobjinfo[Ord(A_type)].flags_ex;

  if LFlags_ex and MF_EX_FLOORHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      AZ := ASource.floorz
    else
      AZ := ONFLOORZ;
  end
  else if LFlags_ex and MF_EX_CEILINGHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      AZ := ASource.ceilingz
    else
      AZ := ONCEILINGZ;
  end
  else if AZ <> ONFLOORZ then
    AZ := AZ - ASource.floorclip;

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, A_type);
  TMobjSoundRoutines.A_SeeSound(LTh, LTh);
  LTh.target := ASource; // Originator
  LAn := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, ADest.x, ADest.y);
  if ADest.flags and MF_SHADOW <> 0 then
  begin // Invisible target
    LAn := LAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
  end;

  LTh.angle := LAn;
  LAn := LAn shr ANGLETOFINESHIFT;
  LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn]);
  LDist := TMapUtilRoutines.P_AproxDistance(ADest.x - ASource.x, ADest.y - ASource.y);
  if LTh.info.speed = 0 then
    LDist := 1
  else
  begin
    LDist := LDist div LTh.info.speed;
    if LDist < 1 then
      LDist := 1;
  end;
  if LFlags_ex and (MF_EX_FLOORHUGGER or MF_EX_CEILINGHUGGER) <> 0 then
    LTh.momz := 0
  else
    LTh.momz := (ADest.z - ASource.z) div LDist;
  if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
    result := LTh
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
class function TMobjRoutines.P_SpawnMissileAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t;
  AMomz: fixed_t): Pmobj_t;
var
  LZ: fixed_t;
  LMo: Pmobj_t;
begin
  if ASource.info.missileheight = 0 then
  begin
    case A_type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        LZ := ASource.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        LZ := ONFLOORZ + ASource.floorclip;
      Ord(MT_ICEGUY_FX2): // Secondary Projectiles of the Ice Guy
        LZ := ASource.z + 3 * FRACUNIT;
      Ord(MT_MSTAFF_FX2):
        LZ := ASource.z + 40 * FRACUNIT;
    else
      LZ := ASource.z + 32 * FRACUNIT;
    end;
  end
  else if ASource.info.missileheight < FRACUNIT div 2 then
    LZ := ASource.z + ASource.info.missileheight * FRACUNIT
  else
    LZ := ASource.z + ASource.info.missileheight;

  LZ := LZ - ASource.floorclip;

  LMo := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, LZ, A_type);
  if Assigned(LMo) then
  begin
    TMobjSoundRoutines.A_SeeSound(LMo, LMo);
    LMo.target := ASource; // Originator
    LMo.angle := AAngle;
    AAngle := AAngle shr ANGLETOFINESHIFT;
    LMo.momx := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finecosine[AAngle]);
    LMo.momy := TEngineFixedRoutines.FixedMul(LMo.info.speed, TEngineTableRoutines.finesine[AAngle]);
    LMo.momz := AMomz;
    if TMobjBaseRoutines.P_CheckMissileSpawn(LMo) then
      result := LMo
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
class function TMobjRoutines.P_SpawnMissileAngleSpeed(ASource: Pmobj_t; A_type: integer;
  AAngle: angle_t; AMomz: fixed_t; ASpeed: fixed_t): Pmobj_t;
var
  LZ: fixed_t;
  LMo: Pmobj_t;
begin
  LZ := ASource.z;
  LZ := LZ - ASource.floorclip;
  LMo := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, LZ, A_type);
  if Assigned(LMo) then
  begin
  //  A_SeeSound(mo, mo); JVAL SOS
    LMo.target := ASource; // Originator
    LMo.angle := AAngle;
    AAngle := AAngle shr ANGLETOFINESHIFT;
    LMo.momx := TEngineFixedRoutines.FixedMul(ASpeed, TEngineTableRoutines.finecosine[AAngle]);
    LMo.momy := TEngineFixedRoutines.FixedMul(ASpeed, TEngineTableRoutines.finesine[AAngle]);
    LMo.momz := AMomz;
    if TMobjBaseRoutines.P_CheckMissileSpawn(LMo) then
      result := LMo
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
class function TMobjGameRules.SpawnPlayerMissile(ASource: Pmobj_t; A_type: integer): Pmobj_t;
var
  LAn: angle_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSlope: fixed_t;
begin
  // see which target is to be aimed at
  LAn := ASource.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

      if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
      begin
        LAn := ASource.angle;
        LSlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
      end;

    end;
  end;

  LX := ASource.x;
  LY := ASource.y;
  if A_type = Ord(MT_LIGHTNING_FLOOR) then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      LZ := ASource.floorz
    else
      LZ := ONFLOORZ;
    LSlope := 0;
  end
  else if A_type = Ord(MT_LIGHTNING_CEILING) then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION142 then
      LZ := ASource.ceilingz
    else
      LZ := ONCEILINGZ;
    LSlope := 0;
  end
  else
  begin
  // Also z axis shift calculation
    if TGameDefState.zaxisshift then
      LZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173
    else
      LZ := ASource.z + 4 * 8 * FRACUNIT;
    LZ := LZ - ASource.floorclip;
  end;

  TMobjRoutines.MissileMobj := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, A_type);
  if Assigned(TMobjRoutines.MissileMobj) then
  begin
//    A_SeeSound(MissileMobj, MissileMobj); JVAL SOS
    TMobjRoutines.MissileMobj.target := ASource;
    TMobjRoutines.MissileMobj.angle := LAn;
    TMobjRoutines.MissileMobj.momx := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finecosine[LAn shr ANGLETOFINESHIFT]);
    TMobjRoutines.MissileMobj.momy := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finesine[LAn shr ANGLETOFINESHIFT]);
    TMobjRoutines.MissileMobj.momz := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, LSlope);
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
class function TMobjRoutines.P_SPMAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LX, LY, LZ, LSlope: fixed_t;
begin
//
// see which target is to be aimed at
//
  LAn := AAngle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);
  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    LSlope := TMapBaseRoutines.P_AimLineAttack (ASource, LAn, 16 * 64 * FRACUNIT);
    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      LSlope := TMapBaseRoutines.P_AimLineAttack (ASource, LAn, 16 * 64 * FRACUNIT);
      if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
      begin
        LAn := AAngle;
        LSlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
      end;
    end
  end;
  LX := ASource.x;
  LY := ASource.y;
  if TGameDefState.zaxisshift then
    LZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173
  else
    LZ := ASource.z + 4 * 8 * FRACUNIT;
  LZ := LZ - ASource.floorclip;

  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, A_type);
  if Assigned(LTh) then
  begin
  //  A_SeeSound(th, th); JVAL SOS

    LTh.target := ASource;
    LTh.angle := LAn;
    LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn shr ANGLETOFINESHIFT]);
    LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn shr ANGLETOFINESHIFT]);
    LTh.momz := TEngineFixedRoutines.FixedMul(LTh.info.speed, LSlope);
    if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
      result := LTh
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
class function TMobjRoutines.P_SPMAngleXYZ(ASource: Pmobj_t; AX, AY, AZ: fixed_t; A_type: integer;
  AAngle: angle_t): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LSlope: fixed_t;
begin
//
// see which target is to be aimed at
//
  LAn := AAngle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);
  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);
    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);
      if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
      begin
        LAn := AAngle;
        LSlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
      end
    end;
  end;
  if TGameDefState.zaxisshift then
    AZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173
  else
    AZ := ASource.z + 4 * 8 * FRACUNIT;
  AZ := AZ - ASource.floorclip;
  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, A_type);
  if Assigned(LTh) then
  begin
//  if th.info.seesound)      // JVAL SOS
//  begin
//    S_StartSound(th, th.info.seesound);
//  end;
    LTh.target := ASource;
    LTh.angle := LAn;
    LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn shr ANGLETOFINESHIFT]);
    LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn shr ANGLETOFINESHIFT]);
    LTh.momz := TEngineFixedRoutines.FixedMul(LTh.info.speed, LSlope);
    if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
      result := LTh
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
class function TMobjRoutines.P_SpawnKoraxMissile(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t;
  A_type: integer): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
begin
  AZ := AZ - ASource.floorclip;
  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, A_type);
  if Assigned(LTh) then
  begin
    TMobjSoundRoutines.A_SeeSound(LTh, LTh);
    LTh.target := ASource; // Originator
    LAn := TRendererMain.R_PointToAngle2(AX, AY, ADest.x, ADest.y);
    if ADest.flags and MF_SHADOW <> 0 then
    begin // Invisible target
      LAn := LAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    end;
    LTh.angle := LAn;
    LAn := LAn shr ANGLETOFINESHIFT;
    LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn]);
    LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn]);
    LDist := TMapUtilRoutines.P_AproxDistance(ADest.x - AX, ADest.y - AY);
    if LTh.info.speed = 0 then
      LDist := 1
    else
    begin
      LDist := LDist div LTh.info.speed;
      if LDist < 1 then
        LDist := 1;
    end;
    LTh.momz := (ADest.z - AZ + 30 * FRACUNIT) div LDist;
    if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
      result := LTh
    else
      result := nil;
  end
  else
    result := nil;
end;


{ TMobjGameRules }

class procedure TMobjGameRules.KeepPreviousState(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.DeathState(AMo: Pmobj_t): statenum_t;
begin
  result := statenum_t(TInfoRoutines.mobjinfo[Ord(AMo._type)].deathstate);
end;

class procedure TMobjGameRules.RandomizeExplosionTics(AMo: Pmobj_t);
begin
end;

class procedure TMobjGameRules.ExplosionSound(AMo: Pmobj_t);
begin
  case AMo._type of
    Ord(MT_SORCBALL1),
    Ord(MT_SORCBALL2),
    Ord(MT_SORCBALL3):
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_BIGBALLEXPLODE));
    Ord(MT_SORCFX1):
      TSoundRoutines.S_StartSound(nil, Ord(SFX_SORCERER_HEADSCREAM));
  else
    TMobjSoundRoutines.A_DeathSound(AMo, AMo);
  end;
end;

class procedure TMobjGameRules.BeforeRemove(AMobj: Pmobj_t);
begin
  // Remove from creature queue
  if (AMobj.flags and MF_COUNTKILL <> 0) and
     (AMobj.flags and MF_CORPSE <> 0) then
  begin
    THexenMonsterActions.A_DeQueueCorpse(AMobj);
  end;

  if AMobj.tid <> 0 then
  begin // Remove from TID list
    TMobjRoutines.P_RemoveMobjFromTIDList(AMobj);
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

class procedure TMobjGameRules.SpawnItemFog(AX, AY, AZ: fixed_t; AMthing: Pmapthing_t);
begin
end;

class function TMobjGameRules.SpawnHeightOfType(const AI: integer): fixed_t;
begin
  if TInfoRoutines.mobjinfo[AI].flags and MF_SPAWNCEILING <> 0 then
    result := ONCEILINGZ
  else if TInfoRoutines.mobjinfo[AI].flags2 and MF2_SPAWNFLOAT <> 0 then
    result := FLOATRANDZ
  else
    result := ONFLOORZ;
end;

class procedure TMobjGameRules.RandomizeSpawnTics(ATh: Pmobj_t);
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

class procedure TMobjGameRules.MissileSeeSound(AMo: Pmobj_t);
begin
  TMobjSoundRoutines.A_SeeSound(AMo, AMo);
end;

class function TMobjGameRules.SeekerTarget(AActor: Pmobj_t): Pmobj_t;
begin
  result := Pmobj_t(AActor.special1);
end;

class function TMobjGameRules.SeekerSpeed(AActor: Pmobj_t): fixed_t;
begin
  result := AActor.info.speed;
end;

class function TMobjGameRules.TerrainFloorPic(AThing: Pmobj_t): integer;
var
  LS: Psector_t;
begin
  LS := Psubsector_t(AThing.subsector).sector;
  // JVAL: 3d Floors
  if LS.midsec >= 0 then
    if AThing.z > TSetupBaseRoutines.sectors[LS.midsec].floorheight then
      LS := @TSetupBaseRoutines.sectors[LS.midsec];
  result := LS.floorpic;
end;

class function TMobjGameRules.IsFloatHeightName(const ATmp: string): boolean;
begin
  result := (ATmp = 'ONFLOATZ') or (ATmp = 'FLOATZ') or (ATmp = 'FLOATRANDZRAND') or (ATmp = 'ONFLOATRANDZRAND');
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

class function TMobjGameRules.StoppedBeforeMoving(AMo: Pmobj_t): boolean;
begin
  result := false;
  if (AMo.momx = 0) and (AMo.momy = 0) then
  begin
    if AMo.flags and MF_SKULLFLY <> 0 then
    begin
      // the skull slammed into something
      AMo.flags := AMo.flags and not MF_SKULLFLY;
      AMo.momx := 0;
      AMo.momy := 0;
      AMo.momz := 0;

      TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(AMo.info.seestate));
    end;
    result := true;
  end;
end;

class function TMobjGameRules.SectorWind(AMo: Pmobj_t): integer;
var
  LSpecial: integer;
begin
  LSpecial := Psubsector_t(AMo.subsector).sector.special;
  if AMo.flags2 and MF2_WINDTHRUST <> 0 then
  begin
    case LSpecial of
      40, 41, 42: // Wind_East
        TCommonMovementActions.P_ThrustMobj(AMo, 0, windTab[LSpecial - 40]);
      43, 44, 45: // Wind_North
        TCommonMovementActions.P_ThrustMobj(AMo, ANG90, windTab[LSpecial - 43]);
      46, 47, 48: // Wind_South
        TCommonMovementActions.P_ThrustMobj(AMo, ANG270, windTab[LSpecial - 46]);
      49, 50, 51: // Wind_West
        TCommonMovementActions.P_ThrustMobj(AMo, ANG180, windTab[LSpecial - 49]);
    end;
  end;
  result := LSpecial;
end;

class function TMobjGameRules.HasWindThrust(AMo: Pmobj_t): boolean;
begin
  result := AMo.flags2 and MF2_WINDTHRUST <> 0;
end;

class function TMobjGameRules.HalvesBackwardMoves: boolean;
begin
  result := false;
end;

class function TMobjGameRules.BlockedMove(AMo: Pmobj_t; APtryx, APtryy: fixed_t; var AXmove, AYmove: fixed_t): boolean;
var
  LAngle: angle_t;
  LSpeed: fixed_t;
  LSkip: boolean;
  LRnd: Cardinal;

  function SkyExplode: boolean;
  begin
    // Explode a missile
    if (Assigned(TMapCheck.CeilingLine)) and
       (Assigned(TMapCheck.CeilingLine.backsector)) and
       (TMapCheck.CeilingLine.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin // Hack to prevent missiles exploding against the sky
      if AMo._type = Ord(MT_BLOODYSKULL) then
      begin
        AMo.momx := 0;
        AMo.momy := 0;
        AMo.momz := -FRACUNIT;
      end
      else if AMo._type = Ord(MT_HOLY_FX) then
      begin
        TMobjBaseRoutines.P_ExplodeMissile(AMo);
      end
      else
      begin
        TMobjBaseRoutines.P_RemoveMobj(AMo);
      end;
      result := true;
      exit;
    end;
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
    result := false;
  end;

begin
  result := false;
  // Blocked move
  if (AMo.flags and MF_SLIDEONWALLS <> 0) or (AMo.flags2 and MF2_SLIDE <> 0) or (AMo.flags3_ex and MF3_EX_SLIDING <> 0) then
  begin // Try to slide along it
    if not Assigned(TMapRoutines.BlockingMobj) then
    begin
      if not TLadderRoutines.P_LadderMove(AMo) then
        TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
    end
    else
    begin // Slide against mobj
      //if(P_TryMove(mo, mo.x, mo.y+mo.momy))
      if TMapBaseRoutines.P_TryMove(AMo, AMo.x, APtryy) then
      begin
        AMo.momx := 0;
      end
      //else if P_TryMove(mo, mo.x+mo.momx, mo.y))
      else if TMapBaseRoutines.P_TryMove(AMo, APtryx, AMo.y) then
      begin
        AMo.momy := 0;
      end
      else
      begin
        AMo.momx := 0;
        AMo.momy := 0;
      end;
    end;
  end
  else if AMo.flags and MF_MISSILE <> 0 then
  begin
    // JVAL: 20211121 - New bounch on walls mechanics
    if (TGameRoutines.G_PlayingEngineVersion >= VERSION207) and (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) and (Assigned(TMapCheck.BounceLine)) and
      (AMo.flags2 and MF2_FLOORBOUNCE = 0) and (not Assigned(TMapRoutines.BlockingMobj)) then
    begin
      TBouncingRoutines.P_WallBounceMobj(AMo, TMapCheck.BounceLine);
      AXmove := 0;
      AYmove := 0;
    end
    else if (AMo.flags2 and MF2_FLOORBOUNCE <> 0) or (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) then
    begin
      if Assigned(TMapRoutines.BlockingMobj) then
      begin
        if (TMapRoutines.BlockingMobj.flags2_ex and MF2_EX_REFLECTIVE <> 0) or
          ((not Assigned(TMapRoutines.BlockingMobj.player)) and
           (TMapRoutines.BlockingMobj.flags and MF_COUNTKILL = 0)) then
        begin
          LRnd := TEngineRandomRoutines.P_Random;
          LAngle := TRendererMain.R_PointToAngle2(TMapRoutines.BlockingMobj.x, TMapRoutines.BlockingMobj.y, AMo.x, AMo.y) +
                       ANG1 * ((LRnd mod 16) - 8);
          LSpeed := TMapUtilRoutines.P_AproxDistance(AMo.momx, AMo.momy);
          LSpeed := TEngineFixedRoutines.FixedMul(LSpeed, 3 * FRACUNIT div 4);
          AMo.angle := LAngle;
          LAngle := LAngle shr ANGLETOFINESHIFT;
          AMo.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAngle]);
          AMo.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAngle]);
          TMobjSoundRoutines.A_SeeSound(AMo, AMo);
          begin
            result := true;
            exit;
          end;
        end
        else
        begin // Struck a player/creature
           TMobjBaseRoutines.P_ExplodeMissile(AMo);
        end;
      end
      else
      begin // Struck a wall
        TMapRoutines.P_BounceWall(AMo);
        case AMo._type of
          Ord(MT_SORCBALL1),
          Ord(MT_SORCBALL2),
          Ord(MT_SORCBALL3),
          Ord(MT_SORCFX1):
            begin
            end;
        else
          TMobjSoundRoutines.A_SeeSound(AMo, AMo);
        end;
        begin
          result := true;
          exit;
        end;
      end;
    end;

    LSkip := false;
    if (Assigned(TMapRoutines.BlockingMobj)) and
       (TMapRoutines.BlockingMobj.flags2_ex and MF2_EX_REFLECTIVE <> 0) then
    begin
      LAngle := TRendererMain.R_PointToAngle2(TMapRoutines.BlockingMobj.x, TMapRoutines.BlockingMobj.y, AMo.x, AMo.y);

      // Change angle for delflection/reflection
      case TMapRoutines.BlockingMobj._type of
        Ord(MT_CENTAUR),
        Ord(MT_CENTAURLEADER):
          begin
            if (LAngle - TMapRoutines.BlockingMobj.angle > ANG45) and (LAngle - TMapRoutines.BlockingMobj.angle < ANG315) then
            begin
              if SkyExplode then
                begin
                  result := true;
                  exit;
                end;
              LSkip := true;
            end
            else if AMo._type = Ord(MT_HOLY_FX) then
            begin
              if SkyExplode then
                begin
                  result := true;
                  exit;
                end;
              LSkip := true;
            end;
            // Drop through to sorcerer full reflection
          end;
        Ord(MT_SORCBOSS):
          begin
            // Deflection
            if TEngineRandomRoutines.P_Random < 128 then
              LAngle := LAngle + ANG45
            else
              LAngle := LAngle - ANG45;
          end;
      else
        begin
          // Reflection
          LRnd := TEngineRandomRoutines.P_Random;
          LAngle := LAngle + ANG1 * ((LRnd mod 16) - 8);
        end;
      end;

      if not LSkip then
      begin
        // Reflect the missile along angle
        AMo.angle := LAngle;
        LAngle := LAngle shr ANGLETOFINESHIFT;
        AMo.momx := TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AMo.info.speed), TEngineTableRoutines.finecosine[LAngle]);
        AMo.momy := TEngineFixedRoutines.FixedMul(TDelphiRoutines._SHR1(AMo.info.speed), TEngineTableRoutines.finesine[LAngle]);
        if AMo.flags2 and MF2_SEEKERMISSILE <> 0 then
        begin
          AMo.special1 := NativeInt(AMo.target);
        end;
        AMo.target := TMapRoutines.BlockingMobj;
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
    AMo.momx := 0;
    AMo.momy := 0;
  end;
end;

class function TMobjGameRules.AirborneFriction(AMo: Pmobj_t; APlayer: Pplayer_t; AWasonfloorz, AWasonslope: boolean; AOldsector: Psector_t): boolean;
begin
  result := false;
end;

class function TMobjGameRules.FallsFree(AMo: Pmobj_t; APlayer: Pplayer_t): boolean;
begin
  // No friction when falling
  result := (AMo.z > AMo.floorz) and (AMo.flags2 and MF2_FLY = 0) and (AMo.flags2 and MF2_ONMOBJ = 0) and
    (AMo._type <> Ord(MT_BLASTEFFECT));
end;

class procedure TMobjGameRules.StopWalking(APlayer: Pplayer_t);
begin
  // If in a walking frame, stop moving
  if Assigned(APlayer) then
  begin
    if (NativeInt(APlayer.mo.state) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t) - Ord(PStateRun[Ord(APlayer._class)]) < 4 then // JVAL SOS
      TMobjBaseRoutines.P_SetMobjState(APlayer.mo, statenum_t(PStateNormal[Ord(APlayer._class)]));
  end;
end;

class procedure TMobjGameRules.ApplyFriction(AMo: Pmobj_t; ASpecial: integer);
begin
  if (AMo.flags2 and MF2_FLY <> 0) and (AMo.z >= AMo.floorz) and
     (AMo.flags2 and MF2_ONMOBJ = 0) then
  begin
    AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, FRICTION_FLY);
    AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, FRICTION_FLY);
  end
  else if TMobjBaseRoutines.P_GetThingFloorType(AMo) = FLOOR_ICE then
  begin
    AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, FRICTION_LOW);
    AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, FRICTION_LOW);
  end
  else
  begin
    AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, AMo.friction);
    AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, AMo.friction);
  end;
end;

class procedure TMobjGameRules.ClearJustAppeared(AMobj: Pmobj_t);
begin
  AMobj.flags2_ex := AMobj.flags2_ex and not MF2_EX_JUSTAPPEARED;
end;

class procedure TMobjGameRules.BeginThink;
begin
  TMapRoutines.BlockingMobj := nil;
end;

class procedure TMobjGameRules.AfterXYMovement(AMobj: Pmobj_t);
begin
end;

class procedure TMobjGameRules.StandsStill(AMobj: Pmobj_t);
begin
  if AMobj.flags2 and MF2_BLASTED <> 0 then
  begin // Reset to not blasted when momentums are gone
    TUserRoutines.P_ResetBlasted(AMobj);
  end;
end;

class function TMobjGameRules.ZPhase(AMobj: Pmobj_t): boolean;
var
  LOnmo: Pmobj_t;
  LPl: Pplayer_t;
begin
  if (AMobj.flags2 and MF2_FLOATBOB <> 0) or (AMobj.flags_ex and MF_EX_FLOATBOB <> 0) then
  begin // Floating item bobbing motion (special1 is height)
    AMobj.z := AMobj.floorz +
              AMobj.special1 +
              FloatBobOffsets[(AMobj.health) and 63];
    inc(AMobj.health);
  end
  else if (AMobj.z <> AMobj.floorz) or (AMobj.momz <> 0) or (Assigned(TMapRoutines.BlockingMobj)) then
  begin  // Handle Z momentum and gravity
    if ((Assigned(AMobj.player)) and (TGameRoutines.G_PlayingEngineVersion >= VERSION207)) or (AMobj.flags2 and MF2_PASSMOBJ <> 0) then
    begin
      LOnmo := TMapBaseRoutines.P_CheckOnmobj(AMobj);
      if not Assigned(LOnmo) then
      begin
        TMobjBaseRoutines.P_ZMovement(AMobj);
        if (Assigned(AMobj.player)) and (AMobj.flags and MF2_ONMOBJ <> 0) then
        begin
          AMobj.flags2 := AMobj.flags2 and not MF2_ONMOBJ;
        end;
      end
      else
      begin
        LPl := AMobj.player;
        if Assigned(LPl) then
        begin
          if (AMobj.momz < -TGravityRoutines.P_GetMobjGravity(AMobj) * 8) and (AMobj.flags2 and MF2_FLY = 0) then
          begin
            TMobjRoutines.P_PlayerLandedOnThing(AMobj, LOnmo);
          end;
          if LOnmo.z + LOnmo.height - AMobj.z <= 24 * FRACUNIT then
          begin
            LPl.viewheight := LPl.viewheight - LOnmo.z + LOnmo.height - AMobj.z;
            LPl.deltaviewheight := TDelphiRoutines._SHR3(PVIEWHEIGHT - LPl.viewheight);
            AMobj.z := LOnmo.z + LOnmo.height;
            AMobj.flags2 := AMobj.flags2 or MF2_ONMOBJ;
            AMobj.momz := 0;
          end
          else
          begin // hit the bottom of the blocking mobj
            AMobj.momz := 0;
          end;
        end;
      end;
    end
    else
      TMobjBaseRoutines.P_ZMovement(AMobj);

    if TTickRoutines.P_ThinkerIsRemoved(@AMobj.thinker) then
      begin // mobj was removed
        result := false;
        exit;
      end;
  end;

  result := true;
end;

class procedure TMobjGameRules.BeforeStateCycle(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.NeverRespawns(AMobj: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMobjGameRules.NightmareRespawn(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.RespawnTime: integer;
begin
  result := 0;
end;

class procedure TMobjGameRules.InitGameFields(AMobj: Pmobj_t; AInfo: Pmobjinfo_t);
begin
  AMobj.flags2 := AInfo.flags2;
  // JVAL: Set MF_JUSTAPPEARED flag
  AMobj.flags2_ex := AInfo.flags2_ex or MF2_EX_JUSTAPPEARED;
  AMobj.flags4_ex := AInfo.flags4_ex;
  AMobj.damage := AInfo.damage;
end;

class procedure TMobjGameRules.InitBob(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.HasReactionTime: boolean;
begin
  result := TGameSession.GameSkill <> sk_nightmare;
end;

class procedure TMobjGameRules.InitStateMemory(AMobj: Pmobj_t; ASt: Pstate_t);
begin
end;

class procedure TMobjGameRules.SpawnedOnFloor(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.RandomFloatHeight(ASpace: fixed_t): fixed_t;
begin
  result := TDelphiRoutines._SHR8(ASpace * TEngineRandomRoutines.P_Random);
end;

class function TMobjGameRules.SpawnZIsHeight(AMobj: Pmobj_t): boolean;
begin
  result := (AMobj.flags2 and MF2_FLOATBOB <> 0) or (AMobj.flags_ex and MF_EX_FLOATBOB <> 0);
end;

class procedure TMobjGameRules.FootClipOnMidOrSlope(AMobj: Pmobj_t);
begin
  if (AMobj.flags2_ex and MF2_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = AMobj.floorz) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

class procedure TMobjGameRules.FootClipOnFloor(AMobj: Pmobj_t; ASec: Psector_t);
begin
  if (AMobj.flags2_ex and MF2_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = ASec.floorheight) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

end.
