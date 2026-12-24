{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the thinkers library - the scrollers as the old code   }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Thinkers.OldScroll;

// The statements are the ones of T_Scroll, P_AddWallScroller and of the head of the loop of
// P_SpawnScrollers (Doom and Strife p_scroll.pas, the same text) before the library, copied as
// they were. Only what they touch is replaced: sectors, sides and things are records of the test
// with the same field names, and the list of the things of a sector is a plain linked list
{$Q-}
{$R-}

interface

type
  fixed_t = Integer;

  Pmobj_t = ^mobj_t;
  mobj_t = record
    flags: Integer;
    z: fixed_t;
    momx, momy: fixed_t;
  end;

  Pmsecnode_t = ^msecnode_t;
  msecnode_t = record
    m_thing: Pmobj_t;
    m_snext: Pmsecnode_t;
  end;

  Psector_t = ^sector_t;
  sector_t = record
    floorheight, ceilingheight: fixed_t;
    floor_xoffs, floor_yoffs: fixed_t;
    ceiling_xoffs, ceiling_yoffs: fixed_t;
    heightsec: Integer;
    touching_thinglist: Pmsecnode_t;
  end;

  Pside_t = ^side_t;
  side_t = record
    textureoffset, rowoffset: fixed_t;
  end;

  scrolltype_e = (
    sc_side,
    sc_floor,
    sc_ceiling,
    sc_carry,
    sc_carry_ceiling
  );

  Pscroll_t = ^scroll_t;
  scroll_t = record
    dx, dy: fixed_t;
    affectee: Integer;
    control: Integer;
    last_height: fixed_t;
    vdx, vdy: fixed_t;
    accel: Integer;
    _type: scrolltype_e;
  end;

  /// <summary>The world of a test: the old code reads these as the globals of the engine</summary>
  TOldScrollWorld = record
    sectors: array[0..3] of sector_t;
    sides: array[0..3] of side_t;
    things: array[0..7] of mobj_t;
    nodes: array[0..7] of msecnode_t;
  end;
  POldScrollWorld = ^TOldScrollWorld;

const
  MF_NOGRAVITY = $200;
  MF_NOCLIP = $1000;

/// <summary>T_Scroll of the old code on the world of the test</summary>
procedure OldScroll(AWorld: POldScrollWorld; AText: Pscroll_t);
/// <summary>The arithmetic of the old P_AddWallScroller: the speeds of the new scroller</summary>
procedure OldWallScroller(ADx, ADy: fixed_t; ALdx, ALdy: fixed_t; out AX, AY: fixed_t);
/// <summary>The head of the loop of the old P_SpawnScrollers: control (0 or 1) instead of the sector</summary>
procedure OldDecodeSpecial(var ASpecial: Integer; out AAccel, AControl: Integer);
/// <summary>dx of the old P_SpawnScrollers (l.dx div SCROLL_FACTOR)</summary>
function OldLineSpeed(ALdx: fixed_t): fixed_t;
/// <summary>FixedMul(dx, CARRYFACTOR) of the old P_SpawnScrollers</summary>
function OldCarrySpeed(ADx: fixed_t): fixed_t;

implementation

uses
  DelphiDoom.MathCore.FixedMath, DelphiDoom.MathCore.TableFineSine,
  DelphiDoom.MathCore.TableTanToAngle;

const
  MININT = Integer($80000000);
  ANG90 = $40000000;
  ANGLETOFINESHIFT = 19;
  DRANGE = 1 shl 5;
  SCROLL_SHIFT = 5;
  SCROLL_FACTOR = 1 shl SCROLL_SHIFT;
  CARRYFACTOR = 6144;

function FixedMul(const AA, AB: fixed_t): fixed_t;
begin
  Result := TFixedMath.Mul(AA, AB);
end;

function FixedDiv(const AA, AB: fixed_t): fixed_t;
begin
  Result := TFixedMath.Divide(AA, AB);
end;

procedure OldScroll(AWorld: POldScrollWorld; AText: Pscroll_t);
var
  LDx, LDy: fixed_t;
  LHeight: fixed_t;
  LDelta: fixed_t;
  LSide: Pside_t;
  LSec: Psector_t;
  LWaterheight: fixed_t;
  LThing: Pmobj_t;
  LNode: Pmsecnode_t;
