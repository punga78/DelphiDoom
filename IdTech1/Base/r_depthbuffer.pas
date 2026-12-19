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
//  Depth buffer for the software renderer.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_depthbuffer;

interface

uses
  d_delphi,
  m_fixed;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererDepthBuffer = class sealed
  public
    class var
      // db_distance: the depth buffer value
      // Lower value means far away
      // Depth buffer initialization -> Set buffer to 0
      // Draw with depth buffer chech ->
      //  if (current depth > depth buffer) { draw(); updatedepthbuffer();}
      db_distance: Cardinal;
      depthbufferactive: boolean;
      spandepthbufferproc: PProcedure;
  public
    //==============================================================================
    //
    // R_DrawSpanToDepthBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Writes the current distance db_distance into the 32 bit depth buffer for the span ds_y, ds_x1 to ds_x2 (the
    ///   span registers of r_span). Used as the span hook when the renderer is single threaded; floors and ceilings
    ///   thus record their depth for the 3D floor and sprite depth tests.
    /// </summary>
    class procedure R_DrawSpanToDepthBuffer; static;
    //==============================================================================
    //
    // R_StoreSpanToDepthBufferMT
    //
    //==============================================================================
    /// <summary>
    ///   Multi threaded variant of the span depth write: instead of writing, it stores the destination, distance and
    ///   length of the span ds_y, ds_x1 to ds_x2 in a cache and widens the min and max rows touched.
    ///   R_FlashSpansToDepthBufferMT writes the cache later.
    /// </summary>
    class procedure R_StoreSpanToDepthBufferMT; static;
    //==============================================================================
    //
    // R_FlashSpansToDepthBufferMT
    //
    //==============================================================================
    /// <summary>
    ///   Writes the cached spans to the depth buffer, splitting the touched rows into 4 or 8 ranges (by CPU count)
    ///   run on worker threads; small ranges (under 16 rows) run in the calling thread. Empties the span cache
    ///   afterwards.
    /// </summary>
    class procedure R_FlashSpansToDepthBufferMT; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckWrite
    //
    //==============================================================================
    /// <summary>
    ///   Draws the current column with cfunc only on the rows where the depth buffer is not nearer than this column,
    ///   and updates the buffer there. The depth is computed from dc_iscale as the reciprocal in fixed point. Calls
    ///   cfunc once per run of visible rows, temporarily changing dc_yl and dc_yh, and restores them.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure); overload; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckWrite
    //
    //==============================================================================
    /// <summary>
    ///   Same as the other overload but with the depth given in depth instead of computed from dc_iscale. Rows whose
    ///   stored depth is not greater than depth are written with depth and drawn by cfunc in runs; dc_yl and dc_yh
    ///   are restored afterwards.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure; const depth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DrawBatchColumnWithDepthBufferCheckWrite
    //
    //==============================================================================
    /// <summary>
    ///   Batch column version of the write check: derives the depth from dc_iscale and runs the depth test and cfunc
    ///   for each of the num_batch_columns columns starting at dc_x, updating the depth buffer for the rows that
    ///   pass.
    /// </summary>
    class procedure R_DrawBatchColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure); overload; static;
    //==============================================================================
    //
    // R_DrawBatchColumnWithDepthBufferCheckWrite
    //
    //==============================================================================
    /// <summary>
    ///   Batch column depth test with the depth given in depth. For each column from dc_x it writes depth into the
    ///   buffer for the rows that pass and calls cfunc on the runs; it forces num_batch_columns to 1 while calling
    ///   and restores dc_x, dc_yl, dc_yh and the count.
    /// </summary>
    class procedure R_DrawBatchColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure; const depth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Draws the current column with cfunc only on the rows where the depth buffer is not nearer, without writing
    ///   the depth buffer (used for translucent or masked parts). Depth is derived from dc_iscale.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure); overload; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Same as the other check only overload but the depth is given in depth. Calls cfunc on runs of rows that pass
    ///   the test and restores dc_yl and dc_yh; the depth buffer is not modified.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure; const depth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DrawBatchColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Batch column check only variant: derives the depth from dc_iscale and runs the depth test for each batch
    ///   column without modifying the depth buffer.
    /// </summary>
    class procedure R_DrawBatchColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure); overload; static;
    //==============================================================================
    //
    // R_DrawBatchColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Batch column check only variant with the depth given in depth. For each column from dc_x it calls cfunc on
    ///   runs of rows that pass the test, with num_batch_columns forced to 1 meanwhile; the depth buffer is not
    ///   modified and the column registers are restored.
    /// </summary>
    class procedure R_DrawBatchColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure; const depth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DepthBufferAt
    //
    //==============================================================================
    /// <summary>
    ///   Returns the depth value stored at screen position x, y (relative to the view window) in the current depth
    ///   buffer. Used for example by the voxel drawer to compare against a depth.
    /// </summary>
    class function R_DepthBufferAt(const x, y: integer): Cardinal; static;
    //==============================================================================
    //
    // R_InitDepthBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Allocates and clears the 32 bit depth buffer sized to the screen, resets the span cache limits and creates
    ///   the worker thread that clears the buffer between frames. Leaves the depth buffer inactive.
    /// </summary>
    class procedure R_InitDepthBuffer; static;
    //==============================================================================
    //
    // R_ShutDownDepthBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Waits for the clearing thread, frees the thread, the depth buffers and the span cache. Called when the
    ///   renderer shuts down.
    /// </summary>
    class procedure R_ShutDownDepthBuffer; static;
    //==============================================================================
    //
    // R_StartDepthBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Starts depth buffering for the frame (called by the 3D floor code): picks the span hook (cached multi
    ///   threaded or direct), recomputes the row lookup when the view or screen size changed, advances to the next
    ///   buffer and marks the depth buffer active. Does nothing if already active.
    /// </summary>
    class procedure R_StartDepthBuffer; static;
    //==============================================================================
    //
    // R_StopDepthBuffer
    //
    //==============================================================================
    /// <summary>
    ///   Marks the depth buffer inactive and, if it was used this frame, hands the buffer to the worker thread to
    ///   clear for the next frame. Called at the end of the things drawing.
    /// </summary>
    class procedure R_StopDepthBuffer; static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
{$ENDIF}
  doomdef,
  i_threads,
  i_system,
  mt_utils,
  r_draw,
  r_column,
  r_batchcolumn,
  r_span;

