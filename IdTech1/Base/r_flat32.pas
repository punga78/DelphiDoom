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
// DESCRIPTION:
//  Multithreading flat rendering - 32 bit color
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_flat32;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_flatinfo;

type
  flatrenderinfo32_t = record // stile-ok: S06 nome storico
    ds_source32: PLongWordArray;
    ds_lightlevel: fixed_t;
    ds_y, ds_x1, ds_x2: integer;
    ds_xfrac: fixed_t;
    ds_yfrac: fixed_t;
    ds_xstep: fixed_t;
    ds_ystep: fixed_t;
    ds_ripple: PIntegerArray;
    ds_scale: dsscale_t;
    ds_size: integer;
    ds_fog: boolean;  // JVAL: Mars fog sectors
    func: PPointerParmProcedure;
  end;
  Pflatrenderinfo32_t = ^flatrenderinfo32_t;

  flatrenderinfo32_tArray = array[0..$FFF] of flatrenderinfo32_t;
  Pflatrenderinfo32_tArray = ^flatrenderinfo32_tArray;

//==============================================================================
//
// R_DrawSpanNormalMT
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererFlat32Drawers = class sealed // stile-ok: S05 i record storici della cache stanno accanto ai disegnatori che li leggono
  public
    /// <summary>
    ///   Draws one horizontal span of a flat on the 32 bit screen from a parameter record (AFi, Pflatrenderinfo32_t:
    ///   source, row, x1 and x2, texture fractions and steps, light level, fog), used by the flat worker threads.
    ///   With a light level of 0 or more it uses the precalculated light tables, otherwise the inverse colormap.
    /// </summary>
    class procedure R_DrawSpanNormalMT(const AFi: pointer); static;
  end;

type
  Pflatthreadparams32_t = ^flatthreadparams32_t;
  flatthreadparams32_t = record // stile-ok: S06 nome storico
    start, stop: integer;
    next: Pflatthreadparams32_t;
  end;

type
  /// <summary>
  ///   The cache of the 32 bit spans and its worker threads as static methods (issue #266)
  /// </summary>
  TRendererFlats32 = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      force_numflatrenderingthreads_32bit: integer = 0;
  strict private
    class procedure R_GrowFlatsCache32; static;
    class function _flat_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall; static;
    class function _flat3D_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall; static;
    class function R_FlatRowsWorker32(AParms: Pointer): integer; stdcall; static;
  public
    //==============================================================================
    //
    // R_StoreFlatSpan32
    //
    //==============================================================================
    /// <summary>Adds the current 32 bit span to the flat cache.</summary>
    class procedure R_StoreFlatSpan32; static;
    //==============================================================================
    //
    // R_InitFlatsCache32
    //
    //==============================================================================
    /// <summary>Empties the 32 bit flat cache.</summary>
    class procedure R_InitFlatsCache32; static;
    //==============================================================================
    //
    // R_ShutDownFlatsCache32
    //
    //==============================================================================
    /// <summary>Frees the 32 bit flat cache.</summary>
    class procedure R_ShutDownFlatsCache32; static;
    //==============================================================================
    //
    // R_RenderSingleThreadFlats32
    //
    //==============================================================================
    /// <summary>Draws the cached 32 bit spans on the calling thread.</summary>
    class procedure R_RenderSingleThreadFlats32; static;
    //==============================================================================
    //
    // R_RenderMultiThreadFlats32
    //
    //==============================================================================
    /// <summary>Draws the cached 32 bit spans with the worker threads.</summary>
    class procedure R_RenderMultiThreadFlats32; static;
    //==============================================================================
    //
    // R_RenderMultiThreadFFloors32
    //
    //==============================================================================
    /// <summary>Draws the cached 32 bit spans of the 3D floors with the worker threads.</summary>
    class procedure R_RenderMultiThreadFFloors32; static;
    //==============================================================================
    //
    // R_RenderRowsParallelFlats32
    //
    //==============================================================================
    /// <summary>
    ///   Draws the cached 32 bit spans with AThreadCount threads of MT_Iterate and empties the cache (issue #269):
    ///   a thread draws the spans of the rows y mod AThreadCount = its index, in the order of the cache, so a
    ///   pixel that two planes share gets them in the order R_DrawPlanes stored them, as in the single thread frame
    /// </summary>
    class procedure R_RenderRowsParallelFlats32(const AThreadCount: integer); static;
  end;

