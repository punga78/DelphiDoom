{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Strife for movement and collisions        }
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
  ///   What Strife does differently in the movement and collision code of p_map. The unit of the
  ///   same name in the folder of each game is chosen by the project, so the calls are bound at
  ///   compile time: no virtual call and no interface, this is the path of every moving thing
  /// </summary>
  /// <remarks>
  ///   The bodies are the lines of the old IdTech1\Strife\p_map.pas, moved as they were: the methods keep
  ///   the names of the parameters and the style of the routine they come from
  /// </remarks>
  TMapGameRules = class sealed
  public
    const
      /// <summary>First version that checks the lines with the slopes and moves the sectors that depend on another</summary>
      SlopesVersion = VERSION122;
      /// <summary>A teleported thing is put on the floor of the destination</summary>
      TeleportSetsZ = True; // haleyjd 09/15/10: [STRIFE] Rogue added a z-set here
      /// <summary>The puff on a sky hack wall is spawned in the compatibility mode (Doom: out of it, and the shot always stops there)</summary>
      SkyHackPuffInCompatibility = True;
      /// <summary>The flags of a thing that runs no special of the lines it touches or crosses</summary>
      NoSpecHitFlags = MF_NOCLIP;
      /// <summary>A move stopped by a thing or by a wall pushes the lines it touched</summary>
      PushesLinesWhenBlocked = False;
      /// <summary>The dropoff a thing does not walk over</summary>
      DropoffHeight = 32 * FRACUNIT; // haleyjd 20110204 [STRIFE]: dropoff height changed 24 -> 32
      /// <summary>What a thing that jumps down adds to it</summary>
      JumpDownMargin = 112 * FRACUNIT;
      /// <summary>The step a sliding thing climbs</summary>
      SlideStepMargin = 16 * FRACUNIT; // villsa [STRIFE] change from 24 to 16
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
  TMapRoutines = class sealed // stile-ok: S05 nome storico condiviso con il progetto originale
  public
    class var
      blockingline: Pline_t;
  public
    //==============================================================================
    // P_CheckForPushSpecial
    //
    // CheckForPushSpecial
    //
    //==============================================================================
    /// <summary>
    ///   Activates a line's special as a push or impact trigger when the mobj bumping into it has the push-wall or
    ///   impact flag.
    /// </summary>
    class procedure P_CheckForPushSpecial(ALine: Pline_t; ASide: integer; AMobj: Pmobj_t); static;

    //==============================================================================
    //
    // P_CheckPositionZ
    //
    //==============================================================================
    /// <summary>
    ///   Strife 3D object clipping: tests whether a mobj fits at its x,y with the given z, so things standing on top of
    ///   one another collide.
    /// </summary>
    class function P_CheckPositionZ(AThing: Pmobj_t; AHeight: fixed_t): boolean; static;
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
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_sounds,
  p_udmf,
  udmf_spec,
  ps_main,  // JVAL: Script Events
  r_main,
  r_sky,
  r_intrpl,
  r_translations,
  z_zone,
  p_secnodes,
  p_map;

{ TMapGameRules }

class function TMapGameRules.PointInSector(const AX, AY: fixed_t): Psector_t;
begin
  result := TRendererMain.R_PointInSubsector(AX, AY).sector;
end;

class function TMapGameRules.CanStomp(AThing: Pmobj_t): boolean;
begin
  // [STRIFE] monsters DO stomp things, on all levels
  // Basically, one thing involved must be a player.
  // Monsters can telefrag players, and players can telefrag monsters, but
  // monsters cannot telefrag other monsters.
  result := (Assigned(TMapCheck.Thing.player)) or (Assigned(AThing.player));
end;

class procedure TMapGameRules.MarkJustAppeared(AThing: Pmobj_t);
begin
  AThing.flags2_ex := AThing.flags2_ex or MF2_EX_JUSTAPPEARED;
end;

