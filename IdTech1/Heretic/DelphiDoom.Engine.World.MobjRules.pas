{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for the map objects (p_mobj)      }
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
  ///   What Heretic does differently in the code of the map objects of p_mobj. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every thing at
  ///   every tic
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Heretic\p_mobj.pas, moved as they were: the methods keep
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
      CyclesStatesWhileNoTics = True;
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
    class var
      PuffType: mobjtype_t;
      MissileMobj: Pmobj_t;
  public
    //==============================================================================
    //
    // P_BlasterMobjThinker
    //
    //==============================================================================
    /// <summary>
    ///   Thinker for Dragon Claw blaster missiles: moves the missile in eight sub-steps per tic so it cannot skip
    ///   through thin targets.
    /// </summary>
    class procedure P_BlasterMobjThinker(AMobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_SpawnMissileAngle
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a missile of the given type from the source at a fixed angle and vertical momentum, choosing the spawn
    ///   height per missile type.
    /// </summary>
    class function P_SpawnMissileAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t; AMomz: fixed_t): Pmobj_t; static;

    //==============================================================================
    //
    // P_BloodSplatter
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood splatter thing at the position with random horizontal momentum, tinted with the originator's
    ///   blood color.
    /// </summary>
    class procedure P_BloodSplatter(AX, AY, AZ: fixed_t; AOriginator: Pmobj_t); static;

    //==============================================================================
    //
    // P_RipperBlood
    //
    //==============================================================================
    /// <summary>
    ///   Spawns a blood particle near a ripper projectile with a random offset, carrying half of the projectile's
    ///   momentum.
    /// </summary>
    class procedure P_RipperBlood(AMo: Pmobj_t); static;

    //==============================================================================
    //
    // P_SPMAngle
    //
    //==============================================================================
    /// <summary>
    ///   Fires a player missile at the angle, using autoaim: tries the angle, then 45 degrees to each side, and returns
    ///   the spawned missile.
    /// </summary>
    class function P_SPMAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t): Pmobj_t; static;
  end;


implementation

uses
  d_delphi,
  c_cmds,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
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
  p_maputl,
  p_mobjlist,
  p_tick,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_setup,
  p_common,
  p_ambient,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_3dfloors, // JVAL: 3d floors
  p_slopes, // JVAL: Slopes
  po_man,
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
  info,
  info_rnd,
  info_common,
  doomstat,
  p_mobj,
  DelphiDoom.Engine.World.Respawner,
  DelphiDoom.Engine.World.MissileSpawner,
  DelphiDoom.Engine.World.PlayerSpawner,
  DelphiDoom.Engine.World.MapThingSpawner;

//----------------------------------------------------------------------------
//
// FUNC P_SetMobjStateNF
//
// Same as P_SetMobjState, but does not call the state function.
//
//----------------------------------------------------------------------------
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


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMobjLocalRoutines = class sealed
  public
    class procedure P_FloorBounceMissile(AMo: Pmobj_t); static;
  end;

//----------------------------------------------------------------------------
//
// PROC P_FloorBounceMissile
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TMobjLocalRoutines.P_FloorBounceMissile(AMo: Pmobj_t);
begin
  AMo.momz := -AMo.momz;
  TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(TInfoRoutines.mobjinfo[AMo._type].deathstate));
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
  LLadderticks: integer;
  LPlayer: Pplayer_t;
begin
  LLadderticks := 0;
  LPlayer := Pplayer_t(AMo.player);
  if Assigned(LPlayer) then
    if LPlayer.laddertics > 0 then
    begin
      Dec(LPlayer.laddertics);
      LLadderticks := LPlayer.laddertics;
      if LLadderticks = 0 then
        AMo.momz := 0;
    end;

  // check for smooth step up
  if (Assigned(LPlayer)) and (AMo.z < AMo.floorz) and (LLadderticks = 0) then
  begin
    LPlayer.viewheight := LPlayer.viewheight - (AMo.floorz - AMo.z);
    LPlayer.deltaviewheight :=
      TDelphiRoutines._SHR((PVIEWHEIGHT - LPlayer.crouchheight - LPlayer.viewheight), 3);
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
  LPlayer: Pplayer_t;
