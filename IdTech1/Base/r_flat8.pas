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
//  Multithreading flat rendering - 8 bit color
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_flat8;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_flatinfo;

type
  flatrenderinfo8_t = record // stile-ok: S06 nome storico
    ds_source: PByteArray;
    ds_colormap: PByteArray;
    ds_y, ds_x1, ds_x2: integer;
    ds_xfrac: fixed_t;
    ds_yfrac: fixed_t;
    ds_xstep: fixed_t;
    ds_ystep: fixed_t;
    ds_ripple: PIntegerArray;
    ds_scale: dsscale_t;
    ds_size: integer;
    func: PPointerParmProcedure;
  end;
  Pflatrenderinfo8_t = ^flatrenderinfo8_t;

  flatrenderinfo8_tArray = array[0..$FFF] of flatrenderinfo8_t;
  Pflatrenderinfo8_tArray = ^flatrenderinfo8_tArray;

//==============================================================================
//
// R_DrawSpanLowMT
//
//==============================================================================

//==============================================================================
//
// R_DrawSpanMediumMT
//
//==============================================================================

//==============================================================================
//
// R_DrawSpanMedium_RippleMT
//
//==============================================================================

type
  /// <summary>
  ///   The drawing routines of this unit as static methods with the text and the names of the old procedures. They
  ///   stay in the unit of the registers they read: a routine in another unit is compiled worse (Tools\Verifica\247)
  /// </summary>
  TRendererFlat8Drawers = class sealed // stile-ok: S05 i record storici della cache stanno accanto ai disegnatori che li leggono
  public
    /// <summary>
    ///   Draws one floor or ceiling span in the 8 bit screen at low resolution, for the worker threads of the span
    ///   cache. AFi points to a flatrenderinfo8_t record (source flat, colormap, row, x range, fractions, steps, flat
    ///   size and scale), so it does not read the global span registers. In blocky mode it steps the flat coordinates
    ///   in larger jumps and repeats pixels.
    /// </summary>
    class procedure R_DrawSpanLowMT(const AFi: pointer); static;
    /// <summary>
    ///   Draws one floor or ceiling span in the 8 bit screen at medium resolution for the worker threads of the span
    ///   cache. The parameters come from the flatrenderinfo8_t record pointed to by AFi; it copies the registers
    ///   locally and runs the shared span loop from the include file without the ripple effect.
    /// </summary>
    class procedure R_DrawSpanMediumMT(const AFi: pointer); static;
    /// <summary>
    ///   Same as R_DrawSpanMediumMT but also applies the ripple (water) distortion table ds_ripple stored in the
    ///   flatrenderinfo8_t record pointed to by AFi when reading the flat.
    /// </summary>
    class procedure R_DrawSpanMedium_RippleMT(const AFi: pointer); static;
  end;

type
  Pflatthreadparams8_t = ^flatthreadparams8_t;
  flatthreadparams8_t = record // stile-ok: S06 nome storico
    start, stop: integer;
    next: Pflatthreadparams8_t;
  end;

