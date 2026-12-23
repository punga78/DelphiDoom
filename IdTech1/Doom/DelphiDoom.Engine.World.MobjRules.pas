{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Doom for the map objects (p_mobj)         }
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
  ///   What Doom does differently in the code of the map objects of p_mobj. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every thing at
  ///   every tic
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Doom\p_mobj.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from. The methods
  ///   named after a routine of p_mobj (SpawnPuff, HitFloor...) are that routine of the game
  /// </remarks>
  TMobjGameRules = class sealed
  public
    const
      /// <summary>A seeker missile that does not move stops seeking</summary>
      SeekerNeedsSpeed = True;
      /// <summary>The flags of a thing that the floor does not slow down</summary>
      NoFrictionFlags = MF_MISSILE or MF_SKULLFLY;
      /// <summary>A thing whose state ends goes on through the states of no tics in the same tic</summary>
      CyclesStatesWhileNoTics = False;
      /// <summary>The dead monsters respawn (nightmare, -respawn)</summary>
      MonstersRespawn = True;
      /// <summary>P_ZMovement: the momentum under which a thing leaving a ladder stops</summary>
      LadderStopMomz = FRACUNIT div 16;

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
    class function PlayerTranslation(APlnum: integer): integer; static;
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
    class procedure BeforeStateCycle(AMobj: Pmobj_t); static; inline;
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
  TMobjRoutines = class sealed
  public
    // Typed constant made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old variable
    const
      spawnmask: Cardinal = $FFFFFFFF;
  public
    //==============================================================================
    //
    // P_SpawnGreenBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a green blood puff (MT_GREENBLOOD) with a random offset and duration, for the monsters that bleed
    ///   green.
    /// </summary>
    class procedure P_SpawnGreenBlood(AX, AY, AZ: fixed_t; ADamage: integer); static;

    //==============================================================================
    //
    // P_SpawnBlueBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blue blood puff (MT_BLUEBLOOD) with a random offset and duration, for the monsters that bleed blue.
    /// </summary>
    class procedure P_SpawnBlueBlood(AX, AY, AZ: fixed_t; ADamage: integer); static;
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
  DelphiDoom.Engine.World.PhysicsExtension,
  p_secnodes,
  p_maputl,
  p_mobjlist,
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
  p_params,
  p_ladder,
  p_musinfo,
  p_bouncing,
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
const
  STOPSPEED = $1000;
  FRICTION = $e800;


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
  LLadderticks: integer;
  LPlayer: Pplayer_t;
begin
  LLadderticks := 0;
  LPlayer := Pplayer_t(AMo.player);
  if Assigned(LPlayer) then
  begin
    if LPlayer.laddertics > 0 then
    begin
      Dec(LPlayer.laddertics);
      LLadderticks := LPlayer.laddertics;
    end;
    if LPlayer.slopetics > 0 then
      Dec(LPlayer.slopetics);

    // check for smooth step up
    if (AMo.z < AMo.floorz) and (LLadderticks = 0) then
    begin
      LPlayer.viewheight := LPlayer.viewheight - (AMo.floorz - AMo.z);
      LPlayer.deltaviewheight :=
        TDelphiRoutines._SHR((PVIEWHEIGHT - LPlayer.crouchheight - LPlayer.viewheight), 3); // JVAL: 20211101 - Crouch
    end;
  end;
  result := LLadderticks;
end;

//==============================================================================
//
// P_ZMovement: after the height is adjusted (nothing in this game)
//
//==============================================================================
class procedure TMobjGameRules.AfterZAdjust(AMo: Pmobj_t);
begin
  // a game with the physics of its own: a new vertical movement, nothing has bounced yet (Radix)
  if TPhysicsExtension.Enabled then
    TPhysicsExtension.BeginZMovement;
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
    if (AMo.flags and MF_SKULLFLY = 0) and
       (AMo.flags and MF_INFLOAT = 0) then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AMo.x - AMo.target.x, AMo.y - AMo.target.y);

      LDelta := (AMo.target.z + TDelphiRoutines._SHR1(AMo.height)) - AMo.z;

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
  LCorrect_lost_soul_bounce: Boolean; // JVAL: From Chocolate DOOM
  LPlayer: Pplayer_t;