begin
  LPlayer := Pplayer_t(AMo.player);
  if (AMo.flags and MF_FLOAT <> 0) and (Assigned(AMo.target)) then
  begin
    // float down towards target if too close
    if (AMo.flags and MF_SKULLFLY = 0) and
       (AMo.flags and MF_INFLOAT = 0) then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(AMo.x - AMo.target.x, AMo.y - AMo.target.y);

      LDelta := (AMo.target.z + TDelphiRoutines._SHR1(AMo.height)) - AMo.z; // JVAL is it right ???

      if (LDelta < 0) and (LDist < -(LDelta * 3)) then
        AMo.z := AMo.z - TCommonMovementActions.P_FloatSpeed(AMo)
      else if (LDelta > 0) and (LDist < (LDelta * 3)) then
        AMo.z := AMo.z + TCommonMovementActions.P_FloatSpeed(AMo);
    end;
  end;

  if (Assigned(LPlayer)) and (AMo.flags2 and MF2_FLY <> 0) and (AMo.z > AMo.floorz) and (TTickState.LevelTime and 2 <> 0) then
    AMo.z := AMo.z + TEngineTableRoutines.finesine[(FINEANGLES div 20 * TTickState.LevelTime div 4) and FINEMASK];
end;

//==============================================================================
//
// P_ZMovement: the thing is at or under the floor; false when the routine is over
//
//==============================================================================
class function TMobjGameRules.ZHitFloor(AMo: Pmobj_t): boolean;
var
  LOldz: fixed_t;
  LPlayer: Pplayer_t;
begin
  result := false;
  LPlayer := Pplayer_t(AMo.player);
    // hit the floor
    if AMo.flags and MF_MISSILE <> 0 then
    begin
      AMo.z := AMo.floorz;
      if (AMo.flags2 and MF2_FLOORBOUNCE <> 0) or (AMo.flags3_ex and MF3_EX_FLOORBOUNCE <> 0) then
      begin
        TMobjLocalRoutines.P_FloorBounceMissile(AMo);
        exit;
      end
      else if AMo._type = Ord(MT_MNTRFX2) then
      begin // Minotaur floor fire can go up steps
        exit;
      end
      else
      begin
        TMobjBaseRoutines.P_ExplodeMissile(AMo);
        exit;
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
      if (Assigned(LPlayer)) and (AMo.momz < - TGravityRoutines.P_GetMobjGravity(AMo) * 8) and (AMo.flags2 and MF2_FLY = 0) then // squat down
      begin
        LPlayer.deltaviewheight := AMo.momz div 8;
        TSoundRoutines.S_StartSound(AMo, Ord(sfx_plroof));
        LPlayer.centering := true; // JVAL: check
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

    // Note (id):
    //  somebody left this after the setting momz to 0,
    //  kinda useless there.
    if AMo.flags and MF_SKULLFLY <> 0 then
    begin
      // the skull slammed into something
      AMo.momz := -AMo.momz;
    end;

    if (AMo.info.crashstate <> 0) and (AMo.flags and MF_CORPSE <> 0) then
    begin
      TMobjBaseRoutines.P_SetMobjState(AMo, statenum_t(AMo.info.crashstate));
      exit;
    end;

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
          TSoundRoutines.S_StartSound(AMo, Ord(sfx_plroof));
          LPlayer.nextoof := TTickState.LevelTime + 4 * TICRATE;
        end;
      end;
      AMo.momz := 0;
    end;
    AMo.z := AMo.floorz;

    if (AMo.flags and MF_MISSILE <> 0) and (AMo.flags and MF_NOCLIP = 0) then
    begin
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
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
  if (AMo.flags2 and MF2_LOGRAV <> 0) or (AMo.flags_ex and MF_EX_LOWGRAVITY <> 0) then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 8) * 2
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 8;
  end
  else if AMo.flags2_ex and MF2_EX_MEDIUMGRAVITY <> 0 then
  begin
    if AMo.momz = 0 then
      AMo.momz := -(TGravityRoutines.P_GetMobjGravity(AMo) div 8) * 4
    else
      AMo.momz := AMo.momz - TGravityRoutines.P_GetMobjGravity(AMo) div 4;
  end
  else if AMo.flags and MF_NOGRAVITY = 0 then
  begin
    LGrav := TGravityRoutines.P_GetMobjGravity(AMo);
    // JVAL
    // Low gravity cheat
    if Assigned(LPlayer) then
      if LPlayer.cheats and CF_LOWGRAVITY <> 0 then
        LGrav := LGrav div 2;

    if AMo.momz = 0 then
      AMo.momz := - LGrav * 2
    else
      AMo.momz := AMo.momz - LGrav;

  end;
