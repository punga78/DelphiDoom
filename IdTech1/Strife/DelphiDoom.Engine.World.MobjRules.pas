{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for the map objects (p_mobj)       }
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
  ///   What Strife does differently in the code of the map objects of p_mobj. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every thing at
  ///   every tic
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Strife\p_mobj.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from. The methods
  ///   named after a routine of p_mobj (SpawnPuff, HitFloor...) are that routine of the game
  /// </remarks>
  TMobjGameRules = class sealed
  public
    const
      /// <summary>A seeker missile that does not move stops seeking</summary>
      SeekerNeedsSpeed = True;
      /// <summary>The flags of a thing that the floor does not slow down</summary>
      NoFrictionFlags = MF_MISSILE or MF_BOUNCE;
      /// <summary>A thing whose state ends goes on through the states of no tics in the same tic</summary>
      CyclesStatesWhileNoTics = False;
      /// <summary>The dead monsters respawn (nightmare, -respawn)</summary>
      MonstersRespawn = True;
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
    /// <summary>P_SpawnPlayer: the bits of the color of the sprites of a player after the first</summary>
    class function PlayerTranslation(APlnum: integer): Cardinal; static;
    /// <summary>P_SpawnPlayer: the fields of the player that count the breath (only some games have them)</summary>
    class procedure ResetBreath(AP: Pplayer_t); static;
    /// <summary>P_SpawnPlayer: what the game does when the player is ready (the keys of deathmatch, the interface)</summary>
    class procedure FinishPlayerSpawn(AP: Pplayer_t; APlnum: integer); static;
    /// <summary>P_SpawnMapThing of the game (the skeleton is TMobjMapThingSpawner)</summary>
    class function SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t; static;
    /// <summary>P_SpawnMapThing: what the game does to the options of the thing first</summary>
    class procedure MapThingPrologue(AMthing: Pmapthing_t); static;
    /// <summary>P_SpawnMapThing: a type of thing the game ignores (players that are not played, type 0); true when the thing is ignored</summary>
    class function IgnoresMapThing(AMthing: Pmapthing_t): boolean; static;
    /// <summary>P_SpawnMapThing: player starts (and what is placed on the map like them); true when the thing is done, with the thing spawned in spawned</summary>
    class function SpawnStartSpot(AMthing: Pmapthing_t; AUthing: Pextrathing_t; var ASpawned: Pmobj_t): boolean; static;
    /// <summary>P_SpawnMapThing: options of the thing that exclude it from this kind of net game; true when it is excluded</summary>
    class function ExcludedByNetOptions(AMthing: Pmapthing_t): boolean; static;
    /// <summary>P_SpawnMapThing: a monster that -nomonsters removes</summary>
    class function SkipsMonster(const AI: integer): boolean; static; inline;
    /// <summary>P_SpawnMapThing: a thing that the game does not place on the map as a mobj (spots of its own); true when it is not spawned</summary>
    class function KeepsMapThingOff(const AI: integer; AMthing: Pmapthing_t): boolean; static;
    /// <summary>P_SpawnMapThing: the flags of the new thing that come from the options of the map thing, after the ambush flag</summary>
    class procedure MapThingFlags(AMo: Pmobj_t; AMthing: Pmapthing_t); static;
    /// <summary>P_SpawnMapThing: counts the new thing as an item of the level (Strife has no item count)</summary>
    class procedure CountItem(AMo: Pmobj_t); static; inline;
    /// <summary>P_SpawnPuff of the game</summary>
    class procedure SpawnPuff(AX, AY, AZ: fixed_t); static;
    /// <summary>P_SpawnMissile of the game</summary>
    class function SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnMissile: spawns the missile in front of its source</summary>
    class function MissileOrigin(ASource: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnMissile: the angle of a shot at a player that cannot be seen well (a random error, or none)</summary>
    class function FuzzyAim(ASource: Pmobj_t; ADest: Pmobj_t; AAn: angle_t): angle_t; static;
    /// <summary>P_SpawnMissileXYZ of the game</summary>
    class function SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnPlayerMissile of the game (the routine is TMobjPlayerMissileSpawner)</summary>
    class function SpawnPlayerMissile(ASource: Pmobj_t; A_type: integer): Pmobj_t; static;
    /// <summary>P_SpawnPlayerMissile: where to aim when no target is in sight (the direction of the player, or the free look)</summary>
    class procedure AimWithoutTarget(ASource: Pmobj_t; var AAn: angle_t; var ASlope: fixed_t); static;
    /// <summary>P_SpawnPlayerMissile: what the game does once the aim is done (Strife: the target of the player)</summary>
    class procedure AfterAim(ASource: Pmobj_t); static; inline;
    /// <summary>P_SpawnPlayerMissile: the height the missile starts at, once the free look is counted (Strife: the feet of the player may be clipped)</summary>
    class procedure AdjustMissileZ(ASource: Pmobj_t; var AZ: fixed_t); static; inline;
    /// <summary>P_HitFloor of the game (the routine is TMobjHitFloor)</summary>
    class function HitFloor(AThing: Pmobj_t): integer; static;
    /// <summary>P_HitFloor: a demo of the old engine versions has no splashes (Strife has none to protect)</summary>
    class function HitFloorIgnoredByVersion: boolean; static; inline;
    /// <summary>P_HitFloor: the height of the nukage splash, where the floor is at z</summary>
    class function NukageSplashZ(const AZ: fixed_t): fixed_t; static; inline;
    /// <summary>P_HitFloor: the sound of the nukage splash</summary>
    class function NukageSplashSound: integer; static; inline;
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
    class procedure BeforeStateCycle(AMobj: Pmobj_t); static;
    /// <summary>P_MobjThinker: a monster that waits to respawn does not respawn for a reason of the game (asked after the dice)</summary>
    class function NeverRespawns(AMobj: Pmobj_t): boolean; static; inline;
    /// <summary>P_NightmareRespawn of the game</summary>
    class procedure NightmareRespawn(AMobj: Pmobj_t); static;
    /// <summary>P_NightmareRespawn: the fog spawned at the old spot of the monster</summary>
    class function RespawnOldFog(AMobj: Pmobj_t): Pmobj_t; static;
    /// <summary>P_NightmareRespawn: the height of the fog at the new spot (fog is the old one)</summary>
    class function RespawnFogFloor(ASs: Psector_t; AFog: Pmobj_t): fixed_t; static;
    /// <summary>P_NightmareRespawn: where the new monster is spawned</summary>
    class function RespawnSpawnZ(AMobj: Pmobj_t): fixed_t; static;
    /// <summary>P_NightmareRespawn: what the new monster inherits from the map thing and the old one, after the ambush flag</summary>
    class procedure RespawnInherit(AMo, AMobj: Pmobj_t; AMthing: Pmapthing_t); static;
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

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMobjRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    //==============================================================================
    //
    // P_SpawnBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns Strife blood at the point with a random vertical offset, tinted by the originator's blood color, using
    ///   a different blood state per damage range.
    /// </summary>
    class procedure P_SpawnBlood(AX, AY, AZ: fixed_t; ADamage: integer; const AOriginator: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnGreenBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns green blood (MT_GREENBLOOD) with a random z offset and shortened tics, switching to a smaller blood
    ///   state for lower damage.
    /// </summary>
    class procedure P_SpawnGreenBlood(AX, AY, AZ: fixed_t; ADamage: integer); static;

    //==============================================================================
    //
    // P_SpawnBlueBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns blue blood (MT_BLUEBLOOD) with a random z offset and shortened tics, switching to a smaller blood state
    ///   for lower damage.
    /// </summary>
    class procedure P_SpawnBlueBlood(AX, AY, AZ: fixed_t; ADamage: integer); static;

    //==============================================================================
    //
    // P_GetTerrainType
    //
    //==============================================================================
    /// <summary>
    ///   Returns the terrain type of the floor flat under a mobj standing on the floor, or FLOOR_SOLID when it is above
    ///   the floor.
    /// </summary>
    class function P_GetTerrainType(AMobj: Pmobj_t): integer; static;

    //==============================================================================
    //
    // P_SpawnMortar
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a ballistic mortar projectile at the source facing its angle, with vertical speed taken from the aim
    ///   slope of the source.
    /// </summary>
    class function P_SpawnMortar(ASource: Pmobj_t; A_type: integer): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnFacingMissile
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile 32 units above the source flying along the source's angle, spread for shadow or invisible
    ///   targets and aimed vertically at the target.
    /// </summary>
    class function P_SpawnFacingMissile(ASource: Pmobj_t; ATarget: Pmobj_t; A_type: integer): Pmobj_t; static;

    //==============================================================================
    //
    // P_SpawnSparkPuff
    //
    //==============================================================================
    /// <summary>Spawns a spark puff (MT_SPARKPUFF) at the point with a small random vertical offset.</summary>
    class function P_SpawnSparkPuff(AX, AY, AZ: fixed_t): Pmobj_t; static;
  end;


implementation

uses
  d_delphi,
  c_cmds,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  doomstat,
  d_think,
  d_main,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.VectorMath,
  g_game,
  i_system,
  z_zone,
  m_rnd,
  doomdef,
  p_playertrace,
  p_gravity,
  p_local,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_secnodes,
  p_maputl,
  p_mobjlist,
  DelphiDoom.Thinkers.RespawnQueue,
  p_tick,
  p_pspr,
  p_setup,
  p_common,
  p_sounds,
  p_3dfloors, // JVAL: 3d floors
  p_slopes, // JVAL: Slopes
  po_man,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_inter,
  p_params,
  p_ladder,
  p_musinfo,
  p_bouncing,
  ps_main,
  r_sky,
  r_main,
  r_data,
  r_translations,
  st_stuff,
  hu_stuff,
  s_sound,
  sounddata,
  info,
  info_rnd,
  info_common,
  p_mobj,
  DelphiDoom.Engine.World.Respawner,
  DelphiDoom.Engine.World.MissileSpawner,
  DelphiDoom.Engine.World.PlayerSpawner,
  DelphiDoom.Engine.World.MapThingSpawner,
  DelphiDoom.Engine.World.HitFloor,
  DelphiDoom.Engine.World.PlayerMissileSpawner;

//
// P_XYMovement
//
// [STRIFE] Modifications for:
// * No SKULLFLY logic (replaced by BOUNCE flag)
// * Missiles can activate G1/GR line types
// * Player walking logic
// * Air friction for players
//
const
  STOPSPEED = $1000;
  FRICTION = $e800;
  AIRFRICTION = $fff0; // [STRIFE]


//==============================================================================
//
// P_ZMovement
//
// [STRIFE] Modifications for:
// * 3D Object Clipping
// * Different momz handling
// * No SKULLFLY logic (replaced with BOUNCE)
// * Missiles don't hit sky flats
//
//==============================================================================
//==============================================================================
//
// P_ZMovement: the player on a ladder, the smooth step up; gives the tics left on the ladder
//
//==============================================================================
class function TMobjGameRules.ZPrelude(AMo: Pmobj_t): integer;
var
  LLaddertics: integer;
  LPlayer: Pplayer_t;
begin
  LLaddertics := 0;
  LPlayer := Pplayer_t(AMo.player);
  if Assigned(LPlayer) then
    if LPlayer.laddertics > 0 then
    begin
      Dec(LPlayer.laddertics);
      LLaddertics := LPlayer.laddertics;
      if LLaddertics = 0 then
        AMo.momz := 0;
    end;

  // check for smooth step up
  if (Assigned(LPlayer)) and (AMo.z < AMo.floorz) and (LLaddertics = 0) then
  begin
    LPlayer.viewheight := LPlayer.viewheight - (AMo.floorz - AMo.z);
    LPlayer.deltaviewheight :=
      TDelphiRoutines._SHR3(PVIEWHEIGHT - LPlayer.crouchheight - LPlayer.viewheight);
  end;
  result := LLaddertics;
end;

//==============================================================================
//
// P_ZMovement: after the height is adjusted
//
//==============================================================================
class procedure TMobjGameRules.AfterZAdjust(AMo: Pmobj_t);
begin
  // adjust height
  // villsa [STRIFE] check for things standing on top of other things
  if not TMapRoutines.P_CheckPositionZ(AMo, AMo.z + AMo.momz) then
  begin
    if AMo.momz >= 0 then
      AMo.ceilingz := AMo.height + AMo.z
    else
      AMo.floorz := AMo.z;
  end;
end;

//==============================================================================
//
// P_ZMovement: floating monsters go toward their target
//
//==============================================================================
class procedure TMobjGameRules.ZFloat(AMo: Pmobj_t);
var
  LDist: fixed_t;
  LDelta: fixed_t;
begin
  if (AMo.flags and MF_FLOAT <> 0) and (Assigned(AMo.target)) then
  begin
    // float down towards target if too close
    if AMo.flags and MF_INFLOAT = 0 then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AMo.x - AMo.target.x, AMo.y - AMo.target.y);

      LDelta := AMo.target.z + (AMo.height div 2) - AMo.z;

      if (LDelta < 0) and (LDist < -(LDelta * 3)) then
        AMo.z := AMo.z - TCommonMovementActions.P_FloatSpeed(AMo)
      else if (LDelta > 0) and (LDist < (LDelta * 3)) then
        AMo.z := AMo.z + TCommonMovementActions.P_FloatSpeed(AMo);
    end;
  end;
end;

//==============================================================================
//
// P_ZMovement: the thing is at or under the floor; false when the routine is over
//
//==============================================================================
class function TMobjGameRules.ZHitFloor(AMo: Pmobj_t): boolean;
var
  LMomomz: fixed_t;
  LPlayer: Pplayer_t;
begin
  result := false;
  LPlayer := Pplayer_t(AMo.player);
    // hit the floor

    if (AMo.flags and MF_BOUNCE <> 0) and (AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0) then
    begin
      // villsa [STRIFE] affect reactiontime
      // momz is also shifted by 1
      AMo.momz := -AMo.momz div 2;
      AMo.reactiontime := AMo.reactiontime div 2;

      if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
        if AMo.momz + AMo.z <= AMo.floorz then
        begin
          AMo.momz := 0;
          AMo.z := AMo.floorz;
        end;

      // villsa [STRIFE] get terrain type
      if TMobjRoutines.P_GetTerrainType(AMo) <> FLOOR_SOLID then
        AMo.flags := AMo.flags and not MF_BOUNCE;
    end;

    LMomomz := AMo.momz;
    if AMo.momz < 0 then
    begin
      if (Assigned(LPlayer)) and (AMo.momz < -TGravityRoutines.P_GetMobjGravity(AMo) * 8) then
      begin
        // Squat down.
        // Decrease viewheight for a moment
        // after hitting the ground (hard),
        // and utter appropriate sound.
        LPlayer.deltaviewheight := TDelphiRoutines._SHR3(AMo.momz);
        // JVAL: 20211101 - Crouch
        if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
          LPlayer.deltaviewheight := TEngineFixedRoutines.FixedMul(LPlayer.deltaviewheight, TEngineFixedRoutines.FixedDiv(AMo.height, AMo.info.height));

        // villsa [STRIFE] fall damage
        // haleyjd 09/18/10: Repaired calculation
        if AMo.momz < -20 * FRACUNIT then
          TInteractionRoutines.P_DamageMobj(AMo, nil, AMo, -(AMo.momz div 25000));

        // haleyjd 20110224: *Any* fall centers your view, not just
        // damaging falls (moved outside the above if).
        Pplayer_t(AMo.player).centerview := true;

        if TTickState.LevelTime > LPlayer.nextoof then
        begin
          TSoundRoutines.S_StartSound(AMo, Ord(sfx_oof));
          LPlayer.nextoof := TTickState.LevelTime + 4 * TICRATE;
        end;
      end;
      AMo.momz := 0;
    end;

    if AMo.z - LMomomz > AMo.floorz then
    begin // Spawn splashes, etc.
      TMobjBaseRoutines.P_HitFloor(AMo);
    end;

    AMo.z := AMo.floorz;

    if (AMo.flags and MF_MISSILE <> 0) and (AMo.flags and (MF_NOCLIP or MF_BOUNCE) = 0) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
      exit;
    end;

    if (AMo.info.crashstate > 0) and
       (AMo.flags and MF_CORPSE <> 0) then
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
var
  LGrav: integer;
  LPlayer: Pplayer_t;
begin
  LPlayer := Pplayer_t(AMo.player);
  if AMo.flags and MF_NOGRAVITY = 0 then
  begin
    LGrav := TGravityRoutines.P_GetMobjGravity(AMo);
    // JVAL
    // Low gravity cheat
    if Assigned(LPlayer) then
      if LPlayer.cheats and CF_LOWGRAVITY <> 0 then
        LGrav := LGrav div 2;

    if AMo.momz = 0 then
      AMo.momz := -LGrav * 2
    else
      AMo.momz := AMo.momz - LGrav;

    // JVAL
    // Low gravity flag
    if AMo.flags_ex and MF_EX_LOWGRAVITY <> 0 then
      AMo.momz := AMo.momz div 2
    else if AMo.flags2_ex and MF2_EX_MEDIUMGRAVITY <> 0 then
      AMo.momz := AMo.momz * 3 div 4;

  end;
end;

//==============================================================================
//
// P_ZMovement: the height of the ceiling a thing hits
//
//==============================================================================
class function TMobjGameRules.CeilingLimit(AMo: Pmobj_t): fixed_t;
begin
  result := AMo.ceilingz + TMapBaseRoutines.P_SectorJumpOverhead(Psubsector_t(AMo.subsector).sector);
end;

//==============================================================================
//
// P_ZMovement: the thing hit the ceiling
//
//==============================================================================
class procedure TMobjGameRules.ZHitCeiling(AMo: Pmobj_t; ACeilz: fixed_t);
begin
    // villsa [STRIFE] replace skullfly flag with MF_BOUNCE
    if AMo.flags and MF_BOUNCE <> 0 then
    begin
      // villsa [STRIFE] affect reactiontime
      // momz is also shifted by 1
      AMo.momz := -AMo.momz div 2;
      AMo.reactiontime := AMo.reactiontime div 2;
    end;

    // hit the ceiling
    if AMo.momz > 0 then
    if AMo.momz > 0 then
    begin
      if AMo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0 then
        AMo.momz := -AMo.momz div 2
      else
        AMo.momz := 0;
    end;
    AMo.z := ACeilz - AMo.height;

    if (AMo.flags and MF_MISSILE <> 0) and (AMo.flags and (MF_NOCLIP or MF_BOUNCE) = 0) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
      exit;
    end;
end;

//==============================================================================
//
// P_NightmareRespawn
//
// [STRIFE] Modifications for:
// * Destination fog z coordinate
// * Restoration of all Strife mapthing flags
//
//==============================================================================
class procedure TMobjGameRules.NightmareRespawn(AMobj: Pmobj_t);
begin
  TMobjRespawner.Respawn(AMobj);
end;

//==============================================================================
//
// P_NightmareRespawn: the fog at the old spot
//
//==============================================================================
class function TMobjGameRules.RespawnOldFog(AMobj: Pmobj_t): Pmobj_t;
begin
  result := TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, AMobj.z, Ord(MT_TFOG));