type
  /// <summary>
  ///   The cache of the 8 bit spans and its worker threads as static methods (issue #266)
  /// </summary>
  TRendererFlats8 = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      force_numflatrenderingthreads_8bit: integer = 0;
  strict private
    class procedure R_GrowFlatsCache8; static;
    class function _flat_thread_worker8(AParms: Pflatthreadparams8_t): integer; stdcall; static;
    class function _flat3D_thread_worker8(AParms: Pflatthreadparams8_t): integer; stdcall; static;
    class function R_FlatRowsWorker8(AParms: Pointer): integer; stdcall; static;
  public
    //==============================================================================
    //
    // R_StoreFlatSpan8
    //
    //==============================================================================
    /// <summary>Adds the current 8 bit span to the flat cache.</summary>
    class procedure R_StoreFlatSpan8; static;
    //==============================================================================
    //
    // R_InitFlatsCache8
    //
    //==============================================================================
    /// <summary>Empties the 8 bit flat cache.</summary>
    class procedure R_InitFlatsCache8; static;
    //==============================================================================
    //
    // R_ShutDownFlatsCache8
    //
    //==============================================================================
    /// <summary>Frees the 8 bit flat cache.</summary>
    class procedure R_ShutDownFlatsCache8; static;
    //==============================================================================
    //
    // R_RenderMultiThreadFlats8
    //
    //==============================================================================
    /// <summary>Draws the cached 8 bit spans with the worker threads.</summary>
    class procedure R_RenderMultiThreadFlats8; static;
    //==============================================================================
    //
    // R_RenderMultiThreadFFloors8
    //
    //==============================================================================
    /// <summary>Draws the cached 8 bit spans of the 3D floors with the worker threads.</summary>
    class procedure R_RenderMultiThreadFFloors8; static;
    //==============================================================================
    //
    // R_RenderRowsParallelFlats8
    //
    //==============================================================================
    /// <summary>
    ///   Draws the cached 8 bit spans with AThreadCount threads of MT_Iterate and empties the cache (issue #269):
    ///   a thread draws the spans of the rows y mod AThreadCount = its index, in the order of the cache, so a
    ///   pixel that two planes share gets them in the order R_DrawPlanes stored them, as in the single thread frame
    /// </summary>
    class procedure R_RenderRowsParallelFlats8(const AThreadCount: integer); static;
  end;

implementation

uses
  i_system,
  i_threads,
  mt_utils,
  DelphiDoom.Threading.Types,
  r_draw,
  r_main,
  r_span,
  r_ripple;

const
  MAXFLATRENDERINGTHREADS8 = 16;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererFlats8Data = class sealed
  public
    class var
      flatcache8: Pflatrenderinfo8_tArray;
      flatcachesize8: integer;
      flatcacherealsize8: integer;
      R: array[0..MAXFLATRENDERINGTHREADS8 - 1] of flatthreadparams8_t; // JVAL: 20220320 - Made global
  end;

//==============================================================================
//
// R_GrowFlatsCache8
//
//==============================================================================
class procedure TRendererFlats8.R_GrowFlatsCache8;
begin
  if TRendererFlats8Data.flatcachesize8 >= TRendererFlats8Data.flatcacherealsize8 then
  begin
    TDelphiRoutines.realloc(Pointer(TRendererFlats8Data.flatcache8), TRendererFlats8Data.flatcacherealsize8 * SizeOf(flatrenderinfo8_t), (64 + TRendererFlats8Data.flatcacherealsize8) * SizeOf(flatrenderinfo8_t));
    TRendererFlats8Data.flatcacherealsize8 := TRendererFlats8Data.flatcacherealsize8 + 64;
  end;
end;

//==============================================================================
//
// R_StoreFlatSpan8
//
//==============================================================================
class procedure TRendererFlats8.R_StoreFlatSpan8;
var
  LFlat: Pflatrenderinfo8_t;
begin
  if TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 < 0 then
    exit;

  R_GrowFlatsCache8;
  LFlat := @TRendererFlats8Data.flatcache8[TRendererFlats8Data.flatcachesize8];
  LFlat.ds_source := TRendererSpanDrawers.ds_source;
  LFlat.ds_colormap := TRendererSpanDrawers.ds_colormap;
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
  LFlat.func := TRendererMain.spanfuncMT;
  inc(TRendererFlats8Data.flatcachesize8);
end;

//==============================================================================
//
// R_InitFlatsCache8
//
//==============================================================================
class procedure TRendererFlats8.R_InitFlatsCache8;
begin
  TRendererFlats8Data.flatcache8 := nil;
  TRendererFlats8Data.flatcachesize8 := 0;
  TRendererFlats8Data.flatcacherealsize8 := 0;
end;

//==============================================================================
//
// R_ShutDownFlatsCache8
//
//==============================================================================
class procedure TRendererFlats8.R_ShutDownFlatsCache8;
begin
  if TRendererFlats8Data.flatcacherealsize8 <> 0 then
  begin
    TDelphiRoutines.memfree(pointer(TRendererFlats8Data.flatcache8), TRendererFlats8Data.flatcacherealsize8 * SizeOf(flatrenderinfo8_t));
    TRendererFlats8Data.flatcacherealsize8 := 0;
  end;