end;

//==============================================================================
//
// P_ZMovement: the height of the ceiling a thing hits
//
//==============================================================================
class function TMobjGameRules.CeilingLimit(AMo: Pmobj_t): fixed_t;
begin
  result := AMo.ceilingz + TMapBaseRoutines.P_SectorJumpOverhead(Psubsector_t(AMo.subsector).sector, AMo.player);
end;

//==============================================================================
//
// P_ZMovement: the thing hit the ceiling
//
//==============================================================================
class procedure TMobjGameRules.ZHitCeiling(AMo: Pmobj_t; ACeilz: fixed_t);
begin
    // hit the ceiling
    if AMo.momz > 0 then
    begin
      if AMo.flags3_ex and MF3_EX_CEILINGBOUNCE <> 0 then
        AMo.momz := -AMo.momz div 2
      else
        AMo.momz := 0;
    end;

    AMo.z := ACeilz - AMo.height;

    if AMo.flags and MF_SKULLFLY <> 0 then
      AMo.momz := -AMo.momz; // the skull slammed into something

//    if (mo.flags and MF_MISSILE <> 0) and (mo.flags and MF_NOCLIP = 0) then
    if AMo.flags and MF_MISSILE <> 0 then
    begin
      if Psubsector_t(AMo.subsector).sector.ceilingpic = TRendererSky.skyflatnum then
      begin
        if AMo._type = Ord(MT_BLOODYSKULL) then
        begin
          AMo.momx := 0;
          AMo.momy := 0;
          AMo.momz := -FRACUNIT;
        end
        else
          TMobjBaseRoutines.P_RemoveMobj(AMo);
        exit;
      end;
      TMobjBaseRoutines.P_ExplodeMissile(AMo);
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
  result := TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, AMobj.z, Ord(MT_TFOG));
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
  else if AMobj.flags2 and MF2_SPAWNFLOAT <> 0 then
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
// PROC P_BlasterMobjThinker
//
// Thinker for the ultra-fast blaster PL2 ripper-spawning missile.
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
begin
  // Handle movement
  if (AMobj.momx <> 0) or (AMobj.momy <> 0) or
     (AMobj.z <> AMobj.floorz) or (AMobj.momz <> 0) then
  begin
    LXfrac := AMobj.momx div 8;
    LYfrac := AMobj.momy div 8;
    LZfrac := AMobj.momz div 8;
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
      if LChangexy and (TEngineRandomRoutines.P_Random < 64) then
      begin
        LZ := AMobj.z - 8 * FRACUNIT;
        if LZ < AMobj.floorz then
        begin
          LZ := AMobj.floorz;
        end;
        TMobjBaseRoutines.P_SpawnMobj(AMobj.x, AMobj.y, LZ, Ord(MT_BLASTERSMOKE));
      end;
    end;
  end;
  // Advance the state
  if AMobj.tics <> -1 then
  begin
    dec(AMobj.tics);
    while AMobj.tics = 0 do
    begin
      if not TMobjBaseRoutines.P_SetMobjState(AMobj, statenum_t(AMobj.state.nextstate)) then
      begin // mobj was removed
        exit;
      end;
    end;
  end;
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
    for LI := 0 to Ord(NUMKEYCARDS) - 1 do
      AP.keys[LI] := true;

  if APlnum = TGameSession.ConsolePlayer then
  begin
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
end;

class function TMobjGameRules.IgnoresMapThing(AMthing: Pmapthing_t): boolean;
begin
  result := False;
end;