begin
  result := false;
  LPlayer := Pplayer_t(AMo.player);
    // hit the floor

    // a game with the physics of its own: the bounce of Rad-X, which keeps the speed of a missile
    // and does not explode it when it bounced (Radix)
    if TPhysicsExtension.Enabled then
    begin
      if not TPhysicsExtension.FloorBounce(AMo) then
        exit;
    end
    else if AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0 then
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
      if TMobjBaseRoutines.P_GetThingFloorType(AMo) <> FLOOR_SOLID then
        AMo.flags3_ex := AMo.flags3_ex and not MF3_EX_FLOORBOUNCE;
    end;

    // Note (id):
    //  somebody left this after the setting momz to 0,
    //  kinda useless there.

    //
    // cph - This was the a bug in the linuxdoom-1.10 source which
    //  caused it not to sync Doom 2 v1.9 demos. Someone
    //  added the above comment and moved up the following code. So
    //  demos would desync in close lost soul fights.
    // Note that this only applies to original Doom 1 or Doom2 demos - not
    //  Final Doom and Ultimate Doom.  So we test demo_compatibility *and*
    //  gamemission. (Note we assume that Doom1 is always Ult Doom, which
    //  seems to hold for most published demos.)

    //
    //  fraggle - cph got the logic here slightly wrong.  There are three
    //  versions of Doom 1.9:
    //
    //  * The version used in registered doom 1.9 + doom2 - no bounce
    //  * The version used in ultimate doom - has bounce
    //  * The version used in final doom - has bounce
    //
    // So we need to check that this is either retail or commercial
    // (but not doom2)
    LCorrect_lost_soul_bounce := TGameStatState.gameversion >= exe_ultimate;

    if LCorrect_lost_soul_bounce or (TGameRoutines.G_PlayingEngineVersion in [VERSION111..VERSION118]) then
      if AMo.flags and MF_SKULLFLY <> 0 then
      begin
        // the skull slammed into something
        AMo.momz := -AMo.momz;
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
        LPlayer.deltaviewheight := TDelphiRoutines._SHR(AMo.momz, 3);

        // JVAL: 20211101 - Crouch
        if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
          LPlayer.deltaviewheight := TEngineFixedRoutines.FixedMul(LPlayer.deltaviewheight, TEngineFixedRoutines.FixedDiv(AMo.height, AMo.info.height));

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

    if not (TGameRoutines.G_PlayingEngineVersion in [VERSION111..VERSION118]) then
      if not LCorrect_lost_soul_bounce and (AMo.flags and MF_SKULLFLY <> 0) then
        AMo.momz := -AMo.momz;

    if (AMo.flags and MF_MISSILE <> 0) and (AMo.flags and MF_NOCLIP = 0) and
       not (TPhysicsExtension.Enabled and TPhysicsExtension.Bouncing) then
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
  // a game with the physics of its own: a missile may go past a sky ceiling (Radix)
  if TPhysicsExtension.Enabled then
    result := result + TPhysicsExtension.CeilingOffset(AMo);
end;

//==============================================================================
//
// P_ZMovement: the thing hit the ceiling
//
//==============================================================================
class procedure TMobjGameRules.ZHitCeiling(AMo: Pmobj_t; ACeilz: fixed_t);
begin
    // hit the ceiling
    // a game with the physics of its own: the bounce of Rad-X (Radix)
    if TPhysicsExtension.Enabled then
    begin
      if not TPhysicsExtension.CeilingBounce(AMo) then
        exit;
    end
    else if AMo.momz > 0 then
    begin
      if AMo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0 then
        AMo.momz := -AMo.momz div 2
      else
        AMo.momz := 0;
    end;

    AMo.z := ACeilz - AMo.height;

    if AMo.flags and MF_SKULLFLY <> 0 then // JVAL: 20200308 - SOS - This is wrong, the momz has been already set to zero!!
      AMo.momz := -AMo.momz; // the skull slammed into something

    if (AMo.flags and MF_MISSILE <> 0) and (AMo.flags and MF_NOCLIP = 0) and
       not (TPhysicsExtension.Enabled and TPhysicsExtension.Bouncing) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
      exit;
    end;