begin
  LDx := AText.dx;
  LDy := AText.dy;

  if AText.control <> -1 then
  begin   // compute scroll amounts based on a sector's height changes
    LHeight := AWorld.sectors[AText.control].floorheight + AWorld.sectors[AText.control].ceilingheight;
    LDelta := LHeight - AText.last_height;
    AText.last_height := LHeight;
    LDx := FixedMul(LDx, LDelta);
    LDy := FixedMul(LDy, LDelta);
  end;

  // killough 3/14/98: Add acceleration
  if AText.accel <> 0 then
  begin
    LDx := LDx + AText.vdx;
    LDy := LDy + AText.vdy;
    AText.vdx := LDx;
    AText.vdy := LDy;
  end;

  if LDx or LDy = 0 then // no-op if both (x,y) offsets
    exit;

  case AText._type of
    sc_side:                   // killough 3/7/98: Scroll wall texture
      begin
        LSide := @AWorld.sides[AText.affectee];
        LSide.textureoffset := LSide.textureoffset + LDx;
        LSide.rowoffset := LSide.rowoffset + LDy;
      end;

    sc_floor:                  // killough 3/7/98: Scroll floor texture
      begin
        LSec := @AWorld.sectors[AText.affectee];
        LSec.floor_xoffs := LSec.floor_xoffs + LDx;
        LSec.floor_yoffs := LSec.floor_yoffs + LDy;
      end;

    sc_ceiling:               // killough 3/7/98: Scroll ceiling texture
      begin
        LSec := @AWorld.sectors[AText.affectee];
        LSec.ceiling_xoffs := LSec.ceiling_xoffs + LDx;
        LSec.ceiling_yoffs := LSec.ceiling_yoffs + LDy;
      end;

    sc_carry:
      begin
        LSec := @AWorld.sectors[AText.affectee];
        LHeight := LSec.floorheight;
        if (LSec.heightsec > -1) and (AWorld.sectors[LSec.heightsec].floorheight > LHeight) then
          LWaterheight := AWorld.sectors[LSec.heightsec].floorheight
        else
          LWaterheight := MININT;

        LNode := LSec.touching_thinglist;
        while Assigned(LNode) do
        begin
          LThing := LNode.m_thing;
          if (LThing.flags and MF_NOCLIP = 0) and
            (not ((LThing.flags and MF_NOGRAVITY <> 0) or (LThing.z > LHeight)) or
             (LThing.z < LWaterheight)) then
          begin
            // Move objects only if on floor or underwater,
            // non-floating, and clipped.
            LThing.momx := LThing.momx + LDx;
            LThing.momy := LThing.momy + LDy;
          end;
          LNode := LNode.m_snext;
        end;

      end;
  end;
end;

procedure OldWallScroller(ADx, ADy: fixed_t; ALdx, ALdy: fixed_t; out AX, AY: fixed_t);
var
  LD: fixed_t;
begin
  // proff: Changed abs to D_abs (see m_fixed.h)
  AX := abs(ALdx);
  AY := abs(ALdy);
  if AY > AX then
  begin
    LD := AX;
    AX := AY;
    AY := LD;
  end;
  LD := FixedDiv(AX, FINE_SINE_TABLE[LongWord(TAN_TO_ANGLE_TABLE[FixedDiv(AY,AX) div DRANGE] + ANG90) shr ANGLETOFINESHIFT]);
  AX := -FixedDiv(FixedMul(ADy, ALdy) + FixedMul(ADx, ALdx), LD);
  AY := -FixedDiv(FixedMul(ADx, ALdy) - FixedMul(ADy, ALdx), LD);
end;

procedure OldDecodeSpecial(var ASpecial: Integer; out AAccel, AControl: Integer);
begin
  if (ASpecial >= 245) and (ASpecial <= 249) then // displacement scrollers
  begin
    AAccel := 0;
    ASpecial := ASpecial + (250 - 245);
    AControl := 1;
  end
  else if (ASpecial >= 214) and (ASpecial <= 218) then // accelerative scrollers
  begin
    AAccel := 1;
    ASpecial := ASpecial + (250 - 214);
    AControl := 1;
  end
  else
  begin
    AAccel := 0;     // no acceleration
    AControl := -1;  // no control sector
  end;
end;

function OldLineSpeed(ALdx: fixed_t): fixed_t;
begin
  Result := ALdx div SCROLL_FACTOR;
end;

function OldCarrySpeed(ADx: fixed_t): fixed_t;
begin
  Result := FixedMul(ADx, CARRYFACTOR);
end;

end.