class function TMobjGameRules.SpawnStartSpot(AMthing: Pmapthing_t; AUthing: Pextrathing_t; var ASpawned: Pmobj_t): boolean;
begin
  result := False;

  // check for players specially
  if AMthing._type <= 4 then
  begin
    // save spots for respawning in network games
    TSetupBaseRoutines.playerstarts[AMthing._type - 1] := AMthing^;
    if TGameSession.DeathMatch = 0 then
      ASpawned := TMobjBaseRoutines.P_SpawnPlayer(AMthing, AUthing);
    result := True;
    exit;
  end;

  // Ambient sound sequences
  if (AMthing._type >= 1200) and (AMthing._type < 1300) then
  begin
    TAmbientSoundRoutines.P_AddAmbientSfx(AMthing._type - 1200);
    result := True;
    exit;
  end;

  // Check for boss spots
  if AMthing._type = 56 then // Monster_BossSpot
  begin
    THereticMonsterActions.P_AddBossSpot(AMthing.x * FRACUNIT, AMthing.y * FRACUNIT,  ANG1 * AMthing.angle);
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
  case AI of
  // Special stuff
    Ord(MT_WSKULLROD),
    Ord(MT_WPHOENIXROD),
    Ord(MT_AMSKRDWIMPY),
    Ord(MT_AMSKRDHEFTY),
    Ord(MT_AMPHRDWIMPY),
    Ord(MT_AMPHRDHEFTY),
    Ord(MT_AMMACEWIMPY),
    Ord(MT_AMMACEHEFTY),
    Ord(MT_ARTISUPERHEAL),
    Ord(MT_ARTITELEPORT),
    Ord(MT_ITEMSHIELD2):
      begin
        if TGameStatState.gamemode = shareware then // Don't place on map in shareware version
          result := True;
      end;

    Ord(MT_WMACE):
      begin
        if TGameStatState.gamemode <> shareware then // Put in the mace spot list
          THereticWeaponActions.P_AddMaceSpot(AMthing);
        result := True;
      end;
  end;
end;

class procedure TMobjGameRules.MapThingFlags(AMo: Pmobj_t; AMthing: Pmapthing_t);
begin
end;


class procedure TMobjGameRules.CountItem(AMo: Pmobj_t);
begin
  if AMo.flags and MF_COUNTITEM <> 0 then
    TTickRoutines.P_World.Totals.CountItem;
end;
//==============================================================================
//
// GAME SPAWN FUNCTIONS
//
// P_SpawnPuff
//
//==============================================================================
class procedure TMobjGameRules.SpawnPuff(AX, AY, AZ: fixed_t);
var
  LPuff: Pmobj_t;
begin
  AZ := AZ + TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 10);

  LPuff := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(TMobjRoutines.PuffType));
  if LPuff.info.attacksound <> 0 then
    TSoundRoutines.S_StartSound(LPuff, LPuff.info.attacksound);

  case TMobjRoutines.PuffType of
    MT_BEAKPUFF,
    MT_STAFFPUFF:
      LPuff.momz := FRACUNIT;
    MT_GAUNTLETPUFF1,
    MT_GAUNTLETPUFF2:
      LPuff.momz := 52428;
  end;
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
  LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 512;
  LMo.momz := FRACUNIT * 2;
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
  LX := AMo.x + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LY := AMo.y + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LZ := AMo.z + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $1000;
  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_BLOOD));
  LTh.flags := LTh.flags or MF_NOGRAVITY;
  LTh.momx := AMo.momx div 2;
  LTh.momy := AMo.momy div 2;
  LTh.tics := LTh.tics + TEngineRandomRoutines.P_Random and 3;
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
var
  LZ: fixed_t;
begin
  if ASource.info.missileheight = 0 then
  begin
    case A_type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        LZ := ASource.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        LZ := ONFLOORZ;
      Ord(MT_SRCRFX1): // Sorcerer Demon fireball
        LZ := ASource.z + 48 * FRACUNIT;
      Ord(MT_KNIGHTAXE), // Knight normal axe
      Ord(MT_REDAXE): // Knight red power axe
        LZ := ASource.z + 36 * FRACUNIT;
      else
        LZ := ASource.z + 32 * FRACUNIT;
    end;
  end
  else if ASource.info.missileheight < FRACUNIT div 2 then
    LZ := ASource.z + ASource.info.missileheight * FRACUNIT
  else
    LZ := ASource.z + ASource.info.missileheight;

  if ASource.flags2 and MF2_FEETARECLIPPED <> 0 then
    LZ := LZ - FOOTCLIPSIZE;

  result := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, LZ, A_type);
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
// FUNC P_SpawnMissileAngle
//
// Returns NULL if the missile exploded immediately, otherwise returns
// a mobj_t pointer to the missile.
//
//==============================================================================
class function TMobjRoutines.P_SpawnMissileAngle(ASource: Pmobj_t; A_type: integer; AAngle: angle_t; AMomz: fixed_t): Pmobj_t;
var
  LTh: Pmobj_t;
  LZ: fixed_t;