end;

//==============================================================================
//
// P_NightmareRespawn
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
  if TGameRoutines.G_PlayingEngineVersion >= VERSION122 then
    result := TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, AMobj.z, Ord(MT_TFOG))  // JVAL: 3d floors
  else
    result := TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, Psubsector_t(AMobj.subsector).sector.floorheight, Ord(MT_TFOG));
end;

//==============================================================================
//
// P_NightmareRespawn: the height of the fog at the new spot
//
//==============================================================================
class function TMobjGameRules.RespawnFogFloor(ASs: Psector_t; AFog: Pmobj_t): fixed_t;
begin
  result := TSlopeRoutines.P_FloorHeight(ASs, AFog.x, AFog.y);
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
  // killough 11/98: transfer friendliness from deceased
  if AMobj.flags2_ex and MF2_EX_FRIEND = 0 then
    AMo.flags2_ex := AMo.flags2_ex and not MF2_EX_FRIEND
  else
    AMo.flags2_ex := AMo.flags2_ex or MF2_EX_FRIEND;
end;


//==============================================================================
//
// P_SpawnPlayer
// Called when a player is spawned on the level.
// Most of the player structure stays unchanged
//  between levels.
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
class function TMobjGameRules.PlayerTranslation(APlnum: integer): integer;
begin
  result := TDelphiRoutines._SHL(APlnum, MF_TRANSSHIFT);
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
  // give all cards in death match mode
  if TGameSession.DeathMatch <> 0 then
    for LI := 0 to Ord(NUMCARDS) - 1 do
      AP.cards[LI] := true;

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
//==============================================================================
class function TMobjGameRules.SpawnMapThing(AMthing: Pmapthing_t; AUthing: Pextrathing_t): Pmobj_t;
begin
  result := TMobjMapThingSpawner.Spawn(AMthing, AUthing);
end;

class procedure TMobjGameRules.MapThingPrologue(AMthing: Pmapthing_t);
begin
  AMthing.options := AMthing.options and TMobjRoutines.spawnmask;
end;

class function TMobjGameRules.IgnoresMapThing(AMthing: Pmapthing_t): boolean;
begin
  // phares 5/14/98: Ignore Player 5-8 starts (for now)
  result := (AMthing._type = DEN_PLAYER5) or
            (AMthing._type = DEN_PLAYER6) or
            (AMthing._type = DEN_PLAYER7) or
            (AMthing._type = DEN_PLAYER8);
end;

class function TMobjGameRules.SpawnStartSpot(AMthing: Pmapthing_t; AUthing: Pextrathing_t; var ASpawned: Pmobj_t): boolean;
begin
  result := False;

  // check for players specially
  if AMthing._type <= 4 then
  begin
    // save spots for respawning in network games
    if not TGameSession.NetGame and (AMthing._type > 1) and (AMthing._type <= TGameSession.dogs + 1) then
    begin
      // use secretcount to avoid multiple dogs in case of multiple starts
      TGameSession.Players[AMthing._type - 1].secretcount := 1;
      AMthing._type := TInfoRoutines.mobjinfo[Ord(MT_DOGS)].doomednum;
      if AMthing._type <= 0 then
      begin
        ASpawned := nil;
        result := True;
        exit;
      end;
      AMthing.options := AMthing.options or MTF_FRIEND;
    end
    else
    begin
      TSetupBaseRoutines.playerstarts[AMthing._type - 1] := AMthing^;
      if TGameSession.DeathMatch = 0 then
        ASpawned := TMobjBaseRoutines.P_SpawnPlayer(AMthing, AUthing)
      else
        ASpawned := nil;
      result := True;
      exit;
    end;
  end;
end;