end;

//==============================================================================
//
// P_NightmareRespawn: the height of the fog at the new spot
//
// haleyjd [STRIFE]: Uses ONFLOORZ instead of ss->sector->floorheight
//
//==============================================================================
class function TMobjGameRules.RespawnFogFloor(ASs: Psector_t; AFog: Pmobj_t): fixed_t;
begin
  result := ONFLOORZ;
end;

//==============================================================================
//
// P_NightmareRespawn: where the new monster is spawned
//
//==============================================================================
class function TMobjGameRules.RespawnSpawnZ(AMobj: Pmobj_t): fixed_t;
begin
  if AMobj.flags and MF_SPAWNCEILING <> 0 then
    result := ONCEILINGZ
  else if AMobj.flags_ex and MF_EX_SPAWNFLOAT <> 0 then
    result := ONFLOATZ
  else
    result := ONFLOORZ;
end;

//==============================================================================
//
// P_NightmareRespawn: what the new monster inherits from the map thing and the old one
//
//==============================================================================
class procedure TMobjGameRules.RespawnInherit(AMo, AMobj: Pmobj_t; AMthing: Pmapthing_t);
begin
  if AMthing.options and MTF_STAND <> 0 then       // [STRIFE] Standing mode, for NPCs
    AMo.flags := AMo.flags or MF_STAND;
  if AMthing.options and MTF_ALLY <> 0 then      // [STRIFE] Allies
    AMo.flags := AMo.flags or MF_ALLY;
  if AMthing.options and MTF_FRIEND <> 0 then
    AMo.flags2_ex := AMo.flags2_ex or MF2_EX_FRIEND;
  if AMthing.options and MTF_TRANSLUCENT <> 0 then // [STRIFE] Translucent object
    AMo.flags := AMo.flags or MF_SHADOW;
  if AMthing.options and MTF_MVIS <> 0 then        // [STRIFE] Alt. Translucency
    AMo.flags := AMo.flags or MF_MVIS;
