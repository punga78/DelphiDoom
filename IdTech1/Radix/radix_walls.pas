{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the walls that can be shot                         }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of RX_DamageLine, RX_ShootableLine, RX_LineExplosion and               }
{  RX_ExplosionParade of radix_map_extra.pas of Rad-X. The hit points, the     }
{  flags and the trigger of a wall (fields of the line_t of Rad-X) are the     }
{  ones of RMAP in radixwallinfo.                                              }
{                                                                              }
{  Rad-X damaged a wall from P_ExplodeMissile, when a missile was stopped by   }
{  a line: the rule is TPhysicsExtension.MissileHitLine of                     }
{  TMobjGameRules.BlockedMove (issue #169; the guess that stood here, a        }
{  tracker of the shots of the players run by the level thinker, is gone).     }
{  Not ported: the damage of a hitscan shot, the lines with the specials       }
{  286..290 of Rad-X (RWF_SHOOTABLE)                                           }
{                                                                              }
{******************************************************************************}

unit radix_walls;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  r_defs;

//==============================================================================
//
// RX_ValidLine
//
//==============================================================================
function RX_ValidLine(const ALineid: integer): boolean;

//==============================================================================
//
// RX_LineHitPoints
// What is left of a wall; 0 for a line that the level does not have
//
//==============================================================================
function RX_LineHitPoints(const ALineid: integer): integer;

//==============================================================================
//
// RX_ShootableLine
//
//==============================================================================
function RX_ShootableLine(const ALineid: integer): boolean;

//==============================================================================
//
// RX_DamageLine
// A wall that can be shot loses hit points; when none is left it runs its
// trigger and explodes
//
//==============================================================================
procedure RX_DamageLine(const ALineid: integer; const ADamage: integer);

//==============================================================================
//
// RX_MissileTargetLine
// The line that has stopped a missile, when it is a wall that can be shot: a
// one sided line (TMapCheck.BounceLine) or a two sided one that closes the opening
// (TMapCheck.CeilingLine: the walls of Radix are closed sectors); nil for any other
//
//==============================================================================
function RX_MissileTargetLine(const AMo: Pmobj_t): Pline_t;

//==============================================================================
//
// RX_MissileHitsLine
// A missile has exploded against a line (TMapCheck.BounceLine of P_XYMovement): when the
// kind of the missile can damage walls the line takes the damage of the missile
// times 1..3 (P_ExplodeMissile of Rad-X)
//
//==============================================================================
procedure RX_MissileHitsLine(const AMo: Pmobj_t; const ALine: Pline_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixWallsRoutines = class sealed
  strict private
    class procedure RX_ExplosionParade(const AX1, AX2, AY1, AY2, AZ1, AZ2: integer; const ASide: integer;
      const AFracdensity: integer; const AFlags: LongWord); static;
    class procedure RX_LineExplosion(const AL: Pline_t; const AFlags: LongWord); static;
    class function PIT_RadixTargetLine(ALd: Pline_t): boolean; static;

  public
    /// <summary>True when the line number is a line of the level</summary>
    class function RX_ValidLine(const ALineid: integer): boolean; static;

    /// <summary>What is left of a wall; 0 for a line that the level does not have</summary>
    class function RX_LineHitPoints(const ALineid: integer): integer; static;

    /// <summary>True when the line can be damaged by shots</summary>
    class function RX_ShootableLine(const ALineid: integer): boolean; static;

    /// <summary>
    ///   A wall that can be shot loses hit points; when none is left it runs its
    ///   trigger and explodes
    /// </summary>
    class procedure RX_DamageLine(const ALineid: integer; const ADamage: integer); static;

    /// <summary>
    ///   The line that has stopped a missile, when it is a wall that can be shot: a
    ///   one sided line (TMapCheck.BounceLine) or a two sided one that closes the opening
    ///   (TMapCheck.CeilingLine: the walls of Radix are closed sectors); nil for any other
    /// </summary>
    class function RX_MissileTargetLine(const AMo: Pmobj_t): Pline_t; static;

    /// <summary>
    ///   A missile has exploded against a line (TMapCheck.BounceLine of P_XYMovement): when the
    ///   kind of the missile can damage walls the line takes the damage of the missile
    ///   times 1..3 (P_ExplodeMissile of Rad-X)
    /// </summary>
    class procedure RX_MissileHitsLine(const AMo: Pmobj_t; const ALine: Pline_t); static;
  end;

implementation

uses
  d_delphi,
  d_think,
  m_fixed,
  m_rnd,
  tables,
  p_mobj,
  p_map,
  p_maputl,
  p_setup,
  p_tick,
  r_main,
  radix_codepointers,
  radix_logic,
  radix_map_extra,
  radix_pickups,
  p_local,
  DelphiDoom.MathCore.Types,
  DelphiDoom.Radix.LevelLogic.Types,
  DelphiDoom.Radix.Action.Rules,
  DelphiDoom.Radix.Physics.Contact;

const
  WALLEXPLOSIONOFFSET = 24;

const
  LEF_DELAY = 0;
  LEF_NODELAY = 1;

function RX_ValidLine(const ALineid: integer): boolean;
begin
  Result := TRadixWallsRoutines.RX_ValidLine(ALineid);
end;

function RX_LineHitPoints(const ALineid: integer): integer;
begin
  Result := TRadixWallsRoutines.RX_LineHitPoints(ALineid);
end;

function RX_ShootableLine(const ALineid: integer): boolean;
begin
  Result := TRadixWallsRoutines.RX_ShootableLine(ALineid);
end;

procedure RX_DamageLine(const ALineid: integer; const ADamage: integer);
begin
  TRadixWallsRoutines.RX_DamageLine(ALineid, ADamage);
end;

function RX_MissileTargetLine(const AMo: Pmobj_t): Pline_t;
begin
  Result := TRadixWallsRoutines.RX_MissileTargetLine(AMo);
end;

procedure RX_MissileHitsLine(const AMo: Pmobj_t; const ALine: Pline_t);
begin
  TRadixWallsRoutines.RX_MissileHitsLine(AMo, ALine);
end;

//==============================================================================
//
// RX_ValidLine
//
//==============================================================================
class function TRadixWallsRoutines.RX_ValidLine(const ALineid: integer): boolean;
begin
  result := (ALineid >= 0) and (ALineid < numlines) and (ALineid < Length(radixwallinfo));
end;

//==============================================================================
//
// RX_LineHitPoints
//
//==============================================================================
class function TRadixWallsRoutines.RX_LineHitPoints(const ALineid: integer): integer;
begin
  if RX_ValidLine(ALineid) then
    result := radixwallinfo[ALineid].HitPoints
  else
    result := 0;
end;

//==============================================================================
//
// RX_ShootableLine
//
//==============================================================================
class function TRadixWallsRoutines.RX_ShootableLine(const ALineid: integer): boolean;
begin
  result := false;
  if not RX_ValidLine(ALineid) then
    exit;
  if radixwallinfo[ALineid].Flags and (RWF_ACTIVATETRIGGER or RWF_MISSILEWALL) = 0 then
    exit;
  result := radixwallinfo[ALineid].HitPoints > 0;
end;

//==============================================================================
//
// RX_ExplosionParade
//
//==============================================================================
class procedure TRadixWallsRoutines.RX_ExplosionParade(const AX1, AX2, AY1, AY2, AZ1, AZ2: integer; const ASide: integer;
  const AFracdensity: integer; const AFlags: LongWord);
var
  LIndex: integer;
  LArea, LCnt: integer;
  LMo: Pmobj_t;
  LX, LY, LZ: integer;
  LDx, LDy, LDz: integer;
  LAngle: angle_t;
  LC, LS: fixed_t;
begin
  LDx := AX2 div FRACUNIT - AX1 div FRACUNIT;
  LDy := AY2 div FRACUNIT - AY1 div FRACUNIT;
  LDz := AZ2 div FRACUNIT - AZ1 div FRACUNIT;

  // Every 64x64 px area 1 explosion when fracdensity = FRACUNIT
  LArea := (TMapUtilRoutines.P_AproxDistance(AX2 - AX1, AY2 - AY1) div FRACUNIT * LDz) div (64 * 64);
  LCnt := (LArea * AFracdensity) div FRACUNIT;
  if LCnt <= 0 then
    LCnt := 1;  // At least one explosion

  for LIndex := 0 to LCnt - 1 do
  begin
    LX := AX1 + LDx * TEngineRandomRoutines.Sys_Random * 256;
    LY := AY1 + LDy * TEngineRandomRoutines.Sys_Random * 256;
    LZ := AZ1 + LDz * TEngineRandomRoutines.Sys_Random * 256;
    if ASide = 0 then
      LAngle := TRendererMain.R_PointToAngle2(AX1, AY1, AX2, AY2) - ANG90
    else
      LAngle := TRendererMain.R_PointToAngle2(AX1, AY1, AX2, AY2) + ANG90;
    LAngle := LAngle shr ANGLETOFINESHIFT;
    LC := finecosine[LAngle];
    LS := finesine[LAngle];
    LX := LX + WALLEXPLOSIONOFFSET * LC;
    LY := LY + WALLEXPLOSIONOFFSET * LS;
    LMo := RX_SpawnRadixBigExplosion(LX, LY, LZ);
    if not Assigned(LMo) then
      break;  // the actors of Radix are not loaded
    if AFlags and LEF_NODELAY <> 0 then
    begin
      if LMo.tics > 0 then
        LMo.tics := TEngineRandomRoutines.P_Random mod LMo.tics;
      if LMo.tics <= 0 then
        LMo.tics := 1;
    end
    else
      LMo.tics := LMo.tics + (TEngineRandomRoutines.P_Random and 63); // Some delay
  end;

  RX_AmbientSound(AX1 div 2 + AX2 div 2, AY1 div 2 + AY2 div 2, 'radix/SndExplode');
end;

//==============================================================================
//
// RX_LineExplosion
//
//==============================================================================
class procedure TRadixWallsRoutines.RX_LineExplosion(const AL: Pline_t; const AFlags: LongWord);
var
  LX1, LX2, LY1, LY2: integer;
  LFront, LBack: Psector_t;
begin
  LX1 := AL.v1.x;
  LY1 := AL.v1.y;
  LX2 := AL.v2.x;
  LY2 := AL.v2.y;

  LFront := AL.frontsector;
  LBack := AL.backsector;
  if not Assigned(LFront) then
    exit;

  if not Assigned(LBack) then
  begin
    RX_ExplosionParade(LX1, LX2, LY1, LY2, LFront.floorheight, LFront.ceilingheight, 0, 2 * FRACUNIT, AFlags);
    exit;
  end;

  if LFront.ceilingheight < LBack.ceilingheight then
    RX_ExplosionParade(LX1, LX2, LY1, LY2, LFront.ceilingheight, LBack.ceilingheight, 1, 2 * FRACUNIT, AFlags);
  if LFront.ceilingheight > LBack.ceilingheight then
    RX_ExplosionParade(LX1, LX2, LY1, LY2, LBack.ceilingheight, LFront.ceilingheight, 0, 2 * FRACUNIT, AFlags);
  if LFront.floorheight < LBack.floorheight then
    RX_ExplosionParade(LX1, LX2, LY1, LY2, LFront.floorheight, LBack.floorheight, 0, 2 * FRACUNIT, AFlags);
  if LFront.floorheight > LBack.floorheight then
    RX_ExplosionParade(LX1, LX2, LY1, LY2, LBack.floorheight, LFront.floorheight, 1, 2 * FRACUNIT, AFlags);
end;

//==============================================================================
//
// RX_DamageLine
//
//==============================================================================
class procedure TRadixWallsRoutines.RX_DamageLine(const ALineid: integer; const ADamage: integer);
var
  LFlags: integer;
begin
  if not RX_ValidLine(ALineid) then
    exit;

  LFlags := radixwallinfo[ALineid].Flags;
  if LFlags and (RWF_ACTIVATETRIGGER or RWF_MISSILEWALL) = 0 then
    exit;

  radixwallinfo[ALineid].HitPoints := radixwallinfo[ALineid].HitPoints -
    TRadixActionRules.WallDamage(ADamage, TEngineRandomRoutines.P_Random);

  if radixwallinfo[ALineid].HitPoints <= 0 then
  begin
    if LFlags and RWF_ACTIVATETRIGGER <> 0 then
    begin
      LFlags := LFlags and not RWF_ACTIVATETRIGGER;
      RX_ActivateAndRunTrigger(radixwallinfo[ALineid].Trigger);
    end;

    RX_LineExplosion(@lines[ALineid], LEF_DELAY);

    radixwallinfo[ALineid].Flags := LFlags and not (RWF_MISSILEWALL or RWF_SHOOTABLE);
  end;
end;

var
  targetmissile: Pmobj_t;
  targetline: Pline_t;

//==============================================================================
//
// PIT_RadixTargetLine
// A line of the tried place of a missile that can be shot and that stops it: a
// one sided line, or a two sided one whose opening does not hold the missile
// (the panel under the opening of a two sided line is how Radix makes a target)
//
//==============================================================================
class function TRadixWallsRoutines.PIT_RadixTargetLine(ALd: Pline_t): boolean;
begin
  result := true;
  if (TMapCheck.BBox[BOX_RIGHT] <= ALd.bbox[BOX_LEFT]) or
     (TMapCheck.BBox[BOX_LEFT] >= ALd.bbox[BOX_RIGHT]) or
     (TMapCheck.BBox[BOX_TOP] <= ALd.bbox[BOX_BOTTOM]) or
     (TMapCheck.BBox[BOX_BOTTOM] >= ALd.bbox[BOX_TOP]) then
    exit;

  if TMapUtilRoutines.P_BoxOnLineSide(@TMapCheck.BBox, ALd) <> -1 then
    exit;

  if not RX_ShootableLine(TDelphiRoutines.pDiff(ALd, @lines[0], SizeOf(line_t))) then
    exit;

  if (Assigned(ALd.backsector)) and (Assigned(ALd.frontsector)) then
  begin
    if not TRadixContactRules.LineStopsMissile(true, targetmissile.z, targetmissile.height,
      ALd.frontsector.floorheight, ALd.backsector.floorheight,
      ALd.frontsector.ceilingheight, ALd.backsector.ceilingheight) then
      exit; // the missile is in the opening
  end;

  targetline := ALd;
  result := false;
end;

//==============================================================================
//
// RX_MissileTargetLine
// PIT_CheckLine of Rad-X remembered the line that stopped a move (tmline,
// TMapCheck.BounceLine) for any kind of line; the engine knows only the one sided ones,
// so the lines of the place that was tried are looked at again, once, for the
// missile that was stopped
//
//==============================================================================
class function TRadixWallsRoutines.RX_MissileTargetLine(const AMo: Pmobj_t): Pline_t;
var
  LXl, LXh, LYl, LYh: integer;
  LBx, LBy: integer;
begin
  targetmissile := AMo;
  targetline := nil;
  if internalblockmapformat then
  begin
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_LEFT]) - int64(bmaporgx));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TMapCheck.BBox[BOX_RIGHT]) - int64(bmaporgx));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_BOTTOM]) - int64(bmaporgy));
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TMapCheck.BBox[BOX_TOP]) - int64(bmaporgy));
  end
  else
  begin
    LXl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_LEFT] - bmaporgx);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_RIGHT] - bmaporgx);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_BOTTOM] - bmaporgy);
    LYh := TEngineMapBlockRoutines.MapBlockInt(TMapCheck.BBox[BOX_TOP] - bmaporgy);
  end;

  inc(validcount);
  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      if not TMapUtilRoutines.P_BlockLinesIterator(LBx, LBy, PIT_RadixTargetLine) then
      begin
        result := targetline;
        exit;
      end;
  result := nil;
end;

//==============================================================================
//
// RX_MissileHitsLine
//
//==============================================================================
class procedure TRadixWallsRoutines.RX_MissileHitsLine(const AMo: Pmobj_t; const ALine: Pline_t);
var
  LRnd: integer;
begin
  if not RX_ActorCanDamageWalls(AMo._type) then
    exit;

  LRnd := (TEngineRandomRoutines.P_Random mod 3) + 1;
  RX_DamageLine(TDelphiRoutines.pDiff(ALine, @lines[0], SizeOf(line_t)), RX_ThingDamage(AMo) * LRnd);
end;

end.
