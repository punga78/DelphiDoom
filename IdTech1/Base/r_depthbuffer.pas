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

unit r_depthbuffer;

{$I Doom32.inc}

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
    class procedure R_DrawColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure); overload; static;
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
    class procedure R_DrawColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure; const ADepth: Cardinal); overload; static;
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
    class procedure R_DrawBatchColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure); overload; static;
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
    class procedure R_DrawBatchColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure; const ADepth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Draws the current column with cfunc only on the rows where the depth buffer is not nearer, without writing
    ///   the depth buffer (used for translucent or masked parts). Depth is derived from dc_iscale.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure); overload; static;
    //==============================================================================
    //
    // R_DrawColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Same as the other check only overload but the depth is given in depth. Calls cfunc on runs of rows that pass
    ///   the test and restores dc_yl and dc_yh; the depth buffer is not modified.
    /// </summary>
    class procedure R_DrawColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure; const ADepth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DrawBatchColumnWithDepthBufferCheckOnly
    //
    //==============================================================================
    /// <summary>
    ///   Batch column check only variant: derives the depth from dc_iscale and runs the depth test for each batch
    ///   column without modifying the depth buffer.
    /// </summary>
    class procedure R_DrawBatchColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure); overload; static;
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
    class procedure R_DrawBatchColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure; const ADepth: Cardinal); overload; static;
    //==============================================================================
    //
    // R_DepthBufferAt
    //
    //==============================================================================
    /// <summary>
    ///   Returns the depth value stored at screen position x, y (relative to the view window) in the current depth
    ///   buffer. Used for example by the voxel drawer to compare against a depth.
    /// </summary>
    class function R_DepthBufferAt(const AX, AY: integer): Cardinal; static;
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
    class function _thr_span_db_writer(AP: mt_range_p): integer; stdcall; static;
    class function _cleardb_thread_worker(AParms: Pdbclear_t): integer; stdcall; static;
    class procedure R_WaitDepthBuffer; static;
  end;

//==============================================================================
//
// R_DrawSpanToDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawSpanToDepthBuffer;
var
  LDestl: PLongWord;
begin
  LDestl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);
  TDelphiRoutines.FillDWord(LDestl, TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 + 1, db_distance);
end;

//==============================================================================
//
// R_GrowDBSpanCacheInfo
//
//==============================================================================
class procedure TRendererDepthBufferLocal.R_GrowDBSpanCacheInfo;
var
  LNewsize: integer;
begin
  if dbspancacheinfo_size >= dbspancacheinfo_realsize then
  begin
    LNewsize := dbspancacheinfo_realsize + 16;
    TDelphiRoutines.realloc(pointer(dbspancacheinfo), dbspancacheinfo_realsize * SizeOf(dbSpanCacheInfo_t), LNewsize * SizeOf(dbSpanCacheInfo_t));
    dbspancacheinfo_realsize := LNewsize;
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
  LInfo: PdbSpanCacheInfo_t;
begin
  if TRendererSpanDrawers.ds_y < TRendererDepthBufferLocal.dbspan_y_min then
    TRendererDepthBufferLocal.dbspan_y_min := TRendererSpanDrawers.ds_y;
  if TRendererSpanDrawers.ds_y > TRendererDepthBufferLocal.dbspan_y_max then
    TRendererDepthBufferLocal.dbspan_y_max := TRendererSpanDrawers.ds_y;

  TRendererDepthBufferLocal.R_GrowDBSpanCacheInfo;
  LInfo := @TRendererDepthBufferLocal.dbspancacheinfo[TRendererDepthBufferLocal.dbspancacheinfo_size - 1];
  LInfo.destl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererSpanDrawers.ds_y]^)[TRendererDraw.columnofs[TRendererSpanDrawers.ds_x1]]);
  LInfo.distance := db_distance;
  LInfo.len := TRendererSpanDrawers.ds_x2 - TRendererSpanDrawers.ds_x1 + 1;
  LInfo.y := TRendererSpanDrawers.ds_y;
end;

//==============================================================================
//
// _thr_span_db_writer
//
//==============================================================================
class function TRendererDepthBufferLocal._thr_span_db_writer(AP: mt_range_p): integer; stdcall;
var
  LI: integer;
  LInfo: PdbSpanCacheInfo_t;