end;

//==============================================================================
//
// _flat_thread_worker8
//
//==============================================================================
class function TRendererFlats8._flat_thread_worker8(AParms: Pflatthreadparams8_t): integer; stdcall;
var
  LItem: Pflatrenderinfo8_t;
  LStart, LStop, LPart: integer;
  LI: integer;
begin
  while AParms.start <= AParms.stop do
  begin
    LItem := @TRendererFlats8Data.flatcache8[AParms.start];
    LItem.func(LItem);
    TThreadRoutines.ThreadInc(AParms.start);
  end;

  // No further operations in main thread
  if AParms = @TRendererFlats8Data.R[0] then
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
        LItem := @TRendererFlats8Data.flatcache8[LI];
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
// R_RenderMultiThreadFlats8
//
//==============================================================================
class procedure TRendererFlats8.R_RenderMultiThreadFlats8;
var
  LStep: float;
  LNumthreads: integer;
  LI: integer;
begin
  if TRendererFlats8Data.flatcachesize8 = 0 then
    exit;

  if force_numflatrenderingthreads_8bit > 0 then
  begin
    LNumthreads := force_numflatrenderingthreads_8bit;
    if LNumthreads < 2 then
    begin
      LNumthreads := 2;
      force_numflatrenderingthreads_8bit := 2;
    end
    else if LNumthreads > MAXFLATRENDERINGTHREADS8 then
    begin
      LNumthreads := MAXFLATRENDERINGTHREADS8;
      force_numflatrenderingthreads_8bit := MAXFLATRENDERINGTHREADS8;
    end;
  end
  else
  begin
    LNumthreads := TSystemRoutines.I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS8 then
      LNumthreads := MAXFLATRENDERINGTHREADS8;
  end;

  if TRendererFlats8Data.flatcachesize8 < LNumthreads then
  begin
    TRendererFlats8Data.R[0].start := 0;
    TRendererFlats8Data.R[0].stop := TRendererFlats8Data.flatcachesize8 - 1;
    TRendererFlats8Data.R[0].next := @TRendererFlats8Data.R[0];
    _flat_thread_worker8(@TRendererFlats8Data.R[0]);
    TRendererFlats8Data.flatcachesize8 := 0;
    exit;
  end;

  LStep := TRendererFlats8Data.flatcachesize8 / LNumthreads;
  TRendererFlats8Data.R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    TRendererFlats8Data.R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    TRendererFlats8Data.R[LI].stop := TRendererFlats8Data.R[LI + 1].start - 1;
  TRendererFlats8Data.R[LNumthreads - 1].stop := TRendererFlats8Data.flatcachesize8 - 1;

  for LI := 0 to LNumthreads - 2 do
    TRendererFlats8Data.R[LI].next := @TRendererFlats8Data.R[LI + 1];
  TRendererFlats8Data.R[LNumthreads - 1].next := @TRendererFlats8Data.R[0];

  case LNumthreads of
   2:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1]
    );
   3:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2]
    );
   4:
    TWorkerRoutines.MT_Execute4(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3]
    );
   5:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4]
    );
   6:
    TWorkerRoutines.MT_Execute6(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5]
    );
   7:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6]
    );
   8:
    TWorkerRoutines.MT_Execute8(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7]
    );
   9:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8]
    );
  10:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9]
    );
  11:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10]
    );
  12:
    TWorkerRoutines.MT_Execute12(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat_thread_worker8, @TRendererFlats8Data.R[11]
    );
  13:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat_thread_worker8, @TRendererFlats8Data.R[12]
    );
  14:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat_thread_worker8, @TRendererFlats8Data.R[13]
    );
  15:
    TWorkerRoutines.MT_Execute(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat_thread_worker8, @TRendererFlats8Data.R[13],
      @_flat_thread_worker8, @TRendererFlats8Data.R[14]
    );
  else
    TWorkerRoutines.MT_Execute16(
      @_flat_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat_thread_worker8, @TRendererFlats8Data.R[13],
      @_flat_thread_worker8, @TRendererFlats8Data.R[14],
      @_flat_thread_worker8, @TRendererFlats8Data.R[15]
    );
  end;

  TRendererFlats8Data.flatcachesize8 := 0;