class function TMapGameRules.HasFlightPower(const AP: Pplayer_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.KeepsOldSameZ(const AA, AB: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TMapGameRules.BeginCheckPosition;
begin
  // [STRIFE] clear blockingline (see P_XYMovement, P_BlockLinesIterator)
  TMapRoutines.blockingline := nil;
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
  result := false;
end;

class function TMapGameRules.FlightBobs(AMo: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.HasLowGravity(AMo: Pmobj_t): boolean;
begin
  result := AMo.flags_ex and MF_EX_LOWGRAVITY <> 0;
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
  result := AT1.z + (AT1.height div 2) + 8 * FRACUNIT;
end;

class function TMapGameRules.NoTargetSlope(AT1: Pmobj_t): fixed_t;
begin
  // villsa [STRIFE] checks for player pitch
  if Assigned(AT1.player) then
    result := (Pplayer_t(AT1.player).lookdir * FRACUNIT) div 160
  else
    result := 0;
end;

class function TMapGameRules.AttackOriginZ(AT1: Pmobj_t): fixed_t;
begin
  result := AT1.z + TDelphiRoutines._SHR1(AT1.height) + 8 * FRACUNIT;
end;

class function TMapGameRules.LineAttackFlags(const ADamage: integer): integer;
begin
  // villsa [STRIFE] test lines only if damage is <= 0
  if ADamage >= 1 then
    result := PT_ADDLINES or PT_ADDTHINGS
  else
    result := PT_ADDLINES;
end;

class procedure TMapGameRules.LineAttackMissed(AT1: Pmobj_t; AX2, AY2: fixed_t; ASlope: fixed_t;
  ADistance: fixed_t);
begin
end;

class procedure TMapGameRules.UseBlockedByWall(AUsething: Pmobj_t);
begin
  TSoundRoutines.S_StartSound(AUsething, Ord(sfx_noway));
end;

class procedure TMapGameRules.UseNonSpecialLine(AUsething: Pmobj_t);
begin
end;

class function TMapGameRules.UseSpecialLine(AUsething: Pmobj_t; ALi: Pline_t; ASide: integer): boolean;
begin
  TSwitchRoutines.P_UseSpecialLine(AUsething, ALi, ASide);
  TUdmfSpecRoutines.P_ActivateLine(ALi, AUsething, 0, ULAC_USE);

  // can't use for than one special line in a row
  //WAS can't use for than one special line in a row
  //jff 3/21/98 NOW multiple use allowed with enabling line flag

  result := not TGameRoutines.G_NeedsCompatibilityMode and ((ALi.flags and ML_PASSUSE) <> 0);
end;

class function TMapGameRules.IsConcussionProof(AThing: Pmobj_t): boolean;
begin
  // haleyjd 10/04/10: Spectrals are not damaged by blast radii
  // Bosses take no damage from concussion.
  // villsa [STRIFE] unused
  // - haleyjd: INQUISITOR
  result := (AThing.flags and MF_SPECTRAL <> 0) or (AThing._type = Ord(MT_INQUISITOR));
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
  // villsa [STRIFE] Send out 0 damage tracers to shatter nearby glass.
  ASpot.z := ASpot.z + 32 * FRACUNIT;
  TMapBaseRoutines.P_LineAttack(ASpot, 0,      ADist, 1, 0);
  TMapBaseRoutines.P_LineAttack(ASpot, ANG90,  ADist, 1, 0);
  TMapBaseRoutines.P_LineAttack(ASpot, ANG180, ADist, 1, 0);
  TMapBaseRoutines.P_LineAttack(ASpot, ANG270, ADist, 1, 0);
  ASpot.z := ASpot.z - 32 * FRACUNIT;
end;

class function TMapGameRules.SuspendPickup(AMobj: Pmobj_t): integer;
begin
  result := 0;
end;

class procedure TMapGameRules.RestorePickup(AMobj: Pmobj_t; const AFlags: integer);
begin
end;

class function TMapGameRules.ChangeSectorByThingList(ASector: Psector_t): boolean;
begin
  result := not TGameRoutines.G_NeedsCompatibilityMode;
  if result then
    TSecnodeRoutines.P_ChangeSectorNodes(ASector);
end;

class procedure TMapGameRules.BlastedHitsWall(AMo: Pmobj_t);
begin
end;

class function TMapGameRules.CheckLineBlocking(ALd: Pline_t): boolean;
begin
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    // villsa [STRIFE] include jumpover flag
    if (ALd.flags and ML_BLOCKING <> 0) and
       ((ALd.flags and ML_JUMPOVER = 0) or (TMapCheck.FloorZ + (32 * FRACUNIT) > TMapCheck.Thing.z)) then
    begin
      if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      begin
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
        result := false;  // explicitly blocking everything
        TMapCheck.BounceLine := ALd;
        exit;
      end;
    end;

    // villsa [STRIFE] exclude floaters from blockmonster lines
    if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) and
       (TMapCheck.Thing.flags and MF_FLOAT = 0) then
    begin
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    // villsa [STRIFE]
    if (ALd.flags and ML_BLOCKFLOATERS <> 0) and (TMapCheck.Thing.flags and MF_FLOAT <> 0) then
    begin
      result := false;  // block floaters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    // villsa [STRIFE] include jumpover flag
    if (ALd.flags and ML_BLOCKING <> 0) and
       ((ALd.flags and ML_JUMPOVER = 0) or (TMapCheck.FloorZ + (32 * FRACUNIT) > TMapCheck.Thing.z)) then
    begin
      TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;

    // villsa [STRIFE] exclude floaters from blockmonster lines
    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) and
         (TMapCheck.Thing.flags and MF_FLOAT = 0) then
      begin
        result := false;  // block monsters only
        TMapCheck.BounceLine := ALd;
        exit;
      end;

    // villsa [STRIFE]
    if (ALd.flags and ML_BLOCKFLOATERS <> 0) and (TMapCheck.Thing.flags and MF_FLOAT <> 0) then
    begin
      result := false;  // block floaters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end;

  result := true;
end;

class function TMapGameRules.CheckLineBlockingTM(ALd: Pline_t): boolean;
begin
  // villsa [STRIFE] include jumpover flag
  if (ALd.flags and ML_BLOCKING <> 0) and
     ((ALd.flags and ML_JUMPOVER = 0) or (TMapCheck.FloorZ + (32 * FRACUNIT) > TMapCheck.Thing.z)) then
  begin
    if ALd.flags and ML_BLOCKING <> 0 then
    begin
      result := false;  // explicitly blocking everything
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end;

  // villsa [STRIFE] exclude floaters from blockmonster lines
  if TGameRoutines.G_PlayingEngineVersion <= VERSION206 then
  begin
    if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) and
       (TMapCheck.Thing.flags and MF_FLOAT = 0) then
    begin
        TMapRoutines.P_CheckForPushSpecial(ALd, 0, TMapCheck.Thing);
      result := false;  // block monsters only
      TMapCheck.BounceLine := ALd;
      exit;
    end;
  end
  else
  begin
    if TMapCheck.Thing.flags3_ex and MF3_EX_NOBLOCKMONST = 0 then
      if (not Assigned(TMapCheck.Thing.player)) and (ALd.flags and ML_BLOCKMONSTERS <> 0) and
         (TMapCheck.Thing.flags and MF_FLOAT = 0) then
      begin
        result := false;  // block monsters only
        TMapCheck.BounceLine := ALd;
        exit;
      end;
  end;

  // villsa [STRIFE]
  if (ALd.flags and ML_BLOCKFLOATERS <> 0) and (TMapCheck.Thing.flags and MF_FLOAT <> 0) then
  begin
    result := false;  // block floaters only
    TMapCheck.BounceLine := ALd;
    exit;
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
  result := false;