class function TMobjGameRules.ExcludedByNetOptions(AMthing: Pmapthing_t): boolean;
begin
  result := False;

  //jff 3/30/98 implement "not deathmatch" thing flag
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 0) and (AMthing.options and 32 <> 0) then
  begin
    result := True;
    exit;
  end;

  //jff 3/30/98 implement "not cooperative" thing flag
  if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (AMthing.options and 64 <> 0) then
  begin
    result := True;
    exit;
  end;
end;

class function TMobjGameRules.SkipsMonster(const AI: integer): boolean;
begin
  result := (AI = Ord(MT_SKULL)) or (TInfoRoutines.mobjinfo[AI].flags and MF_COUNTKILL <> 0);
end;

class function TMobjGameRules.KeepsMapThingOff(const AI: integer; AMthing: Pmapthing_t): boolean;
begin
  result := False;
end;

class procedure TMobjGameRules.MapThingFlags(AMo: Pmobj_t; AMthing: Pmapthing_t);
begin
end;


class procedure TMobjGameRules.CountItem(AMo: Pmobj_t);
begin
  if AMo.flags and MF_COUNTITEM <> 0 then
    TTickRoutines.P_World.Totals.CountItem;
end;
//
// GAME SPAWN FUNCTIONS
//

//==============================================================================
//
// P_SpawnPuff
//
//==============================================================================
class procedure TMobjGameRules.SpawnPuff(AX, AY, AZ: fixed_t);
var
  LTh: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10);

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_PUFF));
  LTh.momz := FRACUNIT;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.P_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  // don't make punches spark on the wall
  if TMapAim.AttackRange = MELEERANGE then
    TMobjBaseRoutines.P_SetMobjState(LTh, S_PUFF3);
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

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, TInfoHeaderState.MT_GREENBLOOD);
  LTh.momz := FRACUNIT * 2;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.N_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    if (ADamage <= 12) and (ADamage >= 9) then
      TCommonStateParamActions.P_SetMobjRelativeState(LTh, 1)
    else if ADamage < 9 then
      TCommonStateParamActions.P_SetMobjRelativeState(LTh, 2);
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

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, TInfoHeaderState.MT_BLUEBLOOD);
  LTh.momz := FRACUNIT * 2;
  LTh.tics := LTh.tics - (TEngineRandomRoutines.N_Random and 3);

  if LTh.tics < 1 then
    LTh.tics := 1;

  if LTh.flags3_ex and MF3_EX_BLOODIGNOREDAMAGE = 0 then
  begin
    if (ADamage <= 12) and (ADamage >= 9) then
      TCommonStateParamActions.P_SetMobjRelativeState(LTh, 1)
    else if ADamage < 9 then
      TCommonStateParamActions.P_SetMobjRelativeState(LTh, 2);
  end;
end;


//==============================================================================
//
// P_SpawnMissile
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
  if ADest.flags and MF_SHADOW <> 0 then
    if ASource.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
      AAn := AAn + TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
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
// P_SpawnPlayerMissile
// Tries to aim at a nearby monster
//
//==============================================================================
class function TMobjGameRules.SpawnPlayerMissile(ASource: Pmobj_t; A_type: integer): Pmobj_t;
begin
  result := TMobjPlayerMissileSpawner.Spawn(ASource, A_type);
end;

class procedure TMobjGameRules.AimWithoutTarget(ASource: Pmobj_t; var AAn: angle_t; var ASlope: fixed_t);
var
  LVer: integer;
begin
  LVer := TGameRoutines.G_PlayingEngineVersion;
  if LVer > VERSION110 then
  begin
    if LVer < VERSION204 then
    begin
      if TGameDefState.zaxisshift and (not Assigned(TMapAim.LineTarget)) then
      begin
        AAn := ASource.angle;
        ASlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
      end;
    end
    else
    begin
      if not Assigned(TMapAim.LineTarget) then
      begin
        AAn := ASource.angle;
        ASlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
      end;
    end;
  end
  else
  begin
    if not Assigned(TMapAim.LineTarget) then
    begin
      AAn := ASource.angle;
      ASlope := 0;
    end;
  end;