begin
  if ASource.info.missileheight = 0 then
  begin
    case A_type of
      Ord(MT_MNTRFX1): // Minotaur swing attack missile
        LZ := ASource.z + 40 * FRACUNIT;
      Ord(MT_MNTRFX2): // Minotaur floor fire missile
        LZ := ONFLOORZ;
      Ord(MT_SRCRFX1): // Sorcerer Demon fireball
        LZ := ASource.z + 48 * FRACUNIT;
      Ord(MT_KNIGHTAXE), // Knight normal axe
      Ord(MT_REDAXE): // Knight red power axe
        LZ := ASource.z + 36 * FRACUNIT;
      else
        LZ := ASource.z + 32 * FRACUNIT;
    end;
  end
  else if ASource.info.missileheight < FRACUNIT div 2 then
    LZ := ASource.z + ASource.info.missileheight * FRACUNIT
  else
    LZ := ASource.z + ASource.info.missileheight;

  if ASource.flags2 and MF2_FEETARECLIPPED <> 0 then
    LZ := LZ - FOOTCLIPSIZE;

  LTh := TMobjBaseRoutines.P_SpawnMobj(ASource.x, ASource.y, LZ, A_type);
  if LTh.info.seesound <> 0 then
  begin
    if LTh.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
      TCommonSoundActions.P_RandomSound(LTh, LTh.info.seesound)
    else
      TSoundRoutines.S_StartSound(LTh, LTh.info.seesound);
  end;

  LTh.target := ASource;  // where it came from
  LTh.angle := AAngle;
  AAngle := AAngle shr ANGLETOFINESHIFT;
  LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[AAngle]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[AAngle]);
  LTh.momz := AMomz;
  if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
    result := LTh
  else
    result := nil;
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
  // Also z axis shift calculation
  if TGameDefState.zaxisshift then
    LZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173
  else
    LZ := ASource.z + 4 * 8 * FRACUNIT;

  if ASource.flags2 and MF2_FEETARECLIPPED <> 0 then
    LZ := LZ - FOOTCLIPSIZE;

  TMobjRoutines.MissileMobj := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, A_type);

  if Assigned(TMobjRoutines.MissileMobj) then
  begin
    if TMobjRoutines.MissileMobj.info.seesound <> 0 then
    begin
      if TMobjRoutines.MissileMobj.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
        TCommonSoundActions.P_RandomSound(TMobjRoutines.MissileMobj, TMobjRoutines.MissileMobj.info.seesound)
      else
        TSoundRoutines.S_StartSound(TMobjRoutines.MissileMobj, TMobjRoutines.MissileMobj.info.seesound);
    end;

    TMobjRoutines.MissileMobj.target := ASource;
    TMobjRoutines.MissileMobj.angle := LAn;
    TMobjRoutines.MissileMobj.momx := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finecosine[
{$IFDEF FPC}TDelphiRoutines._SHRW(LAn, ANGLETOFINESHIFT)
{$ELSE}LAn shr ANGLETOFINESHIFT
{$ENDIF}]);
    TMobjRoutines.MissileMobj.momy := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, TEngineTableRoutines.finesine[
{$IFDEF FPC}TDelphiRoutines._SHRW(LAn, ANGLETOFINESHIFT)
{$ELSE}LAn shr ANGLETOFINESHIFT
{$ENDIF}]);
    TMobjRoutines.MissileMobj.momz := TEngineFixedRoutines.FixedMul(TMobjRoutines.MissileMobj.info.speed, LSlope);

    if TMobjRoutines.MissileMobj._type = Ord(MT_BLASTERFX1) then
    begin // Ultra-fast ripper spawning missile
      TMobjRoutines.MissileMobj.x := TMobjRoutines.MissileMobj.x + (TMobjRoutines.MissileMobj.momx div 8);
      TMobjRoutines.MissileMobj.y := TMobjRoutines.MissileMobj.y + (TMobjRoutines.MissileMobj.momy div 8);
      TMobjRoutines.MissileMobj.z := TMobjRoutines.MissileMobj.z + (TMobjRoutines.MissileMobj.momz div 8);
    end
    else
    begin // Normal missile
      TMobjRoutines.MissileMobj.x := TMobjRoutines.MissileMobj.x + (TMobjRoutines.MissileMobj.momx div 2);
      TMobjRoutines.MissileMobj.y := TMobjRoutines.MissileMobj.y + (TMobjRoutines.MissileMobj.momy div 2);
      TMobjRoutines.MissileMobj.z := TMobjRoutines.MissileMobj.z + (TMobjRoutines.MissileMobj.momz div 2);
    end;
    if not TMapBaseRoutines.P_TryMove(TMobjRoutines.MissileMobj, TMobjRoutines.MissileMobj.x, TMobjRoutines.MissileMobj.y) then
    begin // Exploded immediately
      TMobjBaseRoutines.P_ExplodeMissile(TMobjRoutines.MissileMobj);
      result := nil;
      exit;
    end;
    result := TMobjRoutines.MissileMobj;
  end
  else
    result := nil;