end;

class function TMapGameRules.FlightBlocked(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.StepTooHighOnFoot(AThing: Pmobj_t): boolean;
begin
  // villsa [STRIFE] non-robots are limited to 16 unit step height
  result := (AThing.flags and MF_NOBLOOD = 0) and (TMapCheck.FloorZ - AThing.z > 16 * FRACUNIT);
end;

class function TMapGameRules.IgnoresStepHeight(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TMapGameRules.MissileStepTooHigh(AThing: Pmobj_t): boolean;
begin
  // villsa [STRIFE] special case for missiles
  result := (AThing.flags and MF_MISSILE <> 0) and (TMapCheck.FloorZ - AThing.z > 4 * FRACUNIT);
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
  if AThing.flags and MF_FEETCLIPPED <> 0 then
  begin
    if (AThing.z = Psubsector_t(AThing.subsector).sector.floorheight) and
       (TMobjBaseRoutines.P_GetThingFloorType(AThing) > FLOOR_SOLID) then
      AThing.floorclip := FOOTCLIPSIZE
    else
      AThing.floorclip := 0;
  end;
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
  // villsa [STRIFE] see if it went over / under
  if AThing.height + AThing.z < TMapCheck.Thing.z then
  begin
    result := true;    // overhead
    exit;
  end;

  // villsa [STRIFE] see if it went over / under
  if TMapCheck.Thing.z + TMapCheck.Thing.height < AThing.z then
  begin
    result := true;    // underneath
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

    // villsa [STRIFE] updated to strife version
    if (Assigned(TMapCheck.Thing.target)) and (
       (TMapCheck.Thing.target._type = AThing._type) or
       // JVAL: 20211126 - Inherited actors do not hurt each other
       (TInfoCommonRoutines.Info_GetInheritance(TMapCheck.Thing.target.info) = TInfoCommonRoutines.Info_GetInheritance(AThing.info))) then
    begin
      if (TGameRoutines.G_PlayingEngineVersion <= VERSION206) or TCommonFriendActions.P_ProjectileImmune(AThing, TMapCheck.Thing.target) then
      begin
        // Don't hit same species as originator.
        if AThing = TMapCheck.Thing.target then
        begin
          result := true;
          exit;
        end;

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

    // haleyjd 09/01/10: [STRIFE] Spectral check:
    // Missiles cannot hit SPECTRAL entities unless the missiles are also
    // flagged as SPECTRAL.
    if (AThing.flags and MF_SPECTRAL <> 0) and (TMapCheck.Thing.flags and MF_SPECTRAL = 0) then
    begin
      result := true; // keep going
      exit;
    end;

    // mbf21: ripper projectile
    if TMapCheck.Thing.flags4_ex and MF4_EX_RIP <> 0 then
    begin
      LDamage := ((TEngineRandomRoutines.P_Random and 3) + 2) * TMapCheck.Thing.info.damage;
      if (AThing.flags and MF_NOBLOOD = 0) and
         (AThing.flags_ex and MF_EX_INVULNERABLE = 0) then
      begin
        if AThing.flags2_ex and MF2_EX_BLUEBLOOD <> 0 then
          TMobjRoutines.P_SpawnBlueBlood(TMapCheck.Thing.x, TMapCheck.Thing.y, TMapCheck.Thing.z, LDamage)
        else if AThing.flags2_ex and MF2_EX_GREENBLOOD <> 0 then
          TMobjRoutines.P_SpawnGreenBlood(TMapCheck.Thing.x, TMapCheck.Thing.y, TMapCheck.Thing.z, LDamage)
        else
          TMobjRoutines.P_SpawnBlood(TMapCheck.Thing.x, TMapCheck.Thing.y, TMapCheck.Thing.z, LDamage, AThing);
      end;

      TMobjSoundRoutines.A_RipSound1(TMapCheck.Thing);

      TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);

      // JVAL: Pushable things
      TMapBaseRoutines.P_PushByContact(AThing);

      TMapCheck.NumSpecHit := 0;

      result := true;
      exit;
    end;

    // damage / explode
    if TMapCheck.Thing.flags3_ex and MF3_EX_ABSOLUTEDAMAGE <> 0 then
      LDamage := TMapCheck.Thing.info.damage
    else if TMapCheck.Thing.flags3_ex and MF3_EX_DOOMDAMAGE <> 0 then
      LDamage := ((TEngineRandomRoutines.P_Random mod 8) + 1) * TMapCheck.Thing.info.damage
    else
    // haleyjd 09/01/10: [STRIFE] Modified missile damage formula
      LDamage := ((TEngineRandomRoutines.P_Random and 3) + 1) * TMapCheck.Thing.info.damage;
    TInteractionRoutines.P_DamageMobj(AThing, TMapCheck.Thing, TMapCheck.Thing.target, LDamage);

    // don't traverse any more
    result := false;
    exit;
  end;

  // JVAL: Pushable things
  TMapBaseRoutines.P_PushByContact(AThing);

  // check for special pickup
  result := TMapBaseRoutines.P_ContactPickup(AThing);
end;

class function TMapGameRules.CanBePushed(AThing: Pmobj_t): boolean;
begin
  result := (AThing.flags2_ex and MF2_EX_PUSHABLE <> 0) and (TMapCheck.Thing.flags2_ex and MF2_EX_CANNOTPUSH = 0);
end;

class function TMapGameRules.QuarterMomentum(const AMomentum: fixed_t): fixed_t;
begin
  result := AMomentum div 4;
end;

class function TMapGameRules.PicksUpOnContact: boolean;
begin
  // villsa [STRIFE] no longer checks MF_PICKUP flag
  result := Assigned(TMapCheck.Thing.player);
end;

class procedure TMapGameRules.SpawnWallPuff(AX, AY, AZ: fixed_t);
begin
  // villsa [STRIFE]
  if TMapAim.Damage > 0 then
  begin
    // villsa [STRIFE] Test against Mauler attack range
    if TMapAim.AttackRange <> 2112 * FRACUNIT then
      TMobjBaseRoutines.P_SpawnPuff(AX, AY, AZ)  // Spawn bullet puffs.
    else
      TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_STRIFEPUFF3));
  end;