end;


//==============================================================================
//
// P_SpawnPlayer
// Called when a player is spawned on the level.
// Most of the player structure stays unchanged
//  between levels.
//
// [STRIFE] Modifications for:
// * stonecold cheat, -workparm
// * default inventory/questflags
//
//==============================================================================
class function TMobjGameRules.SpawnPlayer(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
begin
  result := TMobjPlayerSpawner.Spawn(AMthing, AUthing);
end;

//==============================================================================
//
// P_SpawnPlayer: the bits of the color of the sprites of a player after the first
//
//==============================================================================
class function TMobjGameRules.PlayerTranslation(APlnum: integer): Cardinal;
begin
  result := TDelphiRoutines._SHLW(APlnum, MF_TRANSSHIFT);
end;

//==============================================================================
//
// P_SpawnPlayer: the fields of the player that count the breath
//
//==============================================================================
class procedure TMobjGameRules.ResetBreath(AP: Pplayer_t);
begin
  AP.lastbreath := 0;
  AP.hardbreathtics := 0;
  AP.angletargetticks := 0;
end;

//==============================================================================
//
// P_SpawnPlayer: what the game does when the player is ready (the keys of deathmatch, the interface)
//
//==============================================================================
class procedure TMobjGameRules.FinishPlayerSpawn(AP: Pplayer_t; APlnum: integer);
var
  LI: integer;
begin
  // villsa [STRIFE]
  TMainRoutines.stonecold := false;

  // villsa [STRIFE] what a nasty hack...
  if TGameSession.GameMap = 10 then
    AP.weaponowned[Ord(wp_sigil)] := true;

  // give all cards in death match mode
  // villsa [STRIFE] instead of just giving cards in deathmatch mode, also
  // set accuracy to 50 and give all quest flags
  if TGameSession.DeathMatch <> 0 then
  begin
    AP.accuracy := 50;
    AP.questflags := QF_ALLQUESTS; // 0x7fffffff
    for LI := 0 to Ord(NUMCARDS) - 1 do
      AP.cards[LI] := true;
  end;

  // villsa [STRIFE] set godmode?
  if TMainRoutines.workparm then
    AP.cheats := AP.cheats or CF_GODMODE;

  if APlnum = TGameSession.ConsolePlayer then
  begin
    // wake up the status bar
    TStatusBarRoutines.ST_Start;
    // wake up the heads up text
    THudRoutines.HU_Start;

    TSetupBaseRoutines.p_justspawned := true;
  end;
end;

//==============================================================================
//
// P_SpawnMapThing
// The fields of the mapthing should
// already be in host byte order.
//
// [STRIFE] Modifications for:
// * No Lost Souls, item count
// * New mapthing_t flag bits
// * 8-player support
//
//==============================================================================
class function TMobjGameRules.SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
begin
  result := TMobjMapThingSpawner.Spawn(AMthing, AUthing);
end;

class procedure TMobjGameRules.MapThingPrologue(AMthing: Pmapthing_t);
begin
end;

class function TMobjGameRules.IgnoresMapThing(AMthing: Pmapthing_t): boolean;
begin
  // Thing type 0 is actually "player -1 start".
  // For some reason, Vanilla Doom accepts/ignores this.
  result := AMthing._type <= 0;
end;

class function TMobjGameRules.SpawnStartSpot(AMthing: Pmapthing_t; AUthing: Pextrathing_t; var ASpawned: Pmobj_t): boolean;
begin
  result := False;

  // check for players specially
  // haleyjd 20120209: [STRIFE] 8 player starts
  if AMthing._type <= 8 then
  begin
    // save spots for respawning in network games
    TSetupBaseRoutines.playerstarts[AMthing._type - 1] := AMthing^;
    if Assigned(AUthing) then
      TSetupBaseRoutines.uplayerstarts[AMthing._type - 1] := AUthing^
    else
    begin
      TDelphiRoutines.ZeroMemory(@TSetupBaseRoutines.uplayerstarts[AMthing._type - 1], SizeOf(TSetupBaseRoutines.uplayerstarts[AMthing._type - 1]));
      TSetupBaseRoutines.uplayerstarts[AMthing._type - 1].x := AMthing.x * FRACUNIT;
      TSetupBaseRoutines.uplayerstarts[AMthing._type - 1].y := AMthing.y * FRACUNIT;
    end;
    if TGameSession.DeathMatch = 0 then
      ASpawned := TMobjBaseRoutines.P_SpawnPlayer(AMthing, AUthing)
    else
      ASpawned := nil;
    result := True;
    exit;
  end;
end;

class function TMobjGameRules.ExcludedByNetOptions(AMthing: Pmapthing_t): boolean;
begin
  result := False;
end;

class function TMobjGameRules.SkipsMonster(const AI: integer): boolean;
begin
  result := TInfoRoutines.mobjinfo[AI].flags and MF_COUNTKILL <> 0;
end;

class function TMobjGameRules.KeepsMapThingOff(const AI: integer; AMthing: Pmapthing_t): boolean;
begin
  result := False;
end;

class procedure TMobjGameRules.MapThingFlags(AMo: Pmobj_t; AMthing: Pmapthing_t);
begin
  if AMthing.options and MTF_STAND <> 0 then       // [STRIFE] Standing mode, for NPCs
    AMo.flags := AMo.flags or MF_STAND;
  if AMthing.options and MTF_ALLY <> 0 then        // [STRIFE] Allies
    AMo.flags := AMo.flags or MF_ALLY;
  if AMthing.options and MTF_TRANSLUCENT <> 0 then // [STRIFE] Translucent object
    AMo.flags := AMo.flags or MF_SHADOW;
  if AMthing.options and MTF_MVIS <> 0 then        // [STRIFE] Alt. Translucency
    AMo.flags := AMo.flags or MF_MVIS;
end;


class procedure TMobjGameRules.CountItem(AMo: Pmobj_t);
begin
end;
//==============================================================================
//
// GAME SPAWN FUNCTIONS
//
// P_SpawnPuff
//
// [STRIFE] Modifications for:
// * No spawn tics randomization
// * Player melee behavior
//
//==============================================================================
class procedure TMobjGameRules.SpawnPuff(AX, AY, AZ: fixed_t);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10);

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_STRIFEPUFF)); // [STRIFE]: new type

  // don't make punches spark on the wall
  // [STRIFE] Use a separate melee attack range for the player
  if TMapAim.AttackRange = PLAYERMELEERANGE then
    TMobjBaseRoutines.P_SetMobjState(LTh, S_POW2_00);