end;

//==============================================================================
//
// _flat3D_thread_worker8
//
//==============================================================================
class function TRendererFlats8._flat3D_thread_worker8(AParms: Pflatthreadparams8_t): integer; stdcall;
var
  LItem1, LItem2: Pflatrenderinfo8_t;
  LStart, LFinish: integer;
begin
  LItem1 := @TRendererFlats8Data.flatcache8[0];
  LItem2 := @TRendererFlats8Data.flatcache8[TRendererFlats8Data.flatcachesize8 - 1];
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
// R_RenderMultiThreadFFloors8
//
//==============================================================================
class procedure TRendererFlats8.R_RenderMultiThreadFFloors8;
var
  LStep: float;
  LNumthreads: integer;
  LI: integer;
begin
  if TRendererFlats8Data.flatcachesize8 = 0 then
    exit;

  if force_numflatrenderingthreads_8bit > 0 then
  begin
    LNumthreads := force_numflatrenderingthreads_8bit;
    if LNumthreads < 2 then
    begin
      LNumthreads := 2;
      force_numflatrenderingthreads_8bit := 2;
    end
    else if LNumthreads > MAXFLATRENDERINGTHREADS8 then
    begin
      LNumthreads := MAXFLATRENDERINGTHREADS8;
      force_numflatrenderingthreads_8bit := MAXFLATRENDERINGTHREADS8;
    end;
  end
  else
  begin
    LNumthreads := TSystemRoutines.I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS8 then
      LNumthreads := MAXFLATRENDERINGTHREADS8;
  end;

  if TRendererDraw.viewheight < LNumthreads then
  begin
    TRendererFlats8Data.R[0].start := 0;
    TRendererFlats8Data.R[0].stop := TRendererDraw.viewheight - 1;
    TRendererFlats8Data.R[0].next := @TRendererFlats8Data.R[0];
    _flat3D_thread_worker8(@TRendererFlats8Data.R[0]);
    TRendererFlats8Data.flatcachesize8 := 0;
    exit;
  end;

  LStep := TRendererDraw.viewheight / LNumthreads;
  TRendererFlats8Data.R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    TRendererFlats8Data.R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    TRendererFlats8Data.R[LI].stop := TRendererFlats8Data.R[LI + 1].start - 1;
  TRendererFlats8Data.R[LNumthreads - 1].stop := TRendererDraw.viewheight - 1;

  for LI := 0 to LNumthreads - 2 do
    TRendererFlats8Data.R[LI].next := @TRendererFlats8Data.R[LI + 1];
  TRendererFlats8Data.R[LNumthreads - 1].next := @TRendererFlats8Data.R[0];

  case LNumthreads of
   2:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1]
    );
   3:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2]
    );
   4:
    TWorkerRoutines.MT_Execute4(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3]
    );
   5:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4]
    );
   6:
    TWorkerRoutines.MT_Execute6(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5]
    );
   7:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6]
    );
   8:
    TWorkerRoutines.MT_Execute8(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7]
    );
   9:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8]
    );
  10:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9]
    );
  11:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10]
    );
  12:
    TWorkerRoutines.MT_Execute12(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[11]
    );
  13:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[12]
    );
  14:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[13]
    );
  15:
    TWorkerRoutines.MT_Execute(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[13],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[14]
    );
  else
    TWorkerRoutines.MT_Execute16(
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[0],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[1],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[2],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[3],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[4],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[5],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[6],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[7],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[8],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[9],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[10],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[11],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[12],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[13],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[14],
      @_flat3D_thread_worker8, @TRendererFlats8Data.R[15]
    );
  end;

  TRendererFlats8Data.flatcachesize8 := 0;