implementation

uses
  i_system,
  i_threads,
  mt_utils,
  DelphiDoom.Threading.Types,
  r_draw,
  r_main,
  r_precalc,
  r_ripple,
  r_span,
  r_span32;

const
  MAXFLATRENDERINGTHREADS32 = 16;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererFlats32Data = class sealed
  public
    class var
      flatcache32: Pflatrenderinfo32_tArray;
      flatcachesize32: integer;
      flatcacherealsize32: integer;
      R: array[0..MAXFLATRENDERINGTHREADS32 - 1] of flatthreadparams32_t; // JVAL: 20220320 - Made global
  end;

//==============================================================================
//
// R_GrowFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_GrowFlatsCache32;
begin
  if TRendererFlats32Data.flatcachesize32 >= TRendererFlats32Data.flatcacherealsize32 then
  begin
    TDelphiRoutines.realloc(Pointer(TRendererFlats32Data.flatcache32), TRendererFlats32Data.flatcacherealsize32 * SizeOf(flatrenderinfo32_t), (64 + TRendererFlats32Data.flatcacherealsize32) * SizeOf(flatrenderinfo32_t));
    TRendererFlats32Data.flatcacherealsize32 := TRendererFlats32Data.flatcacherealsize32 + 64;
  end;
end;

//==============================================================================
//
// R_StoreFlatSpan32
//
//==============================================================================
class procedure TRendererFlats32.R_StoreFlatSpan32;
var
  LFlat: Pflatrenderinfo32_t;
begin
  if TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 < 0 then
    exit;

  R_GrowFlatsCache32;
  LFlat := @TRendererFlats32Data.flatcache32[TRendererFlats32Data.flatcachesize32];
  LFlat.ds_source32 := TRendererSpan32Registers.ds_source32;
  LFlat.ds_lightlevel := TRendererSpan32Drawers.ds_lightlevel;
  LFlat.ds_y := TRendererSpanDrawers.ds_y;
  LFlat.ds_x1 := TRendererSpanDrawers.ds_x1;
  LFlat.ds_x2 := TRendererSpanDrawers.ds_x2;
  LFlat.ds_xfrac := TRendererSpanRegisters.ds_xfrac;
  LFlat.ds_yfrac := TRendererSpanRegisters.ds_yfrac;
  LFlat.ds_xstep := TRendererSpanRegisters.ds_xstep;
  LFlat.ds_ystep := TRendererSpanRegisters.ds_ystep;
  LFlat.ds_ripple := TRendererRipple.ds_ripple;
  LFlat.ds_scale := TRendererFlatInfo.ds_scale;
  LFlat.ds_size := TRendererSpanRegisters.ds_size;
  LFlat.ds_fog := TRendererSpan32Drawers.ds_fog;  // JVAL: Mars fog sectors
  LFlat.func := TRendererMain.spanfuncMT;
  inc(TRendererFlats32Data.flatcachesize32);
end;

//==============================================================================
//
// R_InitFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_InitFlatsCache32;
begin
  TRendererFlats32Data.flatcache32 := nil;
  TRendererFlats32Data.flatcachesize32 := 0;
  TRendererFlats32Data.flatcacherealsize32 := 0;
end;

//==============================================================================
//
// R_ShutDownFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_ShutDownFlatsCache32;
begin
  if TRendererFlats32Data.flatcacherealsize32 <> 0 then
  begin
    TDelphiRoutines.memfree(pointer(TRendererFlats32Data.flatcache32), TRendererFlats32Data.flatcacherealsize32 * SizeOf(flatrenderinfo32_t));
    TRendererFlats32Data.flatcacherealsize32 := 0;
  end;
end;

//==============================================================================
//
// R_RenderSingleThreadFlats32
//
//==============================================================================
class procedure TRendererFlats32.R_RenderSingleThreadFlats32;
var
  LItem1, LItem2: Pflatrenderinfo32_t;