end;

//==============================================================================
//
// P_SpawnSparkPuff
//
// villsa [STRIFE] new function
//
//==============================================================================
class function TMobjRoutines.P_SpawnSparkPuff(AX, AY, AZ: fixed_t): Pmobj_t;
begin
  result := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10), Ord(MT_SPARKPUFF));
end;

//==============================================================================
//
// P_SpawnBlood
//
// [STRIFE] Modifications for:
// * No spawn tics randomization
// * Different damage ranges for state setting
//
//==============================================================================
class procedure TMobjRoutines.P_SpawnBlood(AX, AY, AZ: fixed_t; ADamage: integer; const AOriginator: Pmobj_t);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10);
  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_BLOOD_DEATH));

  if AOriginator.bloodcolor <> 0 then
    TRendererTranslations.R_SetMobjBloodTranslation(LTh, AOriginator.bloodcolor);

  LTh.momz := FRACUNIT * 2;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    // villsa [STRIFE] different checks for damage range
    if (ADamage >= 10) and (ADamage <= 13) then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLOD_00)
    else if (ADamage >= 7) and (ADamage < 10) then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLOD_01)
    else if ADamage < 7 then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLOD_02);
  end;
end;

//==============================================================================
//
// P_SpawnGreenBlood
//
//==============================================================================
class procedure TMobjRoutines.P_SpawnGreenBlood(AX, AY, AZ: fixed_t; ADamage: integer);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random, 10);

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_GREENBLOOD));
  LTh.momz := FRACUNIT * 2;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.N_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    if (ADamage <= 12) and (ADamage >= 9) then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_GREENBLOOD2)
    else if ADamage < 9 then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_GREENBLOOD3);
  end;