const
  NUMDEPTHBUFFERS = 1;

type
  PdbSpanCacheInfo_t = ^dbSpanCacheInfo_t;
  dbSpanCacheInfo_t = record
    destl: PLongWord;
    distance: Cardinal;
    len: integer;
    y: integer;
  end;
  dbSpanCacheInfo_tArray = array[0..$FFFF] of dbSpanCacheInfo_t;
  PdbSpanCacheInfo_tArray = ^dbSpanCacheInfo_tArray;

type
  dbclear_t = record
    curbuffer: integer;
  end;
  Pdbclear_t = ^dbclear_t;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererDepthBufferLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      depthbuffertic: Byte = 255;
      lastdepthbuffertic: Byte = 255;
      curbuffer: integer = NUMDEPTHBUFFERS - 1;
      lastviewwindowy: Integer = -1;
      lastviewheight: Integer = -1;
      lastscreenwidth: Integer = -1;
      lastscreenheight: Integer = -1;
    class var
      depthbuffer: array[0..NUMDEPTHBUFFERS - 1] of PLongWordArray;
      depthbufferthread: TDThread;
      ylookupdb: array[0..NUMDEPTHBUFFERS - 1] of array[0..MAXHEIGHT - 1] of PLongWordArray;
      dbsize: integer;
      depthbuffertmp: array[0..NUMDEPTHBUFFERS - 1] of pointer;
      dbspancacheinfo: PdbSpanCacheInfo_tArray;
      dbspancacheinfo_size: integer;
      dbspancacheinfo_realsize: integer;
      dbspan_y_min: integer;
      dbspan_y_max: integer;
      parms: dbclear_t;
  public
    class procedure R_GrowDBSpanCacheInfo; static;
    class function _thr_span_db_writer(p: mt_range_p): integer; stdcall; static;
    class function _cleardb_thread_worker(parms: Pdbclear_t): integer; stdcall; static;
    class procedure R_WaitDepthBuffer; static;
  end;

//==============================================================================
//
// R_DrawSpanToDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawSpanToDepthBuffer;
var
  destl: PLongWord;
begin
  destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);
  TDelphiRoutines.FillDWord(destl, TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 + 1, db_distance);
end;

//==============================================================================
//
// R_GrowDBSpanCacheInfo
//
//==============================================================================
class procedure TRendererDepthBufferLocal.R_GrowDBSpanCacheInfo;
var
  newsize: integer;
