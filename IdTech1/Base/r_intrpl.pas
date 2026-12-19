//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_intrpl;

// JVAL
// Frame interpolation to exceed the 35fps limit
//

interface

uses
  d_delphi,
  m_fixed;

const
  NUM_SECTOR_INTERPOLATE_GROUPS = 4;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererInterpolation = class sealed
  public
    // issue #277: the former unit variables, the initialized ones as writable typed constants ({$J+} of Doom32.inc)
    const
      interpolateprecise: boolean = true;
      interpolateoncapped: boolean = false;
      interpolatepolyobjs: boolean = true;
      interpolatereducelag: boolean = false;
    class var
      interpolate: boolean;
      interpolationstarttime: fixed_t;
      didinterpolations: boolean;
      storedpolyinterpolations: boolean;
      ticfrac: fixed_t;
      ticfrac_f: float;
  public
    //==============================================================================
    //
    // R_InitInterpolations
    //
    //==============================================================================
    /// <summary>
    ///   Empties the interpolation item lists (player, lines, polyobjects, sectors, mobjs) at startup and registers
    ///   the console commands interpolate and interpolateoncapped.
    /// </summary>
    class procedure R_InitInterpolations; static;
    //==============================================================================
    //
    // R_ResetInterpolationBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Frees the interpolation item arrays and resets the sector and mobj counts, called when the level changes so
    ///   no old data is interpolated.
    /// </summary>
    class procedure R_ResetInterpolationBuffer; static;
    //==============================================================================
    //
    // R_StoreInterpolationData
    //
    //==============================================================================
    /// <summary>
    ///   Called once per game tic (it returns if the tic was already stored). Records the current and previous values
    ///   of what is interpolated: display player view data and weapon sprites, sectors seen by the renderer,
    ///   scrolling lines, polyobjects and mobjs, so frames between tics can be computed.
    /// </summary>
    class procedure R_StoreInterpolationData(const tick: integer; const counts: integer); static;
    //==============================================================================
    //
    // R_RestoreInterpolationData
    //
    //==============================================================================
    /// <summary>
    ///   After the interpolated frame is drawn, puts back the real (non interpolated) values of sectors, mobjs and
    ///   the other items, with worker threads when multithreading is on and there are many items on at least 4 cpus.
    /// </summary>
    class procedure R_RestoreInterpolationData; static;
    //==============================================================================
    //
    // R_RestoreInterpolationPolys
    //
    //==============================================================================
    /// <summary>
    ///   Restores the true position or rotation of the interpolated polyobjects after drawing. Does nothing when
    ///   interpolatepolyobjs is off.
    /// </summary>
    class procedure R_RestoreInterpolationPolys; static;
    //==============================================================================
    //
    // R_Interpolate
    //
    //==============================================================================
    /// <summary>
    ///   Computes the fraction of the current tic from the frame time (ticfrac) and sets the interpolated values of
    ///   players, sectors, lines, polyobjects and mobjs before the frame is drawn. Returns False when interpolation
    ///   is being skipped (after a teleport or level load), True when the frame was interpolated.
    /// </summary>
    class function R_Interpolate: boolean; static;
    //==============================================================================
    //
    // R_InterpolateTicker
    //
    //==============================================================================
    /// <summary>
    ///   Called once per game tic; counts down the number of tics for which interpolation is skipped.
    /// </summary>
    class procedure R_InterpolateTicker; static;
    //==============================================================================
    //
    // R_SetInterpolateSkipTicks
    //
    //==============================================================================
    /// <summary>
    ///   Disables interpolation for the next ticks game tics (after a teleport, a level load or a similar jump) and
    ///   resets the frame time.
    /// </summary>
    class procedure R_SetInterpolateSkipTicks(const ticks: integer); static;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  d_player,
  d_think,
  c_cmds,
  m_misc,
  g_game,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  mt_utils,
  i_system,
  p_setup,
  p_tick,
  p_mobj,
  p_mobj_h,
  p_pspr_h,
  po_man,
  r_defs,
  r_main,
{$IFNDEF CPUX86}
  DelphiDoom.Renderer.InterpolationX87,
{$ENDIF}
  tables;

type
  itype = (
    iinteger,
    iinteger2,
    ismallint,
    ibyte,
    iangle,
    ifloat,
    imobj,
    isector,
    ipolyrotate,
    ipolymove
  );

  // Interpolation item
  //  Holds information about the previous and next values and interpolation type
  iitem_t = record
    lastaddress: pointer;
    address: pointer;
    case _type: itype of
      iinteger: (iprev, inext: integer);
      iinteger2: (iprev2, inext2: integer);
      ismallint: (siprev, sinext: smallint);
      ibyte: (bprev, bnext: byte);
      iangle: (aprev, anext: Cardinal);
      ifloat: (fprev, fnext: float);
  end;
  Piitem_t = ^iitem_t;
  iitem_tArray = array[0..$FFFF] of iitem_t;
  Piitem_tArray = ^iitem_tArray;

  // Interpolation structure
  //  Holds the global interpolation items list
  istruct_t = record
    numitems: integer;
    realsize: integer;
    items: Piitem_tArray;
  end;
  Pistruct_t = ^istruct_t;

  sectorinterpolatearray_t = record
    numsectors: integer;
    sectors: array[0..$FFFF] of Psector_t;
  end;
  Psectorinterpolatearray_t = ^sectorinterpolatearray_t;

const
  IGROWSTEP = 256;
  NUMISTRUCTS = 3;
  IDS_PLAYER = 0;
  IDS_LINES = 1;
  IDS_POLYS = 2;

  IDS_SECTOR1 = 0;
  IDS_SECTOR2 = 1;
  IDS_SECTOR3 = 2;
  IDS_SECTOR4 = 3;