end;

class procedure TMapGameRules.ShootSpecialLine(AShootthing: Pmobj_t; ALi: Pline_t);
begin
  TSpecRoutines.P_ShootSpecialLine(AShootthing, ALi);
  TUdmfSpecRoutines.P_ActivateLine(ALi, AShootthing, 0, ULAC_IMPACT);
end;

class function TMapGameRules.ShotPassesThrough(ATh: Pmobj_t): boolean;
begin
  // haleyjd 09/18/10: [STRIFE] Corrected - not MVIS, but SPECTRAL.
  result := ATh.flags and MF_SPECTRAL <> 0;
end;

class function TMapGameRules.ShotHitsThing(AIntr: Pintercept_t; ATh: Pmobj_t; AX, AY, AZ: fixed_t): boolean;
var
  LTh2: Pmobj_t;
begin
  // villsa [STRIFE] Check for Mauler attack range
  if TMapAim.AttackRange = 2112 * FRACUNIT then
  begin
    LTh2 := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, Ord(MT_STRIFEPUFF3));
    LTh2.momz := -FRACUNIT;
    TInteractionRoutines.P_DamageMobj(ATh, LTh2, TMapAim.ShootThing, TMapAim.Damage);
    result := false;
    exit;
  end;

  // Spawn bullet puffs or blood spots,
  // depending on target type.
  if AIntr.d.thing.flags and MF_NOBLOOD <> 0 then
    TMobjRoutines.P_SpawnSparkPuff(AX, AY, AZ) // villsa [STRIFE] call spark puff function instead
  else
  begin
  // JVAL 18/09/2009 Added Blue and Green blood spawners
    if AIntr.d.thing.flags2_ex and MF2_EX_BLUEBLOOD <> 0 then
      TMobjRoutines.P_SpawnBlueBlood(AX, AY, AZ, TMapAim.Damage)
    else if AIntr.d.thing.flags2_ex and MF2_EX_GREENBLOOD <> 0 then
      TMobjRoutines.P_SpawnGreenBlood(AX, AY, AZ, TMapAim.Damage)
    else
      TMobjRoutines.P_SpawnBlood(AX, AY, AZ, TMapAim.Damage, AIntr.d.thing);
  end;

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
// [STRIFE] Changes to crushing behavior
//
//==============================================================================
class function TMapGameRules.IsCrushedBody(AThing: Pmobj_t): boolean;
begin
  result := AThing.health <= 0;
