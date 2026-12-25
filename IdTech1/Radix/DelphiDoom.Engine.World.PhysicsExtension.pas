{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - points of extension of the movement rules          }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PhysicsExtension;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The physics of Rad-X where the rules of Doom (TInterGameRules, TMapGameRules, TMobjGameRules)
  ///   ask for it (issue #169, the "Aggancio della fisica" of IdTech1\Radix\CLAUDE.md). The unit has the
  ///   name and the signatures of the one of IdTech1\Doom\ (which adds nothing and compiles to nothing); the
  ///   project of Radix lists this one, so the engine of the other games has no call at all. The
  ///   numbers are in the classes DelphiDoom.Radix.Physics.* of IdTech1\Radix, the state of the craft
  ///   and of the walls in radix_physics and radix_walls
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TPhysicsExtension = class sealed
  strict private
    class var FHitLine: Pline_t;
  public
    const
      /// <summary>Radix has physics of its own</summary>
      Enabled = True;

    /// <summary>
    ///   P_DamageMobj of Rad-X: a hit to a craft is scaled by the skill (damage * (1 + skill) div 5
    ///   below nightmare) and by a random factor ((128 + P_Random) div 384); never less than 1
    /// </summary>
    class function PlayerDamage(ATarget, AInflictor: Pmobj_t; ADamage: integer): integer; static;
    /// <summary>PIT_CheckThing of Rad-X: the touch damage of the two things that overlap</summary>
    class procedure ThingContact(AThing, AToucher: Pmobj_t); static;
    /// <summary>P_XYMovement of Rad-X: RX_PlaneHitWall</summary>
    class procedure PlayerHitWall(AMo: Pmobj_t; ATryx, ATryy: fixed_t); static;
    /// <summary>
    ///   PIT_CheckLine and P_XYMovement of Rad-X, before the explosion: true when the line that
    ///   stopped the missile is a wall that can be shot (RX_ShootableLine). A one sided line is
    ///   TMapCheck.BounceLine; a two sided one whose opening does not hold the missile is found among the
    ///   lines of the place that was tried (a closed sector, or the panel under an opening, is how
    ///   the walls of Radix are made). The line is remembered, because the explosion runs states
    ///   that move things and change what the movement code leaves behind
    /// </summary>
    class function MissileBlocked(AMo: Pmobj_t): boolean; static;
    /// <summary>P_ExplodeMissile of Rad-X: a missile that can damage walls damages the line that MissileBlocked remembered</summary>
    class procedure MissileExploded(AMo: Pmobj_t); static;
    /// <summary>
    ///   True while a thing that has bounced on the floor or on the ceiling is moved in z (a missile
    ///   that bounced does not explode in that tic); false at the start of every vertical movement
    /// </summary>
    class var Bouncing: Boolean;
    /// <summary>P_ZMovement, after the height is adjusted: a new vertical movement starts</summary>
    class procedure BeginZMovement; static;
    /// <summary>
    ///   P_ZMovement of Rad-X, the thing is at or under the floor: the bounce on the floor (and the end of
    ///   a bouncing missile on a sky floor); false when the missile exploded and the movement is over
    /// </summary>
    class function FloorBounce(AMo: Pmobj_t): boolean; static;
    /// <summary>
    ///   P_ZMovement of Rad-X, the thing is above the ceiling: the bounce on the ceiling; false when the
    ///   missile exploded and the movement is over
    /// </summary>
    class function CeilingBounce(AMo: Pmobj_t): boolean; static;
    /// <summary>
    ///   P_XYMovement of Rad-X, a thing with MF3_EX_WALLBOUNCE was blocked: it bounces, skims, or the
    ///   missile explodes or is removed (Removed: the movement is over). Always true
    /// </summary>
    class function WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t): boolean; static;
    /// <summary>
    ///   P_TryMove of Rad-X: a player with floorslidetics (A_PlayerFloorSlide) does not check the heights of
    ///   the place it goes to, not even that the ceiling and the floor leave room for the height of
    ///   the craft (TMapGameRules.SkipsHeightChecks)
    /// </summary>
    class function SlidesOnPlanes(AThing: Pmobj_t): boolean; static;
    /// <summary>
    ///   P_TryMove of Rad-X, at its start: a missile or a thing without a top speed is checked at every
    ///   step of its way (TRadixStepEngine)
    /// </summary>
    class function MovesInSteps(AThing: Pmobj_t): boolean; static;
    /// <summary>P_TryMove of Rad-X: the check of the way in steps, in place of the P_CheckPosition at the end</summary>
    class function CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static;
    /// <summary>P_GetThingDamage of Rad-X: the damage of a missile or of a skull</summary>
    class function ThingDamage(ATh: Pmobj_t): integer; static;
    /// <summary>
    ///   P_CheckPosition, after the base planes of the sector are set: a missile or a thing that flies
    ///   through skies (THRUSKY) may go past a sky ceiling and below a sky floor
    /// </summary>
    class procedure AdjustCheckedPlanes; static;
    /// <summary>P_ZMovement: how far a thing can rise past the ceiling of its sector (a sky)</summary>
    class function CeilingOffset(AMo: Pmobj_t): fixed_t; static;
    /// <summary>The missile of the last WallBounce has been removed</summary>
    class var Removed: Boolean;
  end;