const
  II2MARGIN = 8 * FRACUNIT;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererInterpolationLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      skipinterpolationticks: integer = -1;
    class var
      istructs: array[0..NUMISTRUCTS - 1] of istruct_t;
      isectors: array[0..NUM_SECTOR_INTERPOLATE_GROUPS - 1] of sectorinterpolatearray_t;
      imobjs: array[0..$FFFF] of Pmobj_t;
      numismobjs: integer;
      interpolationcount: integer;
      prevtic: fixed_t;
      frametime: integer;
  public
    class procedure CmdInterpolate(const parm: string = ''); static;
    class procedure CmdInterpolateOncapped(const parm: string = ''); static;
    class function R_InterpolationCalcIF(const prev, next: fixed_t): fixed_t; static;
    class function R_InterpolationCalcIF2(const prev, next: fixed_t): fixed_t; static;
    class function R_InterpolationCalcSIF(const prev, next: smallint): smallint; static;
    class function R_InterpolationCalcFF(const prev, next: float): float; static;
    class procedure R_InterpolationCalcI(const pi: Piitem_t); static;
    class procedure R_InterpolationCalcI2(const pi: Piitem_t); static;
    class procedure R_InterpolationCalcSI(const pi: Piitem_t); static;
    class function R_InterpolationCalcB(const prev, next: byte): byte; static;
    class function R_InterpolationCalcA(const prev, next: angle_t): angle_t; static;
    class procedure R_InterpolationCalcF(const pi: Piitem_t); static;
    class procedure R_InterpolationCalcPolyRotation(const pi: Piitem_t); static;
    class procedure R_InterpolationCalcPolyMove(const pi: Piitem_t); static;
    class procedure R_InterpolationCalcSector(const sec: Psector_t); static;
    class procedure R_InterpolationCalcMobj(const mo: Pmobj_t); static;
    class procedure R_AddInterpolationItem(const addr: pointer; const typ: itype; const istruct: Pistruct_t); static;
    class procedure R_RestoreInterpolationPolyRotate(const po: Ppolyobj_t); static;
    class procedure R_RestoreInterpolationPolyMove(const po: Ppolyobj_t); static;
    class procedure R_RestoreInterpolationSector(const sec: Psector_t); static;
    class procedure R_RestoreInterpolationMobj(mo: Pmobj_t); static;
    class function R_RestoreInterpolationData_thr1(p: pointer): integer; stdcall; static;
    class function R_RestoreInterpolationData_thr2(p: pointer): integer; stdcall; static;
    class function R_RestoreInterpolationData_thr3(p: pointer): integer; stdcall; static;
    class procedure R_RestoreInterpolationData_Single_Thread; static;
    class function R_TotalInterpolationItems: integer; static;
    class function R_DoInterpolate_thr1(p: pointer): integer; stdcall; static;
    class function R_DoInterpolate_thr2(p: pointer): integer; stdcall; static;
    class function R_DoInterpolate_thr3(p: pointer): integer; stdcall; static;
  end;

//==============================================================================
//
// CmdInterpolate
//
//==============================================================================
class procedure TRendererInterpolationLocal.CmdInterpolate(const parm: string = '');
var
  newval: boolean;