end;

class procedure TMobjGameRules.AfterAim(ASource: Pmobj_t);
begin
end;

class procedure TMobjGameRules.AdjustMissileZ(ASource: Pmobj_t; var AZ: fixed_t);
begin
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
  // Exit if playing DelphiDoom demo from version 114 or lower
  result := TGameRoutines.G_PlayingEngineVersion <= VERSION114;
end;

class function TMobjGameRules.NukageSplashZ(const AZ: fixed_t): fixed_t;
begin
  result := AZ;
end;

class function TMobjGameRules.NukageSplashSound: integer;
begin
  result := Ord(sfx_sgloo2);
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
  result := TMobjBaseRoutines.P_DoSetMobjState(AMobj, AState, false);
end;

class function TMobjGameRules.DeathState(AMo: Pmobj_t): statenum_t;
begin
  result := statenum_t(AMo.info.deathstate);
end;

class procedure TMobjGameRules.RandomizeExplosionTics(AMo: Pmobj_t);
begin
  AMo.tics := AMo.tics - (TEngineRandomRoutines.P_Random and 3);

  if AMo.tics < 1 then
    AMo.tics := 1;
end;

class procedure TMobjGameRules.ExplosionSound(AMo: Pmobj_t);
begin
  TMobjSoundRoutines.A_DeathSound(AMo, AMo);
end;

class procedure TMobjGameRules.BeforeRemove(AMobj: Pmobj_t);
begin
  if (AMobj.flags and MF_SPECIAL <> 0) and
     (AMobj.flags and MF_DROPPED = 0) and
     (AMobj._type <> Ord(MT_INV)) and
     (AMobj._type <> Ord(MT_INS)) then
  begin
    TTickRoutines.P_World.ItemRespawn.Add(AMobj.spawnpoint, TTickState.LevelTime);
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
  result := TTickState.LevelTime - AQueuedTime < 30 * TICRATE;
end;

class procedure TMobjGameRules.SpawnItemFog(AX, AY, AZ: fixed_t; AMthing: Pmapthing_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_IFOG), AMthing);  // JVAL: Slopes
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
  ATh.tics := ATh.tics - (TEngineRandomRoutines.P_Random and 3);

  if ATh.tics < 1 then
    ATh.tics := 1;
end;

class function TMobjGameRules.HalvesMissileStepByDivision: boolean;
begin
  result := TGameRoutines.G_PlayingEngineVersion in [VERSION122..VERSION205];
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
  TMobjSoundRoutines.A_SeeSound(AMo, AMo);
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

      TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(AMo.info.spawnstate));
    end;
    result := true;
  end;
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
  result := TGameRoutines.G_PlayingEngineVersion >= VERSION205;
end;