end;


//==============================================================================
//
// FUNC P_HitFloor
//
//==============================================================================
class function TMobjGameRules.HitFloor(AThing: Pmobj_t): integer;
var
  LMo: Pmobj_t;
  LSec: Psector_t;
  LZ: fixed_t; // JVAL: 3d Floors
  LSs: Psubsector_t;
begin
  // don't splash if has MF2_EX_NOHITFLOOR flag
  if AThing.flags2_ex and MF2_EX_NOHITFLOOR <> 0 then
  begin
    result := FLOOR_SOLID;
    exit;
  end;

  LSs := AThing.subsector;
  LSec := LSs.sector;

  if AThing.floorz <> LSec.floorheight then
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

  // JVAL: 3d Floors
  if TGameRoutines.G_PlayingEngineVersion >= VERSION115 then
    LZ := AThing.floorz
  else
    LZ := ONFLOORZ;

  case TMobjBaseRoutines.P_GetThingFloorType(AThing) of
    FLOOR_WATER:
      begin
        TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_SPLASHBASE));
        LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_SPLASH));
        LMo.target := AThing;
        LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
        LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
        LMo.momz := 2 * FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
        TSoundRoutines.S_StartSound(LMo, Ord(sfx_gloop));
        result := FLOOR_WATER;
        exit;
      end;
    FLOOR_LAVA:
      begin
        TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_LAVASPLASH));
        LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_LAVASMOKE));
        LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 128);
        TSoundRoutines.S_StartSound(LMo, Ord(sfx_burn));
        result := FLOOR_LAVA;
        exit;
      end;
    FLOOR_SLUDGE:
      begin
        TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_SLUDGESPLASH));
        LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, LZ, Ord(MT_SLUDGECHUNK));
        LMo.target := AThing;
        LMo.momx := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
        LMo.momy := (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 256;
        LMo.momz := FRACUNIT + (TEngineRandomRoutines.P_Random * 256);
        result := FLOOR_SLUDGE;
        exit;
      end;
  end;
  result := FLOOR_SOLID;
end;


//==============================================================================
//
// PROC P_SPMAngle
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
    LAn := LAn + (1 shl 26);
    LSlope := TMapBaseRoutines.P_AimLineAttack (ASource, LAn, 16 * 64 * FRACUNIT);
    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - (2 shl 26);
      LSlope := TMapBaseRoutines.P_AimLineAttack (ASource, LAn, 16 * 64 * FRACUNIT);
    end;
    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := AAngle;
      LSlope := (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
    end
  end;
  LX := ASource.x;
  LY := ASource.y;
  LZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173;
  if ASource.flags2 and MF2_FEETARECLIPPED <> 0 then
    LZ := LZ - FOOTCLIPSIZE;

  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, A_type);
  if LTh.info.seesound <> 0 then
    TSoundRoutines.S_StartSound(LTh, LTh.info.seesound);

  LTh.target := ASource;
  LTh.angle := LAn;
  LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn shr ANGLETOFINESHIFT]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn shr ANGLETOFINESHIFT]);
  LTh.momz := TEngineFixedRoutines.FixedMul(LTh.info.speed, LSlope);
  if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
    result := LTh
  else
    result := nil;
end;


{ TMobjGameRules }

class procedure TMobjGameRules.KeepPreviousState(AMobj: Pmobj_t);
begin
  AMobj.prevstate := AMobj.state;
end;

class function TMobjGameRules.DeathState(AMo: Pmobj_t): statenum_t;
begin
  result := statenum_t(TInfoRoutines.mobjinfo[Ord(AMo._type)].deathstate);
end;