begin
  if TRendererFlats32Data.flatcachesize32 = 0 then
    exit;

  LItem1 := @TRendererFlats32Data.flatcache32[0];
  LItem2 := @TRendererFlats32Data.flatcache32[TRendererFlats32Data.flatcachesize32 - 1];
  while NativeInt(LItem1) <= NativeInt(LItem2) do
  begin
    LItem1.func(LItem1);
    inc(LItem1);
  end;
  TRendererFlats32Data.flatcachesize32 := 0;
end;

//==============================================================================
//
// _flat_thread_worker32
//
//==============================================================================
class function TRendererFlats32._flat_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall;
var
  LItem: Pflatrenderinfo32_t;
  LStart, LStop, LPart: integer;
  LI: integer;
begin
  while AParms.start <= AParms.stop do
  begin
    LItem := @TRendererFlats32Data.flatcache32[AParms.start];
    LItem.func(LItem);
    TThreadRoutines.ThreadInc(AParms.start);
  end;

  // No further operations in main thread
  if AParms = @TRendererFlats32Data.R[0] then
  begin
    Result := 0;
    Exit;
  end;

  while true do
  begin
    AParms := AParms.next;
    LStart := AParms.start;
    LStop := AParms.stop;
    LPart := (LStop - LStart) div 2;
    if LPart > 2 then
    begin
      TThreadRoutines.ThreadSet(AParms.stop, AParms.stop - LPart);
      LStart := AParms.stop + 1;
      for LI := LStart to LStop do
      begin
        LItem := @TRendererFlats32Data.flatcache32[LI];
        LItem.func(LItem);
      end;
    end
    else if LPart < 1 then
      Break;
  end;

  result := 0;
end;

//==============================================================================
//
// R_RenderMultiThreadFlats32
//
//==============================================================================
class procedure TRendererFlats32.R_RenderMultiThreadFlats32;
var
  LStep: float;
  LNumthreads: integer;
  LI: integer;
begin
  if TRendererFlats32Data.flatcachesize32 = 0 then
    exit;

  // Honor the 'usemultithread' setting: render all flats in this thread
  if not TSystemRoutines.usemultithread then
  begin
    R_RenderSingleThreadFlats32;
    exit;
  end;

  if force_numflatrenderingthreads_32bit > 0 then
  begin
    LNumthreads := force_numflatrenderingthreads_32bit;
    if LNumthreads < 2 then
    begin
      LNumthreads := 2;
      force_numflatrenderingthreads_32bit := 2;
    end
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
    begin
      LNumthreads := MAXFLATRENDERINGTHREADS32;
      force_numflatrenderingthreads_32bit := MAXFLATRENDERINGTHREADS32;
    end;
  end
  else
  begin
    LNumthreads := TSystemRoutines.I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
      LNumthreads := MAXFLATRENDERINGTHREADS32;
  end;

  if TRendererFlats32Data.flatcachesize32 < LNumthreads then
  begin
    TRendererFlats32Data.R[0].start := 0;
    TRendererFlats32Data.R[0].stop := TRendererFlats32Data.flatcachesize32 - 1;
    TRendererFlats32Data.R[0].next := @TRendererFlats32Data.R[0];
    _flat_thread_worker32(@TRendererFlats32Data.R[0]);
    TRendererFlats32Data.flatcachesize32 := 0;
    exit;
  end;

  LStep := TRendererFlats32Data.flatcachesize32 / LNumthreads;
  TRendererFlats32Data.R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    TRendererFlats32Data.R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    TRendererFlats32Data.R[LI].stop := TRendererFlats32Data.R[LI + 1].start - 1;
  TRendererFlats32Data.R[LNumthreads - 1].stop := TRendererFlats32Data.flatcachesize32 - 1;

  for LI := 0 to LNumthreads - 2 do
    TRendererFlats32Data.R[LI].next := @TRendererFlats32Data.R[LI + 1];
  TRendererFlats32Data.R[LNumthreads - 1].next := @TRendererFlats32Data.R[0];

  case LNumthreads of
   2:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1]
    );
   3:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2]
    );
   4:
    TWorkerRoutines.MT_Execute4(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3]
    );
   5:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4]
    );
   6:
    TWorkerRoutines.MT_Execute6(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5]
    );
   7:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6]
    );
   8:
    TWorkerRoutines.MT_Execute8(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7]
    );
   9:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8]
    );
  10:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9]
    );
  11:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10]
    );
  12:
    TWorkerRoutines.MT_Execute12(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat_thread_worker32, @TRendererFlats32Data.R[11]
    );
  13:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat_thread_worker32, @TRendererFlats32Data.R[12]
    );
  14:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat_thread_worker32, @TRendererFlats32Data.R[13]
    );
  15:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat_thread_worker32, @TRendererFlats32Data.R[13],
      @_flat_thread_worker32, @TRendererFlats32Data.R[14]
    );
  else
    TWorkerRoutines.MT_Execute16(
      @_flat_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat_thread_worker32, @TRendererFlats32Data.R[13],
      @_flat_thread_worker32, @TRendererFlats32Data.R[14],
      @_flat_thread_worker32, @TRendererFlats32Data.R[15]
    );
  end;

  TRendererFlats32Data.flatcachesize32 := 0;