class function TMobjGameRules.BlockedMove(AMo: Pmobj_t; APtryx, APtryy: fixed_t; var AXmove, AYmove: fixed_t): boolean;
begin
  result := false;
  // blocked move
  if Assigned(AMo.player) then
  begin
    if not TLadderRoutines.P_LadderMove(AMo) then
    begin
      TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
      // a game with the physics of its own counts the hit against the wall (Radix)
      if TPhysicsExtension.Enabled then
        TPhysicsExtension.PlayerHitWall(AMo, APtryx, APtryy);
    end;
  end
  // JVAL: 20210209 - Sliding monsters
  else if (AMo.flags3_ex and (MF3_EX_SLIDING or MF3_EX_SLIDEONWALLS) <> 0) or (AMo.flags and MF_SLIDE <> 0) and (AMo.flags and MF_MISSILE = 0) then
  begin
    TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
  end
  // a game with the physics of its own: a wall that can be shot is not a mirror, the missile
  // explodes against it and damages it (Radix)
  else if TPhysicsExtension.Enabled and (AMo.flags and MF_MISSILE <> 0) and
          TPhysicsExtension.MissileBlocked(AMo) then
  begin
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
    TPhysicsExtension.MissileExploded(AMo);
  end
  // a game with the physics of its own: the bounce on walls of Rad-X (a count of bounces, a
  // factor, a wall that can be shot is not a mirror, a missile that did not bounce); it does all
  // of it, also the explosion and the removal (result tells whether the missile has been removed)
  else if TPhysicsExtension.Enabled and (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) and
          TPhysicsExtension.WallBounce(AMo, AXmove, AYmove) then
  begin
    result := TPhysicsExtension.Removed;
  end
  // JVAL: 20211121 - New bounce on walls mechanics
  else if (TGameRoutines.G_PlayingEngineVersion >= VERSION207) and (AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0) and (Assigned(TMapCheck.BounceLine)) then
  begin
    TBouncingRoutines.P_WallBounceMobj(AMo, TMapCheck.BounceLine);
    AXmove := 0;
    AYmove := 0;
  end
  // JVAL: 20200308 - Bounce on walls
  else if AMo.flags3_ex and MF3_EX_WALLBOUNCE <> 0 then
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
    // explode a missile
    if (Assigned(TMapCheck.CeilingLine)) and
       (Assigned(TMapCheck.CeilingLine.backsector)) and
       (TMapCheck.CeilingLine.backsector.ceilingpic = TRendererSky.skyflatnum) then
    begin
      // Hack to prevent missiles exploding
      // against the sky.
      // Does not handle sky floors.
      if (TGameRoutines.G_PlayingEngineVersion < VERSION207) or (AMo.z > TMapCheck.CeilingLine.backsector.ceilingheight) then
      begin
        TMobjBaseRoutines.P_RemoveMobj(AMo);
        begin
          result := true;
          exit;
        end;
      end;
    end;
    // a game with the physics of its own looks at the line that stopped the missile before the
    // explosion, and damages it after (Radix)
    if TPhysicsExtension.Enabled then
      TPhysicsExtension.MissileBlocked(AMo);
    TMobjBaseRoutines.P_ExplodeMissile(AMo);
    if TPhysicsExtension.Enabled then
      TPhysicsExtension.MissileExploded(AMo);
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
end;

class function TMobjGameRules.FallsFree(AMo: Pmobj_t; APlayer: Pplayer_t): boolean;
begin
  result := not ((Assigned(APlayer)) and (APlayer.laddertics > 0)) and (AMo.z > AMo.floorz);
end;

class procedure TMobjGameRules.StopWalking(APlayer: Pplayer_t);
begin
  // if in a walking frame, stop moving
  if (Assigned(APlayer)) and
     (Cardinal((TDelphiRoutines.pDiff(APlayer.mo.state, @TInfoRoutines.states[0], SizeOf(TInfoRoutines.states[0]))) - Ord(S_PLAY_RUN1)) < 4) then
    TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY);
end;

class procedure TMobjGameRules.ApplyFriction(AMo: Pmobj_t; ASpecial: integer);
begin
  AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, FRICTION);
  AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, FRICTION);
end;

class procedure TMobjGameRules.ClearJustAppeared(AMobj: Pmobj_t);
begin
  AMobj.flags4_ex := AMobj.flags4_ex and not MF4_EX_JUSTAPPEARED;
end;

class procedure TMobjGameRules.BeginThink;
begin
end;

class procedure TMobjGameRules.AfterXYMovement(AMobj: Pmobj_t);
begin
end;