end;

//==============================================================================
//
// P_SpawnBlueBlood
//
//==============================================================================
class procedure TMobjRoutines.P_SpawnBlueBlood(AX, AY, AZ: fixed_t; ADamage: integer);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.N_Random - TEngineRandomRoutines.N_Random, 10);

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_BLUEBLOOD));
  LTh.momz := FRACUNIT * 2;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.N_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    if (ADamage <= 12) and (ADamage >= 9) then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLUEBLOOD2)
    else if ADamage < 9 then
      TMobjBaseRoutines.P_SetMobjState(LTh, S_BLUEBLOOD3);
  end;
end;


//==============================================================================
//
// P_SpawnMissile
//
// [STRIFE] Added MVIS inaccuracy
//
//==============================================================================
class function TMobjGameRules.SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t;
begin
  result := TMobjMissileSpawner.SpawnMissile(ASource, ADest, A_type);
end;

//==============================================================================
//
// P_SpawnMissile: the missile is spawned in front of its source
//
//==============================================================================
class function TMobjGameRules.MissileOrigin(ASource: Pmobj_t; A_type: integer): Pmobj_t;
begin
  if ASource.info.missileheight = 0 then
    result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z + 4 * 8 * FRACUNIT, A_type)
  else if ASource.info.missileheight < FRACUNIT div 2 then
    result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z + ASource.info.missileheight * FRACUNIT, A_type)
  else
    result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z + ASource.info.missileheight, A_type);
end;

//==============================================================================
//
// P_SpawnMissile: a player that cannot be seen is aimed at with an error
//
//==============================================================================
class function TMobjGameRules.FuzzyAim(ASource: Pmobj_t; ADest: Pmobj_t; AAn: angle_t): angle_t;
begin
  if ASource.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
  begin
    if ADest.flags and MF_SHADOW <> 0 then
      AAn := AAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    if ADest.flags and MF_MVIS <> 0 then
      AAn := AAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 22);
  end;
  result := AAn;
end;

//==============================================================================
//
// P_SpawnMissileXYZ
//
//==============================================================================
class function TMobjGameRules.SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; A_type: integer): Pmobj_t;
begin
  result := TMobjMissileSpawner.SpawnMissileXYZ(AX, AY, AZ, ASource, ADest, A_type);
end;


//==============================================================================
//
// P_SpawnFacingMissile
//
// villsa [STRIFE] new function
// Spawn a missile based on source's angle
//
//==============================================================================
class function TMobjRoutines.P_SpawnFacingMissile(ASource: Pmobj_t; ATarget: Pmobj_t; A_type: integer): Pmobj_t;
var
  LAn: angle_t;
  LDist: fixed_t;
begin
  result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z + (32 * FRACUNIT), A_type);

  TMobjSoundRoutines.A_SeeSound1(result);

  result.target := ASource;    // where it came from
  result.angle := ASource.angle; // haleyjd 09/06/10: fix0red
  LAn := result.angle;

  // fuzzy player
  if ASource.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
  begin
    if ATarget.flags and MF_SHADOW <> 0 then
    begin
      LAn := LAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 21);
    end
    // villsa [STRIFE] check for heavily transparent things
    else if ATarget.flags and MF_MVIS <> 0 then
    begin
      LAn := LAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 22);
    end;
  end;

  LAn := LAn shr ANGLETOFINESHIFT;

  result.momx := TEngineFixedRoutines.FixedMul(result.info.speed, TEngineTableRoutines.finecosine[LAn]);
  result.momy := TEngineFixedRoutines.FixedMul(result.info.speed, TEngineTableRoutines.finesine[LAn]);

  LDist := TMapUtilRoutines.P_AproxDistance(ATarget.x - ASource.x, ATarget.y - ASource.y);
  if result.info.speed = 0 then
    LDist := 1
  else
  begin
    LDist := LDist div result.info.speed;
    if LDist < 1 then
      LDist := 1;
  end;

  result.momz := (ATarget.z - ASource.z) div LDist;
  TMobjBaseRoutines.P_CheckMissileSpawn(result);
end;