class procedure TMobjGameRules.RandomizeExplosionTics(AMo: Pmobj_t);
begin
  AMo.tics := AMo.tics - (TEngineRandomRoutines.P_Random and 3);

  if AMo.tics < 1 then
    AMo.tics := 1;
end;

class procedure TMobjGameRules.ExplosionSound(AMo: Pmobj_t);
begin
  if AMo.info.deathsound <> 0 then
  begin
    if AMo.flags_ex and MF_EX_RANDOMDEATHSOUND <> 0 then
      TCommonSoundActions.P_RandomSound(AMo, AMo.info.deathsound)
    else
      TSoundRoutines.S_StartSound(AMo, AMo.info.deathsound);
  end;
end;

class procedure TMobjGameRules.BeforeRemove(AMobj: Pmobj_t);
begin
  if ((AMobj.flags and MF_SPECIAL) <> 0) and
     ((AMobj.flags and MF_DROPPED) = 0) then
  begin
    TTickRoutines.P_World.ItemRespawn.Add(AMobj.spawnpoint, TTickState.LevelTime);
  end;
end;

class procedure TMobjGameRules.ReleaseSectorList;
begin
end;

class function TMobjGameRules.ItemRespawnWaits(const AQueuedTime: integer): boolean;
begin
  result := TTickState.LevelTime - AQueuedTime < 30 * TICRATE;
end;

class procedure TMobjGameRules.SpawnItemFog(AX, AY, AZ: fixed_t; AMthing: Pmapthing_t);
var
  LMo: Pmobj_t;
begin
  LMo := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_TFOG), AMthing);
  // initiate teleport sound
  TSoundRoutines.S_StartSound(LMo, Ord(sfx_telept));
end;

class function TMobjGameRules.SpawnHeightOfType(const AI: integer): fixed_t;
begin
  if TInfoRoutines.mobjinfo[AI].flags and MF_SPAWNCEILING <> 0 then
    result := ONCEILINGZ
  else if TInfoRoutines.mobjinfo[AI].flags_ex and MF_EX_SPAWNFLOAT <> 0 then
    result := ONFLOATZ
  else if TInfoRoutines.mobjinfo[AI].flags2 and MF2_SPAWNFLOAT <> 0 then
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
  if AMo.info.seesound <> 0 then
  begin
    if AMo.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
      TCommonSoundActions.P_RandomSound(AMo, AMo.info.seesound)
    else
      TSoundRoutines.S_StartSound(AMo, AMo.info.seesound);
  end;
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
begin
  result := false;
  // blocked move
  if Assigned(AMo.player) then
  begin
    if not TLadderRoutines.P_LadderMove(AMo) then
      TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
  end
  // JVAL: 20210209 - Sliding monsters
  else if (AMo.flags3_ex and MF3_EX_SLIDING <> 0) or (AMo.flags and MF_SLIDEONWALLS <> 0) or (AMo.flags2 and MF2_SLIDE <> 0) and (AMo.flags and MF_MISSILE = 0) then
  begin
    TMapBaseRoutines.P_SlideMove(AMo); // try to slide along it
  end
  // JVAL: 20211121 - New bounch on walls mechanics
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
      if AMo._type = Ord(MT_BLOODYSKULL) then
      begin
        AMo.momx := 0;
        AMo.momy := 0;
        AMo.momz := -FRACUNIT;
      end
      else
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
end;

class function TMobjGameRules.FallsFree(AMo: Pmobj_t; APlayer: Pplayer_t): boolean;
begin
  result := not ((Assigned(APlayer)) and (APlayer.laddertics > 0)) and (AMo.z > AMo.floorz);
end;

class procedure TMobjGameRules.StopWalking(APlayer: Pplayer_t);
begin
  // if in a walking frame, stop moving
  if Assigned(APlayer) then
  begin
    if APlayer.chickenTics <> 0 then
    begin
      if (Cardinal((TDelphiRoutines.pDiff(APlayer.mo.state, @TInfoRoutines.states[0], SizeOf(TInfoRoutines.states[0]))) - Ord(S_CHICPLAY_RUN1)) < 4) then
        TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_CHICPLAY);
    end
    else
    begin
      if (Cardinal((TDelphiRoutines.pDiff(APlayer.mo.state, @TInfoRoutines.states[0], SizeOf(TInfoRoutines.states[0]))) - Ord(S_PLAY_RUN1)) < 4) then
        TMobjBaseRoutines.P_SetMobjState(APlayer.mo, S_PLAY);
    end;
  end;