end;

//==============================================================================
//
// _flat3D_thread_worker32
//
//==============================================================================
class function TRendererFlats32._flat3D_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall;
var
  LItem1, LItem2: Pflatrenderinfo32_t;
  LStart, LFinish: integer;
begin
  LItem1 := @TRendererFlats32Data.flatcache32[0];
  LItem2 := @TRendererFlats32Data.flatcache32[TRendererFlats32Data.flatcachesize32 - 1];
  LStart := AParms.start;
  LFinish := AParms.stop;
  while NativeInt(LItem1) <= NativeInt(LItem2) do
  begin
    if LItem1.ds_y >= LStart then
      if LItem1.ds_y <= LFinish then
        LItem1.func(LItem1);
    inc(LItem1);
  end;

  Result := 0;
end;

//==============================================================================
//
// R_RenderMultiThreadFFloors32
//
//==============================================================================
class procedure TRendererFlats32.R_RenderMultiThreadFFloors32;
var
  LStep: float;
  LNumthreads: integer;
  LI: integer;
begin
  if TRendererFlats32Data.flatcachesize32 = 0 then
    exit;

  if force_numflatrenderingthreads_32bit > 0 then
  begin
    LNumthreads := force_numflatrenderingthreads_32bit;
    if LNumthreads < 2 then
    begin
      LNumthreads := 2;
      force_numflatrenderingthreads_32bit := 2;
    end
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
    begin
      LNumthreads := MAXFLATRENDERINGTHREADS32;
      force_numflatrenderingthreads_32bit := MAXFLATRENDERINGTHREADS32;
    end;
  end
  else
  begin
    LNumthreads := TSystemRoutines.I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
      LNumthreads := MAXFLATRENDERINGTHREADS32;
  end;

  if TRendererDraw.viewheight < LNumthreads then
  begin
    TRendererFlats32Data.R[0].start := 0;
    TRendererFlats32Data.R[0].stop := TRendererDraw.viewheight - 1;
    TRendererFlats32Data.R[0].next := @TRendererFlats32Data.R[0];
    _flat3D_thread_worker32(@TRendererFlats32Data.R[0]);
    TRendererFlats32Data.flatcachesize32 := 0;
    exit;
  end;

  LStep := TRendererDraw.viewheight / LNumthreads;
  TRendererFlats32Data.R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    TRendererFlats32Data.R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    TRendererFlats32Data.R[LI].stop := TRendererFlats32Data.R[LI + 1].start - 1;
  TRendererFlats32Data.R[LNumthreads - 1].stop := TRendererDraw.viewheight - 1;

  for LI := 0 to LNumthreads - 2 do
    TRendererFlats32Data.R[LI].next := @TRendererFlats32Data.R[LI + 1];
  TRendererFlats32Data.R[LNumthreads - 1].next := @TRendererFlats32Data.R[0];

  case LNumthreads of
   2:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1]
    );
   3:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2]
    );
   4:
    TWorkerRoutines.MT_Execute4(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3]
    );
   5:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4]
    );
   6:
    TWorkerRoutines.MT_Execute6(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5]
    );
   7:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6]
    );
   8:
    TWorkerRoutines.MT_Execute8(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7]
    );
   9:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8]
    );
  10:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9]
    );
  11:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10]
    );
  12:
    TWorkerRoutines.MT_Execute12(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[11]
    );
  13:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[12]
    );
  14:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[13]
    );
  15:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[13],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[14]
    );
  else
    TWorkerRoutines.MT_Execute16(
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[0],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[1],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[2],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[3],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[4],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[5],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[6],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[7],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[8],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[9],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[10],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[11],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[12],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[13],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[14],
      @_flat3D_thread_worker32, @TRendererFlats32Data.R[15]
    );
  end;

  TRendererFlats32Data.flatcachesize32 := 0;