//==============================================================================
//
// P_SpawnPlayerMissile
// Tries to aim at a nearby monster
//
// Tries to aim at a nearby monster
// villsa [STRIFE] now returns a mobj
// * Also modified to allow up/down look, and to account for foot-clipping
//   by liquid terrain.
//
//==============================================================================
class function TMobjGameRules.SpawnPlayerMissile(ASource: Pmobj_t; A_type: integer): Pmobj_t;
begin
  result := TMobjPlayerMissileSpawner.Spawn(ASource, A_type);
end;

class procedure TMobjGameRules.AimWithoutTarget(ASource: Pmobj_t; var AAn: angle_t; var ASlope: fixed_t);
begin
  if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
  begin
    AAn := ASource.angle;
    ASlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
  end;
end;

class procedure TMobjGameRules.AfterAim(ASource: Pmobj_t);
begin
  // villsa [STRIFE]
  if Assigned(TMapAim.LineTarget) then
    ASource.target := TMapAim.LineTarget;
end;

class procedure TMobjGameRules.AdjustMissileZ(ASource: Pmobj_t; var AZ: fixed_t);
begin
  if ASource.flags and MF_FEETCLIPPED <> 0 then
    AZ := AZ - ASource.floorclip;
end;

//==============================================================================
//
// P_SpawnMortar
//
// villsa [STRIFE] new function
// Spawn a high-arcing ballistic projectile
//
//==============================================================================
class function TMobjRoutines.P_SpawnMortar(ASource: Pmobj_t; A_type: integer): Pmobj_t;
var
  LAn: angle_t;
  LSlope: fixed_t;
begin
  LAn := ASource.angle;

  result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, ASource.z, A_type);
  result.target := ASource;
  result.angle := LAn;
  LAn := LAn div ANGLETOFINEUNIT;

  // haleyjd 20110203: corrected order of function calls
  result.momx := TEngineFixedRoutines.FixedMul(result.info.speed, TEngineTableRoutines.finecosine[LAn]);
  result.momy := TEngineFixedRoutines.FixedMul(result.info.speed, TEngineTableRoutines.finesine[LAn]);

  TMobjBaseRoutines.P_CheckMissileSpawn(result);

  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, ASource.angle, 1024 * FRACUNIT);
  result.momz := TEngineFixedRoutines.FixedMul(result.info.speed, LSlope);
end;


//==============================================================================
//
// P_GetTerrainType
//
// The terrain under a thing that stands on the floor (it was in IdTech1\Strife\p_terrain.pas, where it
// looked the name of the flat up at every call: terraintype is the same answer, given by
// r_data when the flat was loaded)
//
//==============================================================================
class function TMobjRoutines.P_GetTerrainType(AMobj: Pmobj_t): integer;
var
  LSs: Psubsector_t;
begin
  LSs := AMobj.subsector;
  if AMobj.z <= LSs.sector.floorheight then
    result := TRendererData.flats[LSs.sector.floorpic].terraintype
  else
    result := FLOOR_SOLID;
end;

//==============================================================================
//
// FUNC P_HitFloor
//
//==============================================================================
class function TMobjGameRules.HitFloor(AThing: Pmobj_t): integer;
begin
  result := TMobjHitFloor.Hit(AThing);
end;

class function TMobjGameRules.HitFloorIgnoredByVersion: boolean;
begin
  result := False;
end;

class function TMobjGameRules.NukageSplashZ(const AZ: fixed_t): fixed_t;
begin
  result := ONFLOORZ;
end;

class function TMobjGameRules.NukageSplashSound: integer;
begin
  result := Ord(sfx_sgloop);
end;


{ TMobjGameRules }

class procedure TMobjGameRules.KeepPreviousState(AMobj: Pmobj_t);
begin
  if AMobj.validcount <> TRendererMain.validcount then
  begin
    AMobj.validcount := TRendererMain.validcount;
    AMobj.prevstate := AMobj.state;
  end;
end;

class function TMobjGameRules.SetMobjStateNF(AMobj: Pmobj_t; AState: statenum_t): boolean;
begin
  // Strife had no P_SetMobjStateNF: nothing calls it
  result := TMobjBaseRoutines.P_DoSetMobjState(AMobj, AState, false);
end;

class function TMobjGameRules.DeathState(AMo: Pmobj_t): statenum_t;
begin
  result := statenum_t(TInfoRoutines.mobjinfo[Ord(AMo._type)].deathstate);
end;

class procedure TMobjGameRules.RandomizeExplosionTics(AMo: Pmobj_t);
begin
  if AMo.tics < 1 then
    AMo.tics := 1;
end;

class procedure TMobjGameRules.ExplosionSound(AMo: Pmobj_t);
begin
  TMobjSoundRoutines.A_DeathSound1(AMo);
end;

class procedure TMobjGameRules.BeforeRemove(AMobj: Pmobj_t);
var
  L_type: word;
  LOptions: smallint;
  LQueue: TRespawnQueue<mapthing_t>;
  LNewest: TRespawnQueue<mapthing_t>.PSlot;
  LOldest: TRespawnQueue<mapthing_t>.PSlot;
begin
  if ((AMobj.flags and MF_SPECIAL) <> 0) and
     ((AMobj.flags and MF_DROPPED) = 0) then
  begin
    LQueue := TTickRoutines.P_World.ItemRespawn;
    LNewest := LQueue.Reserve(AMobj.spawnpoint, TTickState.LevelTime + 30 * TICRATE);  // [STRIFE]

    // [STRIFE] haleyjd 20130915
    // -random parameter affects the behavior of respawning items here.
    if TMainRoutines.randomparm and not LQueue.IsEmpty then
    begin
      LOldest := LQueue.Oldest;
      L_type := LNewest._type;
      LOptions := LNewest.options;

      // swap the type and options of the head and of the tail
      LNewest._type := LOldest._type;
      LNewest.options := LOldest.options;
      LOldest._type := L_type;
      LOldest.options := LOptions;
    end;

    LQueue.Commit;
  end;
end;

class procedure TMobjGameRules.ReleaseSectorList;
begin
  if Assigned(TSecnodeRoutines.sector_list) then
    while Assigned(TSecnodeRoutines.sector_list) do
      TSecnodeRoutines.sector_list := TSecnodeRoutines.P_DelSecnode(TSecnodeRoutines.sector_list);
end;

class function TMobjGameRules.ItemRespawnWaits(const AQueuedTime: integer): boolean;
begin
  // haleyjd [STRIFE]: 30 second wait is not accounted for here, see above.
  result := TTickState.LevelTime < AQueuedTime;
end;

class procedure TMobjGameRules.SpawnItemFog(AX, AY, AZ: fixed_t; AMthing: Pmapthing_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_IFOG), AMthing);
  TSoundRoutines.S_StartSound(LMo, Ord(sfx_itmbk));
end;