begin
  for LI := 0 to dbspancacheinfo_size - 1 do
  begin
    LInfo := @dbspancacheinfo[LI];
    if (LInfo.y >= AP.start) and (LInfo.y <= AP.finish) then
      TDelphiRoutines.FillDWord(LInfo.destl, LInfo.len, LInfo.distance);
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
  LR1, LR2, LR3, LR4: mt_range_t;
  LR5, LR6, LR7, LR8: mt_range_t;
  LTs: integer;
  LSize: integer;
begin
  LSize := TRendererDepthBufferLocal.dbspan_y_max - TRendererDepthBufferLocal.dbspan_y_min + 1;
  if LSize < 0 then
    exit;

  if LSize < 16 then
  begin
    LR1.start := 0;
    LR1.finish := LSize - 1;
    TRendererDepthBufferLocal._thr_span_db_writer(@LR1);
    TRendererDepthBufferLocal.dbspancacheinfo_size := 0;
    exit;
  end;

  // Quickly decide how many threads to use
  if TSystemRoutines.I_GetNumCPUs <= 4 then
  begin
    LTs := LSize div 4;
    LR1.start := TRendererDepthBufferLocal.dbspan_y_min;
    LR1.finish := LR1.start + LTs;
    LR2.start := LR1.finish + 1;
    LR2.finish := LR2.start + LTs;
    LR3.start := LR2.finish + 1;
    LR3.finish := LR3.start + LTs;
    LR4.start := LR3.finish + 1;
    LR4.finish := TRendererDepthBufferLocal.dbspan_y_max;
    TWorkerRoutines.MT_Execute(
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR1,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR2,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR3,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR4
    );
  end
  else
  begin
    LTs := LSize div 8;
    LR1.start := TRendererDepthBufferLocal.dbspan_y_min;
    LR1.finish := LR1.start + LTs;
    LR2.start := LR1.finish + 1;
    LR2.finish := LR2.start + LTs;
    LR3.start := LR2.finish + 1;
    LR3.finish := LR3.start + LTs;
    LR4.start := LR3.finish + 1;
    LR4.finish := LR4.start + LTs;
    LR5.start := LR4.finish + 1;
    LR5.finish := LR5.start + LTs;
    LR6.start := LR5.finish + 1;
    LR6.finish := LR6.start + LTs;
    LR7.start := LR6.finish + 1;
    LR7.finish := LR7.start + LTs;
    LR8.start := LR7.finish + 1;
    LR8.finish := TRendererDepthBufferLocal.dbspan_y_max;
    TWorkerRoutines.MT_Execute(
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR1,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR2,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR3,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR4,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR5,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR6,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR7,
      @TRendererDepthBufferLocal._thr_span_db_writer, @LR8
    );
  end;

  TRendererDepthBufferLocal.dbspancacheinfo_size := 0;
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure);
// db_distance := rw_scale/fracunit;
begin
{$IFDEF CPUX86}
  R_DrawColumnWithDepthBufferCheckWrite(ACfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawColumnWithDepthBufferCheckWrite(ACfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure; const ADepth: Cardinal);
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWord;
  LL: Cardinal;
  LOld_yh, LOld_yl: integer;
  LStart_y: integer;
  LCheck, LOldcheck: boolean;
  LSwidth: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LOld_yh := TRendererColumnDrawers.dc_yh;
  LOld_yl := TRendererColumnDrawers.dc_yl;

  LDestl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LSwidth := TGameDefState.SCREENWIDTH;
  db_distance := ADepth;
  LL := db_distance;
  LStart_y := LOld_yl;
  LOldcheck := false;
  for LI := LOld_yl to LOld_yh do
  begin
    LCheck := LDestl^ <= LL;
    if LCheck then
    begin
      LDestl^ := LL;
      if not LOldcheck then
        LStart_y := LI;
    end
    else if LOldcheck then
    begin
      TRendererColumnDrawers.dc_yl := LStart_y;
      TRendererColumnDrawers.dc_yh := LI - 1;
      ACfunc;
    end;
    LOldcheck := LCheck;

    inc(LDestl, LSwidth);
  end;
  if LOldcheck then
  begin
    TRendererColumnDrawers.dc_yl := LStart_y;
    TRendererColumnDrawers.dc_yh := LOld_yh;
    ACfunc;
  end;

  TRendererColumnDrawers.dc_yh := LOld_yh;
  TRendererColumnDrawers.dc_yl := LOld_yl;
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawBatchColumnWithDepthBufferCheckWrite(ACfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawBatchColumnWithDepthBufferCheckWrite(ACfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckWrite
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckWrite(const ACfunc: Pprocedure; const ADepth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWord;
  LL: Cardinal;
  LOld_yh, LOld_yl, LOld_x, LOld_n: integer;
  LStart_y: integer;
  LCheck, LOldcheck: boolean;
  LXx: integer;
  LSwidth: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LOld_yh := TRendererColumnDrawers.dc_yh;
  LOld_yl := TRendererColumnDrawers.dc_yl;
  LOld_x := TRendererColumnDrawers.dc_x;
  LOld_n := TRendererBatchColumnDrawers.num_batch_columns;
  TRendererBatchColumnDrawers.num_batch_columns := 1; // Ouch!

  LSwidth := TGameDefState.SCREENWIDTH;
  db_distance := ADepth;
  LL := db_distance;

  for LXx := LOld_x to LOld_x + LOld_n do
  begin
    LDestl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][LOld_yl]^)[TRendererDraw.columnofs[LXx]]);
    LStart_y := LOld_yl;
    LOldcheck := false;
    for LI := LOld_yl to LOld_yh do
    begin
      LCheck := LDestl^ <= LL;
      if LCheck then
      begin
        LDestl^ := LL;
        if not LOldcheck then
          LStart_y := LI;
      end
      else if LOldcheck then
      begin
        TRendererColumnDrawers.dc_yl := LStart_y;
        TRendererColumnDrawers.dc_yh := LI - 1;
        ACfunc;
      end;
      LOldcheck := LCheck;

      inc(LDestl, LSwidth);
    end;
    if LOldcheck then
    begin
      TRendererColumnDrawers.dc_yl := LStart_y;
      TRendererColumnDrawers.dc_yh := LOld_yh;
      ACfunc;
    end;
    inc(TRendererColumnDrawers.dc_x);
  end;

  TRendererColumnDrawers.dc_yh := LOld_yh;
  TRendererColumnDrawers.dc_yl := LOld_yl;
  TRendererColumnDrawers.dc_x := LOld_x;
  TRendererBatchColumnDrawers.num_batch_columns := LOld_n;
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawColumnWithDepthBufferCheckOnly(ACfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawColumnWithDepthBufferCheckOnly(ACfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure; const ADepth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWord;
  LL: Cardinal;
  LOld_yh, LOld_yl: integer;
  LStart_y: integer;
  LCheck, LOldcheck: boolean;
  LSwidth: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LOld_yh := TRendererColumnDrawers.dc_yh;
  LOld_yl := TRendererColumnDrawers.dc_yl;

  LDestl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LSwidth := TGameDefState.SCREENWIDTH;
  db_distance := ADepth;
  LL := db_distance;
  LStart_y := LOld_yl;
  LOldcheck := false;
  for LI := LOld_yl to LOld_yh do
  begin
    LCheck := LDestl^ <= LL;
    if LCheck then
    begin
      if not LOldcheck then
        LStart_y := LI;
    end
    else if LOldcheck then
    begin
      TRendererColumnDrawers.dc_yl := LStart_y;
      TRendererColumnDrawers.dc_yh := LI - 1;
      ACfunc;
    end;
    LOldcheck := LCheck;

    inc(LDestl, LSwidth);
  end;
  if LOldcheck then
  begin
    TRendererColumnDrawers.dc_yl := LStart_y;
    TRendererColumnDrawers.dc_yh := LOld_yh;
    ACfunc;
  end;

  TRendererColumnDrawers.dc_yh := LOld_yh;
  TRendererColumnDrawers.dc_yl := LOld_yl;
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure);
begin
{$IFDEF CPUX86}
  R_DrawBatchColumnWithDepthBufferCheckOnly(ACfunc, trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * FRACUNIT));
{$ELSE}
  R_DrawBatchColumnWithDepthBufferCheckOnly(ACfunc, Cardinal(TX87Double.TruncFixedReciprocal(TRendererColumnDrawers.dc_iscale)));
{$ENDIF}
end;

//==============================================================================
//
// R_DrawBatchColumnWithDepthBufferCheckOnly
//
//==============================================================================
class procedure TRendererDepthBuffer.R_DrawBatchColumnWithDepthBufferCheckOnly(const ACfunc: Pprocedure; const ADepth: Cardinal);
// db_distance := rw_scale/fracunit;
var
  LCount: integer;
  LI: integer;
  LDestl: PLongWord;
  LL: Cardinal;
  LOld_yh, LOld_yl, LOld_x, LOld_n: integer;
  LStart_y: integer;
  LCheck, LOldcheck: boolean;
  LXx: integer;
  LSwidth: Cardinal;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LOld_yh := TRendererColumnDrawers.dc_yh;
  LOld_yl := TRendererColumnDrawers.dc_yl;
  LOld_x := TRendererColumnDrawers.dc_x;
  LOld_n := TRendererBatchColumnDrawers.num_batch_columns;
  TRendererBatchColumnDrawers.num_batch_columns := 1; // Ouch!

  LSwidth := TGameDefState.SCREENWIDTH;
  db_distance := ADepth;
  LL := db_distance;

  for LXx := LOld_x to LOld_x + LOld_n do
  begin
    LDestl := @((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][LOld_yl]^)[TRendererDraw.columnofs[LXx]]);
    LStart_y := LOld_yl;
    LOldcheck := false;
    for LI := LOld_yl to LOld_yh do
    begin
      LCheck := LDestl^ <= LL;
      if LCheck then
      begin
        if not LOldcheck then
          LStart_y := LI;
      end
      else if LOldcheck then
      begin
        TRendererColumnDrawers.dc_yl := LStart_y;
        TRendererColumnDrawers.dc_yh := LI - 1;
        ACfunc;
      end;
      LOldcheck := LCheck;

      inc(LDestl, LSwidth);
    end;
    if LOldcheck then
    begin
      TRendererColumnDrawers.dc_yl := LStart_y;
      TRendererColumnDrawers.dc_yh := LOld_yh;
      ACfunc;
    end;
    inc(TRendererColumnDrawers.dc_x);
  end;

  TRendererColumnDrawers.dc_yh := LOld_yh;
  TRendererColumnDrawers.dc_yl := LOld_yl;
  TRendererColumnDrawers.dc_x := LOld_x;
  TRendererBatchColumnDrawers.num_batch_columns := LOld_n;
