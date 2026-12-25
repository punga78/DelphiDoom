{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for movement and collisions       }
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
  ///   What Heretic does differently in the movement and collision code of p_map. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every moving thing
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Heretic\p_map.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from
  /// </remarks>
  TMapGameRules = class sealed
  public
    const
      /// <summary>First version that checks the lines with the slopes and moves the sectors that depend on another</summary>
      SlopesVersion = VERSION115;
      /// <summary>A teleported thing is put on the floor of the destination</summary>
      TeleportSetsZ = False;
      /// <summary>The puff on a sky hack wall is spawned in the compatibility mode (Doom: out of it, and the shot always stops there)</summary>
      SkyHackPuffInCompatibility = True;
      /// <summary>The flags of a thing that runs no special of the lines it touches or crosses</summary>
      NoSpecHitFlags = MF_TELEPORT or MF_NOCLIP;
      /// <summary>A move stopped by a thing or by a wall pushes the lines it touched</summary>
      PushesLinesWhenBlocked = False;
      /// <summary>The dropoff a thing does not walk over</summary>
      DropoffHeight = 24 * FRACUNIT;
      /// <summary>What a thing that jumps down adds to it</summary>
      JumpDownMargin = 120 * FRACUNIT;
      /// <summary>The step a sliding thing climbs</summary>
      SlideStepMargin = 24 * FRACUNIT;
      /// <summary>The damage a sector that crushes a thing does to it every fourth tic</summary>
      CrushDamage = 10;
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
  TMapRoutines = class sealed
  public
    //==============================================================================
    // P_CheckForPushSpecial
    //
    // CheckForPushSpecial
    //
    //==============================================================================
    /// <summary>
    ///   When a thing hits a line that has a special, activates it as a push or impact line depending on the thing's
    ///   PUSHWALL or IMPACT flag.
    /// </summary>
    class procedure P_CheckForPushSpecial(ALine: Pline_t; ASide: integer; AMobj: Pmobj_t); static;
  end;


implementation

uses
  d_delphi,
  DelphiDoom.Engine.World.BloodSpawner,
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
  DelphiDoom.Engine.World.SwitchRules,
  p_switch,
  p_tick,
  p_sounds,
  p_udmf,
  udmf_spec,
  ps_main,  // JVAL: Script Events
  r_main,
  r_sky,
  r_intrpl,
  r_translations,
  z_zone,
  p_map;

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
  result := AFlags and MF_NOCLIP <> 0;
end;

class function TMapGameRules.NoClipSkipsLines(const AFlags: integer): boolean;
begin
  result := false;
end;

class procedure TMapGameRules.ClearBlockingThing;
begin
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
end;

class function TMapGameRules.SnapsToFloor(AThing: Pmobj_t): boolean;
begin
  result := true;
end;

class function TMapGameRules.SkipsAimAt(ATh: Pmobj_t): boolean;
begin
  result := false;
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
  result := AT1.z + TDelphiRoutines._SHR1(AT1.height) + 8 * FRACUNIT;
  if AT1.flags2 and MF2_FEETARECLIPPED <> 0 then
    result := result - FOOTCLIPSIZE;
end;

class function TMapGameRules.LineAttackFlags(const ADamage: integer): integer;
begin
  result := PT_ADDLINES or PT_ADDTHINGS;
end;

class procedure TMapGameRules.LineAttackMissed(AT1: Pmobj_t; AX2, AY2: fixed_t; ASlope: fixed_t;
  ADistance: fixed_t);
begin
end;

class procedure TMapGameRules.UseBlockedByWall(AUsething: Pmobj_t);
begin
  //S_StartSound(usething, Ord(sfx_noway));
end;

class procedure TMapGameRules.UseNonSpecialLine(AUsething: Pmobj_t);
begin
end;

class function TMapGameRules.UseSpecialLine(AUsething: Pmobj_t; ALi: Pline_t; ASide: integer): boolean;
begin
  TSwitchRoutines.P_UseSpecialLine(AUsething, ALi, ASide);
  TUdmfSpecRoutines.P_ActivateLine(ALi, AUsething, 0, ULAC_USE);

  // can't use for than one special line in a row
  result := false;
end;

