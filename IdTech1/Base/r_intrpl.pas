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

unit r_intrpl;

{$I Doom32.inc}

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
    class procedure R_StoreInterpolationData(const ATick: integer; const ACounts: integer); static;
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
    class procedure R_SetInterpolateSkipTicks(const ATicks: integer); static;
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
    class procedure CmdInterpolate(const AParm: string = ''); static;
    class procedure CmdInterpolateOncapped(const AParm: string = ''); static;
    class function R_InterpolationCalcIF(const APrev, ANext: fixed_t): fixed_t; static;
    class function R_InterpolationCalcIF2(const APrev, ANext: fixed_t): fixed_t; static;
    class function R_InterpolationCalcSIF(const APrev, ANext: smallint): smallint; static;
    class function R_InterpolationCalcFF(const APrev, ANext: float): float; static;
    class procedure R_InterpolationCalcI(const APi: Piitem_t); static;
    class procedure R_InterpolationCalcI2(const APi: Piitem_t); static;
    class procedure R_InterpolationCalcSI(const APi: Piitem_t); static;
    class function R_InterpolationCalcB(const APrev, ANext: byte): byte; static;
    class function R_InterpolationCalcA(const APrev, ANext: angle_t): angle_t; static;
    class procedure R_InterpolationCalcF(const APi: Piitem_t); static;
    class procedure R_InterpolationCalcPolyRotation(const APi: Piitem_t); static;
    class procedure R_InterpolationCalcPolyMove(const APi: Piitem_t); static;
    class procedure R_InterpolationCalcSector(const ASec: Psector_t); static;
    class procedure R_InterpolationCalcMobj(const AMo: Pmobj_t); static;
    class procedure R_AddInterpolationItem(const AAddr: pointer; const ATyp: itype; const AIstruct: Pistruct_t); static;
    class procedure R_RestoreInterpolationPolyRotate(const APo: Ppolyobj_t); static;
    class procedure R_RestoreInterpolationPolyMove(const APo: Ppolyobj_t); static;
    class procedure R_RestoreInterpolationSector(const ASec: Psector_t); static;
    class procedure R_RestoreInterpolationMobj(AMo: Pmobj_t); static;
    class function R_RestoreInterpolationData_thr1(AP: pointer): integer; stdcall; static;
    class function R_RestoreInterpolationData_thr2(AP: pointer): integer; stdcall; static;
    class function R_RestoreInterpolationData_thr3(AP: pointer): integer; stdcall; static;
    class procedure R_RestoreInterpolationData_Single_Thread; static;
    class function R_TotalInterpolationItems: integer; static;
    class function R_DoInterpolate_thr1(AP: pointer): integer; stdcall; static;
    class function R_DoInterpolate_thr2(AP: pointer): integer; stdcall; static;
    class function R_DoInterpolate_thr3(AP: pointer): integer; stdcall; static;
  end;

//==============================================================================
//
// CmdInterpolate
//
//==============================================================================
class procedure TRendererInterpolationLocal.CmdInterpolate(const AParm: string = '');
var
  LNewval: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: interpolate = %s.'#13#10, [TMiscState.truefalseStrings[TRendererInterpolation.interpolate]]);
    exit;
  end;

  LNewval := TConsoleNumbers.EvaluateBoolean(AParm, TRendererInterpolation.interpolate);
  if LNewval <> TRendererInterpolation.interpolate then
  begin
    TRendererInterpolation.interpolate := LNewval;
    TRendererInterpolation.R_SetInterpolateSkipTicks(1);
  end;

  CmdInterpolate;
end;

//==============================================================================
//
// CmdInterpolateOncapped
//
//==============================================================================
class procedure TRendererInterpolationLocal.CmdInterpolateOncapped(const AParm: string = '');
var
  LNewval: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: interpolateoncapped = %s.'#13#10, [TMiscState.truefalseStrings[TRendererInterpolation.interpolateoncapped]]);
    exit;
  end;

  LNewval := TConsoleNumbers.EvaluateBoolean(AParm, TRendererInterpolation.interpolateoncapped);
  if LNewval <> TRendererInterpolation.interpolateoncapped then
  begin
    TRendererInterpolation.interpolateoncapped := LNewval;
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
  LI: integer;
begin
  for LI := 0 to NUMISTRUCTS - 1 do
  begin
    TRendererInterpolationLocal.istructs[LI].numitems := 0;
    TRendererInterpolationLocal.istructs[LI].realsize := 0;
    TRendererInterpolationLocal.istructs[LI].items := nil;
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
  LI: integer;
begin
  for LI := 0 to NUMISTRUCTS - 1 do
  begin
    TDelphiRoutines.memfree(pointer(TRendererInterpolationLocal.istructs[LI].items), TRendererInterpolationLocal.istructs[LI].realsize * SizeOf(iitem_t));
    TRendererInterpolationLocal.istructs[LI].numitems := 0;
    TRendererInterpolationLocal.istructs[LI].realsize := 0;
  end;
  for LI := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    TRendererInterpolationLocal.isectors[LI].numsectors := 0;
  TRendererInterpolationLocal.numismobjs := 0;
end;