end;

//==============================================================================
//
// R_DepthBufferAt
//
//==============================================================================
class function TRendererDepthBuffer.R_DepthBufferAt(const AX, AY: integer): Cardinal;
begin
  result := PLongWord(@((TRendererDepthBufferLocal.ylookupdb[TRendererDepthBufferLocal.curbuffer][AY]^)[TRendererDraw.columnofs[AX]]))^;
end;

//==============================================================================
// _cleardb_thread_worker
//
// JVAL: Thread function to clean depth buffer in the background
//
//==============================================================================
class function TRendererDepthBufferLocal._cleardb_thread_worker(AParms: Pdbclear_t): integer; stdcall;
begin
  TDelphiRoutines.ZeroMemory(depthbuffer[AParms.curbuffer], TGameDefState.SCREENWIDTH * TRendererDraw.viewheight * SizeOf(Cardinal));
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
  LI: integer;
begin
  TRendererDepthBufferLocal.dbsize := (TGameDefState.SCREENWIDTH * (TGameDefState.SCREENHEIGHT + 20) * SizeOf(Cardinal) + $10000) and not (4095);
  for LI := 0 to NUMDEPTHBUFFERS - 1 do
  begin
    TRendererDepthBufferLocal.depthbuffer[LI] := TDelphiRoutines.mallocA(TRendererDepthBufferLocal.dbsize, $10000, TRendererDepthBufferLocal.depthbuffertmp[LI]); // JVAL: Memory padding may increase performance until 4%
    TDelphiRoutines.ZeroMemory(TRendererDepthBufferLocal.depthbuffer[LI], TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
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
  if Assigned(depthbufferthread) then
    depthbufferthread.Wait;
end;

//==============================================================================
//
// R_ShutDownDepthBuffer
//
//==============================================================================
class procedure TRendererDepthBuffer.R_ShutDownDepthBuffer;
var
  LI: integer;
begin
  TRendererDepthBufferLocal.R_WaitDepthBuffer;
  TRendererDepthBufferLocal.depthbufferthread.Free;
  for LI := 0 to NUMDEPTHBUFFERS - 1 do
    TDelphiRoutines.memfree(Pointer(TRendererDepthBufferLocal.depthbuffertmp[LI]), TRendererDepthBufferLocal.dbsize + $10000);

  if Assigned(TRendererDepthBufferLocal.dbspancacheinfo) then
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
  LI, LN: integer;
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
    for LN := 0 to NUMDEPTHBUFFERS - 1 do
      for LI := 0 to TRendererDraw.viewheight - 1 do
        TRendererDepthBufferLocal.ylookupdb[LN][LI] := PLongWordArray(@TRendererDepthBufferLocal.depthbuffer[LN][(LI) * TGameDefState.SCREENWIDTH]);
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