end;

class function TMapGameRules.CrunchBody(AThing: Pmobj_t): boolean;
begin
  // villsa [STRIFE] do something with the player
  if Assigned(AThing.player) then
    if Assigned(Psubsector_t(AThing.subsector).sector.ceilingdata) then
    begin
      TMapCheck.NoFit := true;
      result := false;
      exit;
    end;

  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
  begin
    if (AThing.flags4_ex and MF4_EX_DONTGIB = 0) and (AThing.info.crushstate > 0) then
    begin
      if AThing.state <> @TInfoRoutines.states[AThing.info.crushstate] then
      begin
        TMobjBaseRoutines.P_SetMobjState(AThing, statenum_t(AThing.info.crushstate));
        if AThing.bloodcolor <> 0 then
          TRendererTranslations.R_SetMobjBloodTranslation(AThing, AThing.bloodcolor);
      end;
      AThing.flags4_ex := AThing.flags4_ex or MF4_EX_DONTGIB;
    end
    else if AThing.flags4_ex and MF4_EX_DONTGIB = 0 then
      TStrifeMonsterActions.A_BodyParts(AThing); // villsa [STRIFE] spit out meat/junk stuff
  end
  else
    TStrifeMonsterActions.A_BodyParts(AThing); // villsa [STRIFE] spit out meat/junk stuff

  AThing.flags := AThing.flags and not MF_SOLID;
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
  LPlr: Pplayer_t;
