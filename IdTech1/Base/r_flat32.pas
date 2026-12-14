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

{$I Doom32.inc}

unit r_flat32;

interface

uses
  d_delphi,
  m_fixed,
  r_flatinfo;

type
  flatrenderinfo32_t = record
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

var
  force_numflatrenderingthreads_32bit: integer = 0;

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
  TRendererFlat32Drawers = class sealed
  public
    class procedure R_DrawSpanNormalMT(const fi: pointer); static;
  end;

type
  Pflatthreadparams32_t = ^flatthreadparams32_t;
  flatthreadparams32_t = record
    start, stop: integer;
    next: Pflatthreadparams32_t;
  end;

type
  /// <summary>
  ///   The cache of the 32 bit spans and its worker threads as static methods (issue #266)
  /// </summary>
  TRendererFlats32 = class sealed
  strict private
    class procedure R_GrowFlatsCache32; static;
    class function _flat_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall; static;
    class function _flat3D_thread_worker32(AParms: Pflatthreadparams32_t): integer; stdcall; static;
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
  end;

implementation

uses
  i_system,
  i_threads,
  mt_utils,
  r_draw,
  r_main,
  r_precalc,
  r_ripple,
  r_span,
  r_span32;

var
  flatcache32: Pflatrenderinfo32_tArray;
  flatcachesize32: integer;
  flatcacherealsize32: integer;

//==============================================================================
//
// R_GrowFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_GrowFlatsCache32;
begin
  if flatcachesize32 >= flatcacherealsize32 then
  begin
    realloc(Pointer(flatcache32), flatcacherealsize32 * SizeOf(flatrenderinfo32_t), (64 + flatcacherealsize32) * SizeOf(flatrenderinfo32_t));
    flatcacherealsize32 := flatcacherealsize32 + 64;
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
  if ds_x2 - ds_x1 < 0 then
    exit;

  R_GrowFlatsCache32;
  LFlat := @flatcache32[flatcachesize32];
  LFlat.ds_source32 := ds_source32;
  LFlat.ds_lightlevel := ds_lightlevel;
  LFlat.ds_y := ds_y;
  LFlat.ds_x1 := ds_x1;
  LFlat.ds_x2 := ds_x2;
  LFlat.ds_xfrac := ds_xfrac;
  LFlat.ds_yfrac := ds_yfrac;
  LFlat.ds_xstep := ds_xstep;
  LFlat.ds_ystep := ds_ystep;
  LFlat.ds_ripple := TRendererRipple.ds_ripple;
  LFlat.ds_scale := ds_scale;
  LFlat.ds_size := ds_size;
  LFlat.ds_fog := ds_fog;  // JVAL: Mars fog sectors
  LFlat.func := TRendererMain.spanfuncMT;
  inc(flatcachesize32);
end;

//==============================================================================
//
// R_InitFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_InitFlatsCache32;
begin
  flatcache32 := nil;
  flatcachesize32 := 0;
  flatcacherealsize32 := 0;
end;

//==============================================================================
//
// R_ShutDownFlatsCache32
//
//==============================================================================
class procedure TRendererFlats32.R_ShutDownFlatsCache32;
begin
  if flatcacherealsize32 <> 0 then
  begin
    memfree(pointer(flatcache32), flatcacherealsize32 * SizeOf(flatrenderinfo32_t));
    flatcacherealsize32 := 0;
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
  if flatcachesize32 = 0 then
    exit;

  LItem1 := @flatcache32[0];
  LItem2 := @flatcache32[flatcachesize32 - 1];
  while NativeInt(LItem1) <= NativeInt(LItem2) do
  begin
    LItem1.func(LItem1);
    inc(LItem1);
  end;
  flatcachesize32 := 0;
end;

const
  MAXFLATRENDERINGTHREADS32 = 16;