class function TMobjGameRules.SpawnHeightOfType(const AI: integer): fixed_t;
begin
  if TInfoRoutines.mobjinfo[AI].flags and MF_SPAWNCEILING <> 0 then
    result := ONCEILINGZ
  else if TInfoRoutines.mobjinfo[AI].flags_ex and MF_EX_SPAWNFLOAT <> 0 then
    result := ONFLOATZ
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
  TEngineRandomRoutines.P_SaveRandom;
end;

class procedure TMobjGameRules.RestoreRandom;
begin
  TEngineRandomRoutines.P_RestoreRandom;
end;

class procedure TMobjGameRules.MissileSeeSound(AMo: Pmobj_t);
begin
  TMobjSoundRoutines.A_SeeSound1(AMo);
end;

class function TMobjGameRules.SeekerTarget(AActor: Pmobj_t): Pmobj_t;
begin
  result := AActor.tracer;
end;

class function TMobjGameRules.SeekerSpeed(AActor: Pmobj_t): fixed_t;
begin
  result := TMapUtilRoutines.P_AproxDistance(AActor.momx, AActor.momy);
end;

class function TMobjGameRules.TerrainFloorPic(AThing: Pmobj_t): integer;
begin
  result := Psubsector_t(AThing.subsector).sector.floorpic;
end;

class function TMobjGameRules.IsFloatHeightName(const ATmp: string): boolean;
begin
  result := (ATmp = 'ONFLOATZ') or (ATmp = 'FLOATZ');
end;

class function TMobjGameRules.FloatSpawnZ: fixed_t;
begin
  result := ONFLOATZ;
end;

class function TMobjGameRules.SummonerRadius: fixed_t;
begin
  result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].radius;
end;

class procedure TMobjGameRules.CreateTIDList;
begin
end;

class function TMobjGameRules.ConsoleSpawnForbidden: boolean;
begin
  result := (TGameSession.GameState <> GS_LEVEL) or TGameSession.DemoPlayback or TGameSession.DemoRecording or TGameSession.NetGame;
end;

class function TMobjGameRules.StoppedBeforeMoving(AMo: Pmobj_t): boolean;
begin
  // Strife has no thing thrown at its target: P_XYMovement is called only with a momentum
  result := false;
end;

class function TMobjGameRules.SectorWind(AMo: Pmobj_t): integer;
begin
  result := 0;
end;

class function TMobjGameRules.HasWindThrust(AMo: Pmobj_t): boolean;
begin
  result := AMo.flags4_ex and MF4_EX_WINDTHRUST <> 0;
end;

class function TMobjGameRules.HalvesBackwardMoves: boolean;
begin
  result := false;
end;

class function TMobjGameRules.BlockedMove(AMo: Pmobj_t; APtryx, APtryy: fixed_t; var AXmove, AYmove: fixed_t): boolean;
begin
  result := false;
  // blocked move
  if Assigned(AMo.player) then
  begin
    if not TLadderRoutines.P_LadderMove(AMo) then
      TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
  end
  // JVAL: 20210209 - Sliding monsters
  else if (AMo.flags3_ex and (MF3_EX_SLIDING or MF3_EX_SLIDE or MF3_EX_SLIDEONWALLS) <> 0) and (AMo.flags and MF_MISSILE = 0) then
  begin
    TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
  end
  // JVAL: 20211121 - New bounch on walls mechanics
  else if (TGameRoutines.G_PlayingEngineVersion >= VERSION207) and (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) and (Assigned(TMapCheck.BounceLine)) and
    (AMo.flags and MF_BOUNCE = 0) then
  begin
    TBouncingRoutines.P_WallBounceMobj(AMo, TMapCheck.BounceLine);
    AXmove := 0;
    AYmove := 0;
  end
  // villsa [STRIFE] check for bouncy missiles
  else if (AMo.flags and MF_BOUNCE <> 0) or (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) then
  begin
    AMo.momx := AMo.momx div 8;
    AMo.momy := AMo.momy div 8;

    if TMapBaseRoutines.P_TryMove(AMo, AMo.x - AXmove, AYmove + AMo.y) then
      AMo.momy := -AMo.momy
    else
      AMo.momx := -AMo.momx;

    AXmove := 0;
    AYmove := 0;
  end
  else if AMo.flags and MF_MISSILE <> 0 then
  begin
    // haley 20110203: [STRIFE]
    // This modification allows missiles to activate shoot specials.
    // *** BUG: In vanilla Strife the second condition is simply
    // if(TMapCheck.NumSpecHit). However, TMapCheck.NumSpecHit can be negative, and
    // when it is, this accesses TMapCheck.SpecHit[-2]. This always causes the
    // DOS exe to read from NULL, and the 'special' value there (in
    // DOS 6.22 at least) is 0x70, which does nothing.
    if Assigned(TMapRoutines.blockingline) then
    begin
      if TMapRoutines.blockingline.flags and ML_TRIGGERSCRIPTS <> 0 then
        if AMo.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
          TScriptMainRoutines.PS_EventShootLine(AMo, TDelphiRoutines.pDiff(TMapRoutines.blockingline, TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(AMo.x, AMo.y, TMapRoutines.blockingline));

      if TMapRoutines.blockingline.special <> 0 then
        TSpecRoutines.P_ShootSpecialLine(AMo, TMapRoutines.blockingline);
    end;

    if TMapCheck.NumSpecHit > 0 then
    begin
      if TMapCheck.SpecHit[TMapCheck.NumSpecHit - 1].flags and ML_TRIGGERSCRIPTS <> 0 then
        if AMo.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
          TScriptMainRoutines.PS_EventShootLine(AMo, TDelphiRoutines.pDiff(TMapCheck.SpecHit[TMapCheck.NumSpecHit - 1], TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(AMo.x, AMo.y, TMapCheck.SpecHit[TMapCheck.NumSpecHit - 1]));

      TSpecRoutines.P_ShootSpecialLine(AMo, TMapCheck.SpecHit[TMapCheck.NumSpecHit - 1]);
    end;

    // explode a missile
    if (Assigned(TMapCheck.CeilingLine)) and
       (Assigned(TMapCheck.CeilingLine.backsector)) and
       (TMapCheck.CeilingLine.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin
      // Hack to prevent missiles exploding
      // against the sky.
      // Does not handle sky floors.
      TMobjBaseRoutines.P_RemoveMobj(AMo);
      begin
        result := true;
        exit;
      end;
    end;
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
  end
  else
  begin
    AMo.momx := 0;
    AMo.momy := 0;
  end;
end;

class function TMobjGameRules.AirborneFriction(AMo: Pmobj_t; APlayer: Pplayer_t; AWasonfloorz, AWasonslope: boolean; AOldsector: Psector_t): boolean;
begin
  result := false;
  // haleyjd 20110224: [STRIFE] players experience friction even in the air,
  // although less than when on the ground. With this fix, the 1.2-and-up
  // IWAD demo is now in sync!
  if TGameRoutines.G_PlayingEngineVersion > VERSION203 then
    if AWasonfloorz and AWasonslope and (AOldsector = Psubsector_t(AMo.subsector).sector) then
      if AOldsector.flags and SF_SLIPSLOPEDESCENT = 0 then
        AMo.z := AMo.floorz;

  if AMo.z > AMo.floorz then
  begin
    if Assigned(APlayer) then
    begin
      AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, AIRFRICTION);
      AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, AIRFRICTION);
    end;
    result := true; // no friction when airborne
  end;
end;

class function TMobjGameRules.FallsFree(AMo: Pmobj_t; APlayer: Pplayer_t): boolean;
begin
  result := false;
end;

class procedure TMobjGameRules.StopWalking(APlayer: Pplayer_t);
begin
  // if in a walking frame, stop moving
  // villsa [STRIFE]: different player state (haleyjd - verified 20110202)
  if (Assigned(APlayer)) and
     (Cardinal((TDelphiRoutines.pDiff(APlayer.mo.state, @TInfoRoutines.states[0], SizeOf(TInfoRoutines.states[0]))) - Ord(S_PLAY_01)) < 4) then
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY_00);
end;