class procedure TMobjGameRules.StandsStill(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.ZPhase(AMobj: Pmobj_t): boolean;
var
  LOnmo: Pmobj_t;
  LPl: Pplayer_t;
begin

  if AMobj.flags_ex and MF_EX_FLOATBOB <> 0 then
  begin
    AMobj.z := AMobj.floorz + FloatBobOffsets[AMobj.bob];
    AMobj.bob := (AMobj.bob + 1) and FLOATBOBMASK;
  end
  else if (AMobj.z <> AMobj.floorz) or (AMobj.momz <> 0) then
  begin
    if ((Assigned(AMobj.player)) and (TGameRoutines.G_PlayingEngineVersion >= VERSION207)) or (AMobj.flags2_ex and MF2_EX_PASSMOBJ <> 0) then
    begin
      LOnmo := TMapBaseRoutines.P_CheckOnmobj(AMobj);
      if not Assigned(LOnmo) then
      begin
        TMobjBaseRoutines.P_ZMovement(AMobj);
        AMobj.flags2_ex := AMobj.flags2_ex and not MF2_EX_ONMOBJ;
      end
      else
      begin
        LPl := AMobj.player;
        if (Assigned(LPl)) and (AMobj.momz < 0) then
        begin
          AMobj.flags2_ex := AMobj.flags2_ex or MF2_EX_ONMOBJ;
          AMobj.momz := 0;
        end;
        if (Assigned(LPl)) and (Assigned(LOnmo.player)) then
        begin
          AMobj.momx := LOnmo.momx;
          AMobj.momy := LOnmo.momy;
          if LOnmo.z < LOnmo.floorz then
          begin
            AMobj.z := AMobj.z + LOnmo.floorz - LOnmo.z;
            if Assigned(LOnmo.player) then
            begin
              Pplayer_t(LOnmo.player).viewheight := Pplayer_t(LOnmo.player).viewheight - (LOnmo.floorz - LOnmo.z);
              Pplayer_t(LOnmo.player).deltaviewheight := (PVIEWHEIGHT - Pplayer_t(LOnmo.player).viewheight) div 8;
            end;
            LOnmo.z := LOnmo.floorz;
          end;
        end
        else if (Assigned(LPl)) and (TGameRoutines.G_PlayingEngineVersion >= VERSION207) then
        begin
          if LOnmo.z + LOnmo.height - AMobj.z <= 24 * FRACUNIT then
          begin
            LPl.viewheight := LPl.viewheight - LOnmo.z + LOnmo.height - AMobj.z;
            LPl.deltaviewheight := TDelphiRoutines._SHR3(PVIEWHEIGHT - LPl.viewheight);
            AMobj.z := LOnmo.z + LOnmo.height;
            AMobj.flags2_ex := AMobj.flags2_ex or MF2_EX_ONMOBJ;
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

    TSpecRoutines.P_MobjInSpecialSector(AMobj);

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

class function TMobjGameRules.RespawnTime: integer;
begin
  result := 12 * TICRATE;
end;

class procedure TMobjGameRules.InitGameFields(AMobj: Pmobj_t; AInfo: Pmobjinfo_t);
begin
  AMobj.flags2_ex := AInfo.flags2_ex;
// JVAL: Set MF4_EX_JUSTAPPEARED flag
  AMobj.flags4_ex := AInfo.flags4_ex or MF4_EX_JUSTAPPEARED;
end;

class procedure TMobjGameRules.InitBob(AMobj: Pmobj_t);
begin
  if AMobj.flags_ex and MF_EX_FLOATBOB <> 0 then
    AMobj.bob := TEngineRandomRoutines.N_Random and FLOATBOBMASK;
end;

class function TMobjGameRules.HasReactionTime: boolean;
begin
  result := TGameSession.GameSkill <> sk_nightmare;
end;

class procedure TMobjGameRules.InitStateMemory(AMobj: Pmobj_t; ASt: Pstate_t);
begin
  AMobj.prevstate := ASt;
  AMobj.validcount := TRendererMain.validcount;
  AMobj.touching_sectorlist := nil; // NULL head of sector list // phares 3/13/98
end;

class procedure TMobjGameRules.SpawnedOnFloor(AMobj: Pmobj_t);
begin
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
  if (AMobj.flags2_ex and MF2_EX_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = AMobj.floorz) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

class procedure TMobjGameRules.FootClipOnFloor(AMobj: Pmobj_t; ASec: Psector_t);
begin
  if (AMobj.flags2_ex and MF2_EX_FLOORCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = ASec.floorheight) then
    AMobj.floorclip := FOOTCLIPSIZE
  else
    AMobj.floorclip := 0;
end;

end.