var
  R: array[0..MAXFLATRENDERINGTHREADS32 - 1] of flatthreadparams32_t; // JVAL: 20220320 - Made global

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
    LItem := @flatcache32[AParms.start];
    LItem.func(LItem);
    TThreadRoutines.ThreadInc(AParms.start);
  end;

  // No further operations in main thread
  if AParms = @R[0] then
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
        LItem := @flatcache32[LI];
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
  if flatcachesize32 = 0 then
    exit;

  // Honor the 'usemultithread' setting: render all flats in this thread
  if not usemultithread then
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
    LNumthreads := I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
      LNumthreads := MAXFLATRENDERINGTHREADS32;
  end;

  if flatcachesize32 < LNumthreads then
  begin
    R[0].start := 0;
    R[0].stop := flatcachesize32 - 1;
    R[0].next := @R[0];
    _flat_thread_worker32(@R[0]);
    flatcachesize32 := 0;
    exit;
  end;

  LStep := flatcachesize32 / LNumthreads;
  R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    R[LI].stop := R[LI + 1].start - 1;
  R[LNumthreads - 1].stop := flatcachesize32 - 1;

  for LI := 0 to LNumthreads - 2 do
    R[LI].next := @R[LI + 1];
  R[LNumthreads - 1].next := @R[0];

  case LNumthreads of
   2:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1]
    );
   3:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2]
    );
   4:
    MT_Execute4(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3]
    );
   5:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4]
    );
   6:
    MT_Execute6(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5]
    );
   7:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6]
    );
   8:
    MT_Execute8(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7]
    );
   9:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8]
    );
  10:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9]
    );
  11:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10]
    );
  12:
    MT_Execute12(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10],
      @_flat_thread_worker32, @R[11]
    );
  13:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10],
      @_flat_thread_worker32, @R[11],
      @_flat_thread_worker32, @R[12]
    );
  14:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10],
      @_flat_thread_worker32, @R[11],
      @_flat_thread_worker32, @R[12],
      @_flat_thread_worker32, @R[13]
    );
  15:
    MT_Execute(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10],
      @_flat_thread_worker32, @R[11],
      @_flat_thread_worker32, @R[12],
      @_flat_thread_worker32, @R[13],
      @_flat_thread_worker32, @R[14]
    );
  else
    MT_Execute16(
      @_flat_thread_worker32, @R[0],
      @_flat_thread_worker32, @R[1],
      @_flat_thread_worker32, @R[2],
      @_flat_thread_worker32, @R[3],
      @_flat_thread_worker32, @R[4],
      @_flat_thread_worker32, @R[5],
      @_flat_thread_worker32, @R[6],
      @_flat_thread_worker32, @R[7],
      @_flat_thread_worker32, @R[8],
      @_flat_thread_worker32, @R[9],
      @_flat_thread_worker32, @R[10],
      @_flat_thread_worker32, @R[11],
      @_flat_thread_worker32, @R[12],
      @_flat_thread_worker32, @R[13],
      @_flat_thread_worker32, @R[14],
      @_flat_thread_worker32, @R[15]
    );
  end;

  flatcachesize32 := 0;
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
  LItem1 := @flatcache32[0];
  LItem2 := @flatcache32[flatcachesize32 - 1];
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
  if flatcachesize32 = 0 then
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
    LNumthreads := I_GetNumCPUs;
    if LNumthreads < 2 then
      LNumthreads := 2
    else if LNumthreads > MAXFLATRENDERINGTHREADS32 then
      LNumthreads := MAXFLATRENDERINGTHREADS32;
  end;

  if viewheight < LNumthreads then
  begin
    R[0].start := 0;
    R[0].stop := viewheight - 1;
    R[0].next := @R[0];
    _flat3D_thread_worker32(@R[0]);
    flatcachesize32 := 0;
    exit;
  end;

  LStep := viewheight / LNumthreads;
  R[0].start := 0;
  for LI := 1 to LNumthreads - 1 do
    R[LI].start := Round(LStep * LI);
  for LI := 0 to LNumthreads - 2 do
    R[LI].stop := R[LI + 1].start - 1;
  R[LNumthreads - 1].stop := viewheight - 1;

  for LI := 0 to LNumthreads - 2 do
    R[LI].next := @R[LI + 1];
  R[LNumthreads - 1].next := @R[0];

  case LNumthreads of
   2:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1]
    );
   3:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2]
    );
   4:
    MT_Execute4(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3]
    );
   5:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4]
    );
   6:
    MT_Execute6(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5]
    );
   7:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6]
    );
   8:
    MT_Execute8(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7]
    );
   9:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8]
    );
  10:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9]
    );
  11:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10]
    );
  12:
    MT_Execute12(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10],
      @_flat3D_thread_worker32, @R[11]
    );
  13:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10],
      @_flat3D_thread_worker32, @R[11],
      @_flat3D_thread_worker32, @R[12]
    );
  14:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10],
      @_flat3D_thread_worker32, @R[11],
      @_flat3D_thread_worker32, @R[12],
      @_flat3D_thread_worker32, @R[13]
    );
  15:
    MT_Execute(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10],
      @_flat3D_thread_worker32, @R[11],
      @_flat3D_thread_worker32, @R[12],
      @_flat3D_thread_worker32, @R[13],
      @_flat3D_thread_worker32, @R[14]
    );
  else
    MT_Execute16(
      @_flat3D_thread_worker32, @R[0],
      @_flat3D_thread_worker32, @R[1],
      @_flat3D_thread_worker32, @R[2],
      @_flat3D_thread_worker32, @R[3],
      @_flat3D_thread_worker32, @R[4],
      @_flat3D_thread_worker32, @R[5],
      @_flat3D_thread_worker32, @R[6],
      @_flat3D_thread_worker32, @R[7],
      @_flat3D_thread_worker32, @R[8],
      @_flat3D_thread_worker32, @R[9],
      @_flat3D_thread_worker32, @R[10],
      @_flat3D_thread_worker32, @R[11],
      @_flat3D_thread_worker32, @R[12],
      @_flat3D_thread_worker32, @R[13],
      @_flat3D_thread_worker32, @R[14],
      @_flat3D_thread_worker32, @R[15]
    );
  end;

  flatcachesize32 := 0;
