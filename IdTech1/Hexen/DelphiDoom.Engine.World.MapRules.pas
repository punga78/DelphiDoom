{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Hexen for movement and collisions         }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.MapRules;

{$I Doom32.inc}

interface

// The same units, in the same order, as the old p_map.pas of the game: a name that two units
// declare is found where it was found before
uses
  DelphiDoom.MathCore.Types,
  m_rnd,
  i_system,
  doomdef,
  p_local,
  p_mobj_h,
  s_sound,
  m_fixed,
  tables,
  d_player,
  r_defs,
// Data.
  sounddata;

type
  /// <summary>
  ///   What Hexen does differently in the movement and collision code of p_map. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every moving thing
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Hexen\p_map.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from
  /// </remarks>
  TMapGameRules = class sealed
  public
    const
      /// <summary>First version that checks the lines with the slopes and moves the sectors that depend on another</summary>
      SlopesVersion = VERSION142;
      /// <summary>A teleported thing is put on the floor of the destination</summary>
      TeleportSetsZ = False;
      /// <summary>The puff on a sky hack wall is spawned in the compatibility mode (Doom: out of it, and the shot always stops there)</summary>
      SkyHackPuffInCompatibility = True;
      /// <summary>The flags of a thing that runs no special of the lines it touches or crosses</summary>
      NoSpecHitFlags = MF_TELEPORT or MF_NOCLIP;
      /// <summary>A move stopped by a thing or by a wall pushes the lines it touched</summary>
      PushesLinesWhenBlocked = True;
      /// <summary>The dropoff a thing does not walk over</summary>
      DropoffHeight = 24 * FRACUNIT;
      /// <summary>What a thing that jumps down adds to it</summary>
      JumpDownMargin = 120 * FRACUNIT;
      /// <summary>The step a sliding thing climbs</summary>
      SlideStepMargin = 24 * FRACUNIT;
      /// <summary>The damage a sector that crushes a thing does to it every fourth tic</summary>
      CrushDamage = 1;
      /// <summary>P_TryMove asks MovesInSteps and SkipsHeightChecks (only Radix has a movement of its own)</summary>
      HasOwnMovement = False;

    /// <summary>The sector of a point (Doom follows the original nodes while an old demo plays)</summary>
    class function PointInSector(const AX, AY: fixed_t): Psector_t; static; inline;
    /// <summary>The thing being teleported (TMapCheck.Thing) may kill the thing in its way</summary>
    class function CanStomp(AThing: Pmobj_t): boolean; static;
    /// <summary>Marks a thing that has just been teleported (the renderer does not interpolate it)</summary>
    class procedure MarkJustAppeared(AThing: Pmobj_t); static; inline;
    /// <summary>The player flies: no room for a jump is added under the sky</summary>
    class function HasFlightPower(const AP: Pplayer_t): boolean; static; inline;
    /// <summary>P_ThingsInSameZ compares the two things as the versions before 2.07 did</summary>
    class function KeepsOldSameZ(const AA, AB: Pmobj_t): boolean; static; inline;
    /// <summary>What P_CheckPosition clears before it starts (Strife: the blocking line)</summary>
    class procedure BeginCheckPosition; static; inline;
    /// <summary>A thing with these flags is checked against nothing</summary>
    class function NoClipSkipsThings(const AFlags: integer): boolean; static; inline;
    /// <summary>A thing with these flags, checked against the things, is not checked against the lines</summary>
    class function NoClipSkipsLines(const AFlags: integer): boolean; static; inline;
    /// <summary>Forgets the thing that blocked the last check (only Hexen keeps it)</summary>
    class procedure ClearBlockingThing; static; inline;
    /// <summary>The thing is a monster thrown at its target (Strife has none)</summary>
    class function IsSkullFlying(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>The fake z movement bobs a flying player</summary>
    class function FlightBobs(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>The thing falls with low gravity</summary>
    class function HasLowGravity(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>Keeps in the thing the floor it stands on (only Hexen has the field)</summary>
    class procedure StoreFloorPic(AThing: Pmobj_t); static; inline;
    /// <summary>A thing that was on the floor follows the floor that moved</summary>
    class function SnapsToFloor(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The autoaim ignores this thing</summary>
    class function SkipsAimAt(ATh: Pmobj_t): boolean; static; inline;
    /// <summary>The height an aim starts from</summary>
    class function AimOriginZ(AT1: Pmobj_t): fixed_t; static; inline;
    /// <summary>The slope of an aim that found no target</summary>
    class function NoTargetSlope(AT1: Pmobj_t): fixed_t; static; inline;
    /// <summary>The height a shot starts from</summary>
    class function AttackOriginZ(AT1: Pmobj_t): fixed_t; static; inline;
    /// <summary>What a shot of this damage is traced against (PT_ADDLINES, PT_ADDTHINGS)</summary>
    class function LineAttackFlags(const ADamage: integer): integer; static; inline;
    /// <summary>A shot went to the end of its range and hit nothing</summary>
    class procedure LineAttackMissed(AT1: Pmobj_t; AX2, AY2: fixed_t; ASlope: fixed_t;
      ADistance: fixed_t); static;
    /// <summary>A use was stopped by a wall</summary>
    class procedure UseBlockedByWall(AUsething: Pmobj_t); static;
    /// <summary>A use went through a line that is not special</summary>
    class procedure UseNonSpecialLine(AUsething: Pmobj_t); static;
    /// <summary>Uses a special line; true when the use goes on to the next line</summary>
    class function UseSpecialLine(AUsething: Pmobj_t; ALi: Pline_t; ASide: integer): boolean; static;
    /// <summary>A boss that an explosion does not hurt</summary>
    class function IsConcussionProof(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>Keeps the distance and the "hurts its source" of an explosion (only Hexen uses them)</summary>
    class procedure SetBlastExtent(const ADistance: integer; const ADmsource: boolean); static;
    /// <summary>The thing is out of the reach of the explosion for a reason of the game</summary>
    class function OutOfBlast(AThing, ABombspot, ABombsource: Pmobj_t): boolean; static;
    /// <summary>The damage of an explosion to a thing at this distance</summary>
    class function BlastDamage(AThing: Pmobj_t; const ABombdamage, ADist: integer): integer; static;
    /// <summary>What follows an explosion (Strife breaks the glass around)</summary>
    class procedure AfterRadiusAttack(ASpot: Pmobj_t; ADist: fixed_t); static;
    /// <summary>P_TestMobjLocation picks nothing up while it tests: takes the pickup flag away and gives the flags to put back</summary>
    class function SuspendPickup(AMobj: Pmobj_t): integer; static; inline;
    /// <summary>Puts back the flags that SuspendPickup gave</summary>
    class procedure RestorePickup(AMobj: Pmobj_t; const AFlags: integer); static; inline;
    /// <summary>A thing thrown by a blast hurts itself against a wall (only Hexen)</summary>
    class procedure BlastedHitsWall(AMo: Pmobj_t); static; inline;
    /// <summary>
    ///   The part of PIT_CheckLine for the things that are not missiles: false when the line
    ///   blocks TMapCheck.Thing (TMapCheck.BounceLine is set and the push specials are run)
    /// </summary>
    class function CheckLineBlocking(ALd: Pline_t): boolean; static;
    /// <summary>The same for PIT_CheckLineTM (the check that knows the slopes)</summary>
    class function CheckLineBlockingTM(ALd: Pline_t): boolean; static;
    /// <summary>The position is taken by a thing the mover can step on (only Hexen)</summary>
    class function StepsOnBlockingThing(AThing: Pmobj_t): boolean; static;
    /// <summary>The way of the thing is checked in steps, not only at its end (asked only when HasOwnMovement)</summary>
    class function MovesInSteps(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The check of the way in steps, in place of P_CheckPosition: false when a step is blocked</summary>
    class function CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static;
    /// <summary>The thing checks none of the heights of the place it goes to (asked only when HasOwnMovement)</summary>
    class function SkipsHeightChecks(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The thing moves even where the ceiling is lower than its head</summary>
    class function IgnoresCeilingFit(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>A flying thing hits the ceiling or the edge of a floor and is pushed back (only Hexen)</summary>
    class function FlightBlocked(AThing: Pmobj_t): boolean; static;
    /// <summary>The step is too high for a thing on foot (Strife: 16 units for what is not a robot)</summary>
    class function StepTooHighOnFoot(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The thing climbs a step of any height</summary>
    class function IgnoresStepHeight(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The step is too high for a missile (only Strife)</summary>
    class function MissileStepTooHigh(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The thing goes over a dropoff of any height</summary>
    class function IgnoresDropoff(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>The thing stays on the kind of floor it is on</summary>
    class function CannotLeaveFloorPic(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>After a move: the feet of the thing sink in the floor it is on, or not</summary>
    class procedure UpdateFloorClip(AThing: Pmobj_t); static;
    /// <summary>The thing crossed a special line</summary>
    class procedure CrossSpecialLine(ALd: Pline_t; AOldside: integer; AThing: Pmobj_t); static;
    /// <summary>
    ///   The second half of PIT_CheckThing, after the checks that are the same in every game:
    ///   what happens when TMapCheck.Thing touches the thing; false when TMapCheck.Thing is blocked
    /// </summary>
    class function CheckThingContact(AThing: Pmobj_t): boolean; static;
    /// <summary>PIT_CheckThing: a thing that the moving thing pushes when it touches it</summary>
    class function CanBePushed(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>PIT_CheckThing: the part of the momentum a thing that is not a pushable weight gets (a quarter; Hexen shifts, the others divide)</summary>
    class function QuarterMomentum(const AMomentum: fixed_t): fixed_t; static; inline;
    /// <summary>PIT_CheckThing: the moving thing can pick up a special thing it touches</summary>
    class function PicksUpOnContact: boolean; static; inline;
    /// <summary>The puff of a shot that hit a wall</summary>
    class procedure SpawnWallPuff(AX, AY, AZ: fixed_t); static;
    /// <summary>A shot hit a special line</summary>
    class procedure ShootSpecialLine(AShootthing: Pmobj_t; ALi: Pline_t); static;
    /// <summary>A shot goes through this thing (Strife: the spectral ones)</summary>
    class function ShotPassesThrough(ATh: Pmobj_t): boolean; static; inline;
    /// <summary>A shot hit the thing at this point: puff or blood, and the damage; the result of PTR_ShootTraverse</summary>
    class function ShotHitsThing(AIntr: Pintercept_t; ATh: Pmobj_t; AX, AY, AZ: fixed_t): boolean; static;
    /// <summary>
    ///   Rechecks the things of a sector that moved through the list of the things that touch
    ///   it; false when the caller has to walk the blockmap instead
    /// </summary>
    class function ChangeSectorByThingList(ASector: Psector_t): boolean; static;
    /// <summary>PIT_ChangeSector: the thing is a body that the moving sector crunches (to giblets or to nothing)</summary>
    class function IsCrushedBody(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>PIT_ChangeSector: the body is crunched; gives what PIT_ChangeSector gives (true to go on, false to stop: the sector does not fit)</summary>
    class function CrunchBody(AThing: Pmobj_t): boolean; static;
    /// <summary>PIT_ChangeSector: the thing is a dropped item, that the moving sector crunches</summary>
    class function IsDroppedItem(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>PIT_ChangeSector: the blood a crushed thing sprays (nothing for a thing without blood or invulnerable)</summary>
    class procedure CrushBlood(AThing: Pmobj_t); static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMapRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    class var
      PuffSpawned: Pmobj_t;
      BlockingMobj: Pmobj_t;
  public
    //==============================================================================
    // P_CheckForPushSpecial
    //
    // CheckForPushSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Activates the special of the line if the mobj has a push-wall or impact flag, with the push or impact
    ///   activation type
    /// </summary>
    class procedure P_CheckForPushSpecial(ALine: Pline_t; ASide: integer; AMobj: Pmobj_t); static;

    //==============================================================================
    //
    // PIT_ThrustSpike
    //
    //==============================================================================
    /// <summary>
    ///   Checks the blockmap around the thrust spike actor and thrusts or crushes the things touching its radius
    /// </summary>
    class procedure PIT_ThrustSpike(AActor: Pmobj_t); static;

    //==============================================================================
    //
    // P_UsePuzzleItem
    //
    //==============================================================================
    /// <summary>
    ///   Uses the puzzle item of the player along its view, activating the first line or thing that accepts it; returns
    ///   whether something was activated
    /// </summary>
    class function P_UsePuzzleItem(APlayer: Pplayer_t; AItemType: integer): boolean; static;

    //==============================================================================
    //
    // P_BounceWall
    //
    //==============================================================================
    /// <summary>
    ///   Bounces the mobj off the wall it hit, reflecting its momentum from the angle of the line, with a loss of speed
    /// </summary>
    class procedure P_BounceWall(AMo: Pmobj_t); static;
  end;


implementation

uses
  d_delphi,
  doomdata,
  g_game,
  info_h,
  info,
  info_common,
  info_rnd,
  p_common,
  p_gravity,
  p_setup,
  p_maputl,
  p_inter,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_sight,
  p_3dfloors, // JVAL: 3d Floors
  p_slopes, // JVAL: Slopes
  p_tick,
  p_acs,
  p_sounds,
  ps_main,  // JVAL: Script Events
  r_main,
  r_sky,
  r_intrpl,
  r_translations,
  z_zone,
  p_map;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TMapRulesData = class sealed
  public
    class var
      tsthing: Pmobj_t;
      // Written by PTR_BounceTraverse and never read (as in the old p_map)
      secondslidefrac: fixed_t;
      secondslideline: Pline_t;
      bombdistance: integer;
      damagesource: boolean;
      PuzzleItemUser: Pmobj_t;
      PuzzleItemType: integer;
      PuzzleActivated: boolean;
  end;

{ TMapGameRules }

class function TMapGameRules.PointInSector(const AX, AY: fixed_t): Psector_t;
begin
  result := TRendererMain.R_PointInSubsector(AX, AY).sector;
end;

class function TMapGameRules.CanStomp(AThing: Pmobj_t): boolean;
begin
  // Not allowed to stomp things
  result := TMapCheck.Thing.flags2 and MF2_TELESTOMP <> 0;
end;

class procedure TMapGameRules.MarkJustAppeared(AThing: Pmobj_t);
begin
  AThing.flags2_ex := AThing.flags2_ex or MF2_EX_JUSTAPPEARED;
end;

class function TMapGameRules.HasFlightPower(const AP: Pplayer_t): boolean;
begin
  result := AP.powers[Ord(pw_flight)] <> 0;
end;

class function TMapGameRules.KeepsOldSameZ(const AA, AB: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMapGameRules.BeginCheckPosition;
begin
end;

class function TMapGameRules.NoClipSkipsThings(const AFlags: integer): boolean;
begin
  result := (AFlags and MF_NOCLIP <> 0) and (AFlags and MF_SKULLFLY = 0);
end;

class function TMapGameRules.NoClipSkipsLines(const AFlags: integer): boolean;
begin
  result := AFlags and MF_NOCLIP <> 0;
end;

class procedure TMapGameRules.ClearBlockingThing;
begin
  TMapRoutines.BlockingMobj := nil;
end;

class function TMapGameRules.IsSkullFlying(AMo: Pmobj_t): boolean;
begin
  result := AMo.flags and MF_SKULLFLY <> 0;
end;

class function TMapGameRules.FlightBobs(AMo: Pmobj_t): boolean;
begin
  result := AMo.flags2 and MF2_FLY <> 0;
end;

class function TMapGameRules.HasLowGravity(AMo: Pmobj_t): boolean;
begin
  result := (AMo.flags2 and MF2_LOGRAV <> 0) or (AMo.flags_ex and MF_EX_LOWGRAVITY <> 0);
end;

class procedure TMapGameRules.StoreFloorPic(AThing: Pmobj_t);
begin
  AThing.floorpic := TMapCheck.FloorPic;
end;

class function TMapGameRules.SnapsToFloor(AThing: Pmobj_t): boolean;
begin
  result := (AThing.z - AThing.floorz < 9 * FRACUNIT) or
     (AThing.flags and MF_NOGRAVITY <> 0);
end;

class function TMapGameRules.SkipsAimAt(ATh: Pmobj_t): boolean;
begin
  // don't aim at fellow co-op players
  result := (Assigned(ATh.player)) and TGameSession.NetGame and (TGameSession.DeathMatch = 0);
end;

class function TMapGameRules.AimOriginZ(AT1: Pmobj_t): fixed_t;
begin
  result := AT1.z + TDelphiRoutines._SHR1(AT1.height) + 8 * FRACUNIT;
end;

class function TMapGameRules.NoTargetSlope(AT1: Pmobj_t): fixed_t;
begin
  result := 0;
end;

class function TMapGameRules.AttackOriginZ(AT1: Pmobj_t): fixed_t;
begin
  result := AT1.z + TDelphiRoutines._SHR1(AT1.height) + 8 * FRACUNIT - AT1.floorclip ;
end;

class function TMapGameRules.LineAttackFlags(const ADamage: integer): integer;
begin
  result := PT_ADDLINES or PT_ADDTHINGS;
end;

class procedure TMapGameRules.LineAttackMissed(AT1: Pmobj_t; AX2, AY2: fixed_t; ASlope: fixed_t;
  ADistance: fixed_t);
begin
  case TMobjRoutines.PuffType of
    MT_PUNCHPUFF:
      TSoundRoutines.S_StartSound(AT1, Ord(SFX_FIGHTER_PUNCH_MISS));
    MT_HAMMERPUFF,
    MT_AXEPUFF,
    MT_AXEPUFF_GLOW:
      TSoundRoutines.S_StartSound(AT1, Ord(SFX_FIGHTER_HAMMER_MISS));
    MT_FLAMEPUFF:
      TMobjBaseRoutines.P_SpawnPuff(AX2, AY2, TMapAim.ShootZ + TEngineFixedRoutines.FixedMul(ASlope, ADistance));
  end;
end;

class procedure TMapGameRules.UseBlockedByWall(AUsething: Pmobj_t);
var
  LSound: integer;
begin
  if Assigned(AUsething.player) then
  begin
    case Pplayer_t(AUsething.player)._class of
      PCLASS_FIGHTER:
        LSound := Ord(SFX_PLAYER_FIGHTER_FAILED_USE);
      PCLASS_CLERIC:
        LSound := Ord(SFX_PLAYER_CLERIC_FAILED_USE);
      PCLASS_MAGE:
        LSound := Ord(SFX_PLAYER_MAGE_FAILED_USE);
      PCLASS_PIG:
        LSound := Ord(SFX_PIG_ACTIVE1);
    else
      LSound := Ord(SFX_NONE);
    end;
    TSoundRoutines.S_StartSound(AUsething, LSound);
  end;
end;

class procedure TMapGameRules.UseNonSpecialLine(AUsething: Pmobj_t);
var
  LSound: integer;
  LPheight: fixed_t;
begin
  if Assigned(AUsething.player) then
  begin
    LPheight := AUsething.z + (AUsething.height div 2);
    if (TMapUtilRoutines.opentop < LPheight) or (TMapUtilRoutines.openbottom > LPheight) then
    begin
      case Pplayer_t(AUsething.player)._class of
        PCLASS_FIGHTER:
          LSound := Ord(SFX_PLAYER_FIGHTER_FAILED_USE);
        PCLASS_CLERIC:
          LSound := Ord(SFX_PLAYER_CLERIC_FAILED_USE);
        PCLASS_MAGE:
          LSound := Ord(SFX_PLAYER_MAGE_FAILED_USE);
        PCLASS_PIG:
          LSound := Ord(SFX_PIG_ACTIVE1);
      else
        LSound := Ord(SFX_NONE);
      end;
      TSoundRoutines.S_StartSound(AUsething, LSound);
    end;
  end;
end;

class function TMapGameRules.UseSpecialLine(AUsething: Pmobj_t; ALi: Pline_t; ASide: integer): boolean;
begin
  if ASide = 1 then
  begin
    result := false;  // don't use back sides
    exit;
  end;

  TSpecRoutines.P_ActivateLine(ALi, AUsething, 0, SPAC_USE);

  result := false;  // can't use for than one special line in a row
end;

class function TMapGameRules.IsConcussionProof(AThing: Pmobj_t): boolean;
begin
  // Bosses take no damage from concussion.
  result := AThing.flags2 and MF2_BOSS <> 0;
end;

class procedure TMapGameRules.SetBlastExtent(const ADistance: integer; const ADmsource: boolean);
begin
  TMapRulesData.bombdistance := ADistance;
  TMapRulesData.damagesource := ADmsource;
end;

class function TMapGameRules.OutOfBlast(AThing, ABombspot, ABombsource: Pmobj_t): boolean;
begin
  if not TMapRulesData.damagesource and (AThing = ABombsource) then
  begin // don't damage the source of the explosion
    result := true;
    exit;
  end;

  if abs(AThing.z - ABombspot.z) > 2 * TMapRulesData.bombdistance * FRACUNIT then
  begin // too high/low
    result := true;
    exit;
  end;

  result := false;
end;

class function TMapGameRules.BlastDamage(AThing: Pmobj_t; const ABombdamage, ADist: integer): integer;
begin
  // OK to damage, target is in direct path
  result := (ABombdamage * (TMapRulesData.bombdistance - ADist) div TMapRulesData.bombdistance) + 1;
  if Assigned(AThing.player) then
    result := TDelphiRoutines._SHR2(result);
end;

class procedure TMapGameRules.AfterRadiusAttack(ASpot: Pmobj_t; ADist: fixed_t);
begin
end;

class function TMapGameRules.SuspendPickup(AMobj: Pmobj_t): integer;
begin
  result := AMobj.flags;
  AMobj.flags := AMobj.flags and not MF_PICKUP;
end;

class procedure TMapGameRules.RestorePickup(AMobj: Pmobj_t; const AFlags: integer);
begin
  AMobj.flags := AFlags;
end;

class function TMapGameRules.ChangeSectorByThingList(ASector: Psector_t): boolean;
begin
  result := false;
end;

class procedure TMapGameRules.BlastedHitsWall(AMo: Pmobj_t);
begin
  if AMo.flags2 and MF2_BLASTED <> 0 then
    TInteractionRoutines.P_DamageMobj(AMo, nil, nil, TDelphiRoutines._SHR(AMo.mass, 5));
end;

class function TMapGameRules.CheckLineBlocking(ALd: Pline_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      begin
        if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
          TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
        result := false;  // explicitly blocking everything
        TMapCheck.BounceLine := ALd;
        exit;
      end;
    end;

    if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) then
    begin
      if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
        TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
        TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
      TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) then
      begin
        if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
          TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
        result := false;  // block monsters only
        TMapCheck.BounceLine := ALd;
        exit;
      end;
  end;

  result := true;
end;

class function TMapGameRules.CheckLineBlockingTM(ALd: Pline_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
      if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      begin
        if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
          TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
        result := false;  // explicitly blocking everything
        TMapCheck.BounceLine := ALd;
        exit;
      end;

    if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) then
    begin
      if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
        TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
        TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
      TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) then
      begin
        if TMapCheck.Thing.flags2 and MF2_BLASTED <> 0 then
          TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, nil, nil, TDelphiRoutines._SHR(TMapCheck.Thing.mass, 5));
        result := false;  // block monsters only
        TMapCheck.BounceLine := ALd;
        exit;
      end;
  end;

  result := true;
end;

class function TMapGameRules.StepsOnBlockingThing(AThing: Pmobj_t): boolean;
begin
  if (not Assigned(TMapRoutines.BlockingMobj)) or
     (Assigned(TMapRoutines.BlockingMobj.player)) or
     (not Assigned(AThing.player)) then
  begin
    result := false;
    exit;
  end;

  if (TMapRoutines.BlockingMobj.z + TMapRoutines.BlockingMobj.height - AThing.z > 24 * FRACUNIT) or
     (Psubsector_t(TMapRoutines.BlockingMobj.subsector).sector.ceilingheight - (TMapRoutines.BlockingMobj.z + TMapRoutines.BlockingMobj.height) < AThing.height) or
     (TMapCheck.CeilingZ - (TMapRoutines.BlockingMobj.z + TMapRoutines.BlockingMobj.height) < AThing.height) then
  begin
    result := false;
    exit;
  end;

  result := true;
end;

class function TMapGameRules.MovesInSteps(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
begin
  // one step, the end of the way
  result := TMapBaseRoutines.P_CheckPosition(AThing, AX, AY);
end;

class function TMapGameRules.SkipsHeightChecks(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.IgnoresCeilingFit(AThing: Pmobj_t): boolean;
begin
  result := (AThing.flags and MF_TELEPORT <> 0) or
    (AThing._type = Ord(MT_LIGHTNING_CEILING)) or
    (AThing.flags2 and MF2_FLY <> 0);
end;

class function TMapGameRules.FlightBlocked(AThing: Pmobj_t): boolean;
begin
  if AThing.flags2 and MF2_FLY <> 0 then
  begin
    if AThing.z + AThing.height > TMapCheck.CeilingZ then
    begin
      AThing.momz := AThing.momz -8 * FRACUNIT;
      result := true;
      exit;
    end;

    if (AThing.z < TMapCheck.FloorZ) and (TMapCheck.FloorZ - TMapCheck.DropOffZ > 24 * FRACUNIT) then
    begin
      AThing.momz := 8 * FRACUNIT;
      result := true;
      exit;
    end;

  end;

  result := false;
end;

class function TMapGameRules.StepTooHighOnFoot(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.IgnoresStepHeight(AThing: Pmobj_t): boolean;
begin
  // The Minotaur floor fire (MT_MNTRFX2) can step up any amount
  result := (AThing.flags and MF_TELEPORT <> 0) or
    (AThing._type = Ord(MT_MNTRFX2)) or
    (AThing._type = Ord(MT_LIGHTNING_FLOOR));
end;

class function TMapGameRules.MissileStepTooHigh(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.IgnoresDropoff(AThing: Pmobj_t): boolean;
begin
  // Can't move over a dropoff unless it's been blasted
  result := AThing.flags2 and MF2_BLASTED <> 0;
end;

class function TMapGameRules.CannotLeaveFloorPic(AThing: Pmobj_t): boolean;
begin
  result := AThing.flags2 and MF2_CANTLEAVEFLOORPIC <> 0;
end;

class procedure TMapGameRules.UpdateFloorClip(AThing: Pmobj_t);
begin
  if AThing.flags2 and MF2_FLOORCLIP <> 0 then
  begin
    if (AThing.z = Psubsector_t(AThing.subsector).sector.floorheight) and
       (TMobjBaseRoutines.P_GetThingFloorType(AThing) >= FLOOR_LIQUID) then
      AThing.floorclip := FOOTCLIPSIZE
    else
      AThing.floorclip := 0;
  end;
end;

class procedure TMapGameRules.CrossSpecialLine(ALd: Pline_t; AOldside: integer; AThing: Pmobj_t);
begin
  if Assigned(AThing.player) then
  begin
    TSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, SPAC_CROSS);
  end
  else if AThing.flags2 and MF2_MCROSS <> 0 then
  begin
    TSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, SPAC_MCROSS);
  end
  else if AThing.flags2 and MF2_PCROSS <> 0 then
  begin
    TSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, SPAC_PCROSS);
  end;
end;

class function TMapGameRules.CheckThingContact(AThing: Pmobj_t): boolean;
var
  LDamage: integer;
  LLmo: Pmobj_t;
begin
  TMapRoutines.BlockingMobj := AThing;

  if TMapCheck.Thing.flags2 and MF2_PASSMOBJ <> 0 then
  begin // check if a mobj passed over/under another object

    if (TMapCheck.Thing._type = Ord(MT_BISHOP)) and (AThing._type = Ord(MT_BISHOP)) then
    begin // don't let bishops fly over other bishops
      result := false;
      exit;
    end;

    if (TMapCheck.Thing.z > AThing.z + AThing.height) and
       (AThing.flags and MF_SPECIAL = 0) then
    begin
      result := true;
      exit;
    end;

    if (TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z) and
       (AThing.flags and MF_SPECIAL = 0) then
    begin // under thing
      result := true;
      exit;
    end;
  end;

  // check for skulls slamming into things
  if TMapCheck.Thing.flags and MF_SKULLFLY <> 0 then
  begin
    if TMapCheck.Thing._type = Ord(MT_MINOTAUR) then
    begin
      // Slamming minotaurs shouldn't move non-creatures
      if  AThing.flags and MF_COUNTKILL = 0 then
      begin
        result := false;
        exit;
      end;
    end
    else if TMapCheck.Thing._type = Ord(MT_HOLY_FX) then
    begin
      if (AThing.flags and MF_SHOOTABLE <> 0) and (AThing <> TMapCheck.Thing.target) then
      begin
        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) and (Assigned(AThing.player)) then
        begin // don't attack other co-op players
          result := true;
          exit;
        end;

        if (AThing.flags2_ex and MF2_EX_REFLECTIVE <> 0) and
           ((Assigned(AThing.player)) or (AThing.flags2 and MF2_BOSS <> 0) or (AThing.flags_ex and MF_EX_BOSS <> 0)) then
        begin
          TMapCheck.Thing.special1 := NativeInt(TMapCheck.Thing.target);
          TMapCheck.Thing.target := AThing;
          result := true;
          exit;
        end;

        if (AThing.flags and MF_COUNTKILL <> 0) or (Assigned(AThing.player)) then
          TMapCheck.Thing.special1 := NativeInt(AThing);

        if TEngineRandomRoutines.P_Random < 96 then
        begin
          LDamage := 12;
          if (Assigned(AThing.player)) or (AThing.flags2 and MF2_BOSS <> 0) or (AThing.flags_ex and MF_EX_BOSS <> 0) then
          begin
            LDamage := 3;
            // ghost burns out faster when attacking players/bosses
            TMapCheck.Thing.health := TMapCheck.Thing.health - 6;
          end;
          TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);
          if TEngineRandomRoutines.P_Random < 128 then
          begin
            TMobjBaseRoutines.P_SpawnMobj(TMapCheck.Thing.x, TMapCheck.Thing.y, TMapCheck.Thing.z, Ord(MT_HOLY_PUFF));
            TSoundRoutines.S_StartSound(TMapCheck.Thing, Ord(SFX_SPIRIT_ATTACK));
            if (AThing.flags and MF_COUNTKILL <> 0) and (TEngineRandomRoutines.P_Random < 128) and not TSoundRoutines.S_GetSoundPlayingInfo(AThing, Ord(SFX_PUPPYBEAT)) then
            begin
              if (AThing._type = Ord(MT_CENTAUR)) or
                 (AThing._type = Ord(MT_CENTAURLEADER)) or
                 (AThing._type = Ord(MT_ETTIN)) then
                TSoundRoutines.S_StartSound(AThing, Ord(SFX_PUPPYBEAT));
            end;
          end;
        end;

        if AThing.health <= 0 then
          TMapCheck.Thing.special1 := 0;
      end;
      result := true;
      exit;
    end;
    LDamage := ((TEngineRandomRoutines.P_Random mod 8) + 1) * TMapCheck.Thing.damage;
    TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing, LDamage);
    TMapCheck.Thing.flags := TMapCheck.Thing.flags and not MF_SKULLFLY;
    TMapCheck.Thing.momx := 0;
    TMapCheck.Thing.momy := 0;
    TMapCheck.Thing.momz := 0;
    TMobjBaseRoutines.P_SetMobjState(TMapCheck.Thing, statenum_t(TMapCheck.Thing.info.seestate));
    result := false;
    exit;
  end;

  // Check for blasted thing running into another
  if (TMapCheck.Thing.flags2 and MF2_BLASTED <> 0) and (AThing.flags and MF_SHOOTABLE <> 0) then
  begin
    if (AThing.flags2 and MF2_BOSS = 0) and
       (AThing.flags_ex and MF_EX_BOSS = 0) and
       (AThing.flags and MF_COUNTKILL <> 0) then
    begin
      AThing.momx := AThing.momx + TMapCheck.Thing.momx;
      AThing.momy := AThing.momy + TMapCheck.Thing.momy;
      if AThing.momx + AThing.momy > 3 * FRACUNIT then
      begin
        LDamage := (TMapCheck.Thing.mass div 100) + 1;
        TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing, LDamage);
        LDamage := (AThing.mass div 100) + 1;
        TInteractionRoutines.P_DamageMobj(TMapCheck.Thing, AThing, AThing, TDelphiRoutines._SHR2(LDamage));
      end;
      result := false;
      exit;
    end;
  end;

  // Check for missile
  if TMapCheck.Thing.flags and MF_MISSILE <> 0 then
  begin
    // Check for a non-shootable mobj
    if AThing.flags2 and MF2_NONSHOOTABLE <> 0 then
    begin
      result := true;
      exit;
    end;

    // Check if it went over / under
    if TMapCheck.Thing.z > AThing.z + AThing.height then
    begin // Over thing
      result := true;
      exit;
    end;

    if TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z then
    begin // Under thing
      result := true;
      exit;
    end;

    if TMapCheck.Thing.flags2 and MF2_FLOORBOUNCE <> 0 then
    begin
      result := (TMapCheck.Thing.target = AThing) or (AThing.flags and MF_SOLID = 0);
      exit;
    end;

    if AThing.flags and MF_SHOOTABLE = 0 then
    begin
      // didn't do any damage
      result := AThing.flags and MF_SOLID = 0;
      exit;
    end;

    if TMapCheck.Thing.flags3_ex and MF3_EX_FREEZEDAMAGE <> 0 then
      if AThing.flags3_ex and MF3_EX_NOFREEZEDAMAGE <> 0 then
      begin
        result := true;
        exit;
      end;

    if TMapCheck.Thing.flags3_ex and MF3_EX_FLAMEDAMAGE <> 0 then
      if AThing.flags3_ex and MF3_EX_NOFLAMEDAMAGE <> 0 then
      begin
        result := true;
        exit;
      end;

    if (TMapCheck.Thing._type = Ord(MT_LIGHTNING_FLOOR)) or
       (TMapCheck.Thing._type = Ord(MT_LIGHTNING_CEILING)) then
    begin
      if (AThing.flags and MF_SHOOTABLE <> 0) and (AThing <> TMapCheck.Thing.target) then
      begin
        if AThing.mass <> MAXINT then
        begin
          AThing.momx := AThing.momx + TDelphiRoutines._SHR(TMapCheck.Thing.momx, 4);
          AThing.momy := AThing.momy + TDelphiRoutines._SHR(TMapCheck.Thing.momy, 4);
        end;

        if (not Assigned(AThing.player)) and
           (AThing.flags2 and MF2_BOSS = 0) and
           (AThing.flags_ex and MF_EX_BOSS = 0) and
           (TTickState.LevelTime and 1 = 0) then
        begin
          if (AThing._type = Ord(MT_CENTAUR)) or
             (AThing._type = Ord(MT_CENTAURLEADER)) then
          begin // Lightning does more damage to centaurs
            TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, 9);
          end
          else
          begin
            TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, 3);
          end;

          if not TSoundRoutines.S_GetSoundPlayingInfo(TMapCheck.Thing, Ord(SFX_MAGE_LIGHTNING_ZAP)) then
            TSoundRoutines.S_StartSound(TMapCheck.Thing, Ord(SFX_MAGE_LIGHTNING_ZAP));

          if (AThing.flags and MF_COUNTKILL <> 0) and
             (TEngineRandomRoutines.P_Random < 64) and
             (not TSoundRoutines.S_GetSoundPlayingInfo(AThing, Ord(SFX_PUPPYBEAT))) then
          begin
            if (AThing._type = Ord(MT_CENTAUR)) or
               (AThing._type = Ord(MT_CENTAURLEADER)) or
               (AThing._type = Ord(MT_ETTIN)) then
              TSoundRoutines.S_StartSound(AThing, Ord(SFX_PUPPYBEAT));
          end;
        end;
        dec(TMapCheck.Thing.health);
        if (TMapCheck.Thing.health <= 0) or (AThing.health <= 0) then
        begin
          result := false;
          exit;
        end;
        if TMapCheck.Thing._type = Ord(MT_LIGHTNING_FLOOR) then
        begin
          if (TMapCheck.Thing.special2 <> 0) and
             (Pmobj_t(TMapCheck.Thing.special2).special1 = 0) then
            Pmobj_t(TMapCheck.Thing.special2).special1 := NativeInt(AThing);
        end
        else if TMapCheck.Thing.special1 = 0 then
          TMapCheck.Thing.special1 := NativeInt(AThing);
      end;
      result := true; // lightning zaps through all sprites
      exit;
    end
    else if TMapCheck.Thing._type = Ord(MT_LIGHTNING_ZAP) then
    begin
      if (AThing.flags and MF_SHOOTABLE <> 0) and (AThing <> TMapCheck.Thing.target) then
      begin
        LLmo := Pmobj_t(TMapCheck.Thing.special2);
        if Assigned(LLmo) then
        begin
          if LLmo._type = Ord(MT_LIGHTNING_FLOOR) then
          begin
            if (LLmo.special2 <> 0) and
               (Pmobj_t(LLmo.special2).special1 = 0) then
              Pmobj_t(LLmo.special2).special1 := NativeInt(AThing);
          end
          else if LLmo.special1 = 0 then
            LLmo.special1 := NativeInt(AThing);
          if TTickState.LevelTime and 3 = 0 then
            dec(LLmo.health);
        end;
      end;
    end
    else if (TMapCheck.Thing._type = Ord(MT_MSTAFF_FX2)) and (AThing <> TMapCheck.Thing.target) then
    begin
      if (not Assigned(AThing.player)) and (AThing.flags2 and MF2_BOSS = 0) and (AThing.flags_ex and MF_EX_BOSS = 0) then
      begin
        case AThing._type of
          Ord(MT_FIGHTER_BOSS),  // these not flagged boss
          Ord(MT_CLERIC_BOSS),  // so they can be blasted
          Ord(MT_MAGE_BOSS):
            begin
            end;
        else
          begin
            TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, 10);
            result := true;
            exit;
          end;
        end;
      end;
    end;

    if (Assigned(TMapCheck.Thing.target)) and (
     (TMapCheck.Thing.target._type = AThing._type) or
       // JVAL: 20211126 - Inherited actors do not hurt each other
       (TInfoCommonRoutines.Info_GetInheritance(TMapCheck.Thing.target.info) = TInfoCommonRoutines.Info_GetInheritance(AThing.info))) then
    begin
      if (TGameRoutines.G_PlayingEngineVersion <= VERSION206) or TCommonFriendActions.P_ProjectileImmune(AThing, TMapCheck.Thing.target) then
      begin
        // Don't hit same species as originator
        if AThing = TMapCheck.Thing.target then
        begin // Don't missile self
          result := true;
          exit;
        end;

        // Hit same species as originator, explode, no damage
        if (not Assigned(AThing.player)) and (AThing.flags2_ex and MF2_EX_MISSILEHURTSPECIES = 0) then
        begin
          result := false;
          exit;
        end;
      end;
    end;

    if AThing.flags and MF_SHOOTABLE = 0 then
    begin
      // Didn't do any damage
      result := AThing.flags and MF_SOLID = 0;
      exit;
    end;

    if TMapCheck.Thing.flags2 and MF2_RIP <> 0 then
    begin
      if (AThing.flags and MF_NOBLOOD = 0) and
         (AThing.flags2_ex and MF2_EX_REFLECTIVE = 0) and
         (AThing.flags2 and MF2_INVULNERABLE = 0) and
         (AThing.flags_ex and MF_EX_INVULNERABLE = 0) then
      begin // Ok to spawn some blood
        TMobjRoutines.P_RipperBlood(TMapCheck.Thing);
      end;

      LDamage := ((TEngineRandomRoutines.P_Random and 3) + 2) * TMapCheck.Thing.damage;

      TMobjSoundRoutines.A_RipSound1(TMapCheck.Thing);

      TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);

      TMapBaseRoutines.P_PushByContact(AThing);

      TMapCheck.NumSpecHit := 0;

      result := true;
      exit;
    end;

    // Do damage
    if TMapCheck.Thing.flags3_ex and MF3_EX_ABSOLUTEDAMAGE <> 0 then
      LDamage := TMapCheck.Thing.info.damage
    else if TMapCheck.Thing.flags3_ex and MF3_EX_STRIFEDAMAGE <> 0 then
      LDamage := ((TEngineRandomRoutines.P_Random mod 4) + 1) * TMapCheck.Thing.info.damage
    else
      LDamage := ((TEngineRandomRoutines.P_Random mod 8) + 1) * TMapCheck.Thing.damage;
    if LDamage > 0 then
    begin
      if (AThing.flags and MF_NOBLOOD = 0) and
         (AThing.flags2_ex and MF2_EX_REFLECTIVE = 0) and
         (AThing.flags2 and MF2_INVULNERABLE = 0) and
         (AThing.flags_ex and MF_EX_INVULNERABLE = 0) and
         (TMapCheck.Thing._type <> Ord(MT_TELOTHER_FX1)) and
         (TMapCheck.Thing._type <> Ord(MT_TELOTHER_FX2)) and
         (TMapCheck.Thing._type <> Ord(MT_TELOTHER_FX3)) and
         (TMapCheck.Thing._type <> Ord(MT_TELOTHER_FX4)) and
         (TMapCheck.Thing._type <> Ord(MT_TELOTHER_FX5)) and
         (TEngineRandomRoutines.P_Random < 192) then
        TMobjRoutines.P_BloodSplatter(TMapCheck.Thing.x, TMapCheck.Thing.y, TMapCheck.Thing.z, AThing);
      TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);
    end;

    // don't traverse any more
    result := false;
    exit;
  end;

  TMapBaseRoutines.P_PushByContact(AThing);

  // check for special pickup
  result := TMapBaseRoutines.P_ContactPickup(AThing);
end;

class function TMapGameRules.CanBePushed(AThing: Pmobj_t): boolean;
begin
  result := (AThing.flags2 and MF2_PUSHABLE <> 0) and (TMapCheck.Thing.flags2 and MF2_CANNOTPUSH = 0);
end;

class function TMapGameRules.QuarterMomentum(const AMomentum: fixed_t): fixed_t;
begin
  result := TDelphiRoutines._SHR2(AMomentum);
end;

class function TMapGameRules.PicksUpOnContact: boolean;
begin
  result := TMapCheck.Flags and MF_PICKUP <> 0;
end;

class procedure TMapGameRules.SpawnWallPuff(AX, AY, AZ: fixed_t);
begin
  TMobjBaseRoutines.P_SpawnPuff(AX, AY, AZ);
end;

class procedure TMapGameRules.ShootSpecialLine(AShootthing: Pmobj_t; ALi: Pline_t);
begin
  TSpecRoutines.P_ActivateLine(ALi, AShootthing, 0, SPAC_IMPACT);
end;

class function TMapGameRules.ShotPassesThrough(ATh: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.ShotHitsThing(AIntr: Pintercept_t; ATh: Pmobj_t; AX, AY, AZ: fixed_t): boolean;
begin
  TMobjBaseRoutines.P_SpawnPuff(AX, AY, AZ);

  if TMapAim.Damage <> 0 then
  begin
    if (AIntr.d.thing.flags and MF_NOBLOOD = 0) and
       (AIntr.d.thing.flags2 and MF2_INVULNERABLE = 0) and
       (AIntr.d.thing.flags_ex and MF_EX_INVULNERABLE = 0) then
    begin
      if (TMobjRoutines.PuffType = MT_AXEPUFF) or (TMobjRoutines.PuffType = MT_AXEPUFF_GLOW) then
        TMobjRoutines.P_BloodSplatter2(AX, AY, AZ, AIntr.d.thing);
      if TEngineRandomRoutines.P_Random < 192 then
        TMobjRoutines.P_BloodSplatter(AX, AY, AZ, AIntr.d.thing);
    end;

    if TMobjRoutines.PuffType = MT_FLAMEPUFF2 then
    // Cleric FlameStrike does fire damage
      TInteractionRoutines.P_DamageMobj(ATh, @TSpecHeaderState.LavaInflictor, TMapAim.ShootThing, TMapAim.Damage)
    else
      TInteractionRoutines.P_DamageMobj(ATh, TMapAim.ShootThing, TMapAim.ShootThing, TMapAim.Damage);
  end;

  result := false; // don't go any farther
end;

//==============================================================================
// P_CheckForPushSpecial
//
// CheckForPushSpecial
//
//==============================================================================
class procedure TMapRoutines.P_CheckForPushSpecial(ALine: Pline_t; ASide: integer; AMobj: Pmobj_t);
begin
  if ALine.special <> 0 then
  begin
    if AMobj.flags2 and MF2_PUSHWALL <> 0 then
      TSpecRoutines.P_ActivateLine(ALine, AMobj, ASide, SPAC_PUSH)
    else if AMobj.flags2 and MF2_IMPACT <> 0 then
      TSpecRoutines.P_ActivateLine(ALine, AMobj, ASide, SPAC_IMPACT);
  end;
end;


//==============================================================================
//
// PIT_ChangeSector
//
//==============================================================================
class function TMapGameRules.IsCrushedBody(AThing: Pmobj_t): boolean;
begin
  result := (AThing.flags and MF_CORPSE <> 0) and (AThing.health <= 0);
end;

class function TMapGameRules.CrunchBody(AThing: Pmobj_t): boolean;
var
  LSt: integer;
begin
  if AThing.flags and MF_NOBLOOD <> 0 then
    TMobjBaseRoutines.P_RemoveMobj(AThing)
  else
  begin
    LSt := Ord(S_GIBS1);

    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    begin
      if AThing.flags4_ex and MF4_EX_DONTGIB = 0 then
      begin
        if AThing.info.crushstate > 0 then
        begin
          LSt := AThing.info.crushstate;
          if AThing.bloodcolor <> 0 then
            TRendererTranslations.R_SetMobjBloodTranslation(AThing, AThing.bloodcolor);
        end;
        AThing.flags4_ex := AThing.flags4_ex or MF4_EX_DONTGIB;
      end
      else
      begin
        result := true;            // keep checking
        exit;
      end;
    end;

    if AThing.state <> @TInfoRoutines.states[LSt] then
    begin
      TMobjBaseRoutines.P_SetMobjState(AThing, statenum_t(LSt));
      AThing.height := 0;
      AThing.radius := 0;
      TSoundRoutines.S_StartSound(AThing, Ord(SFX_PLAYER_FALLING_SPLAT));
    end;
  end;
  result := true;            // keep checking
  exit;
end;

class function TMapGameRules.IsDroppedItem(AThing: Pmobj_t): boolean;
begin
  result := AThing.flags2 and MF2_DROPPED <> 0;
end;

class procedure TMapGameRules.CrushBlood(AThing: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  // spray blood in a random direction
  if (AThing.flags and MF_NOBLOOD = 0) and
     (AThing.flags2 and MF2_INVULNERABLE = 0) and
     (AThing.flags_ex and MF_EX_INVULNERABLE = 0) then
  begin
    // spray blood in a random direction
    LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, AThing.z + AThing.height div 2, Ord(MT_BLOOD));

    LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
    LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
  end;
end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMapLocalRoutines = class sealed
  public
    class function PIT_ThrustStompThing(AThing: Pmobj_t): boolean; static;
    class function PTR_PuzzleItemTraverse(AIntr: Pintercept_t): boolean; static;
    class function PTR_BounceTraverse(AIntr: Pintercept_t): boolean; static;
  end;

//==============================================================================
// PIT_ThrustStompThing
//
// MOVEMENT ITERATOR FUNCTIONS
//
//==============================================================================
class function TMapLocalRoutines.PIT_ThrustStompThing(AThing: Pmobj_t): boolean;
var
  LBlockdist: fixed_t;
begin
  if AThing.flags and MF_SHOOTABLE = 0 then
  begin
    result := true;
    exit;
  end;

  LBlockdist := AThing.radius + TMapRulesData.tsthing.radius;
  if (abs(AThing.x - TMapRulesData.tsthing.x) >= LBlockdist) or
      (abs(AThing.y - TMapRulesData.tsthing.y) >= LBlockdist) or
      (AThing.z > TMapRulesData.tsthing.z + TMapRulesData.tsthing.height) then
  begin
    result := true;            // didn't hit it
    exit;
  end;

  if AThing = TMapRulesData.tsthing then
  begin
    result := true;            // don't clip against self
    exit;
  end;

  TInteractionRoutines.P_DamageMobj(AThing, TMapRulesData.tsthing, TMapRulesData.tsthing, 10001);
  TMapRulesData.tsthing.args[1] := 1;  // Mark thrust thing as bloody

  result := true;
end;

//==============================================================================
//
// PIT_ThrustSpike
//
//==============================================================================
class procedure TMapRoutines.PIT_ThrustSpike(AActor: Pmobj_t);
var
  LXl, LXh, LYl, LYh, LBx, LBy: integer;
  LX0, LX2, LY0, LY2: integer;
  LR: integer;
begin
  TMapRulesData.tsthing := AActor;
  LR := AActor.info.radius;
  LX0 := AActor.x - LR;
  LX2 := AActor.x + LR;
  LY0 := AActor.y - LR;
  LY2 := AActor.y + LR;

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(LX0) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(LX2) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(LY0) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(LY2) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);
  end
  else
  begin
    LXl := TEngineMapBlockRoutines.MapBlockInt(LX0 - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
    LXh := TEngineMapBlockRoutines.MapBlockInt(LX2 - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
    LYl := TEngineMapBlockRoutines.MapBlockInt(LY0 - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
    LYh := TEngineMapBlockRoutines.MapBlockInt(LY2 - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
  end;

  // stomp on any things contacted
  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TMapLocalRoutines.PIT_ThrustStompThing);
end;

//
// PTR_PuzzleItemTraverse
//
const
  USE_PUZZLE_ITEM_SPECIAL = 129;

//==============================================================================
//
// PTR_PuzzleItemTraverse
//
//==============================================================================
class function TMapLocalRoutines.PTR_PuzzleItemTraverse(AIntr: Pintercept_t): boolean;
var
  LMobj: Pmobj_t;
  LSound: integer;
begin
  if AIntr.isaline then
  begin // Check line
    if AIntr.d.line.special <> USE_PUZZLE_ITEM_SPECIAL then
    begin
      TMapUtilRoutines.P_LineOpening(AIntr.d.line, true);
      if TMapUtilRoutines.openrange <= 0 then
      begin
        LSound := Ord(SFX_NONE);
        if Assigned(TMapRulesData.PuzzleItemUser.player) then
        begin
          case Pplayer_t(TMapRulesData.PuzzleItemUser.player)._class of
            PCLASS_FIGHTER:
              LSound := Ord(SFX_PUZZLE_FAIL_FIGHTER);
            PCLASS_CLERIC:
              LSound := Ord(SFX_PUZZLE_FAIL_CLERIC);
            PCLASS_MAGE:
              LSound := Ord(SFX_PUZZLE_FAIL_MAGE);
          end;
          TSoundRoutines.S_StartSound(TMapRulesData.PuzzleItemUser, LSound);
        end;
        result := false; // can't use through a wall
        exit;
      end;

      result := true; // Continue searching
      exit;
    end;

    if TMapUtilRoutines.P_PointOnLineSide(TMapRulesData.PuzzleItemUser.x, TMapRulesData.PuzzleItemUser.y, AIntr.d.line) = 1 then
    begin // Don't use back sides
      result := false;
      exit;
    end;

    if TMapRulesData.PuzzleItemType <> AIntr.d.line.arg1 then
    begin // Item type doesn't match
      result := false;
      exit;
    end;

    TAcsScriptRoutines.P_StartACS(AIntr.d.line.arg2, 0, @AIntr.d.line.arg3, TMapRulesData.PuzzleItemUser, AIntr.d.line, 0);
    AIntr.d.line.special := 0;
    TMapRulesData.PuzzleActivated := true;
    result := false; // Stop searching
    exit;
  end;

  // Check thing
  LMobj := AIntr.d.thing;
  if LMobj.special <> USE_PUZZLE_ITEM_SPECIAL then
  begin // Wrong special
    result := true;
    exit;
  end;

  if TMapRulesData.PuzzleItemType <> LMobj.args[0] then
  begin // Item type doesn't match
    result := true;
    exit;
  end;

  TAcsScriptRoutines.P_StartACS(LMobj.args[1], 0, @LMobj.args[2], TMapRulesData.PuzzleItemUser, nil, 0);
  LMobj.special := 0;
  TMapRulesData.PuzzleActivated := true;
  result := false; // Stop searching
end;

//==============================================================================
//
// P_UsePuzzleItem
//
// Returns true if the puzzle item was used on a line or a thing.
//
//==============================================================================
class function TMapRoutines.P_UsePuzzleItem(APlayer: Pplayer_t; AItemType: integer): boolean;
var
  LAngle: integer;
  LX1, LY1, LX2, LY2: fixed_t;
begin
  TMapRulesData.PuzzleItemType := AItemType;
  TMapRulesData.PuzzleItemUser := APlayer.mo;
  TMapRulesData.PuzzleActivated := false;
  LAngle := APlayer.mo.angle shr ANGLETOFINESHIFT;
  LX1 := APlayer.mo.x;
  LY1 := APlayer.mo.y;
  LX2 := LX1 + USERANGEINT * TEngineTableRoutines.finecosine[LAngle];
  LY2 := LY1 + USERANGEINT * TEngineTableRoutines.finesine[LAngle];
  TMapUtilRoutines.P_PathTraverse(LX1, LY1, LX2, LY2, PT_ADDLINES or PT_ADDTHINGS, TMapLocalRoutines.PTR_PuzzleItemTraverse);
  result := TMapRulesData.PuzzleActivated;
end;

//==============================================================================
//
// PTR_BounceTraverse
//
//==============================================================================
class function TMapLocalRoutines.PTR_BounceTraverse(AIntr: Pintercept_t): boolean;
var
  LLi: Pline_t;

  // the line does block movement, see if it is closer than best so far
  procedure bounceblocking;
  begin
    if AIntr.frac < TMapSlide.BestFrac then
    begin
      TMapRulesData.secondslidefrac := TMapSlide.BestFrac;
      TMapRulesData.secondslideline := TMapSlide.BestLine;
      TMapSlide.BestFrac := AIntr.frac;
      TMapSlide.BestLine := LLi;
    end;
  end;

begin
  if not AIntr.isaline then
    I_Error('PTR_BounceTraverse(): not a line?');

  LLi := AIntr.d.line;
  if LLi.flags and ML_TWOSIDED = 0 then
  begin
    if TMapUtilRoutines.P_PointOnLineSide(TMapSlide.Mobj.x, TMapSlide.Mobj.y, LLi) <> 0 then
    begin
      result := true; // don't hit the back side
      exit;
    end;
    bounceblocking;
    result := false;
    exit;
  end;

  TMapUtilRoutines.P_LineOpening(LLi, true);  // set openrange, opentop, openbottom
  if TMapUtilRoutines.openrange < TMapSlide.Mobj.height then
  begin
    bounceblocking; // doesn't fit
    result := false;
    exit;
  end;

  if TMapUtilRoutines.opentop - TMapSlide.Mobj.z < TMapSlide.Mobj.height then
  begin
    bounceblocking; // mobj is too high
    result := false;
    exit;
  end;

  result := true; // this line doesn't block movement
end;

//==============================================================================
//
// P_BounceWall
//
//==============================================================================
class procedure TMapRoutines.P_BounceWall(AMo: Pmobj_t);
var
  LLeadx, LLeady: fixed_t;
  LSide: integer;
  LLineangle, LMoveangle, LDeltaangle: angle_t;
  LMovelen: fixed_t;
begin
  TMapSlide.Mobj := AMo;
//
// trace along the three leading corners
//
  if AMo.momx > 0 then
    LLeadx := AMo.x + AMo.radius
  else
    LLeadx := AMo.x - AMo.radius;

  if AMo.momy > 0 then
    LLeady := AMo.y + AMo.radius
  else
    LLeady := AMo.y - AMo.radius;

  TMapSlide.BestFrac := FRACUNIT + 1;
  TMapUtilRoutines.P_PathTraverse(LLeadx, LLeady, LLeadx + AMo.momx, LLeady + AMo.momy, PT_ADDLINES, TMapLocalRoutines.PTR_BounceTraverse);

  LSide := TMapUtilRoutines.P_PointOnLineSide(AMo.x, AMo.y, TMapSlide.BestLine);
  LLineangle := TRendererMain.R_PointToAngle2(0, 0, TMapSlide.BestLine.dx, TMapSlide.BestLine.dy);
  if LSide = 1 then
    LLineangle := LLineangle + ANG180;
  LMoveangle := TRendererMain.R_PointToAngle2(0, 0, AMo.momx, AMo.momy);
  LDeltaangle := (2 * LLineangle) - LMoveangle;

  LDeltaangle := LDeltaangle shr ANGLETOFINESHIFT;

  LMovelen := TMapUtilRoutines.P_AproxDistance(AMo.momx, AMo.momy);
  LMovelen := TEngineFixedRoutines.FixedMul(LMovelen, 3 * FRACUNIT div 4); // friction
  if LMovelen < FRACUNIT then
    LMovelen := 2 * FRACUNIT;
  AMo.momx := TEngineFixedRoutines.FixedMul(LMovelen, TEngineTableRoutines.finecosine[LDeltaangle]);
  AMo.momy := TEngineFixedRoutines.FixedMul(LMovelen, TEngineTableRoutines.finesine[LDeltaangle]);
end;
end.