class procedure TMobjGameRules.ApplyFriction(AMo: Pmobj_t; ASpecial: integer);
begin
  AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, FRICTION);
  AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, FRICTION);
end;

class procedure TMobjGameRules.ClearJustAppeared(AMobj: Pmobj_t);
begin
  AMobj.flags2_ex := AMobj.flags2_ex and not MF2_EX_JUSTAPPEARED;
end;

class procedure TMobjGameRules.BeginThink;
begin
end;

class procedure TMobjGameRules.AfterXYMovement(AMobj: Pmobj_t);
begin
  // villsa [STRIFE] terrain clipping
  if TMobjRoutines.P_GetTerrainType(AMobj) = FLOOR_SOLID then
  begin
    AMobj.flags := AMobj.flags and not MF_FEETCLIPPED;
    AMobj.floorclip := 0;
  end
  else
  begin
    AMobj.flags := AMobj.flags or MF_FEETCLIPPED;
    AMobj.floorclip := FOOTCLIPSIZE;
  end;
end;

class procedure TMobjGameRules.StandsStill(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.ZPhase(AMobj: Pmobj_t): boolean;
begin

  if AMobj.flags_ex and MF_EX_FLOATBOB <> 0 then
  begin
    AMobj.z := AMobj.floorz + FloatBobOffsets[AMobj.bob];
    AMobj.bob := (AMobj.bob + 1) and FLOATBOBMASK;
  end
  else if ((AMobj.z <> AMobj.floorz) and (AMobj.flags and MF_NOGRAVITY = 0)) or (AMobj.momz <> 0) then
  begin
    TMobjBaseRoutines.P_ZMovement(AMobj);

    if TTickRoutines.P_ThinkerIsRemoved(@AMobj.thinker) then
      begin // mobj was removed
        result := false;
        exit;
      end;

    // villsa [STRIFE] terrain clipping and sounds
    if TMobjRoutines.P_GetTerrainType(AMobj) = FLOOR_SOLID then
    begin
      AMobj.flags := AMobj.flags and not MF_FEETCLIPPED;
      AMobj.floorclip := 0;
    end
    else
    begin
      TSoundRoutines.S_StartSound(AMobj, Ord(sfx_wsplsh));
//      if mobj.flags2_ex and MF2_EX_ // JVAL SOS
      AMobj.flags := AMobj.flags or MF_FEETCLIPPED;
      AMobj.floorclip := FOOTCLIPSIZE;
    end;

  end;

  result := true;
end;

class procedure TMobjGameRules.BeforeStateCycle(AMobj: Pmobj_t);
begin
  // villsa [STRIFE] stonecold cheat
  if TMainRoutines.stonecold then
    if AMobj.flags and MF_COUNTKILL <> 0 then
      TInteractionRoutines.P_DamageMobj(AMobj, AMobj, AMobj, 10);
end;

class function TMobjGameRules.NeverRespawns(AMobj: Pmobj_t): boolean;
begin
  // haleyjd [STRIFE]: NOTDMATCH things don't respawn
  result := AMobj.flags and MF_NOTDMATCH <> 0;
end;

class function TMobjGameRules.RespawnTime: integer;
begin
  // haleyjd [STRIFE]: respawn time increased from 12 to 16
  result := 16 * TICRATE;
end;

class procedure TMobjGameRules.InitGameFields(AMobj: Pmobj_t; AInfo: Pmobjinfo_t);
begin
// JVAL: Set MF2_EX_JUSTAPPEARED flag
  AMobj.flags2_ex := AInfo.flags2_ex or MF2_EX_JUSTAPPEARED;
  AMobj.flags4_ex := AInfo.flags4_ex;
end;

class procedure TMobjGameRules.InitBob(AMobj: Pmobj_t);
begin
  if AMobj.flags_ex and MF_EX_FLOATBOB <> 0 then
    AMobj.bob := TEngineRandomRoutines.N_Random and FLOATBOBMASK;
end;

class function TMobjGameRules.HasReactionTime: boolean;
begin
  result := true;
end;

class procedure TMobjGameRules.InitStateMemory(AMobj: Pmobj_t; ASt: Pstate_t);
begin
  AMobj.prevstate := ASt;
  AMobj.validcount := TRendererMain.validcount;
  AMobj.touching_sectorlist := nil; // NULL head of sector list // phares 3/13/98
end;

class procedure TMobjGameRules.SpawnedOnFloor(AMobj: Pmobj_t);
begin
  // villsa [STRIFE]
  if TMobjRoutines.P_GetTerrainType(AMobj) <> FLOOR_SOLID then
  begin
    AMobj.flags := AMobj.flags or MF_FEETCLIPPED;
    AMobj.floorclip := FOOTCLIPSIZE;
  end
  else
    AMobj.floorclip := 0;
end;

class function TMobjGameRules.RandomFloatHeight(ASpace: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ASpace, TEngineRandomRoutines.N_Random * 256);
end;

class function TMobjGameRules.SpawnZIsHeight(AMobj: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMobjGameRules.FootClipOnMidOrSlope(AMobj: Pmobj_t);
begin
  if (AMobj.flags and MF_FEETCLIPPED <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = AMobj.floorz) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

class procedure TMobjGameRules.FootClipOnFloor(AMobj: Pmobj_t; ASec: Psector_t);
begin
  if (AMobj.flags and MF_FEETCLIPPED <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = ASec.floorheight) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

end.