end;

class procedure TMobjGameRules.ApplyFriction(AMo: Pmobj_t; ASpecial: integer);
begin
  if (AMo.flags2 and MF2_FLY <> 0) and (AMo.z > AMo.floorz) and
     (AMo.flags2 and MF2_ONMOBJ = 0) then
  begin
    AMo.momx := TEngineFixedRoutines.FixedMul(AMo.momx, FRICTION_FLY);
    AMo.momy := TEngineFixedRoutines.FixedMul(AMo.momy, FRICTION_FLY);
  end
  else if ASpecial = 15 then // Friction_Low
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

  if (AMobj.flags2 and MF2_FLOATBOB <> 0) or (AMobj.flags_ex and MF_EX_FLOATBOB <> 0) then
  begin
    AMobj.z := AMobj.floorz + FloatBobOffsets[AMobj.bob];
    AMobj.bob := (AMobj.bob + 1) and FLOATBOBMASK;
  end
  else if (AMobj.z <> AMobj.floorz) or (AMobj.momz <> 0) then
  begin
    if ((Assigned(AMobj.player)) and (TGameRoutines.G_PlayingEngineVersion >= VERSION207)) or (AMobj.flags2 and MF2_PASSMOBJ <> 0) then
    begin
      LOnmo := TMapBaseRoutines.P_CheckOnmobj(AMobj);
      if not Assigned(LOnmo) then
      begin
        TMobjBaseRoutines.P_ZMovement(AMobj);
        AMobj.flags2_ex := AMobj.flags2_ex and not MF2_ONMOBJ;
      end
      else
      begin
        LPl := AMobj.player;
        if (Assigned(LPl)) and (AMobj.momz < 0) then
        begin
          AMobj.flags2 := AMobj.flags2 or MF2_ONMOBJ;
          AMobj.momz := 0;
        end;
        if (Assigned(LPl)) and ((Assigned(LOnmo.player)) or (LOnmo._type = Ord(MT_POD))) then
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
            AMobj.flags2_ex := AMobj.flags2 or MF2_ONMOBJ;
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

class function TMobjGameRules.RespawnTime: integer;
begin
  result := 12 * TICRATE;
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
  if (AMobj.flags2 and MF2_FLOATBOB <> 0) or (AMobj.flags_ex and MF_EX_FLOATBOB <> 0) then
    AMobj.bob := TEngineRandomRoutines.P_Random and FLOATBOBMASK;
end;

class function TMobjGameRules.HasReactionTime: boolean;
begin
  result := TGameSession.GameSkill <> sk_nightmare;
end;

class procedure TMobjGameRules.InitStateMemory(AMobj: Pmobj_t; ASt: Pstate_t);
begin
  AMobj.prevstate := ASt;
end;

class procedure TMobjGameRules.SpawnedOnFloor(AMobj: Pmobj_t);
begin
end;

class function TMobjGameRules.RandomFloatHeight(ASpace: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ASpace, TEngineRandomRoutines.P_Random * 256);
end;

class function TMobjGameRules.SpawnZIsHeight(AMobj: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMobjGameRules.FootClipOnMidOrSlope(AMobj: Pmobj_t);
begin
  if (AMobj.flags2_ex and MF2_FOOTCLIP <> 0) and
     (TMobjBaseRoutines.P_GetThingFloorType(AMobj) > FLOOR_SOLID) and
     (AMobj.z = AMobj.floorz) then
    AMobj.flags2 := AMobj.flags2 or MF2_FEETARECLIPPED
  else
    AMobj.flags2 := AMobj.flags2 and not MF2_FEETARECLIPPED;
end;

class procedure TMobjGameRules.FootClipOnFloor(AMobj: Pmobj_t; ASec: Psector_t);
begin
  if (AMobj.flags2 and MF2_FOOTCLIP <> 0) and (TMobjBaseRoutines.P_GetThingFloorType(AMobj) <> FLOOR_SOLID) and
     (AMobj.floorz = ASec.floorheight) then
    AMobj.flags2 := AMobj.flags2 or MF2_FEETARECLIPPED
  else
    AMobj.flags2 := AMobj.flags2 and not MF2_FEETARECLIPPED;
end;

end.