end;

//==============================================================================
// R_DrawSpanLowMT
//
// Draws the actual span (Low resolution).
//
//==============================================================================
class procedure TRendererFlat8Drawers.R_DrawSpanLowMT(const AFi: pointer);
var
  LDs_source: PByteArray;
  LDs_colormap: PByteArray;
  LDs_y, LDs_x1, LDs_x2: integer;
  LDs_xfrac: fixed_t;
  LDs_yfrac: fixed_t;
  LDs_xstep: fixed_t;
  LDs_ystep: fixed_t;
  LDs_scale: dsscale_t;
  LDs_size: integer;
  LXfrac: fixed_t;
  LYfrac: fixed_t;
  LDest: PByte;
  LBdest: byte;
  LDs_xstep2: fixed_t;
  LDs_ystep2: fixed_t;
  LCount: integer;
  LI: integer;
  LSpot: integer;
  LShift, LAnd1, LAnd2: integer;
  LRpl: PIntegerArray;
  LRpl_shift, LRpl_factor: Integer;
begin
  LDs_source := Pflatrenderinfo8_t(AFi).ds_source;
  LDs_colormap := Pflatrenderinfo8_t(AFi).ds_colormap;
  LDs_y := Pflatrenderinfo8_t(AFi).ds_y;
  LDs_x1 := Pflatrenderinfo8_t(AFi).ds_x1;
  LDs_x2 := Pflatrenderinfo8_t(AFi).ds_x2;
  LDs_xfrac := Pflatrenderinfo8_t(AFi).ds_xfrac;
  LDs_yfrac := Pflatrenderinfo8_t(AFi).ds_yfrac;
  LDs_xstep := Pflatrenderinfo8_t(AFi).ds_xstep;
  LDs_ystep := Pflatrenderinfo8_t(AFi).ds_ystep;
  LDs_scale := Pflatrenderinfo8_t(AFi).ds_scale;
  LDs_size := Pflatrenderinfo8_t(AFi).ds_size;

  LDest := @((TRendererDraw.ylookup[LDs_y]^)[TRendererDraw.columnofs[LDs_x1]]);

  case LDs_size of
  FS64x64:
    begin
      if LDs_scale = ds512x512 then
      begin
        LShift := 7;
        LAnd1 := 261632;
        LAnd2 := 511;
        LXfrac := LDs_xfrac * 8;
        LYfrac := LDs_yfrac * 8;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := LDs_xstep * 24;
        LDs_ystep2 := LDs_ystep * 24;
      end
      else if LDs_scale = ds256x256 then
      begin
        LShift := 8;
        LAnd1 := 65280;
        LAnd2 := 255;
        LXfrac := LDs_xfrac * 4;
        LYfrac := LDs_yfrac * 4;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := LDs_xstep * 12;
        LDs_ystep2 := LDs_ystep * 12;
      end
      else if LDs_scale = ds128x128 then
      begin
        LShift := 9;
        LAnd1 := 16256;
        LAnd2 := 127;
        LXfrac := LDs_xfrac * 2;
        LYfrac := LDs_yfrac * 2;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := LDs_xstep * 6;
        LDs_ystep2 := LDs_ystep * 6;
      end
      else
      begin
        LShift := 10;
        LAnd1 := 4032;
        LAnd2 := 63;
        LXfrac := LDs_xfrac;
        LYfrac := LDs_yfrac;
        // Blocky mode, multiply by 3 (!!).
        LDs_xstep2 := LDs_xstep * 3;
        LDs_ystep2 := LDs_ystep * 3;
      end;
    end;
  FS128x128:
    begin
      LShift := 9;
      LAnd1 := 16256;
      LAnd2 := 127;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  FS256x256:
    begin
      LShift := 8;
      LAnd1 := 65280;
      LAnd2 := 255;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  FS512x512:
    begin
      LShift := 7;
      LAnd1 := 261632;
      LAnd2 := 511;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  FS1024x1024:
    begin
      LShift := 6;
      LAnd1 := 1047552;
      LAnd2 := 1023;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  FS2048x2048:
    begin
      LShift := 5;
      LAnd1 := 4192256;
      LAnd2 := 2047;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  else
    begin
      LShift := 4;
      LAnd1 := 16773120;
      LAnd2 := 4095;
      LXfrac := LDs_xfrac;
      LYfrac := LDs_yfrac;
      // Blocky mode, multiply by 3 (!!).
      LDs_xstep2 := LDs_xstep * 3;
      LDs_ystep2 := LDs_ystep * 3;
    end;
  end;

  if Assigned(TRendererRipple.ds_ripple) then
  begin
    LRpl := TRendererRipple.ds_ripple;

    case LDs_size of
    FS64x64:
      begin
        if LDs_scale = ds512x512 then
        begin
          LRpl_shift := 19;
          LRpl_factor := 8;
        end
        else if LDs_scale = ds256x256 then
        begin
          LRpl_shift := 18;
          LRpl_factor := 4;
        end
        else if LDs_scale = ds128x128 then
        begin
          LRpl_shift := 17;
          LRpl_factor := 2;
        end
        else
        begin
          LRpl_shift := 16;
          LRpl_factor := 1;
        end;
      end;
    else
      begin
        LRpl_shift := 16;
        LRpl_factor := 1;
      end;
    end;

    LCount := (LDs_x2 - LDs_x1) div 3;
    if LCount < 0 then
      exit;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac + LRpl_factor * LRpl[(Cardinal(LXfrac) shr LRpl_shift) and 127]) shr LShift) and (LAnd1) or
              (Cardinal(LXfrac + LRpl_factor * LRpl[(Cardinal(LYfrac) shr LRpl_shift) and 127]) shr FRACBITS) and LAnd2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LBdest := LDs_colormap[LDs_source[LSpot]];
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep2;
      LYfrac := LYfrac + LDs_ystep2;
    end;

    LCount := (LDs_x2 - LDs_x1) mod 3;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr LShift) and (LAnd1) or (Cardinal(LXfrac) shr FRACBITS) and LAnd2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LDest^ := LDs_colormap[LDs_source[LSpot]];
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep;
      LYfrac := LYfrac + LDs_ystep;
    end;

  end
  else
  begin
    LCount := (LDs_x2 - LDs_x1) div 3;
    if LCount < 0 then
      exit;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr LShift) and (LAnd1) or (Cardinal(LXfrac) shr FRACBITS) and LAnd2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LBdest := LDs_colormap[LDs_source[LSpot]];
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);
      LDest^ := LBdest;
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep2;
      LYfrac := LYfrac + LDs_ystep2;
    end;

    LCount := (LDs_x2 - LDs_x1) mod 3;

    for LI := 0 to LCount do
    begin
      LSpot := (Cardinal(LYfrac) shr LShift) and (LAnd1) or (Cardinal(LXfrac) shr FRACBITS) and LAnd2;
      // Lowres/blocky mode does it twice,
      //  while scale is adjusted appropriately.
      LDest^ := LDs_colormap[LDs_source[LSpot]];
      inc(LDest);

      LXfrac := LXfrac + LDs_xstep;
      LYfrac := LYfrac + LDs_ystep;
    end;
  end;