end;

//==============================================================================
// R_DrawSpanNormalMT
//
// Draws the actual span (Normal resolution).
//
//==============================================================================
class procedure TRendererFlat32Drawers.R_DrawSpanNormalMT(const AFi: pointer);
var
  ds_source32: PLongWordArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_y, ds_x1, ds_x2: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_scale: dsscale_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_size: integer; // JVAL: 20211112 - Fix size bug // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_fog: boolean;  // JVAL: Mars fog sectors // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  destl: PLongWord; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  count: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  i: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  spot: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}

  r1, g1, b1: byte; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  c: Cardinal; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  lfactor: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  bf_r: PIntegerArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  bf_g: PIntegerArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  bf_b: PIntegerArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
begin
  ds_source32 := Pflatrenderinfo32_t(AFi).ds_source32;
  ds_y := Pflatrenderinfo32_t(AFi).ds_y;
  ds_x1 := Pflatrenderinfo32_t(AFi).ds_x1;
  ds_x2 := Pflatrenderinfo32_t(AFi).ds_x2;
  ds_xfrac := Pflatrenderinfo32_t(AFi).ds_xfrac;
  ds_yfrac := Pflatrenderinfo32_t(AFi).ds_yfrac;
  ds_xstep := Pflatrenderinfo32_t(AFi).ds_xstep;
  ds_ystep := Pflatrenderinfo32_t(AFi).ds_ystep;
  ds_scale := Pflatrenderinfo32_t(AFi).ds_scale;
  ds_size := Pflatrenderinfo32_t(AFi).ds_size;
  ds_fog := Pflatrenderinfo32_t(AFi).ds_fog;  // JVAL: Mars fog sectors

  destl := @((TRendererDraw.ylookupl[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  count := ds_x2 - ds_x1;

  lfactor := Pflatrenderinfo32_t(AFi).ds_lightlevel;

  if lfactor >= 0 then // Use hi detail lightlevel
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(lfactor, bf_r, bf_g, bf_b, ds_fog);
    {$UNDEF RIPPLE}
    {$UNDEF INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end
  else // Use inversecolormap
  begin
    {$UNDEF RIPPLE}
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF TRANSPARENTFLAT}
    {$I R_DrawSpanNormal.inc}
  end
end;

//==============================================================================
//
// R_FlatRowsWorker32
//
//==============================================================================
class function TRendererFlats32.R_FlatRowsWorker32(AParms: Pointer): integer; stdcall;
var
  LIterator: PWorkerIterator;
  LItem: Pflatrenderinfo32_t;
  LIndex: integer;
begin
  LIterator := PWorkerIterator(AParms);
  for LIndex := 0 to TRendererFlats32Data.flatcachesize32 - 1 do
  begin
    LItem := @TRendererFlats32Data.flatcache32[LIndex];
    if LItem.ds_y mod LIterator.Count = LIterator.Index then
      LItem.func(LItem);
  end;
  Result := 0;
end;

//==============================================================================
//
// R_RenderRowsParallelFlats32
//
//==============================================================================
class procedure TRendererFlats32.R_RenderRowsParallelFlats32(const AThreadCount: integer);
begin
  if TRendererFlats32Data.flatcachesize32 = 0 then
    exit;
  TWorkerRoutines.MT_Iterate(@R_FlatRowsWorker32, nil, AThreadCount);
  TRendererFlats32Data.flatcachesize32 := 0;
end;
end.