begin
  if (AThing.flags and MF_NOBLOOD <> 0) or
     (AThing.flags_ex and MF_EX_INVULNERABLE <> 0) then
  begin
    exit;
  end;

  LPlr := AThing.player;
  if Assigned(LPlr) then
   if LPlr.cheats and CF_GODMODE <> 0 then
   begin
     exit;
   end;

  // spray blood in a random direction
  // JVAL: player with custom blood color :)
  if AThing.flags2_ex and MF2_EX_BLUEBLOOD <> 0 then
    LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, AThing.z + AThing.height div 2, Ord(MT_BLUEBLOOD))
  else if AThing.flags2_ex and MF2_EX_GREENBLOOD <> 0 then
    LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, AThing.z + AThing.height div 2, Ord(MT_GREENBLOOD))
  else
    LMo := TMobjBaseRoutines.P_SpawnMobj(AThing.x, AThing.y, AThing.z + AThing.height div 2, Ord(MT_BLOOD_DEATH));

  LMo.momx := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
  LMo.momy := TDelphiRoutines._SHL(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 12);
end;

//==============================================================================
//
// P_CheckPositionZ
//
// villsa [STRIFE] new function
// Check colliding things on top of one another; ie., 3D Object Clipping
//
//==============================================================================
class function TMapRoutines.P_CheckPositionZ(AThing: Pmobj_t; AHeight: fixed_t): boolean;
var
  LX, LY, LZ: fixed_t;
  LXl, LXh, LYl, LYh, LBx, LBy: integer;
  LNewsubsec: Psubsector_t;
  LR: fixed_t;
begin
  LX := AThing.x;
  LY := AThing.y;
  LZ := AThing.z;

  AThing.z := AHeight;

  TMapCheck.Thing := AThing;
  TMapCheck.Flags := AThing.flags;
  TMapCheck.X := LX;
  TMapCheck.Y := LY;

  LR := TMapCheck.Thing.radius;
  TMapCheck.BBox[BOX_TOP] := LY + LR;
  TMapCheck.BBox[BOX_BOTTOM] := LY - LR;
  TMapCheck.BBox[BOX_RIGHT] := LX + LR;
  TMapCheck.BBox[BOX_LEFT] := LX - LR;

  TMapCheck.CeilingLine := nil;
  LNewsubsec := AThing.subsector;

  // The base floor / ceiling is from the subsector
  // that contains the point.
  // Any contacted lines the step closer together
  // will adjust them.

  // JVAL: Slopes
  TMapCheck.FloorZ := TSlopeRoutines.P_FloorHeight(LNewsubsec.sector, LX, LY);
  TMapCheck.DropOffZ := TMapCheck.FloorZ;
  TMapCheck.CeilingZ := TSlopeRoutines.P_CeilingHeight(LNewsubsec.sector, LX, LY);

  if TMapCheck.Flags and MF_NOCLIP <> 0 then
  begin
    result := true;
    exit;
  end;

  // Check things first, possibly picking things up.
  // The bounding box is extended by MAXRADIUS
  // because mobj_ts are grouped into mapblocks
  // based on their origin point, and can overlap
  // into adjacent blocks by up to MAXRADIUS units.

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_LEFT]) - int64(TSetupBaseRoutines.bmaporgx) - MAXRADIUS);
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_RIGHT]) - int64(TSetupBaseRoutines.bmaporgx) + MAXRADIUS);
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_BOTTOM]) - int64(TSetupBaseRoutines.bmaporgy) - MAXRADIUS);
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_TOP]) - int64(TSetupBaseRoutines.bmaporgy) + MAXRADIUS);
  end
  else
  begin
    LXl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_LEFT] - TSetupBaseRoutines.bmaporgx - MAXRADIUS);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_RIGHT] - TSetupBaseRoutines.bmaporgx + MAXRADIUS);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_BOTTOM] - TSetupBaseRoutines.bmaporgy - MAXRADIUS);
    LYh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_TOP] - TSetupBaseRoutines.bmaporgy + MAXRADIUS);
  end;

  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, TMapBaseRoutines.PIT_CheckThing) then
      begin
        TMapCheck.Thing.z := LZ;
        result := false;
        exit;
      end;

  result := true;
end;
end.