end;

//==============================================================================
// R_DrawSpanMediumMT
//
// Draws the actual span (Medium resolution).
//
//==============================================================================
class procedure TRendererFlat8Drawers.R_DrawSpanMediumMT(const AFi: pointer);
var
  ds_source: PByteArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_colormap: PByteArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_y, ds_x1, ds_x2: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_scale: dsscale_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_size: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  dest: PByte; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  count: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  i: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  spot: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
begin
  ds_source := Pflatrenderinfo8_t(AFi).ds_source;
  ds_colormap := Pflatrenderinfo8_t(AFi).ds_colormap;
  ds_y := Pflatrenderinfo8_t(AFi).ds_y;
  ds_x1 := Pflatrenderinfo8_t(AFi).ds_x1;
  ds_x2 := Pflatrenderinfo8_t(AFi).ds_x2;
  ds_xfrac := Pflatrenderinfo8_t(AFi).ds_xfrac;
  ds_yfrac := Pflatrenderinfo8_t(AFi).ds_yfrac;
  ds_xstep := Pflatrenderinfo8_t(AFi).ds_xstep;
  ds_ystep := Pflatrenderinfo8_t(AFi).ds_ystep;
  ds_scale := Pflatrenderinfo8_t(AFi).ds_scale;
  ds_size := Pflatrenderinfo8_t(AFi).ds_size;

  dest := @((TRendererDraw.ylookup[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  // We do not check for zero spans here?
  count := ds_x2 - ds_x1;
  {$UNDEF RIPPLE}
  {$I R_DrawSpanMedium.inc}
end;

//==============================================================================
//
// R_DrawSpanMedium_RippleMT
//
//==============================================================================
class procedure TRendererFlat8Drawers.R_DrawSpanMedium_RippleMT(const AFi: pointer);
var
  ds_source: PByteArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_colormap: PByteArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_y, ds_x1, ds_x2: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_scale: dsscale_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ds_size: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  yfrac: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  xstep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  ystep: fixed_t; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  dest: PByte; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  count: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  i: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  spot: integer; // stile-ok: S09 nome letto dal corpo incluso con {$I}
  rpl: PIntegerArray; // stile-ok: S09 nome letto dal corpo incluso con {$I}
begin
  ds_source := Pflatrenderinfo8_t(AFi).ds_source;
  ds_colormap := Pflatrenderinfo8_t(AFi).ds_colormap;
  ds_y := Pflatrenderinfo8_t(AFi).ds_y;
  ds_x1 := Pflatrenderinfo8_t(AFi).ds_x1;
  ds_x2 := Pflatrenderinfo8_t(AFi).ds_x2;
  ds_xfrac := Pflatrenderinfo8_t(AFi).ds_xfrac;
  ds_yfrac := Pflatrenderinfo8_t(AFi).ds_yfrac;
  ds_xstep := Pflatrenderinfo8_t(AFi).ds_xstep;
  ds_ystep := Pflatrenderinfo8_t(AFi).ds_ystep;
  rpl := Pflatrenderinfo8_t(AFi).ds_ripple;
  ds_scale := Pflatrenderinfo8_t(AFi).ds_scale;
  ds_size := Pflatrenderinfo8_t(AFi).ds_size;

  dest := @((TRendererDraw.ylookup[ds_y]^)[TRendererDraw.columnofs[ds_x1]]);

  // We do not check for zero spans here?
  count := ds_x2 - ds_x1;

  {$DEFINE RIPPLE}
  {$I R_DrawSpanMedium.inc}
end;

//==============================================================================
//
// R_FlatRowsWorker8
//
//==============================================================================
class function TRendererFlats8.R_FlatRowsWorker8(AParms: Pointer): integer; stdcall;
var
  LIterator: PWorkerIterator;
  LItem: Pflatrenderinfo8_t;
  LIndex: integer;
begin
  LIterator := PWorkerIterator(AParms);
  for LIndex := 0 to TRendererFlats8Data.flatcachesize8 - 1 do
  begin
    LItem := @TRendererFlats8Data.flatcache8[LIndex];
    if LItem.ds_y mod LIterator.Count = LIterator.Index then
      LItem.func(LItem);
  end;
  Result := 0;
end;

//==============================================================================
//
// R_RenderRowsParallelFlats8
//
//==============================================================================
class procedure TRendererFlats8.R_RenderRowsParallelFlats8(const AThreadCount: integer);
begin
  if TRendererFlats8Data.flatcachesize8 = 0 then
    exit;
  TWorkerRoutines.MT_Iterate(@R_FlatRowsWorker8, nil, AThreadCount);
  TRendererFlats8Data.flatcachesize8 := 0;
end;
end.