begin
  if dbspancacheinfo_size >= dbspancacheinfo_realsize then
  begin
    newsize := dbspancacheinfo_realsize + 16;
    TDelphiRoutines.realloc(pointer(dbspancacheinfo), dbspancacheinfo_realsize * SizeOf(dbSpanCacheInfo_t), newsize * SizeOf(dbSpanCacheInfo_t));
    dbspancacheinfo_realsize := newsize;
  end;
  inc(dbspancacheinfo_size);
end;

//==============================================================================
// R_StoreSpanToDepthBufferMT
//
// Store span information for Multithread depthbuffer drawing
//
//==============================================================================
class procedure TRendererDepthBuffer.R_StoreSpanToDepthBufferMT;
var
  info: PdbSpanCacheInfo_t;
begin
  if TRendererSpanDrawers.ds_y < TRendererDepthBufferLocal.dbspan_y_min then
    TRendererDepthBufferLocal.dbspan_y_min := TRendererSpanDrawers.ds_y;
  if TRendererSpanDrawers.ds_y > TRendererDepthBufferLocal.dbspan_y_max then
    TRendererDepthBufferLocal.dbspan_y_max := TRendererSpanDrawers.ds_y;

  TRendererDepthBufferLocal.R_GrowDBSpanCacheInfo;
  info := @TRendererDepthBufferLocal.dbspancacheinfo[TRendererDepthBufferLocal.dbspancacheinfo_size - 1];
  info.destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);
  info.distance := db_distance;
  info.len := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 + 1;
  info.y := TRendererSpanDrawers.ds_y;
end;

//==============================================================================
//
// _thr_span_db_writer
//
//==============================================================================
class function TRendererDepthBufferLocal._thr_span_db_writer(p: mt_range_p): integer; stdcall;
var
  i: integer;
  info: PdbSpanCacheInfo_t;
begin
  for i := 0 to dbspancacheinfo_size - 1 do
  begin
    info := @dbspancacheinfo[i];
    if (info.y >= p.start) and (info.y <= p.finish) then
      TDelphiRoutines.FillDWord(info.destl, info.len, info.distance);
  end;
  result := 0;
end;

//==============================================================================
// R_FlashSpansToDepthBufferMT
//
// Flash stored span information using multiple threads
//
//==============================================================================
class procedure TRendererDepthBuffer.R_FlashSpansToDepthBufferMT;
var
  r1, r2, r3, r4: mt_range_t;
  r5, r6, r7, r8: mt_range_t;
  ts: integer;
  size: integer;