begin
  if parm = '' then
  begin
    TDelphiRoutines.printf('Current setting: interpolate = %s.'#13#10, [TMiscState.truefalseStrings[TRendererInterpolation.interpolate]]);
    exit;
  end;

  newval := TConsoleNumbers.EvaluateBoolean(parm, TRendererInterpolation.interpolate);
  if newval <> TRendererInterpolation.interpolate then
  begin
    TRendererInterpolation.interpolate := newval;
    TRendererInterpolation.R_SetInterpolateSkipTicks(1);
  end;

  CmdInterpolate;
end;

//==============================================================================
//
// CmdInterpolateOncapped
//
//==============================================================================
class procedure TRendererInterpolationLocal.CmdInterpolateOncapped(const parm: string = '');
var
  newval: boolean;
begin
  if parm = '' then
  begin
    TDelphiRoutines.printf('Current setting: interpolateoncapped = %s.'#13#10, [TMiscState.truefalseStrings[TRendererInterpolation.interpolateoncapped]]);
    exit;
  end;

  newval := TConsoleNumbers.EvaluateBoolean(parm, TRendererInterpolation.interpolateoncapped);
  if newval <> TRendererInterpolation.interpolateoncapped then
  begin
    TRendererInterpolation.interpolateoncapped := newval;
    TRendererInterpolation.R_SetInterpolateSkipTicks(1);
  end;

  CmdInterpolateOncapped;
end;

//==============================================================================
//
// R_InitInterpolations
//
//==============================================================================
class procedure TRendererInterpolation.R_InitInterpolations;
var
  i: integer;
begin
  for i := 0 to NUMISTRUCTS - 1 do
  begin
    TRendererInterpolationLocal.istructs[i].numitems := 0;
    TRendererInterpolationLocal.istructs[i].realsize := 0;
    TRendererInterpolationLocal.istructs[i].items := nil;
  end;
  TWorkerRoutines.MT_ZeroMemory(@TRendererInterpolationLocal.imobjs, SizeOf(TRendererInterpolationLocal.imobjs));
  TWorkerRoutines.MT_ZeroMemory(@TRendererInterpolationLocal.isectors, SizeOf(TRendererInterpolationLocal.isectors));
  TRendererInterpolationLocal.numismobjs := 0;
  TConsoleCommandRoutines.C_AddCmd('interpolate, interpolation, setinterpolation, r_interpolate', @TRendererInterpolationLocal.CmdInterpolate);
  TConsoleCommandRoutines.C_AddCmd('interpolateoncapped, r_interpolateoncapped', @TRendererInterpolationLocal.CmdInterpolateOncapped);
end;

//==============================================================================
//
// R_ResetInterpolationBuffer
//
//==============================================================================
class procedure TRendererInterpolation.R_ResetInterpolationBuffer;
var
  i: integer;
begin
  for i := 0 to NUMISTRUCTS - 1 do
  begin
    TDelphiRoutines.memfree(pointer(TRendererInterpolationLocal.istructs[i].items), TRendererInterpolationLocal.istructs[i].realsize * SizeOf(iitem_t));
    TRendererInterpolationLocal.istructs[i].numitems := 0;
    TRendererInterpolationLocal.istructs[i].realsize := 0;
  end;
  for i := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    TRendererInterpolationLocal.isectors[i].numsectors := 0;
  TRendererInterpolationLocal.numismobjs := 0;
end;

//==============================================================================
//
// R_InterpolationCalcIF
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcIF(const prev, next: fixed_t): fixed_t;
begin
  if next = prev then
    result := prev
  else
    result := prev + round((next - prev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcIF2
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcIF2(const prev, next: fixed_t): fixed_t;
var
  diff: integer;
begin
  if next = prev then
    result := prev
  else
  begin
    diff := prev - next;
    if (diff > II2MARGIN) or (diff < -II2MARGIN) then
    begin
      if TRendererInterpolation.ticfrac < FRACUNIT div 2 then
        result := prev
      else
        result := next
    end
    else
      result := prev + round((next - prev) * TRendererInterpolation.ticfrac_f);
  end;
end;

//==============================================================================
//
// R_InterpolationCalcSIF
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcSIF(const prev, next: smallint): smallint;
begin
  if next = prev then
    result := prev
  else
    result := prev + round((next - prev) * TRendererInterpolation.ticfrac_f);
end;

class function TRendererInterpolationLocal.R_InterpolationCalcFF(const prev, next: float): float;
begin
  if next = prev then
    result := prev
  else
{$IFDEF CPUX86}
    result := prev + (next - prev) * TRendererInterpolation.ticfrac_f;
{$ELSE}
    // issue #40: the same Single as the 32 bit FPU, which keeps 64 bits of mantissa in the expression
    result := TRendererInterpolationX87.InterpolateSingle(prev, next, TRendererInterpolation.ticfrac_f);
{$ENDIF}
end;

//==============================================================================
//
// R_InterpolationCalcI
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcI(const pi: Piitem_t);
begin
  if pi.inext = pi.iprev then
    exit;

  PInteger(pi.address)^ := pi.iprev + round((pi.inext - pi.iprev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcI2
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcI2(const pi: Piitem_t);
var
  diff: integer;
begin
  if pi.inext2 = pi.iprev2 then
    exit;

  diff := pi.inext2 - pi.iprev2;
  if (diff > II2MARGIN) or (diff < -II2MARGIN) then
  begin
    if TRendererInterpolation.ticfrac < FRACUNIT div 2 then
      PInteger(pi.address)^ := pi.iprev2
    else
      PInteger(pi.address)^ := pi.inext2
  end
  else
    PInteger(pi.address)^ := pi.iprev2 + round((pi.inext2 - pi.iprev2) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcSI
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcSI(const pi: Piitem_t);
begin
  if pi.sinext = pi.siprev then
    exit;

  PSmallInt(pi.address)^ := pi.siprev + round((pi.sinext - pi.siprev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcB
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcB(const prev, next: byte): byte;
begin
  if next = prev then
    result := prev
  else if (next = 0) or (prev = 0) then // Hack for player.lookdir2
    result := next
  else if ((next > 247) and (prev < 8)) or ((next < 8) and (prev > 247)) then // Hack for player.lookdir2
    result := 0
  else
    result := prev + (next - prev) * TRendererInterpolation.ticfrac div FRACUNIT;
end;

//==============================================================================
//
// R_InterpolationCalcA
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcA(const prev, next: angle_t): angle_t;
{$IFDEF CPUX86}
var
  prev_e, next_e, mid_e: float;
{$ENDIF}
begin
  if prev = next then
    result := prev
  else
  begin
    if ((prev < ANG90) and (next > ANG270)) or
       ((next < ANG90) and (prev > ANG270)) then
    begin
{$IFDEF CPUX86}
      prev_e := prev / ANGLE_MAX;
      next_e := next / ANGLE_MAX;
      if prev > next then
        next_e := next_e + 1.0
      else
        prev_e := prev_e + 1.0;

      mid_e := prev_e + (next_e - prev_e) * TRendererInterpolation.ticfrac_f;
      if mid_e > 1.0 then
        mid_e := mid_e - 1.0;
      result := round(mid_e * ANGLE_MAX);
{$ELSE}
      // issue #40: every Single is stored after an expression in 64 bits of mantissa, as the 32 bit FPU does
      result := TRendererInterpolationX87.AngleAcrossZero(prev, next, TRendererInterpolation.ticfrac_f);
{$ENDIF}
    end
    else if prev > next then
    begin
      result := prev - round((prev - next) * TRendererInterpolation.ticfrac_f);
    end
    else
    begin
      result := prev + round((next - prev) * TRendererInterpolation.ticfrac_f);
    end;
  end;
end;

//==============================================================================
//
// R_InterpolationCalcF
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcF(const pi: Piitem_t);
begin
  if pi.fnext = pi.fprev then
    exit;

{$IFDEF CPUX86}
  Pfloat(pi.address)^ := pi.fprev + (pi.fnext - pi.fprev) * TRendererInterpolation.ticfrac_f;
{$ELSE}
  Pfloat(pi.address)^ := TRendererInterpolationX87.InterpolateSingle(pi.fprev, pi.fnext, TRendererInterpolation.ticfrac_f);
{$ENDIF}
end;

//==============================================================================
//
// R_InterpolationCalcPolyRotation
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcPolyRotation(const pi: Piitem_t);
var
  po: Ppolyobj_t;
begin
  po := pi.address;

  if po.nextangle = po.prevangle then
    exit;

  po.angle := R_InterpolationCalcA(po.prevangle, po.nextangle);
  TPolyobjRoutines.PO_RotatePolyIntrpl(po);
end;

//==============================================================================
//
// R_InterpolationCalcPolyMove
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcPolyMove(const pi: Piitem_t);
var
  po: Ppolyobj_t;
begin
  po := pi.address;

  if po.nextx = po.prevx then
    if po.nexty = po.prevy then
      exit;

  po.x := R_InterpolationCalcIF(po.prevx, po.nextx);
  po.y := R_InterpolationCalcIF(po.prevy, po.nexty);
  TPolyobjRoutines.PO_MovePolyIntrpl(po);
end;

//==============================================================================
//
// R_InterpolationCalcSector
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcSector(const sec: Psector_t);
begin
  sec.floorheight := R_InterpolationCalcIF2(sec.prev_floorheight, sec.next_floorheight);
  sec.ceilingheight := R_InterpolationCalcIF2(sec.prev_ceilingheight, sec.next_ceilingheight);
  sec.lightlevel := R_InterpolationCalcSIF(sec.prev_lightlevel, sec.next_lightlevel);
{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 30/9/2009
  // JVAL: 9/11/2015 Added strife offsets
  sec.floor_xoffs := R_InterpolationCalcIF(sec.prev_floor_xoffs, sec.next_floor_xoffs);
  sec.floor_yoffs := R_InterpolationCalcIF(sec.prev_floor_yoffs, sec.next_floor_yoffs);
  sec.ceiling_xoffs := R_InterpolationCalcIF(sec.prev_ceiling_xoffs, sec.next_ceiling_xoffs);
  sec.ceiling_yoffs := R_InterpolationCalcIF(sec.prev_ceiling_yoffs, sec.next_ceiling_yoffs);
{$ENDIF}
  if sec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
  begin
    sec.floorangle := R_InterpolationCalcA(sec.prev_floorangle, sec.next_floorangle);
    sec.flooranglex := R_InterpolationCalcIF(sec.prev_flooranglex, sec.next_flooranglex);
    sec.floorangley := R_InterpolationCalcIF(sec.prev_floorangley, sec.next_floorangley);
    sec.ceilingangle := R_InterpolationCalcA(sec.prev_ceilingangle, sec.next_ceilingangle);
    sec.ceilinganglex := R_InterpolationCalcIF(sec.prev_ceilinganglex, sec.next_ceilinganglex);
    sec.ceilingangley := R_InterpolationCalcIF(sec.prev_ceilingangley, sec.next_ceilingangley);
  end;
  if sec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
  begin
    sec.fa := R_InterpolationCalcFF(sec.prev_fa, sec.next_fa);
    sec.fb := R_InterpolationCalcFF(sec.prev_fb, sec.next_fb);
    sec.fd := R_InterpolationCalcFF(sec.prev_fd, sec.next_fd);
    sec.fic := R_InterpolationCalcFF(sec.prev_fic, sec.next_fic);
  end;
  if sec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
  begin
    sec.ca := R_InterpolationCalcFF(sec.prev_ca, sec.next_ca);
    sec.cb := R_InterpolationCalcFF(sec.prev_cb, sec.next_cb);
    sec.cd := R_InterpolationCalcFF(sec.prev_cd, sec.next_cd);
    sec.cic := R_InterpolationCalcFF(sec.prev_cic, sec.next_cic);
  end;
end;

//==============================================================================
//
// R_InterpolationCalcMobj
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcMobj(const mo: Pmobj_t);
begin
  mo.x := R_InterpolationCalcIF(mo.prevx, mo.nextx);
  mo.y := R_InterpolationCalcIF(mo.prevy, mo.nexty);
  mo.z := R_InterpolationCalcIF(mo.prevz, mo.nextz);
  mo.angle := R_InterpolationCalcA(mo.prevangle, mo.nextangle);
end;

//==============================================================================
//
// R_AddInterpolationItem
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_AddInterpolationItem(const addr: pointer; const typ: itype; const istruct: Pistruct_t);
var
  newrealsize: integer;
  pisector: Psectorinterpolatearray_t;
  sec: Psector_t;
  pi: Piitem_t;
begin
  if typ = imobj then
  begin
    imobjs[numismobjs] := addr;
    if numismobjs < $FFFF then
      inc(numismobjs);
    Pmobj_t(addr).prevx := Pmobj_t(addr).nextx;
    Pmobj_t(addr).prevy := Pmobj_t(addr).nexty;
    Pmobj_t(addr).prevz := Pmobj_t(addr).nextz;
    Pmobj_t(addr).prevangle := Pmobj_t(addr).nextangle;
    Pmobj_t(addr).nextx := Pmobj_t(addr).x;
    Pmobj_t(addr).nexty := Pmobj_t(addr).y;
    Pmobj_t(addr).nextz := Pmobj_t(addr).z;
    Pmobj_t(addr).nextangle := Pmobj_t(addr).angle;
    inc(Pmobj_t(addr).intrplcnt);
    exit;
  end;

  if typ = isector then
  begin
    pisector := @isectors[Psector_t(addr).interpolate_group];
    if pisector.numsectors < $FFFF then
    begin
      sec := Psector_t(addr);
      pisector.sectors[pisector.numsectors] := sec;
      inc(pisector.numsectors);

      sec.prev_floorheight := sec.next_floorheight;
      sec.prev_ceilingheight := sec.next_ceilingheight;
      sec.prev_lightlevel := sec.next_lightlevel;
      sec.next_floorheight := sec.floorheight;
      sec.next_ceilingheight := sec.ceilingheight;
      sec.next_lightlevel := sec.lightlevel;
{$IFDEF DOOM_OR_STRIFE}
      // JVAL: 30/9/2009
      // JVAL: 9/11/2015 Added strife offsets
      sec.prev_floor_xoffs := sec.next_floor_xoffs;
      sec.prev_floor_yoffs := sec.next_floor_yoffs;
      sec.prev_ceiling_xoffs := sec.next_ceiling_xoffs;
      sec.prev_ceiling_yoffs := sec.next_ceiling_yoffs;
      sec.next_floor_xoffs := sec.floor_xoffs;
      sec.next_floor_yoffs := sec.floor_yoffs;
      sec.next_ceiling_xoffs := sec.ceiling_xoffs;
      sec.next_ceiling_yoffs := sec.ceiling_yoffs;
{$ENDIF}
      if sec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
      begin
        sec.prev_floorangle := sec.next_floorangle;
        sec.prev_flooranglex := sec.next_flooranglex;
        sec.prev_floorangley := sec.next_floorangley;
        sec.prev_ceilingangle := sec.next_ceilingangle;
        sec.prev_ceilinganglex := sec.next_ceilinganglex;
        sec.prev_ceilingangley := sec.next_ceilingangley;
        sec.next_floorangle := sec.floorangle;
        sec.next_flooranglex := sec.flooranglex;
        sec.next_floorangley := sec.floorangley;
        sec.next_ceilingangle := sec.ceilingangle;
        sec.next_ceilinganglex := sec.ceilinganglex;
        sec.next_ceilingangley := sec.ceilingangley;
      end;
      if sec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
      begin
        sec.prev_fa := sec.next_fa;
        sec.prev_fb := sec.next_fb;
        sec.prev_fd := sec.next_fd;
        sec.prev_fic := sec.next_fic;
        sec.next_fa := sec.fa;
        sec.next_fb := sec.fb;
        sec.next_fd := sec.fd;
        sec.next_fic := sec.fic;
      end;
      if sec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
      begin
        sec.prev_ca := sec.next_ca;
        sec.prev_cb := sec.next_cb;
        sec.prev_cd := sec.next_cd;
        sec.prev_cic := sec.next_cic;
        sec.next_ca := sec.ca;
        sec.next_cb := sec.cb;
        sec.next_cd := sec.cd;
        sec.next_cic := sec.cic;
      end;
      inc(sec.intrplcnt);
    end;
    exit;
  end;

  if istruct.realsize <= istruct.numitems then
  begin
    newrealsize := istruct.realsize + IGROWSTEP;
    TDelphiRoutines.realloc(pointer(istruct.items), istruct.realsize * SizeOf(iitem_t), newrealsize * SizeOf(iitem_t));
    TDelphiRoutines.ZeroMemory(@istruct.items[istruct.realsize], IGROWSTEP * SizeOf(iitem_t));
    istruct.realsize := newrealsize;
  end;
  pi := @istruct.items[istruct.numitems];
  pi.lastaddress := pi.address;
  pi.address := addr;
  pi._type := typ;
  case typ of
    iinteger:
      begin
        pi.iprev := pi.inext;
        pi.inext := PInteger(addr)^;
      end;
    iinteger2:
      begin
        pi.iprev2 := pi.inext2;
        pi.inext2 := PInteger(addr)^;
      end;
    ismallint:
      begin
        pi.siprev := pi.sinext;
        pi.sinext := PSmallInt(addr)^;
      end;
    ibyte:
      begin
        pi.bprev := pi.bnext;
        pi.bnext := PByte(addr)^;
      end;
    iangle:
      begin
        pi.aprev := pi.anext;
        pi.anext := Pangle_t(addr)^;
      end;
    ifloat:
      begin
        pi.fprev := pi.fnext;
        pi.fnext := Pfloat(addr)^;
      end;
    ipolyrotate:
      begin
        TPolyobjRoutines.PO_SaveSegsIntrpl(Ppolyobj_t(addr));
        Ppolyobj_t(addr).nextangle := Ppolyobj_t(addr).angle;
        Ppolyobj_t(addr).angle := Ppolyobj_t(addr).prevangle;
        TPolyobjRoutines.PO_RotatePolyIntrpl(Ppolyobj_t(addr));
      end;
    ipolymove:
      begin
        TPolyobjRoutines.PO_SaveSegsIntrpl(Ppolyobj_t(addr));
        Ppolyobj_t(addr).x := Ppolyobj_t(addr).prevx;
        Ppolyobj_t(addr).y := Ppolyobj_t(addr).prevy;
        Ppolyobj_t(addr).nextx := Ppolyobj_t(addr).startspot.x;
        Ppolyobj_t(addr).nexty := Ppolyobj_t(addr).startspot.y;
        TPolyobjRoutines.PO_MovePolyIntrpl(Ppolyobj_t(addr));
      end;
  end;
  inc(istruct.numitems);
end;

// JVAL: Skip interpolation if we have teleport

//==============================================================================
//
// R_StoreInterpolationData
//
//==============================================================================
class procedure TRendererInterpolation.R_StoreInterpolationData(const tick: integer; const counts: integer);
var
  sec: Psector_t;
  li: Pline_t;
  si: PSide_t;
  i, j: integer;
  player: Pplayer_t;
  th: Pthinker_t;
begin
  if TRendererInterpolationLocal.prevtic > 0 then
    if TGameSession.GameTic = TRendererInterpolationLocal.prevtic then
      exit;

{$IFDEF DEBUG}
  I_DevWarning('R_StoreInterpolationData(): - start - fractime = %5.3f, gametic = %d'#13#10, [TSystemRoutines.I_GetFracTime / FRACUNIT, TGameSession.GameTic]);
  I_DevWarning('R_StoreInterpolationData(): - gametic = %d, tick = %d, time = %d'#13#10, [TGameSession.GameTic, tick, TSystemRoutines.I_GetTime]);
{$ENDIF}
  TRendererInterpolationLocal.prevtic := TGameSession.GameTic;
  TRendererInterpolationLocal.interpolationcount := counts;
  for i := 0 to NUMISTRUCTS - 1 do
    TRendererInterpolationLocal.istructs[i].numitems := 0;
  for i := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    TRendererInterpolationLocal.isectors[i].numsectors := 0;
  TRendererInterpolationLocal.numismobjs := 0;

  // Interpolate player
  player := @TGameSession.Players[TGameSession.displayplayer];

  TRendererInterpolationLocal.R_AddInterpolationItem(@player.lookdir, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@player.lookdir16, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]); // JVAL Smooth Look Up/Down
  TRendererInterpolationLocal.R_AddInterpolationItem(@player.lookdir2, ibyte, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@player.teleporttics, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@player.quaketics, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  for i := 0 to Ord(NUMPSPRITES) - 1 do
  begin
    TRendererInterpolationLocal.R_AddInterpolationItem(@player.psprites[i].sx, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
    TRendererInterpolationLocal.R_AddInterpolationItem(@player.psprites[i].sy, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  end;
  sec := TRendererMain.R_PointInSubsector(TRendererMain.viewx, TRendererMain.viewy).sector;
  if sec.renderflags and SRF_NO_INTERPOLATE = 0 then
    TRendererInterpolationLocal.R_AddInterpolationItem(@player.viewz, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);

  // Interpolate Sectors
  sec := @TSetupBaseRoutines.sectors[0];
  for i := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if sec.rendervalidcount = TRendererMain.rendervalidcount then
      if sec.renderflags and SRF_NO_INTERPOLATE = 0 then
      begin
        TRendererInterpolationLocal.R_AddInterpolationItem(sec, isector, nil);
        inc(sec);
        Continue;
      end;
    sec.intrplcnt := 0;
    inc(sec);
  end;

  // Interpolate Lines
  li := @TSetupBaseRoutines.lines[0];
  for i := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    if (li.special <> 0)
{$IFDEF DOOM_OR_STRIFE} or (li.tag <> 0)
{$ENDIF} then // JVAL: For scroll specials 1024, 1025 & 1026
      for j := 0 to 1 do
      begin
        if li.sidenum[j] > -1 then
        begin
          si := @TSetupBaseRoutines.sides[li.sidenum[j]];
          TRendererInterpolationLocal.R_AddInterpolationItem(@si.textureoffset, iinteger2, @TRendererInterpolationLocal.istructs[IDS_LINES]);
          TRendererInterpolationLocal.R_AddInterpolationItem(@si.rowoffset, iinteger2, @TRendererInterpolationLocal.istructs[IDS_LINES]);
        end;
      end;
    inc(li);
  end;

  // Poly objects
  if TRendererInterpolation.interpolatepolyobjs then
    // JVAL: Polyobj interpolation may cause desync, needs verification
    if not TGameSession.DemoPlayback and not TGameSession.DemoRecording then
      for i := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
        if TPolyobjRoutines.polyobjs[i].specialdata <> nil then
        begin
          if (@Ppolyevent_t(TPolyobjRoutines.polyobjs[i].specialdata).thinker._function.acp1 = @TPolyobjRoutines.TH_MovePoly) or
             ((@Ppolydoor_t(TPolyobjRoutines.polyobjs[i].specialdata).thinker._function.acp1 = @TPolyobjRoutines.TH_PolyDoor) and (Ppolydoor_t(TPolyobjRoutines.polyobjs[i].specialdata)._type = PODOOR_SLIDE)) then
            TRendererInterpolationLocal.R_AddInterpolationItem(@TPolyobjRoutines.polyobjs[i], ipolymove, @TRendererInterpolationLocal.istructs[IDS_POLYS])
          else
            TRendererInterpolationLocal.R_AddInterpolationItem(@TPolyobjRoutines.polyobjs[i], ipolyrotate, @TRendererInterpolationLocal.istructs[IDS_POLYS]);
          storedpolyinterpolations := true;
        end;

  // Map Objects
  th := TTickState.ThinkerCap.next;
  while (th <> nil) and (th <> @TTickState.ThinkerCap) do
  begin
    if @th._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
{$IFDEF DOOM}
      if Pmobj_t(th).flags4_ex and MF4_EX_JUSTAPPEARED = 0 then
{$ELSE}
      if Pmobj_t(th).flags2_ex and MF2_EX_JUSTAPPEARED = 0 then
{$ENDIF}
    // JVAL: 20200105 - Interpolate only mobjs that the renderer touched
      if (Pmobj_t(th).rendervalidcount = TRendererMain.rendervalidcount) or (Pmobj_t(th).player <> nil) then
        if Pmobj_t(th).flags3_ex and MF3_EX_NORENDERINTERPOLATION = 0 then
        begin
          TRendererInterpolationLocal.R_AddInterpolationItem(th, imobj, nil);
          th := th.next;
          Continue;
        end;
      Pmobj_t(th).intrplcnt := 0;
    end;
    th := th.next;
  end;
{$IFDEF DEBUG}
  I_DevWarning('R_StoreInterpolationData(): - finished - fractime = %5.3f, gametic = %d'#13#10, [TSystemRoutines.I_GetFracTime / FRACUNIT, TGameSession.GameTic]);
{$ENDIF}
end;

//==============================================================================
//
// R_RestoreInterpolationPolyRotate
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationPolyRotate(const po: Ppolyobj_t);
begin
  po.angle := po.nextangle;
  po.prevangle := po.nextangle;
  TPolyobjRoutines.PO_RotatePolyIntrpl(po);
  TPolyobjRoutines.PO_RestoreSegsIntrpl(po);
end;

//==============================================================================
//
// R_RestoreInterpolationPolyMove
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationPolyMove(const po: Ppolyobj_t);
begin
  po.x := po.nextx;
  po.y := po.nexty;
  po.prevx := po.startSpot.x;
  po.prevy := po.startSpot.y;
  TPolyobjRoutines.PO_MovePolyIntrpl(po);
  TPolyobjRoutines.PO_RestoreSegsIntrpl(po);
end;

//==============================================================================
//
// R_RestoreInterpolationSector
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationSector(const sec: Psector_t);
begin
  sec.floorheight := sec.next_floorheight;
  sec.ceilingheight := sec.next_ceilingheight;
  sec.lightlevel := sec.next_lightlevel;
{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 30/9/2009
  // JVAL: 9/11/2015 Added strife offsets
  sec.floor_xoffs := sec.next_floor_xoffs;
  sec.floor_yoffs := sec.next_floor_yoffs;
  sec.ceiling_xoffs := sec.next_ceiling_xoffs;
  sec.ceiling_yoffs := sec.next_ceiling_yoffs;
{$ENDIF}
  if sec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
  begin
    sec.floorangle := sec.next_floorangle;
    sec.flooranglex := sec.next_flooranglex;
    sec.floorangley := sec.next_floorangley;
    sec.ceilingangle := sec.next_ceilingangle;
    sec.ceilinganglex := sec.next_ceilinganglex;
    sec.ceilingangley := sec.next_ceilingangley;
  end;
  if sec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
  begin
    sec.fa := sec.next_fa;
    sec.fb := sec.next_fb;
    sec.fd := sec.next_fd;
    sec.fic := sec.next_fic;
  end;
  if sec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
  begin
    sec.ca := sec.next_ca;
    sec.cb := sec.next_cb;
    sec.cd := sec.next_cd;
    sec.cic := sec.next_cic;
  end;
end;

//==============================================================================
//
// R_RestoreInterpolationMobj
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationMobj(mo: Pmobj_t);
begin
  mo.x := mo.nextx;
  mo.y := mo.nexty;
  mo.z := mo.nextz;
  mo.angle := mo.nextangle;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr1
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr1(p: pointer): integer; stdcall;
var
  i, j: integer;
  istruct: Pistruct_t;
  pi: Piitem_t;
begin
  for j := 0 to NUMISTRUCTS - 1 do
  begin
    istruct := @istructs[j];
    pi := @istruct.items[0];
    for i := 0 to istruct.numitems - 1 do
    begin
      case pi._type of
        iinteger: PInteger(pi.address)^ := pi.inext;
        iinteger2: PInteger(pi.address)^ := pi.inext2;
        ismallint: PSmallInt(pi.address)^ := pi.sinext;
        ibyte: PByte(pi.address)^ := pi.bnext;
        iangle: Pangle_t(pi.address)^ := pi.anext;
        ifloat: Pfloat(pi.address)^ := pi.fnext;
        ipolyrotate: R_RestoreInterpolationPolyRotate(Ppolyobj_t(pi.address));
        ipolymove: R_RestoreInterpolationPolyMove(Ppolyobj_t(pi.address));
      end;
      inc(pi);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr2
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr2(p: pointer): integer; stdcall;
var
  i, j: integer;
  sec: Psector_t;
  pisector: Psectorinterpolatearray_t;
  r: mt_range_p;
begin
  r := mt_range_p(p);
  for j := r.start to r.finish do
  begin
    pisector := @isectors[j];
    for i := 0 to pisector.numsectors - 1 do
    begin
      sec := pisector.sectors[i];
      if sec.intrplcnt > 1 then
        R_RestoreInterpolationSector(sec);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr3
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr3(p: pointer): integer; stdcall;
var
  i: integer;
  mo: Pmobj_t;
begin
  for i := 0 to numismobjs - 1 do
  begin
    mo := imobjs[i];
    if mo.intrplcnt > 1 then
      R_RestoreInterpolationMobj(mo);
  end;
  result := 0;
end;

//==============================================================================
//
// R_RestoreInterpolationData_Single_Thread
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationData_Single_Thread;
var
  i, j: integer;
  istruct: Pistruct_t;
  pisector: Psectorinterpolatearray_t;
  pi: Piitem_t;
  sec: Psector_t;
  mo: Pmobj_t;
begin
  for j := 0 to NUMISTRUCTS - 1 do
  begin
    istruct := @istructs[j];
    pi := @istruct.items[0];
    for i := 0 to istruct.numitems - 1 do
    begin
      case pi._type of
        iinteger: PInteger(pi.address)^ := pi.inext;
        iinteger2: PInteger(pi.address)^ := pi.inext2;
        ismallint: PSmallInt(pi.address)^ := pi.sinext;
        ibyte: PByte(pi.address)^ := pi.bnext;
        iangle: Pangle_t(pi.address)^ := pi.anext;
        ifloat: Pfloat(pi.address)^ := pi.fnext;
        ipolyrotate: R_RestoreInterpolationPolyRotate(Ppolyobj_t(pi.address));
        ipolymove: R_RestoreInterpolationPolyMove(Ppolyobj_t(pi.address));
      end;
      inc(pi);
    end;
  end;

  for j := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
  begin
    pisector := @isectors[j];
    for i := 0 to pisector.numsectors - 1 do
    begin
      sec := pisector.sectors[i];
      if sec.intrplcnt > 1 then
        R_RestoreInterpolationSector(sec);
    end;
  end;

  for i := 0 to numismobjs - 1 do
  begin
    mo := imobjs[i];
    if mo.intrplcnt > 1 then
      R_RestoreInterpolationMobj(mo);
  end;
end;

//==============================================================================
//
// R_RestoreInterpolationPolys
//
//==============================================================================
class procedure TRendererInterpolation.R_RestoreInterpolationPolys;
var
  i: integer;
  pi: Piitem_t;
begin
  if not TRendererInterpolation.interpolatepolyobjs then
    exit;

  pi := @TRendererInterpolationLocal.istructs[IDS_POLYS].items[0];
  for i := 0 to TRendererInterpolationLocal.istructs[IDS_POLYS].numitems - 1 do
  begin
    case pi._type of
      ipolyrotate: TRendererInterpolationLocal.R_RestoreInterpolationPolyRotate(Ppolyobj_t(pi.address));
      ipolymove: TRendererInterpolationLocal.R_RestoreInterpolationPolyMove(Ppolyobj_t(pi.address));
    end;
    inc(pi);
  end;
end;

//==============================================================================
//
// R_TotalInterpolationItems
//
//==============================================================================
class function TRendererInterpolationLocal.R_TotalInterpolationItems: integer;
var
  i: integer;
begin
  result := numismobjs;
  for i := 0 to NUMISTRUCTS - 1 do
    result := result + istructs[i].numitems;
  for i := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    result := result + isectors[i].numsectors;
end;

//==============================================================================
//
// R_RestoreInterpolationData
//
//==============================================================================
class procedure TRendererInterpolation.R_RestoreInterpolationData;
var
  r1, r2, r3, r4: mt_range_t;
  cpus: integer;
begin
  cpus := TSystemRoutines.I_GetNumCPUs;
  if TSystemRoutines.usemultithread and (cpus >= 4) and (TRendererInterpolationLocal.R_TotalInterpolationItems > 1024) then
  begin
    if cpus = 4 then
    begin
      r1.start := IDS_SECTOR1;
      r1.finish := IDS_SECTOR2;
      r2.start := IDS_SECTOR3;
      r2.finish := IDS_SECTOR4;
      TWorkerRoutines.MT_Execute4(
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr1, nil,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r1,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r2,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr3, nil
      );
    end
    else
    begin
      r1.start := IDS_SECTOR1;
      r1.finish := IDS_SECTOR1;
      r2.start := IDS_SECTOR2;
      r2.finish := IDS_SECTOR2;
      r3.start := IDS_SECTOR3;
      r3.finish := IDS_SECTOR3;
      r4.start := IDS_SECTOR4;
      r4.finish := IDS_SECTOR4;
      TWorkerRoutines.MT_Execute6(
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr1, nil,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r1,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r2,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r3,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @r4,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr3, nil
      );
    end;
  end
  else
    TRendererInterpolationLocal.R_RestoreInterpolationData_Single_Thread;
end;

//==============================================================================
//
// R_DoInterpolate_thr1
//
//==============================================================================
class function TRendererInterpolationLocal.R_DoInterpolate_thr1(p: pointer): integer; stdcall;
var
  i, j: integer;
  istruct: Pistruct_t;
  pi: Piitem_t;
begin
  for j := 0 to NUMISTRUCTS - 1 do
  begin
    istruct := @istructs[j];
    pi := @istruct.items[0];
    for i := 0 to istruct.numitems - 1 do
    begin
      if pi.address = pi.lastaddress then
      begin
        case pi._type of
          iinteger: R_InterpolationCalcI(pi);
          iinteger2: R_InterpolationCalcI2(pi);
          ismallint: R_InterpolationCalcSI(pi);
          ibyte: PByte(pi.address)^ := R_InterpolationCalcB(pi.bprev, pi.bnext);
          iangle: PAngle_t(pi.address)^ := R_InterpolationCalcA(pi.aprev, pi.anext);
          ifloat: R_InterpolationCalcF(pi);
          ipolyrotate: R_InterpolationCalcPolyRotation(pi);
          ipolymove: R_InterpolationCalcPolyMove(pi);
        end;
      end;
      inc(pi);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_DoInterpolate_thr2
//
//==============================================================================
class function TRendererInterpolationLocal.R_DoInterpolate_thr2(p: pointer): integer; stdcall;
var
  i, j: integer;
  sec: Psector_t;
  pisector: Psectorinterpolatearray_t;
  r: mt_range_p;
begin
  r := mt_range_p(p);
  for j := r.start to r.finish do
  begin
    pisector := @isectors[j];
    for i := 0 to pisector.numsectors - 1 do
    begin
      sec := pisector.sectors[i];
      if sec.intrplcnt > 1 then
        R_InterpolationCalcSector(sec);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_DoInterpolate_thr3
//
//==============================================================================
class function TRendererInterpolationLocal.R_DoInterpolate_thr3(p: pointer): integer; stdcall;
var
  i: integer;
  mo: Pmobj_t;
begin
  for i := 0 to numismobjs - 1 do
  begin
    mo := imobjs[i];
    if mo.intrplcnt > 1 then
      R_InterpolationCalcMobj(mo);
  end;
  result := 0;
end;

//==============================================================================
//
// R_Interpolate
//
//==============================================================================
class function TRendererInterpolation.R_Interpolate: boolean;
var
  i, j: integer;
  istruct: Pistruct_t;
  pi: Piitem_t;
  fractime: fixed_t;
  sec: Psector_t;
  pisector: Psectorinterpolatearray_t;
  mo: Pmobj_t;
  r1, r2, r3, r4: mt_range_t;
  cpus: integer;
begin
  if TRendererInterpolationLocal.skipinterpolationticks >= 0 then
  begin
    result := false;
    exit;
  end;

  fractime := TSystemRoutines.I_GetFracTime;
  ticfrac := fractime - interpolationstarttime;
  if TRendererInterpolation.interpolateprecise then
    ticfrac := ticfrac + TRendererInterpolationLocal.frametime;
  TRendererInterpolationLocal.frametime := fractime;
{$IFDEF DEBUG}
  I_Warning('R_Interpolate(): fractime = %5.3f, gametic = %d'#13#10, [fractime / FRACUNIT, TGameSession.GameTic]);
{$ENDIF}
  if TRendererInterpolation.interpolatereducelag then
    ticfrac := FRACUNIT div 2 + ticfrac div 2;
  if ticfrac > FRACUNIT then
  begin
  // JVAL
  // frac > FRACUNIT should rarelly happen,
  // we don't calc, we just use the Xnext values for interpolation frame
{$IFDEF DEBUG}
    I_Warning('R_Interpolate(): ticfrac > FRACUNIT (%d), interpolationcount = %d'#13#10, [ticfrac, TRendererInterpolationLocal.interpolationcount]);
{$ENDIF}
    result := false;
  end
  else
  begin
    result := true;

    ticfrac_f := ticfrac / FRACUNIT;

    cpus := TSystemRoutines.I_GetNumCPUs;
    if TSystemRoutines.usemultithread and (cpus >= 4) and (TRendererInterpolationLocal.R_TotalInterpolationItems > 1024) then
    begin
      if cpus = 4 then
      begin
        r1.start := IDS_SECTOR1;
        r1.finish := IDS_SECTOR2;
        r2.start := IDS_SECTOR3;
        r2.finish := IDS_SECTOR4;
        TWorkerRoutines.MT_Execute4(
          @TRendererInterpolationLocal.R_DoInterpolate_thr1, nil,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r1,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r2,
          @TRendererInterpolationLocal.R_DoInterpolate_thr3, nil
        );
      end
      else
      begin
        r1.start := IDS_SECTOR1;
        r1.finish := IDS_SECTOR1;
        r2.start := IDS_SECTOR2;
        r2.finish := IDS_SECTOR2;
        r3.start := IDS_SECTOR3;
        r3.finish := IDS_SECTOR3;
        r4.start := IDS_SECTOR4;
        r4.finish := IDS_SECTOR4;
        TWorkerRoutines.MT_Execute6(
          @TRendererInterpolationLocal.R_DoInterpolate_thr1, nil,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r1,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r2,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r3,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @r4,
          @TRendererInterpolationLocal.R_DoInterpolate_thr3, nil
        );
      end;
    end
    else
    begin
      for j := 0 to NUMISTRUCTS - 1 do
      begin
        istruct := @TRendererInterpolationLocal.istructs[j];
        pi := @istruct.items[0];
        for i := 0 to istruct.numitems - 1 do
        begin
          if pi.address = pi.lastaddress then
          begin
            case pi._type of
              iinteger: TRendererInterpolationLocal.R_InterpolationCalcI(pi);
              iinteger2: TRendererInterpolationLocal.R_InterpolationCalcI2(pi);
              ismallint: TRendererInterpolationLocal.R_InterpolationCalcSI(pi);
              ibyte: PByte(pi.address)^ := TRendererInterpolationLocal.R_InterpolationCalcB(pi.bprev, pi.bnext);
              iangle: PAngle_t(pi.address)^ := TRendererInterpolationLocal.R_InterpolationCalcA(pi.aprev, pi.anext);
              ifloat: TRendererInterpolationLocal.R_InterpolationCalcF(pi);
              ipolyrotate: TRendererInterpolationLocal.R_InterpolationCalcPolyRotation(pi);
            end;
          end;
          inc(pi);
        end;
      end;
      for j := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
      begin
        pisector := @TRendererInterpolationLocal.isectors[j];
        for i := 0 to pisector.numsectors - 1 do
        begin
          sec := pisector.sectors[i];
          if sec.intrplcnt > 1 then
            TRendererInterpolationLocal.R_InterpolationCalcSector(sec);
        end;
      end;
      for i := 0 to TRendererInterpolationLocal.numismobjs - 1 do
      begin
        mo := TRendererInterpolationLocal.imobjs[i];
        if mo.intrplcnt > 1 then
          TRendererInterpolationLocal.R_InterpolationCalcMobj(mo);
      end;
    end;

  end;
  TRendererInterpolationLocal.frametime := TSystemRoutines.I_GetFracTime - TRendererInterpolationLocal.frametime;
end;

//==============================================================================
//
// R_InterpolateTicker
//
//==============================================================================
class procedure TRendererInterpolation.R_InterpolateTicker;
begin
  if TRendererInterpolationLocal.skipinterpolationticks >= 0 then
    dec(TRendererInterpolationLocal.skipinterpolationticks);
end;

//==============================================================================
//
// R_SetInterpolateSkipTicks
//
//==============================================================================
class procedure TRendererInterpolation.R_SetInterpolateSkipTicks(const ticks: integer);
begin
  TRendererInterpolationLocal.skipinterpolationticks := ticks;
  TRendererInterpolationLocal.frametime := 0;
end;

end.