//==============================================================================
//
// R_InterpolationCalcIF
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcIF(const APrev, ANext: fixed_t): fixed_t;
begin
  if ANext = APrev then
    result := APrev
  else
    result := APrev + round((ANext - APrev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcIF2
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcIF2(const APrev, ANext: fixed_t): fixed_t;
var
  LDiff: integer;
begin
  if ANext = APrev then
    result := APrev
  else
  begin
    LDiff := APrev - ANext;
    if (LDiff > II2MARGIN) or (LDiff < -II2MARGIN) then
    begin
      if TRendererInterpolation.ticfrac < FRACUNIT div 2 then
        result := APrev
      else
        result := ANext
    end
    else
      result := APrev + round((ANext - APrev) * TRendererInterpolation.ticfrac_f);
  end;
end;

//==============================================================================
//
// R_InterpolationCalcSIF
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcSIF(const APrev, ANext: smallint): smallint;
begin
  if ANext = APrev then
    result := APrev
  else
    result := APrev + round((ANext - APrev) * TRendererInterpolation.ticfrac_f);
end;

class function TRendererInterpolationLocal.R_InterpolationCalcFF(const APrev, ANext: float): float;
begin
  if ANext = APrev then
    result := APrev
  else
{$IFDEF CPUX86}
    result := APrev + (ANext - APrev) * TRendererInterpolation.ticfrac_f;
{$ELSE}
    // issue #40: the same Single as the 32 bit FPU, which keeps 64 bits of mantissa in the expression
    result := TRendererInterpolationX87.InterpolateSingle(APrev, ANext, TRendererInterpolation.ticfrac_f);
{$ENDIF}
end;

//==============================================================================
//
// R_InterpolationCalcI
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcI(const APi: Piitem_t);
begin
  if APi.inext = APi.iprev then
    exit;

  PInteger(APi.address)^ := APi.iprev + round((APi.inext - APi.iprev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcI2
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcI2(const APi: Piitem_t);
var
  LDiff: integer;
begin
  if APi.inext2 = APi.iprev2 then
    exit;

  LDiff := APi.inext2 - APi.iprev2;
  if (LDiff > II2MARGIN) or (LDiff < -II2MARGIN) then
  begin
    if TRendererInterpolation.ticfrac < FRACUNIT div 2 then
      PInteger(APi.address)^ := APi.iprev2
    else
      PInteger(APi.address)^ := APi.inext2
  end
  else
    PInteger(APi.address)^ := APi.iprev2 + round((APi.inext2 - APi.iprev2) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcSI
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcSI(const APi: Piitem_t);
begin
  if APi.sinext = APi.siprev then
    exit;

  PSmallInt(APi.address)^ := APi.siprev + round((APi.sinext - APi.siprev) * TRendererInterpolation.ticfrac_f);
end;

//==============================================================================
//
// R_InterpolationCalcB
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcB(const APrev, ANext: byte): byte;
begin
  if ANext = APrev then
    result := APrev
  else if (ANext = 0) or (APrev = 0) then // Hack for player.lookdir2
    result := ANext
  else if ((ANext > 247) and (APrev < 8)) or ((ANext < 8) and (APrev > 247)) then // Hack for player.lookdir2
    result := 0
  else
    result := APrev + (ANext - APrev) * TRendererInterpolation.ticfrac div FRACUNIT;
end;

//==============================================================================
//
// R_InterpolationCalcA
//
//==============================================================================
class function TRendererInterpolationLocal.R_InterpolationCalcA(const APrev, ANext: angle_t): angle_t;
{$IFDEF CPUX86}
var
  LPrev_e, LNext_e, LMid_e: float;
{$ENDIF}
begin
  if APrev = ANext then
    result := APrev
  else
  begin
    if ((APrev < ANG90) and (ANext > ANG270)) or
       ((ANext < ANG90) and (APrev > ANG270)) then
    begin
{$IFDEF CPUX86}
      LPrev_e := APrev / ANGLE_MAX;
      LNext_e := ANext / ANGLE_MAX;
      if APrev > ANext then
        LNext_e := LNext_e + 1.0
      else
        LPrev_e := LPrev_e + 1.0;

      LMid_e := LPrev_e + (LNext_e - LPrev_e) * TRendererInterpolation.ticfrac_f;
      if LMid_e > 1.0 then
        LMid_e := LMid_e - 1.0;
      result := round(LMid_e * ANGLE_MAX);
{$ELSE}
      // issue #40: every Single is stored after an expression in 64 bits of mantissa, as the 32 bit FPU does
      result := TRendererInterpolationX87.AngleAcrossZero(APrev, ANext, TRendererInterpolation.ticfrac_f);
{$ENDIF}
    end
    else if APrev > ANext then
    begin
      result := APrev - round((APrev - ANext) * TRendererInterpolation.ticfrac_f);
    end
    else
    begin
      result := APrev + round((ANext - APrev) * TRendererInterpolation.ticfrac_f);
    end;
  end;
end;

//==============================================================================
//
// R_InterpolationCalcF
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcF(const APi: Piitem_t);
begin
  if APi.fnext = APi.fprev then
    exit;

{$IFDEF CPUX86}
  Pfloat(APi.address)^ := APi.fprev + (APi.fnext - APi.fprev) * TRendererInterpolation.ticfrac_f;
{$ELSE}
  Pfloat(APi.address)^ := TRendererInterpolationX87.InterpolateSingle(APi.fprev, APi.fnext, TRendererInterpolation.ticfrac_f);
{$ENDIF}
end;

//==============================================================================
//
// R_InterpolationCalcPolyRotation
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcPolyRotation(const APi: Piitem_t);
var
  LPo: Ppolyobj_t;
begin
  LPo := APi.address;

  if LPo.nextangle = LPo.prevangle then
    exit;

  LPo.angle := R_InterpolationCalcA(LPo.prevangle, LPo.nextangle);
  TPolyobjRoutines.PO_RotatePolyIntrpl(LPo);
end;

//==============================================================================
//
// R_InterpolationCalcPolyMove
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcPolyMove(const APi: Piitem_t);
var
  LPo: Ppolyobj_t;
begin
  LPo := APi.address;

  if LPo.nextx = LPo.prevx then
    if LPo.nexty = LPo.prevy then
      exit;

  LPo.x := R_InterpolationCalcIF(LPo.prevx, LPo.nextx);
  LPo.y := R_InterpolationCalcIF(LPo.prevy, LPo.nexty);
  TPolyobjRoutines.PO_MovePolyIntrpl(LPo);
end;

//==============================================================================
//
// R_InterpolationCalcSector
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcSector(const ASec: Psector_t);
begin
  ASec.floorheight := R_InterpolationCalcIF2(ASec.prev_floorheight, ASec.next_floorheight);
  ASec.ceilingheight := R_InterpolationCalcIF2(ASec.prev_ceilingheight, ASec.next_ceilingheight);
  ASec.lightlevel := R_InterpolationCalcSIF(ASec.prev_lightlevel, ASec.next_lightlevel);
{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 30/9/2009
  // JVAL: 9/11/2015 Added strife offsets
  ASec.floor_xoffs := R_InterpolationCalcIF(ASec.prev_floor_xoffs, ASec.next_floor_xoffs);
  ASec.floor_yoffs := R_InterpolationCalcIF(ASec.prev_floor_yoffs, ASec.next_floor_yoffs);
  ASec.ceiling_xoffs := R_InterpolationCalcIF(ASec.prev_ceiling_xoffs, ASec.next_ceiling_xoffs);
  ASec.ceiling_yoffs := R_InterpolationCalcIF(ASec.prev_ceiling_yoffs, ASec.next_ceiling_yoffs);
{$ENDIF}
  if ASec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
  begin
    ASec.floorangle := R_InterpolationCalcA(ASec.prev_floorangle, ASec.next_floorangle);
    ASec.flooranglex := R_InterpolationCalcIF(ASec.prev_flooranglex, ASec.next_flooranglex);
    ASec.floorangley := R_InterpolationCalcIF(ASec.prev_floorangley, ASec.next_floorangley);
    ASec.ceilingangle := R_InterpolationCalcA(ASec.prev_ceilingangle, ASec.next_ceilingangle);
    ASec.ceilinganglex := R_InterpolationCalcIF(ASec.prev_ceilinganglex, ASec.next_ceilinganglex);
    ASec.ceilingangley := R_InterpolationCalcIF(ASec.prev_ceilingangley, ASec.next_ceilingangley);
  end;
  if ASec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
  begin
    ASec.fa := R_InterpolationCalcFF(ASec.prev_fa, ASec.next_fa);
    ASec.fb := R_InterpolationCalcFF(ASec.prev_fb, ASec.next_fb);
    ASec.fd := R_InterpolationCalcFF(ASec.prev_fd, ASec.next_fd);
    ASec.fic := R_InterpolationCalcFF(ASec.prev_fic, ASec.next_fic);
  end;
  if ASec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
  begin
    ASec.ca := R_InterpolationCalcFF(ASec.prev_ca, ASec.next_ca);
    ASec.cb := R_InterpolationCalcFF(ASec.prev_cb, ASec.next_cb);
    ASec.cd := R_InterpolationCalcFF(ASec.prev_cd, ASec.next_cd);
    ASec.cic := R_InterpolationCalcFF(ASec.prev_cic, ASec.next_cic);
  end;
end;

//==============================================================================
//
// R_InterpolationCalcMobj
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_InterpolationCalcMobj(const AMo: Pmobj_t);
begin
  AMo.x := R_InterpolationCalcIF(AMo.prevx, AMo.nextx);
  AMo.y := R_InterpolationCalcIF(AMo.prevy, AMo.nexty);
  AMo.z := R_InterpolationCalcIF(AMo.prevz, AMo.nextz);
  AMo.angle := R_InterpolationCalcA(AMo.prevangle, AMo.nextangle);
end;

//==============================================================================
//
// R_AddInterpolationItem
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_AddInterpolationItem(const AAddr: pointer; const ATyp: itype; const AIstruct: Pistruct_t);
var
  LNewrealsize: integer;
  LPisector: Psectorinterpolatearray_t;
  LSec: Psector_t;
  LPi: Piitem_t;
begin
  if ATyp = imobj then
  begin
    imobjs[numismobjs] := AAddr;
    if numismobjs < $FFFF then
      inc(numismobjs);
    Pmobj_t(AAddr).prevx := Pmobj_t(AAddr).nextx;
    Pmobj_t(AAddr).prevy := Pmobj_t(AAddr).nexty;
    Pmobj_t(AAddr).prevz := Pmobj_t(AAddr).nextz;
    Pmobj_t(AAddr).prevangle := Pmobj_t(AAddr).nextangle;
    Pmobj_t(AAddr).nextx := Pmobj_t(AAddr).x;
    Pmobj_t(AAddr).nexty := Pmobj_t(AAddr).y;
    Pmobj_t(AAddr).nextz := Pmobj_t(AAddr).z;
    Pmobj_t(AAddr).nextangle := Pmobj_t(AAddr).angle;
    inc(Pmobj_t(AAddr).intrplcnt);
    exit;
  end;

  if ATyp = isector then
  begin
    LPisector := @isectors[Psector_t(AAddr).interpolate_group];
    if LPisector.numsectors < $FFFF then
    begin
      LSec := Psector_t(AAddr);
      LPisector.sectors[LPisector.numsectors] := LSec;
      inc(LPisector.numsectors);

      LSec.prev_floorheight := LSec.next_floorheight;
      LSec.prev_ceilingheight := LSec.next_ceilingheight;
      LSec.prev_lightlevel := LSec.next_lightlevel;
      LSec.next_floorheight := LSec.floorheight;
      LSec.next_ceilingheight := LSec.ceilingheight;
      LSec.next_lightlevel := LSec.lightlevel;
{$IFDEF DOOM_OR_STRIFE}
      // JVAL: 30/9/2009
      // JVAL: 9/11/2015 Added strife offsets
      LSec.prev_floor_xoffs := LSec.next_floor_xoffs;
      LSec.prev_floor_yoffs := LSec.next_floor_yoffs;
      LSec.prev_ceiling_xoffs := LSec.next_ceiling_xoffs;
      LSec.prev_ceiling_yoffs := LSec.next_ceiling_yoffs;
      LSec.next_floor_xoffs := LSec.floor_xoffs;
      LSec.next_floor_yoffs := LSec.floor_yoffs;
      LSec.next_ceiling_xoffs := LSec.ceiling_xoffs;
      LSec.next_ceiling_yoffs := LSec.ceiling_yoffs;
{$ENDIF}
      if LSec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
      begin
        LSec.prev_floorangle := LSec.next_floorangle;
        LSec.prev_flooranglex := LSec.next_flooranglex;
        LSec.prev_floorangley := LSec.next_floorangley;
        LSec.prev_ceilingangle := LSec.next_ceilingangle;
        LSec.prev_ceilinganglex := LSec.next_ceilinganglex;
        LSec.prev_ceilingangley := LSec.next_ceilingangley;
        LSec.next_floorangle := LSec.floorangle;
        LSec.next_flooranglex := LSec.flooranglex;
        LSec.next_floorangley := LSec.floorangley;
        LSec.next_ceilingangle := LSec.ceilingangle;
        LSec.next_ceilinganglex := LSec.ceilinganglex;
        LSec.next_ceilingangley := LSec.ceilingangley;
      end;
      if LSec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
      begin
        LSec.prev_fa := LSec.next_fa;
        LSec.prev_fb := LSec.next_fb;
        LSec.prev_fd := LSec.next_fd;
        LSec.prev_fic := LSec.next_fic;
        LSec.next_fa := LSec.fa;
        LSec.next_fb := LSec.fb;
        LSec.next_fd := LSec.fd;
        LSec.next_fic := LSec.fic;
      end;
      if LSec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
      begin
        LSec.prev_ca := LSec.next_ca;
        LSec.prev_cb := LSec.next_cb;
        LSec.prev_cd := LSec.next_cd;
        LSec.prev_cic := LSec.next_cic;
        LSec.next_ca := LSec.ca;
        LSec.next_cb := LSec.cb;
        LSec.next_cd := LSec.cd;
        LSec.next_cic := LSec.cic;
      end;
      inc(LSec.intrplcnt);
    end;
    exit;
  end;

  if AIstruct.realsize <= AIstruct.numitems then
  begin
    LNewrealsize := AIstruct.realsize + IGROWSTEP;
    TDelphiRoutines.realloc(pointer(AIstruct.items), AIstruct.realsize * SizeOf(iitem_t), LNewrealsize * SizeOf(iitem_t));
    TDelphiRoutines.ZeroMemory(@AIstruct.items[AIstruct.realsize], IGROWSTEP * SizeOf(iitem_t));
    AIstruct.realsize := LNewrealsize;
  end;
  LPi := @AIstruct.items[AIstruct.numitems];
  LPi.lastaddress := LPi.address;
  LPi.address := AAddr;
  LPi._type := ATyp;
  case ATyp of
    iinteger:
      begin
        LPi.iprev := LPi.inext;
        LPi.inext := PInteger(AAddr)^;
      end;
    iinteger2:
      begin
        LPi.iprev2 := LPi.inext2;
        LPi.inext2 := PInteger(AAddr)^;
      end;
    ismallint:
      begin
        LPi.siprev := LPi.sinext;
        LPi.sinext := PSmallInt(AAddr)^;
      end;
    ibyte:
      begin
        LPi.bprev := LPi.bnext;
        LPi.bnext := PByte(AAddr)^;
      end;
    iangle:
      begin
        LPi.aprev := LPi.anext;
        LPi.anext := Pangle_t(AAddr)^;
      end;
    ifloat:
      begin
        LPi.fprev := LPi.fnext;
        LPi.fnext := Pfloat(AAddr)^;
      end;
    ipolyrotate:
      begin
        TPolyobjRoutines.PO_SaveSegsIntrpl(Ppolyobj_t(AAddr));
        Ppolyobj_t(AAddr).nextangle := Ppolyobj_t(AAddr).angle;
        Ppolyobj_t(AAddr).angle := Ppolyobj_t(AAddr).prevangle;
        TPolyobjRoutines.PO_RotatePolyIntrpl(Ppolyobj_t(AAddr));
      end;
    ipolymove:
      begin
        TPolyobjRoutines.PO_SaveSegsIntrpl(Ppolyobj_t(AAddr));
        Ppolyobj_t(AAddr).x := Ppolyobj_t(AAddr).prevx;
        Ppolyobj_t(AAddr).y := Ppolyobj_t(AAddr).prevy;
        Ppolyobj_t(AAddr).nextx := Ppolyobj_t(AAddr).startspot.x;
        Ppolyobj_t(AAddr).nexty := Ppolyobj_t(AAddr).startspot.y;
        TPolyobjRoutines.PO_MovePolyIntrpl(Ppolyobj_t(AAddr));
      end;
  end;
  inc(AIstruct.numitems);
end;

// JVAL: Skip interpolation if we have teleport

//==============================================================================
//
// R_StoreInterpolationData
//
//==============================================================================
class procedure TRendererInterpolation.R_StoreInterpolationData(const ATick: integer; const ACounts: integer);
var
  LSec: Psector_t;
  LLi: Pline_t;
  LSi: PSide_t;
  LI, LJ: integer;
  LPlayer: Pplayer_t;
  LTh: Pthinker_t;
begin
  if TRendererInterpolationLocal.prevtic > 0 then
    if TGameSession.GameTic = TRendererInterpolationLocal.prevtic then
      exit;

{$IFDEF DEBUG}
  I_DevWarning('R_StoreInterpolationData(): - start - fractime = %5.3f, gametic = %d'#13#10, [TSystemRoutines.I_GetFracTime / FRACUNIT, TGameSession.GameTic]);
  I_DevWarning('R_StoreInterpolationData(): - gametic = %d, tick = %d, time = %d'#13#10, [TGameSession.GameTic, ATick, TSystemRoutines.I_GetTime]);
{$ENDIF}
  TRendererInterpolationLocal.prevtic := TGameSession.GameTic;
  TRendererInterpolationLocal.interpolationcount := ACounts;
  for LI := 0 to NUMISTRUCTS - 1 do
    TRendererInterpolationLocal.istructs[LI].numitems := 0;
  for LI := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    TRendererInterpolationLocal.isectors[LI].numsectors := 0;
  TRendererInterpolationLocal.numismobjs := 0;

  // Interpolate player
  LPlayer := @TGameSession.Players[TGameSession.displayplayer];

  TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.lookdir, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.lookdir16, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]); // JVAL Smooth Look Up/Down
  TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.lookdir2, ibyte, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.teleporttics, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.quaketics, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  for LI := 0 to Ord(NUMPSPRITES) - 1 do
  begin
    TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.psprites[LI].sx, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
    TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.psprites[LI].sy, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);
  end;
  LSec := TRendererMain.R_PointInSubsector(TRendererMain.viewx, TRendererMain.viewy).sector;
  if LSec.renderflags and SRF_NO_INTERPOLATE = 0 then
    TRendererInterpolationLocal.R_AddInterpolationItem(@LPlayer.viewz, iinteger, @TRendererInterpolationLocal.istructs[IDS_PLAYER]);

  // Interpolate Sectors
  LSec := @TSetupBaseRoutines.sectors[0];
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if LSec.rendervalidcount = TRendererMain.rendervalidcount then
      if LSec.renderflags and SRF_NO_INTERPOLATE = 0 then
      begin
        TRendererInterpolationLocal.R_AddInterpolationItem(LSec, isector, nil);
        inc(LSec);
        Continue;
      end;
    LSec.intrplcnt := 0;
    inc(LSec);
  end;

  // Interpolate Lines
  LLi := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    if (LLi.special <> 0)
{$IFDEF DOOM_OR_STRIFE} or (LLi.tag <> 0)
{$ENDIF} then // JVAL: For scroll specials 1024, 1025 & 1026
      for LJ := 0 to 1 do
      begin
        if LLi.sidenum[LJ] > -1 then
        begin
          LSi := @TSetupBaseRoutines.sides[LLi.sidenum[LJ]];
          TRendererInterpolationLocal.R_AddInterpolationItem(@LSi.textureoffset, iinteger2, @TRendererInterpolationLocal.istructs[IDS_LINES]);
          TRendererInterpolationLocal.R_AddInterpolationItem(@LSi.rowoffset, iinteger2, @TRendererInterpolationLocal.istructs[IDS_LINES]);
        end;
      end;
    inc(LLi);
  end;

  // Poly objects
  if TRendererInterpolation.interpolatepolyobjs then
    // JVAL: Polyobj interpolation may cause desync, needs verification
    if not TGameSession.DemoPlayback and not TGameSession.DemoRecording then
      for LI := 0 to TPolyobjRoutines.po_NumPolyobjs - 1 do
        if Assigned(TPolyobjRoutines.polyobjs[LI].specialdata) then
        begin
          if (@Ppolyevent_t(TPolyobjRoutines.polyobjs[LI].specialdata).thinker._function.acp1 = @TPolyobjRoutines.TH_MovePoly) or
             ((@Ppolydoor_t(TPolyobjRoutines.polyobjs[LI].specialdata).thinker._function.acp1 = @TPolyobjRoutines.TH_PolyDoor) and (Ppolydoor_t(TPolyobjRoutines.polyobjs[LI].specialdata)._type = PODOOR_SLIDE)) then
            TRendererInterpolationLocal.R_AddInterpolationItem(@TPolyobjRoutines.polyobjs[LI], ipolymove, @TRendererInterpolationLocal.istructs[IDS_POLYS])
          else
            TRendererInterpolationLocal.R_AddInterpolationItem(@TPolyobjRoutines.polyobjs[LI], ipolyrotate, @TRendererInterpolationLocal.istructs[IDS_POLYS]);
          storedpolyinterpolations := true;
        end;

  // Map Objects
  LTh := TTickState.ThinkerCap.next;
  while (Assigned(LTh)) and (LTh <> @TTickState.ThinkerCap) do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
{$IFDEF DOOM}
      if Pmobj_t(LTh).flags4_ex and MF4_EX_JUSTAPPEARED = 0 then
{$ELSE}
      if Pmobj_t(LTh).flags2_ex and MF2_EX_JUSTAPPEARED = 0 then
{$ENDIF}
    // JVAL: 20200105 - Interpolate only mobjs that the renderer touched
      if (Pmobj_t(LTh).rendervalidcount = TRendererMain.rendervalidcount) or (Assigned(Pmobj_t(LTh).player)) then
        if Pmobj_t(LTh).flags3_ex and MF3_EX_NORENDERINTERPOLATION = 0 then
        begin
          TRendererInterpolationLocal.R_AddInterpolationItem(LTh, imobj, nil);
          LTh := LTh.next;
          Continue;
        end;
      Pmobj_t(LTh).intrplcnt := 0;
    end;
    LTh := LTh.next;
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
class procedure TRendererInterpolationLocal.R_RestoreInterpolationPolyRotate(const APo: Ppolyobj_t);
begin
  APo.angle := APo.nextangle;
  APo.prevangle := APo.nextangle;
  TPolyobjRoutines.PO_RotatePolyIntrpl(APo);
  TPolyobjRoutines.PO_RestoreSegsIntrpl(APo);
end;

//==============================================================================
//
// R_RestoreInterpolationPolyMove
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationPolyMove(const APo: Ppolyobj_t);
begin
  APo.x := APo.nextx;
  APo.y := APo.nexty;
  APo.prevx := APo.startSpot.x;
  APo.prevy := APo.startSpot.y;
  TPolyobjRoutines.PO_MovePolyIntrpl(APo);
  TPolyobjRoutines.PO_RestoreSegsIntrpl(APo);
end;

//==============================================================================
//
// R_RestoreInterpolationSector
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationSector(const ASec: Psector_t);
begin
  ASec.floorheight := ASec.next_floorheight;
  ASec.ceilingheight := ASec.next_ceilingheight;
  ASec.lightlevel := ASec.next_lightlevel;
{$IFDEF DOOM_OR_STRIFE}
  // JVAL: 30/9/2009
  // JVAL: 9/11/2015 Added strife offsets
  ASec.floor_xoffs := ASec.next_floor_xoffs;
  ASec.floor_yoffs := ASec.next_floor_yoffs;
  ASec.ceiling_xoffs := ASec.next_ceiling_xoffs;
  ASec.ceiling_yoffs := ASec.next_ceiling_yoffs;
{$ENDIF}
  if ASec.renderflags and SRF_INTERPOLATE_ROTATE <> 0 then
  begin
    ASec.floorangle := ASec.next_floorangle;
    ASec.flooranglex := ASec.next_flooranglex;
    ASec.floorangley := ASec.next_floorangley;
    ASec.ceilingangle := ASec.next_ceilingangle;
    ASec.ceilinganglex := ASec.next_ceilinganglex;
    ASec.ceilingangley := ASec.next_ceilingangley;
  end;
  if ASec.renderflags and SRF_INTERPOLATE_FLOORSLOPE <> 0 then
  begin
    ASec.fa := ASec.next_fa;
    ASec.fb := ASec.next_fb;
    ASec.fd := ASec.next_fd;
    ASec.fic := ASec.next_fic;
  end;
  if ASec.renderflags and SRF_INTERPOLATE_CEILINGSLOPE <> 0 then
  begin
    ASec.ca := ASec.next_ca;
    ASec.cb := ASec.next_cb;
    ASec.cd := ASec.next_cd;
    ASec.cic := ASec.next_cic;
  end;
end;

//==============================================================================
//
// R_RestoreInterpolationMobj
//
//==============================================================================
class procedure TRendererInterpolationLocal.R_RestoreInterpolationMobj(AMo: Pmobj_t);
begin
  AMo.x := AMo.nextx;
  AMo.y := AMo.nexty;
  AMo.z := AMo.nextz;
  AMo.angle := AMo.nextangle;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr1
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr1(AP: pointer): integer; stdcall;
var
  LI, LJ: integer;
  LIstruct: Pistruct_t;
  LPi: Piitem_t;
begin
  for LJ := 0 to NUMISTRUCTS - 1 do
  begin
    LIstruct := @istructs[LJ];
    LPi := @LIstruct.items[0];
    for LI := 0 to LIstruct.numitems - 1 do
    begin
      case LPi._type of
        iinteger: PInteger(LPi.address)^ := LPi.inext;
        iinteger2: PInteger(LPi.address)^ := LPi.inext2;
        ismallint: PSmallInt(LPi.address)^ := LPi.sinext;
        ibyte: PByte(LPi.address)^ := LPi.bnext;
        iangle: Pangle_t(LPi.address)^ := LPi.anext;
        ifloat: Pfloat(LPi.address)^ := LPi.fnext;
        ipolyrotate: R_RestoreInterpolationPolyRotate(Ppolyobj_t(LPi.address));
        ipolymove: R_RestoreInterpolationPolyMove(Ppolyobj_t(LPi.address));
      end;
      inc(LPi);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr2
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr2(AP: pointer): integer; stdcall;
var
  LI, LJ: integer;
  LSec: Psector_t;
  LPisector: Psectorinterpolatearray_t;
  LR: mt_range_p;
begin
  LR := mt_range_p(AP);
  for LJ := LR.start to LR.finish do
  begin
    LPisector := @isectors[LJ];
    for LI := 0 to LPisector.numsectors - 1 do
    begin
      LSec := LPisector.sectors[LI];
      if LSec.intrplcnt > 1 then
        R_RestoreInterpolationSector(LSec);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_RestoreInterpolationData_thr3
//
//==============================================================================
class function TRendererInterpolationLocal.R_RestoreInterpolationData_thr3(AP: pointer): integer; stdcall;
var
  LI: integer;
  LMo: Pmobj_t;
begin
  for LI := 0 to numismobjs - 1 do
  begin
    LMo := imobjs[LI];
    if LMo.intrplcnt > 1 then
      R_RestoreInterpolationMobj(LMo);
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
  LI, LJ: integer;
  LIstruct: Pistruct_t;
  LPisector: Psectorinterpolatearray_t;
  LPi: Piitem_t;
  LSec: Psector_t;
  LMo: Pmobj_t;
begin
  for LJ := 0 to NUMISTRUCTS - 1 do
  begin
    LIstruct := @istructs[LJ];
    LPi := @LIstruct.items[0];
    for LI := 0 to LIstruct.numitems - 1 do
    begin
      case LPi._type of
        iinteger: PInteger(LPi.address)^ := LPi.inext;
        iinteger2: PInteger(LPi.address)^ := LPi.inext2;
        ismallint: PSmallInt(LPi.address)^ := LPi.sinext;
        ibyte: PByte(LPi.address)^ := LPi.bnext;
        iangle: Pangle_t(LPi.address)^ := LPi.anext;
        ifloat: Pfloat(LPi.address)^ := LPi.fnext;
        ipolyrotate: R_RestoreInterpolationPolyRotate(Ppolyobj_t(LPi.address));
        ipolymove: R_RestoreInterpolationPolyMove(Ppolyobj_t(LPi.address));
      end;
      inc(LPi);
    end;
  end;

  for LJ := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
  begin
    LPisector := @isectors[LJ];
    for LI := 0 to LPisector.numsectors - 1 do
    begin
      LSec := LPisector.sectors[LI];
      if LSec.intrplcnt > 1 then
        R_RestoreInterpolationSector(LSec);
    end;
  end;

  for LI := 0 to numismobjs - 1 do
  begin
    LMo := imobjs[LI];
    if LMo.intrplcnt > 1 then
      R_RestoreInterpolationMobj(LMo);
  end;
end;

//==============================================================================
//
// R_RestoreInterpolationPolys
//
//==============================================================================
class procedure TRendererInterpolation.R_RestoreInterpolationPolys;
var
  LI: integer;
  LPi: Piitem_t;
begin
  if not TRendererInterpolation.interpolatepolyobjs then
    exit;

  LPi := @TRendererInterpolationLocal.istructs[IDS_POLYS].items[0];
  for LI := 0 to TRendererInterpolationLocal.istructs[IDS_POLYS].numitems - 1 do
  begin
    case LPi._type of
      ipolyrotate: TRendererInterpolationLocal.R_RestoreInterpolationPolyRotate(Ppolyobj_t(LPi.address));
      ipolymove: TRendererInterpolationLocal.R_RestoreInterpolationPolyMove(Ppolyobj_t(LPi.address));
    end;
    inc(LPi);
  end;
end;

//==============================================================================
//
// R_TotalInterpolationItems
//
//==============================================================================
class function TRendererInterpolationLocal.R_TotalInterpolationItems: integer;
var
  LI: integer;
begin
  result := numismobjs;
  for LI := 0 to NUMISTRUCTS - 1 do
    result := result + istructs[LI].numitems;
  for LI := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
    result := result + isectors[LI].numsectors;
end;

//==============================================================================
//
// R_RestoreInterpolationData
//
//==============================================================================
class procedure TRendererInterpolation.R_RestoreInterpolationData;
var
  LR1, LR2, LR3, LR4: mt_range_t;
  LCpus: integer;
begin
  LCpus := TSystemRoutines.I_GetNumCPUs;
  if TSystemRoutines.usemultithread and (LCpus >= 4) and (TRendererInterpolationLocal.R_TotalInterpolationItems > 1024) then
  begin
    if LCpus = 4 then
    begin
      LR1.start := IDS_SECTOR1;
      LR1.finish := IDS_SECTOR2;
      LR2.start := IDS_SECTOR3;
      LR2.finish := IDS_SECTOR4;
      TWorkerRoutines.MT_Execute4(
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr1, nil,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR1,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR2,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr3, nil
      );
    end
    else
    begin
      LR1.start := IDS_SECTOR1;
      LR1.finish := IDS_SECTOR1;
      LR2.start := IDS_SECTOR2;
      LR2.finish := IDS_SECTOR2;
      LR3.start := IDS_SECTOR3;
      LR3.finish := IDS_SECTOR3;
      LR4.start := IDS_SECTOR4;
      LR4.finish := IDS_SECTOR4;
      TWorkerRoutines.MT_Execute6(
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr1, nil,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR1,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR2,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR3,
        @TRendererInterpolationLocal.R_RestoreInterpolationData_thr2, @LR4,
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
class function TRendererInterpolationLocal.R_DoInterpolate_thr1(AP: pointer): integer; stdcall;
var
  LI, LJ: integer;
  LIstruct: Pistruct_t;
  LPi: Piitem_t;
begin
  for LJ := 0 to NUMISTRUCTS - 1 do
  begin
    LIstruct := @istructs[LJ];
    LPi := @LIstruct.items[0];
    for LI := 0 to LIstruct.numitems - 1 do
    begin
      if LPi.address = LPi.lastaddress then
      begin
        case LPi._type of
          iinteger: R_InterpolationCalcI(LPi);
          iinteger2: R_InterpolationCalcI2(LPi);
          ismallint: R_InterpolationCalcSI(LPi);
          ibyte: PByte(LPi.address)^ := R_InterpolationCalcB(LPi.bprev, LPi.bnext);
          iangle: PAngle_t(LPi.address)^ := R_InterpolationCalcA(LPi.aprev, LPi.anext);
          ifloat: R_InterpolationCalcF(LPi);
          ipolyrotate: R_InterpolationCalcPolyRotation(LPi);
          ipolymove: R_InterpolationCalcPolyMove(LPi);
        end;
      end;
      inc(LPi);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_DoInterpolate_thr2
//
//==============================================================================
class function TRendererInterpolationLocal.R_DoInterpolate_thr2(AP: pointer): integer; stdcall;
var
  LI, LJ: integer;
  LSec: Psector_t;
  LPisector: Psectorinterpolatearray_t;
  LR: mt_range_p;
begin
  LR := mt_range_p(AP);
  for LJ := LR.start to LR.finish do
  begin
    LPisector := @isectors[LJ];
    for LI := 0 to LPisector.numsectors - 1 do
    begin
      LSec := LPisector.sectors[LI];
      if LSec.intrplcnt > 1 then
        R_InterpolationCalcSector(LSec);
    end;
  end;
  result := 0;
end;

//==============================================================================
//
// R_DoInterpolate_thr3
//
//==============================================================================
class function TRendererInterpolationLocal.R_DoInterpolate_thr3(AP: pointer): integer; stdcall;
var
  LI: integer;
  LMo: Pmobj_t;
begin
  for LI := 0 to numismobjs - 1 do
  begin
    LMo := imobjs[LI];
    if LMo.intrplcnt > 1 then
      R_InterpolationCalcMobj(LMo);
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
  LI, LJ: integer;
  LIstruct: Pistruct_t;
  LPi: Piitem_t;
  LFractime: fixed_t;
  LSec: Psector_t;
  LPisector: Psectorinterpolatearray_t;
  LMo: Pmobj_t;
  LR1, LR2, LR3, LR4: mt_range_t;
  LCpus: integer;
begin
  if TRendererInterpolationLocal.skipinterpolationticks >= 0 then
  begin
    result := false;
    exit;
  end;

  LFractime := TSystemRoutines.I_GetFracTime;
  ticfrac := LFractime - interpolationstarttime;
  if TRendererInterpolation.interpolateprecise then
    ticfrac := ticfrac + TRendererInterpolationLocal.frametime;
  TRendererInterpolationLocal.frametime := LFractime;
{$IFDEF DEBUG}
  I_Warning('R_Interpolate(): fractime = %5.3f, gametic = %d'#13#10, [LFractime / FRACUNIT, TGameSession.GameTic]);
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

    LCpus := TSystemRoutines.I_GetNumCPUs;
    if TSystemRoutines.usemultithread and (LCpus >= 4) and (TRendererInterpolationLocal.R_TotalInterpolationItems > 1024) then
    begin
      if LCpus = 4 then
      begin
        LR1.start := IDS_SECTOR1;
        LR1.finish := IDS_SECTOR2;
        LR2.start := IDS_SECTOR3;
        LR2.finish := IDS_SECTOR4;
        TWorkerRoutines.MT_Execute4(
          @TRendererInterpolationLocal.R_DoInterpolate_thr1, nil,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR1,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR2,
          @TRendererInterpolationLocal.R_DoInterpolate_thr3, nil
        );
      end
      else
      begin
        LR1.start := IDS_SECTOR1;
        LR1.finish := IDS_SECTOR1;
        LR2.start := IDS_SECTOR2;
        LR2.finish := IDS_SECTOR2;
        LR3.start := IDS_SECTOR3;
        LR3.finish := IDS_SECTOR3;
        LR4.start := IDS_SECTOR4;
        LR4.finish := IDS_SECTOR4;
        TWorkerRoutines.MT_Execute6(
          @TRendererInterpolationLocal.R_DoInterpolate_thr1, nil,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR1,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR2,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR3,
          @TRendererInterpolationLocal.R_DoInterpolate_thr2, @LR4,
          @TRendererInterpolationLocal.R_DoInterpolate_thr3, nil
        );
      end;
    end
    else
    begin
      for LJ := 0 to NUMISTRUCTS - 1 do
      begin
        LIstruct := @TRendererInterpolationLocal.istructs[LJ];
        LPi := @LIstruct.items[0];
        for LI := 0 to LIstruct.numitems - 1 do
        begin
          if LPi.address = LPi.lastaddress then
          begin
            case LPi._type of
              iinteger: TRendererInterpolationLocal.R_InterpolationCalcI(LPi);
              iinteger2: TRendererInterpolationLocal.R_InterpolationCalcI2(LPi);
              ismallint: TRendererInterpolationLocal.R_InterpolationCalcSI(LPi);
              ibyte: PByte(LPi.address)^ := TRendererInterpolationLocal.R_InterpolationCalcB(LPi.bprev, LPi.bnext);
              iangle: PAngle_t(LPi.address)^ := TRendererInterpolationLocal.R_InterpolationCalcA(LPi.aprev, LPi.anext);
              ifloat: TRendererInterpolationLocal.R_InterpolationCalcF(LPi);
              ipolyrotate: TRendererInterpolationLocal.R_InterpolationCalcPolyRotation(LPi);
            end;
          end;
          inc(LPi);
        end;
      end;
      for LJ := 0 to NUM_SECTOR_INTERPOLATE_GROUPS - 1 do
      begin
        LPisector := @TRendererInterpolationLocal.isectors[LJ];
        for LI := 0 to LPisector.numsectors - 1 do
        begin
          LSec := LPisector.sectors[LI];
          if LSec.intrplcnt > 1 then
            TRendererInterpolationLocal.R_InterpolationCalcSector(LSec);
        end;
      end;
      for LI := 0 to TRendererInterpolationLocal.numismobjs - 1 do
      begin
        LMo := TRendererInterpolationLocal.imobjs[LI];
        if LMo.intrplcnt > 1 then
          TRendererInterpolationLocal.R_InterpolationCalcMobj(LMo);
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
class procedure TRendererInterpolation.R_SetInterpolateSkipTicks(const ATicks: integer);
begin
  TRendererInterpolationLocal.skipinterpolationticks := ATicks;
  TRendererInterpolationLocal.frametime := 0;
end;

end.