end;

//==============================================================================
// R_DrawSpanNormalMT
//
// Draws the actual span (Normal resolution).
//
//==============================================================================
class procedure TRendererFlat32Drawers.R_DrawSpanNormalMT(const fi: pointer);
var
  ds_source32: PLongWordArray;
  ds_y, ds_x1, ds_x2: integer;
  ds_xfrac: fixed_t;
  ds_yfrac: fixed_t;
  ds_xstep: fixed_t;
  ds_ystep: fixed_t;
  ds_scale: dsscale_t;
  ds_size: integer; // JVAL: 20211112 - Fix size bug
  ds_fog: boolean;  // JVAL: Mars fog sectors
  xfrac: fixed_t;
  yfrac: fixed_t;
  xstep: fixed_t;
  ystep: fixed_t;
  destl: PLongWord;
  count: integer;
  i: integer;
  spot: integer;

  r1, g1, b1: byte;
  c: LongWord;
  lfactor: integer;
  bf_r: PIntegerArray;
  bf_g: PIntegerArray;
  bf_b: PIntegerArray;
begin
  ds_source32 := Pflatrenderinfo32_t(fi).ds_source32;
  ds_y := Pflatrenderinfo32_t(fi).ds_y;
  ds_x1 := Pflatrenderinfo32_t(fi).ds_x1;
  ds_x2 := Pflatrenderinfo32_t(fi).ds_x2;
  ds_xfrac := Pflatrenderinfo32_t(fi).ds_xfrac;
  ds_yfrac := Pflatrenderinfo32_t(fi).ds_yfrac;
  ds_xstep := Pflatrenderinfo32_t(fi).ds_xstep;
  ds_ystep := Pflatrenderinfo32_t(fi).ds_ystep;
  ds_scale := Pflatrenderinfo32_t(fi).ds_scale;
  ds_size := Pflatrenderinfo32_t(fi).ds_size;
  ds_fog := Pflatrenderinfo32_t(fi).ds_fog;  // JVAL: Mars fog sectors

  destl := @((ylookupl[ds_y]^)[columnofs[ds_x1]]);

  count := ds_x2 - ds_x1;

  lfactor := Pflatrenderinfo32_t(fi).ds_lightlevel;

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

end.