implementation

uses
  d_player,
  g_game,
  m_rnd,
  radix_physics,
  radix_pickups,
  radix_playerstate,
  DelphiDoom.Radix.Physics.Impact,
  radix_walls,
  DelphiDoom.Engine.World.RadixBounce,
  DelphiDoom.Engine.World.RadixSky,
  DelphiDoom.Engine.World.RadixSteps,
  DelphiDoom.Radix.Physics.Damage;

class function TPhysicsExtension.PlayerDamage(ATarget, AInflictor: Pmobj_t; ADamage: integer): integer;
var
  LRandom: integer;
begin
  LRandom := TEngineRandomRoutines.P_Random;
  result := TRadixDamageRules.CraftDamage(ADamage, Ord(TGameSession.GameSkill), LRandom);
end;

class procedure TPhysicsExtension.ThingContact(AThing, AToucher: Pmobj_t);
begin
  TRadixPhysicsRoutines.RX_ThingTouched(AThing, AToucher);
end;

class procedure TPhysicsExtension.PlayerHitWall(AMo: Pmobj_t; ATryx, ATryy: fixed_t);
begin
  TRadixPhysicsRoutines.RX_PlayerHitsWall(Pplayer_t(AMo.player), ATryx, ATryy);
end;

class function TPhysicsExtension.MissileBlocked(AMo: Pmobj_t): boolean;
begin
  FHitLine := TRadixWallsRoutines.RX_MissileTargetLine(AMo);
  result := Assigned(FHitLine);
end;

class procedure TPhysicsExtension.MissileExploded(AMo: Pmobj_t);
var
  LLine: Pline_t;
begin
  LLine := FHitLine;
  FHitLine := nil;
  if Assigned(LLine) then
    TRadixWallsRoutines.RX_MissileHitsLine(AMo, LLine);
end;

class procedure TPhysicsExtension.BeginZMovement;
begin
  Bouncing := False;
end;

class function TPhysicsExtension.FloorBounce(AMo: Pmobj_t): boolean;
begin
  result := TRadixBounceEngine.FloorBounce(AMo, Bouncing);
end;

class function TPhysicsExtension.CeilingBounce(AMo: Pmobj_t): boolean;
begin
  result := TRadixBounceEngine.CeilingBounce(AMo, Bouncing);
end;

class function TPhysicsExtension.SlidesOnPlanes(AThing: Pmobj_t): boolean;
begin
  result := false;
  if Assigned(AThing.player) then
    result := not TRadixCraftImpactRules.ChecksHeights(TRadixPlayerStateRoutines.RX_PlayerState(Pplayer_t(AThing.player)).floorslidetics);
end;

class function TPhysicsExtension.MovesInSteps(AThing: Pmobj_t): boolean;
begin
  result := TRadixStepEngine.MovesInSteps(AThing);
end;

class function TPhysicsExtension.CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
begin
  result := TRadixStepEngine.CheckPosition(AThing, AX, AY);
end;

class function TPhysicsExtension.ThingDamage(ATh: Pmobj_t): integer;
begin
  result := TRadixPickupsRoutines.RX_ThingDamage(ATh);
end;

class procedure TPhysicsExtension.AdjustCheckedPlanes;
begin
  TRadixSkyEngine.AdjustCheckedPlanes;
end;

class function TPhysicsExtension.CeilingOffset(AMo: Pmobj_t): fixed_t;
begin
  result := TRadixSkyEngine.Offset(AMo, Psubsector_t(AMo.subsector).sector, true);
end;

class function TPhysicsExtension.WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t): boolean;
begin
  result := TRadixBounceEngine.WallBounce(AMo, AXmove, AYmove, Removed);
end;

end.