begin
  size := TRendererDepthBufferLocal.dbspan_y_max - TRendererDepthBufferLocal.dbspan_y_min + 1;
  if size < 0 then
    exit;

  if size < 16 then
  begin
    r1.start := 0;
    r1.finish := size - 1;
    TRendererDepthBufferLocal._thr_span_db_writer(@r1);
    TRendererDepthBufferLocal.dbspancacheinfo_size := 0;
    exit;
  end;

  // Quickly decide how many threads to use
  if TSystemRoutines.I_GetNumCPUs <= 4 then
  begin
    ts := size div 4;
    r1.start := TRendererDepthBufferLocal.dbspan_y_min;
    r1.finish := r1.start + ts;
    r2.start := r1.finish + 1;
    r2.finish := r2.start + ts;
    r3.start := r2.finish + 1;
    r3.finish := r3.start + ts;
    r4.start := r3.finish + 1;
    r4.finish := TRendererDepthBufferLocal.dbspan_y_max;
    TWorkerRoutines.MT_Execute(
      @TRendererDepthBufferLocal._thr_span_db_writer, @r1,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r2,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r3,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r4
    );
  end
  else
  begin
    ts := size div 8;
    r1.start := TRendererDepthBufferLocal.dbspan_y_min;
    r1.finish := r1.start + ts;
    r2.start := r1.finish + 1;
    r2.finish := r2.start + ts;
    r3.start := r2.finish + 1;
    r3.finish := r3.start + ts;
    r4.start := r3.finish + 1;
    r4.finish := r4.start + ts;
    r5.start := r4.finish + 1;
    r5.finish := r5.start + ts;
    r6.start := r5.finish + 1;
    r6.finish := r6.start + ts;
    r7.start := r6.finish + 1;
    r7.finish := r7.start + ts;
    r8.start := r7.finish + 1;
    r8.finish := TRendererDepthBufferLocal.dbspan_y_max;
    TWorkerRoutines.MT_Execute(
      @TRendererDepthBufferLocal._thr_span_db_writer, @r1,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r2,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r3,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r4,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r5,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r6,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r7,
      @TRendererDepthBufferLocal._thr_span_db_writer, @r8
    );
  end;

  TRendererDepthBufferLocal.dbspancacheinfo_size := 0;
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure);
// db_distance := rw_scale/fracunit;
begin
{$IFDEF CPUX86}
  R_DrawColumnWithDepthBufferCheckWrite(cfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawColumnWithDepthBufferCheckWrite(cfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure; const depth: Cardinal);
var
  count: integer;
  i: integer;
  destl: PLongWord;
  l: Cardinal;
  old_yh, old_yl: integer;
  start_y: integer;
  check, oldcheck: boolean;
  swidth: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  old_yh := TRendererColumnDrawers.dc_yh;
  old_yl := TRendererColumnDrawers.dc_yl;

  destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  swidth := TGameDefState.SCREENWIDTH;
  db_distance := depth;
  l := db_distance;
  start_y := old_yl;
  oldcheck := false;
  for i := old_yl to old_yh do
  begin
    check := destl^ <= l;
    if check then
    begin
      destl^ := l;
      if not oldcheck then
        start_y := i;
    end
    else if oldcheck then
    begin
      TRendererColumnDrawers.dc_yl := start_y;
      TRendererColumnDrawers.dc_yh := i - 1;
      cfunc;
    end;
    oldcheck := check;

    inc(destl, swidth);
  end;
  if oldcheck then
  begin
    TRendererColumnDrawers.dc_yl := start_y;
    TRendererColumnDrawers.dc_yh := old_yh;
    cfunc;
  end;

  TRendererColumnDrawers.dc_yh := old_yh;
  TRendererColumnDrawers.dc_yl := old_yl;
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawBatchColumnWithDepthBufferCheckWrite(cfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawBatchColumnWithDepthBufferCheckWrite(cfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(const cfunc: Pprocedure; const depth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  count: integer;
  i: integer;
  destl: PLongWord;
  l: Cardinal;
  old_yh, old_yl, old_x, old_n: integer;
  start_y: integer;
  check, oldcheck: boolean;
  xx: integer;
  swidth: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  old_yh := TRendererColumnDrawers.dc_yh;
  old_yl := TRendererColumnDrawers.dc_yl;
  old_x := TRendererColumnDrawers.dc_x;
  old_n := TRendererBatchColumnDrawers.num_batch_columns;
  TRendererBatchColumnDrawers.num_batch_columns := 1; // Ouch!

  swidth := TGameDefState.SCREENWIDTH;
  db_distance := depth;
  l := db_distance;

  for xx := old_x to old_x + old_n do
  begin
    destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][old_yl]^)[TRendererDraw.columnofs[xx]]);
    start_y := old_yl;
    oldcheck := false;
    for i := old_yl to old_yh do
    begin
      check := destl^ <= l;
      if check then
      begin
        destl^ := l;
        if not oldcheck then
          start_y := i;
      end
      else if oldcheck then
      begin
        TRendererColumnDrawers.dc_yl := start_y;
        TRendererColumnDrawers.dc_yh := i - 1;
        cfunc;
      end;
      oldcheck := check;

      inc(destl, swidth);
    end;
    if oldcheck then
    begin
      TRendererColumnDrawers.dc_yl := start_y;
      TRendererColumnDrawers.dc_yh := old_yh;
      cfunc;
    end;
    inc(TRendererColumnDrawers.dc_x);
  end;

  TRendererColumnDrawers.dc_yh := old_yh;
  TRendererColumnDrawers.dc_yl := old_yl;
  TRendererColumnDrawers.dc_x := old_x;
  TRendererBatchColumnDrawers.num_batch_columns := old_n;
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawColumnWithDepthBufferCheckOnly(cfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawColumnWithDepthBufferCheckOnly(cfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure; const depth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  count: integer;
  i: integer;
  destl: PLongWord;
  l: Cardinal;
  old_yh, old_yl: integer;
  start_y: integer;
  check, oldcheck: boolean;
  swidth: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  old_yh := TRendererColumnDrawers.dc_yh;
  old_yl := TRendererColumnDrawers.dc_yl;

  destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  swidth := TGameDefState.SCREENWIDTH;
  db_distance := depth;
  l := db_distance;
  start_y := old_yl;
  oldcheck := false;
  for i := old_yl to old_yh do
  begin
    check := destl^ <= l;
    if check then
    begin
      if not oldcheck then
        start_y := i;
    end
    else if oldcheck then
    begin
      TRendererColumnDrawers.dc_yl := start_y;
      TRendererColumnDrawers.dc_yh := i - 1;
      cfunc;
    end;
    oldcheck := check;

    inc(destl, swidth);
  end;
  if oldcheck then
  begin
    TRendererColumnDrawers.dc_yl := start_y;
    TRendererColumnDrawers.dc_yh := old_yh;
    cfunc;
  end;

  TRendererColumnDrawers.dc_yh := old_yh;
  TRendererColumnDrawers.dc_yl := old_yl;
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawBatchColumnWithDepthBufferCheckOnly(cfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawBatchColumnWithDepthBufferCheckOnly(cfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(const cfunc: Pprocedure; const depth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  count: integer;
  i: integer;
  destl: PLongWord;
  l: Cardinal;
  old_yh, old_yl, old_x, old_n: integer;
  start_y: integer;
  check, oldcheck: boolean;
  xx: integer;
  swidth: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  old_yh := TRendererColumnDrawers.dc_yh;
  old_yl := TRendererColumnDrawers.dc_yl;
  old_x := TRendererColumnDrawers.dc_x;
  old_n := TRendererBatchColumnDrawers.num_batch_columns;
  TRendererBatchColumnDrawers.num_batch_columns := 1; // Ouch!

  swidth := TGameDefState.SCREENWIDTH;
  db_distance := depth;
  l := db_distance;

  for xx := old_x to old_x + old_n do
  begin
    destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][old_yl]^)[TRendererDraw.columnofs[xx]]);
    start_y := old_yl;
    oldcheck := false;
    for i := old_yl to old_yh do
    begin
      check := destl^ <= l;
      if check then
      begin
        if not oldcheck then
          start_y := i;
      end
      else if oldcheck then
      begin
        TRendererColumnDrawers.dc_yl := start_y;
        TRendererColumnDrawers.dc_yh := i - 1;
        cfunc;
      end;
      oldcheck := check;

      inc(destl, swidth);
    end;
    if oldcheck then
    begin
      TRendererColumnDrawers.dc_yl := start_y;
      TRendererColumnDrawers.dc_yh := old_yh;
      cfunc;
    end;
    inc(TRendererColumnDrawers.dc_x);
  end;

  TRendererColumnDrawers.dc_yh := old_yh;
  TRendererColumnDrawers.dc_yl := old_yl;
  TRendererColumnDrawers.dc_x := old_x;
  TRendererBatchColumnDrawers.num_batch_columns := old_n;
end;

//==============================================================================
//
// R_DepthBufferAt
//
//==============================================================================
class function TRendererDepthBuffer.R_DepthBufferAt(const x, y: integer): Cardinal;
begin
  result := PLongWord(@((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][y]^)[TRendererDraw.columnofs[x]]))^;
end;

//==============================================================================
// _cleardb_thread_worker
//
// JVAL: Thread function to clean depth buffer in the background
//
//==============================================================================
class function TRendererDepthBufferLocal._cleardb_thread_worker(parms: Pdbclear_t): integer; stdcall;
begin
  TDelphiRoutines.ZeroMemory(depthbuffer[parms.curbuffer], TGameDefState.SCREENWIDTH * TRendererDraw.viewheight * SizeOf(Cardinal));
  dbspan_y_min := MAXHEIGHT + 1;
  dbspan_y_max := -1;
  result := 0;
end;

//==============================================================================
//
// R_InitDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_InitDepthBuffer;
var
  i: integer;
begin
  TRendererDepthBufferLocal.dbsize := (TGameDefState.SCREENWIDTH * (TGameDefState.SCREENHEIGHT + 20) * SizeOf(Cardinal) + $10000) and not (4095);
  for i := 0 to NUMDEPTHBUFFERS - 1 do
  begin
    TRendererDepthBufferLocal.depthbuffer[i] := TDelphiRoutines.mallocA(TRendererDepthBufferLocal.dbsize, $10000, TRendererDepthBufferLocal.depthbuffertmp[i]); // JVAL: Memory padding may increase performance until 4%
    TDelphiRoutines.ZeroMemory(TRendererDepthBufferLocal.depthbuffer[i], TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
  end;
  TRendererDepthBufferLocal.dbspan_y_min := MAXHEIGHT + 1;
  TRendererDepthBufferLocal.dbspan_y_max := -1;
  TRendererDepthBufferLocal.depthbufferthread := TDThread.Create(@TRendererDepthBufferLocal._cleardb_thread_worker);
  depthbufferactive := false;
end;

//==============================================================================
//
// R_WaitDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBufferLocal.R_WaitDepthBuffer;
begin
  if depthbufferthread <> nil then
    depthbufferthread.Wait;
end;

//==============================================================================
//
// R_ShutDownDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_ShutDownDepthBuffer;
var
  i: integer;
begin
  TRendererDepthBufferLocal.R_WaitDepthBuffer;
  TRendererDepthBufferLocal.depthbufferthread.Free;
  for i := 0 to NUMDEPTHBUFFERS - 1 do
    TDelphiRoutines.memfree(Pointer(TRendererDepthBufferLocal.depthbuffertmp[i]), TRendererDepthBufferLocal.dbsize + $10000);

  if TRendererDepthBufferLocal.dbspancacheinfo <> nil then
    TDelphiRoutines.memfree(Pointer(TRendererDepthBufferLocal.dbspancacheinfo), TRendererDepthBufferLocal.dbspancacheinfo_realsize * SizeOf(dbSpanCacheInfo_t));
  TRendererDepthBufferLocal.dbspancacheinfo_realsize := 0;
end;

// Called in each render tic before we start depth buffer

//==============================================================================
//
// R_StartDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_StartDepthBuffer;
var
  i, n: integer;
begin
  if depthbufferactive then // JVAL: Slopes
    exit;
  TRendererDepthBufferLocal.R_WaitDepthBuffer;  // Wait thread to clear depthbuffer
  if TSystemRoutines.usemultithread then
    @spandepthbufferproc := @R_StoreSpanToDepthBufferMT
  else
    @spandepthbufferproc := @R_DrawSpanToDepthBuffer;
  if (TRendererDepthBufferLocal.lastviewwindowy <> TRendererDraw.viewwindowy) or (TRendererDepthBufferLocal.lastviewheight <> TRendererDraw.viewheight) or
     (TRendererDepthBufferLocal.lastscreenwidth <> TGameDefState.SCREENWIDTH) or (TRendererDepthBufferLocal.lastscreenheight <> TGameDefState.SCREENHEIGHT) then
  begin
    TRendererDepthBufferLocal.lastviewwindowy := TRendererDraw.viewwindowy;
    TRendererDepthBufferLocal.lastviewheight := TRendererDraw.viewheight;
    TRendererDepthBufferLocal.lastscreenwidth := TGameDefState.SCREENWIDTH;
    TRendererDepthBufferLocal.lastscreenheight := TGameDefState.SCREENHEIGHT;
    for n := 0 to NUMDEPTHBUFFERS - 1 do
      for i := 0 to TRendererDraw.viewheight - 1 do
        TRendererDepthBufferLocal.ylookupdb[n][i] := PLongWordArray(@TRendererDepthBufferLocal.depthbuffer[n][(i) * TGameDefState.SCREENWIDTH]);
        // Draw depth buffer to screen
        // ylookupdb[n][i] := PLongWordArray(@screen32[(i + viewwindowy) * SCREENWIDTH]);
  end;

  Inc(TRendererDepthBufferLocal.depthbuffertic);
  TRendererDepthBufferLocal.curbuffer := (TRendererDepthBufferLocal.curbuffer + 1) mod NUMDEPTHBUFFERS;
  depthbufferactive := true;
end;

//==============================================================================
//
// R_StopDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_StopDepthBuffer;
begin
  depthbufferactive := false;
  if TRendererDepthBufferLocal.depthbuffertic  <> TRendererDepthBufferLocal.lastdepthbuffertic then
  begin
    TRendererDepthBufferLocal.lastdepthbuffertic := TRendererDepthBufferLocal.depthbuffertic;
    TRendererDepthBufferLocal.parms.curbuffer := (TRendererDepthBufferLocal.curbuffer + 1) mod NUMDEPTHBUFFERS;
    TRendererDepthBufferLocal.depthbufferthread.Activate(@TRendererDepthBufferLocal.parms);
  end;
end;

end.