class function TMapGameRules.IsConcussionProof(AThing: Pmobj_t): boolean;
begin
  // Boss spider and cyborg
  // take no damage from concussion.
  result := (AThing._type = Ord(MT_MINOTAUR)) or (AThing._type = Ord(MT_SORCERER1)) or (AThing._type = Ord(MT_SORCERER2)) or
    (AThing.flags2 and MF2_BOSS <> 0);
end;

class procedure TMapGameRules.SetBlastExtent(const ADistance: integer; const ADmsource: boolean);
begin
end;

class function TMapGameRules.OutOfBlast(AThing, ABombspot, ABombsource: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.BlastDamage(AThing: Pmobj_t; const ABombdamage, ADist: integer): integer;
begin
  result := ABombdamage - ADist;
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
end;

class function TMapGameRules.CheckLineBlocking(ALd: Pline_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      begin
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
        result := false;  // explicitly blocking everything
        TMapCheck.BounceLine := ALd;
        exit;
      end;
    end;

    if (TMapCheck.Thing.player = nil) and (ALd.flags and ML_BLOCKMONSTERS <> 0) then // stile-ok: S14 with Assigned() the compiler emits more code
    begin
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    if (Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKPLAYERS <> 0) then
    begin
      result := false;  // blocking players
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    // killough 8/9/98: monster-blockers don't affect friends
    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (TMapCheck.Thing.player = nil) and (TMapCheck.Thing.flags2_ex and MF2_EX_FRIEND = 0) then // stile-ok: S14 with Assigned() the compiler emits more code
      begin
        if ALd.flags and ML_BLOCKMONSTERS <> 0 then
        begin
          result := false;  // block monsters only
          TMapCheck.BounceLine := ALd;
          exit;
        end;
        if (ALd.flags and ML_BLOCKLANDMONSTERS <> 0) and (TMapCheck.Thing.flags and MF_INFLOAT = 0) then
        begin
          result := false;  // block land monsters only
          TMapCheck.BounceLine := ALd;
          exit;
        end;
      end;
  end;

  result := true;
end;

class function TMapGameRules.CheckLineBlockingTM(ALd: Pline_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      begin
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
        result := false;  // explicitly blocking everything
        TMapCheck.BounceLine := ALd;
        exit;
      end;
    end;

    if (TMapCheck.Thing.player = nil) and ((ALd.flags and ML_BLOCKMONSTERS) <> 0) then // stile-ok: S14 with Assigned() the compiler emits more code
    begin
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    if (Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKPLAYERS <> 0) then
    begin
      result := false;  // blocking players
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    // killough 8/9/98: monster-blockers don't affect friends
    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (TMapCheck.Thing.player = nil) and (TMapCheck.Thing.flags2_ex and MF2_EX_FRIEND = 0) then // stile-ok: S14 with Assigned() the compiler emits more code
      begin
        if ALd.flags and ML_BLOCKMONSTERS <> 0 then
        begin
          result := false;  // block monsters only
          TMapCheck.BounceLine := ALd;
          exit;
        end;
        if (ALd.flags and ML_BLOCKLANDMONSTERS <> 0) and (TMapCheck.Thing.flags and MF_INFLOAT = 0) then
        begin
          result := false;  // block land monsters only
          TMapCheck.BounceLine := ALd;
          exit;
        end;
      end;
  end;

  result := true;
end;

class function TMapGameRules.StepsOnBlockingThing(AThing: Pmobj_t): boolean;
begin
  result := false;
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
  result := AThing.flags and MF_TELEPORT <> 0;
end;

class function TMapGameRules.FlightBlocked(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.StepTooHighOnFoot(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.IgnoresStepHeight(AThing: Pmobj_t): boolean;
begin
  result := AThing.flags and MF_TELEPORT <> 0;
end;

class function TMapGameRules.MissileStepTooHigh(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.IgnoresDropoff(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.CannotLeaveFloorPic(AThing: Pmobj_t): boolean;
begin
  // JVAL: Version 204
  result := (TGameRoutines.G_PlayingEngineVersion >= VERSION204) and (AThing.flags2_ex and MF2_EX_CANTLEAVEFLOORPIC <> 0);
end;

class procedure TMapGameRules.UpdateFloorClip(AThing: Pmobj_t);
begin
  if (AThing.flags2 and MF2_FOOTCLIP <> 0) and (TMobjBaseRoutines.P_GetThingFloorType(AThing) <> FLOOR_SOLID) then
    AThing.flags2 := AThing.flags2 or MF2_FEETARECLIPPED
  else if AThing.flags2 and MF2_FEETARECLIPPED <> 0 then
    AThing.flags2 := AThing.flags2 and not MF2_FEETARECLIPPED;
end;

class procedure TMapGameRules.CrossSpecialLine(ALd: Pline_t; AOldside: integer; AThing: Pmobj_t);
begin
  TSpecRoutines.P_CrossSpecialLine(TDelphiRoutines.pDiff(ALd, TSetupBaseRoutines.lines, SizeOf(line_t)), AOldside, AThing);
  if Assigned(AThing.player) then
  begin
    TUdmfSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, ULAC_CROSS);
  end
  else if AThing.flags5_ex and MF5_EX_MCROSS <> 0 then
  begin
    TUdmfSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, ULAC_MCROSS);
  end
  else if AThing.flags5_ex and MF5_EX_PCROSS <> 0 then
  begin
    TUdmfSpecRoutines.P_ActivateLine(ALd, AThing, AOldside, ULAC_PCROSS);
  end;
end;

class function TMapGameRules.CheckThingContact(AThing: Pmobj_t): boolean;
var
  LDamage: integer;
begin
  if TMapCheck.Thing.flags2 and MF2_PASSMOBJ <> 0 then
  begin // check if a mobj passed over/under another object

    if ((TMapCheck.Thing._type = Ord(MT_IMP)) or (TMapCheck.Thing._type = Ord(MT_WIZARD))) and
       ((AThing._type = Ord(MT_IMP)) or (AThing._type = Ord(MT_WIZARD))) then
    begin // don't let imps/wizards fly over other imps/wizards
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
    LDamage := ((TEngineRandomRoutines.P_Random mod 8) + 1) * TMapCheck.Thing.info.damage;
    TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing, LDamage);

    TMapCheck.Thing.flags := TMapCheck.Thing.flags and not MF_SKULLFLY;
    TMapCheck.Thing.momx := 0;
    TMapCheck.Thing.momy := 0;
    TMapCheck.Thing.momz := 0;

    TMobjBaseRoutines.P_SetMobjState(TMapCheck.Thing, statenum_t(TMapCheck.Thing.info.spawnstate));

    result := false;  // stop moving
    exit;
  end;

  // missiles can hit other things
  if TMapCheck.Thing.flags and MF_MISSILE <> 0 then
  begin
    if (AThing.flags_ex and MF_EX_GHOST <> 0) and (TMapCheck.Thing.flags_ex and MF_EX_THRUGHOST <> 0) then
    begin
      result := true;
      exit;
    end;

    // Check for passing through a ghost
    if (AThing.flags and MF_SHADOW <> 0) and (TMapCheck.Thing.flags2 and MF2_THRUGHOST <> 0) then
    begin
      result := true;
      exit;
    end;

    // see if it went over / under
    if TMapCheck.Thing.z > AThing.z + AThing.height then
    begin
      result := true; // overhead
      exit;
    end;
    if TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z then
    begin
      result := true; // underneath
      exit;
    end;

    if (Assigned(TMapCheck.Thing.target)) and (
       (TMapCheck.Thing.target._type = AThing._type) or
       // JVAL: 20211126 - Inherited actors do not hurt each other
       (TInfoCommonRoutines.Info_GetInheritance(TMapCheck.Thing.target.info) = TInfoCommonRoutines.Info_GetInheritance(AThing.info))) then
    begin
      if (TGameRoutines.G_PlayingEngineVersion <= VERSION206) or TCommonFriendActions.P_ProjectileImmune(AThing, TMapCheck.Thing.target) then
      begin
        // Don't hit same species as originator.
        if AThing = TMapCheck.Thing.target then // Don't missile self
        begin
          result := true;
          exit;
        end;

        // Hit same species as originator, explode, no damage
        if (AThing._type <> Ord(MT_PLAYER)) and (AThing.flags2_ex and MF2_EX_MISSILEHURTSPECIES = 0) then
        begin
          // Explode, but do no damage.
          // Let players missile other players.
          result := false;
          exit;
        end;
      end;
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

    if TMapCheck.Thing.flags2 and MF2_RIP <> 0 then
    begin
      if (AThing.flags and MF_NOBLOOD = 0) and
         (AThing.flags_ex and MF_EX_INVULNERABLE = 0) then
      begin // Ok to spawn some blood
        TMobjRoutines.P_RipperBlood(TMapCheck.Thing);
      end;

      if TMapCheck.Thing.info.ripsound <> 0 then
        TMobjSoundRoutines.A_RipSound1(TMapCheck.Thing)
      else
        TSoundRoutines.S_StartSound(TMapCheck.Thing, Ord(sfx_ripslop));

      LDamage := ((TEngineRandomRoutines.P_Random and 3) + 2) * TMapCheck.Thing.damage;
      TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);

      TMapBaseRoutines.P_PushByContact(AThing);

      TMapCheck.NumSpecHit := 0;

      result := true;
      exit;
    end;

    // damage / explode
    if TMapCheck.Thing.flags3_ex and MF3_EX_ABSOLUTEDAMAGE <> 0 then
      LDamage := TMapCheck.Thing.info.damage
    else if TMapCheck.Thing.flags3_ex and MF3_EX_STRIFEDAMAGE <> 0 then
      LDamage := ((TEngineRandomRoutines.P_Random mod 4) + 1) * TMapCheck.Thing.info.damage
    else
      LDamage := ((TEngineRandomRoutines.P_Random mod 8) + 1) * TMapCheck.Thing.info.damage;
    if LDamage <> 0 then
    begin
      if (AThing.flags and MF_NOBLOOD = 0) and (TEngineRandomRoutines.P_Random < 192) then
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
  result := AMomentum div 4;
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
  TSpecRoutines.P_ShootSpecialLine(AShootthing, ALi);
  TUdmfSpecRoutines.P_ActivateLine(ALi, AShootthing, 0, ULAC_IMPACT);
end;

class function TMapGameRules.ShotPassesThrough(ATh: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.ShotHitsThing(AIntr: Pintercept_t; ATh: Pmobj_t; AX, AY, AZ: fixed_t): boolean;
begin
  // Spawn bullet puffs or blood spots,
  // depending on target type.
  if AIntr.d.thing.flags and MF_NOBLOOD <> 0 then
    TMobjBaseRoutines.P_SpawnPuff(AX, AY, AZ)
  else
    TBloodSpawner.SpawnRed(AX, AY, AZ, TMapAim.Damage, AIntr.d.thing);

  if TMapAim.Damage <> 0 then
    TInteractionRoutines.P_DamageMobj(ATh, TMapAim.ShootThing, TMapAim.ShootThing, TMapAim.Damage);

  // don't go any farther
  result := false;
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
    if AMobj.flags5_ex and MF5_EX_PUSHWALL <> 0 then
      TUdmfSpecRoutines.P_ActivateLine(ALine, AMobj, ASide, ULAC_PUSH)
    else if AMobj.flags5_ex and MF5_EX_IMPACT <> 0 then
      TUdmfSpecRoutines.P_ActivateLine(ALine, AMobj, ASide, ULAC_IMPACT);
  end;
end;


//==============================================================================
//
// PIT_ChangeSector
//
//==============================================================================
class function TMapGameRules.IsCrushedBody(AThing: Pmobj_t): boolean;
begin
  result := AThing.health <= 0;
end;

class function TMapGameRules.CrunchBody(AThing: Pmobj_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    if AThing.flags4_ex and MF4_EX_DONTGIB = 0 then
    begin
      if AThing.info.crushstate > 0 then
        if AThing.state <> @TInfoRoutines.states[AThing.info.crushstate] then
        begin
          TMobjBaseRoutines.P_SetMobjState(AThing, statenum_t(AThing.info.crushstate));
          if AThing.bloodcolor <> 0 then
            TRendererTranslations.R_SetMobjBloodTranslation(AThing, AThing.bloodcolor);
        end;
      AThing.flags4_ex := AThing.flags4_ex or MF4_EX_DONTGIB;
    end;

  AThing.flags := AThing.flags and not MF_SOLID; // JVAL: check
  AThing.height := 0;
  AThing.radius := 0;

  // keep checking
  result := true;
  exit;
end;

class function TMapGameRules.IsDroppedItem(AThing: Pmobj_t): boolean;
begin
  result := AThing.flags and MF_DROPPED <> 0;
end;

class procedure TMapGameRules.CrushBlood(AThing: Pmobj_t);
var
  LMo: Pmobj_t;
begin
  // spray blood in a random direction
  LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, AThing.z + AThing.height div 2, Ord(MT_BLOOD));

  LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
  LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
end;

end.
