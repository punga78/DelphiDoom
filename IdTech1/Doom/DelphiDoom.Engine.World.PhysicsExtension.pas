{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - points of extension of the movement rules (no game)    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PhysicsExtension;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   The places of the rules of Doom (TInterGameRules, TMapGameRules, TMobjGameRules) where a game
  ///   that is built on them can add its own physics (issue #169, the "Aggancio della fisica" of
  ///   IdTech1\Radix\CLAUDE.md). This is the version of the games that add nothing: Enabled is a
  ///   constant False and every method is empty, so the code that tests Enabled is not compiled
  ///   and no call is left in the movement of Doom, GLDoom, Speed Haste and the compilers.
  ///   The version of Radix has the same name and the same signatures and sits in IdTech1\Radix\: the
  ///   project chooses between the two, with no conditional compilation
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TPhysicsExtension = class sealed
  public
    const
      /// <summary>The game has physics of its own: the callers test it before calling the methods</summary>
      Enabled = False;
      /// <summary>A thing bounced in the vertical movement (never, here: a constant, so that the tests of it are not compiled)</summary>
      Bouncing = False;
      /// <summary>The missile of the last WallBounce has been removed (never, here)</summary>
      Removed = False;

    /// <summary>
    ///   TInterGameRules.DamageMobj: what is left of a hit to a player (the damage of the hit, before
    ///   the armor); replaces the halving of the baby skill
    /// </summary>
    class function PlayerDamage(ATarget, AInflictor: Pmobj_t; ADamage: integer): integer; static; inline;
    /// <summary>
    ///   TMapGameRules.CheckThingContact: a thing that moves (toucher) overlaps another one, after
    ///   the push and before the pickup
    /// </summary>
    class procedure ThingContact(AThing, AToucher: Pmobj_t); static; inline;
    /// <summary>
    ///   TMobjGameRules.BlockedMove: the move of a player is blocked and the player slides along
    ///   the wall (the place tried is tryx, tryy)
    /// </summary>
    class procedure PlayerHitWall(AMo: Pmobj_t; ATryx, ATryy: fixed_t); static; inline;
    /// <summary>
    ///   TMobjGameRules.BlockedMove, before the explosion: a missile was stopped; true when what
    ///   stopped it is a wall that can be shot (a target is not a mirror for the missiles that bounce).
    ///   The line is remembered for MissileExploded
    /// </summary>
    class function MissileBlocked(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>
    ///   TMobjGameRules.BlockedMove, after the explosion: the line that MissileBlocked remembered takes
    ///   the damage of the missile
    /// </summary>
    class procedure MissileExploded(AMo: Pmobj_t); static; inline;
    /// <summary>TMobjGameRules.AfterZAdjust: a new vertical movement starts</summary>
    class procedure BeginZMovement; static; inline;
    /// <summary>TMobjGameRules.ZHitFloor: the bounce on the floor; false when the missile exploded</summary>
    class function FloorBounce(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>TMobjGameRules.ZHitCeiling: the bounce on the ceiling; false when the missile exploded</summary>
    class function CeilingBounce(AMo: Pmobj_t): boolean; static; inline;
    /// <summary>
    ///   TMapGameRules.SkipsHeightChecks in P_TryMove: a player that slides on floors and ceilings
    ///   does not check the heights of the place it goes to
    /// </summary>
    class function SlidesOnPlanes(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>TMapGameRules.MovesInSteps, at the start of P_TryMove: the way of the thing is checked in steps (never, here)</summary>
    class function MovesInSteps(AThing: Pmobj_t): boolean; static; inline;
    /// <summary>
    ///   TMapGameRules.CheckPositionInSteps in P_TryMove: the check of the way in steps. Never asked
    ///   here (MovesInSteps is false); true, as a way with nothing in it
    /// </summary>
    class function CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean; static; inline;
    /// <summary>TMapGameRules.CheckThingContact: the damage of a missile or of a skull (the alternate one for some)</summary>
    class function ThingDamage(ATh: Pmobj_t): integer; static; inline;
    /// <summary>TMapGameRules.NoClipSkipsThings, in P_CheckPosition: the base planes of the sector may be moved (a sky)</summary>
    class procedure AdjustCheckedPlanes; static; inline;
    /// <summary>TMobjGameRules.CeilingLimit, in P_ZMovement: how far a thing can rise past the ceiling of its sector</summary>
    class function CeilingOffset(AMo: Pmobj_t): fixed_t; static; inline;
    /// <summary>
    ///   TMobjGameRules.BlockedMove: a thing with MF3_EX_WALLBOUNCE was blocked; true when the game
    ///   has done all of it (the bounce, or the explosion of the missile), Removed tells that the
    ///   missile has been removed and the movement is over
    /// </summary>
    class function WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t): boolean; static; inline;
  end;

implementation

class function TPhysicsExtension.PlayerDamage(ATarget, AInflictor: Pmobj_t; ADamage: integer): integer;
begin
  result := ADamage;
end;

class procedure TPhysicsExtension.ThingContact(AThing, AToucher: Pmobj_t);
begin
end;

class procedure TPhysicsExtension.PlayerHitWall(AMo: Pmobj_t; ATryx, ATryy: fixed_t);
begin
end;

class function TPhysicsExtension.MissileBlocked(AMo: Pmobj_t): boolean;
begin
  result := false;
end;

class procedure TPhysicsExtension.MissileExploded(AMo: Pmobj_t);
begin
end;

class procedure TPhysicsExtension.BeginZMovement;
begin
end;

class function TPhysicsExtension.FloorBounce(AMo: Pmobj_t): boolean;
begin
  result := true;
end;

class function TPhysicsExtension.CeilingBounce(AMo: Pmobj_t): boolean;
begin
  result := true;
end;

class function TPhysicsExtension.SlidesOnPlanes(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TPhysicsExtension.MovesInSteps(AThing: Pmobj_t): boolean;
begin
  result := false;
end;

class function TPhysicsExtension.CheckPositionInSteps(AThing: Pmobj_t; AX, AY: fixed_t): boolean;
begin
  result := true;
end;

class function TPhysicsExtension.ThingDamage(ATh: Pmobj_t): integer;
begin
  result := ATh.info.damage;
end;

class procedure TPhysicsExtension.AdjustCheckedPlanes;
begin
end;

class function TPhysicsExtension.CeilingOffset(AMo: Pmobj_t): fixed_t;
begin
  result := 0;
end;

class function TPhysicsExtension.WallBounce(AMo: Pmobj_t; var AXmove, AYmove: fixed_t): boolean;
begin
  result := false;
end;

end.
