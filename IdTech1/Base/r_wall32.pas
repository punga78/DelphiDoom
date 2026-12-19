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
//  Multithreading wall rendering - 32 bit color
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_wall32;

interface

uses
  d_delphi,
  m_fixed,
  r_cache_walls;

type
  wallrenderinfo32_t = record
    dc_source32: PLongWordArray;
    dc_texturefactorbits: integer;
    dc_yh, dc_yl, dc_x: integer;
    dc_iscale: fixed_t;
    dc_texturemid: fixed_t;
    dc_lightlevel: fixed_t;
    dc_fog: boolean;  // JVAL: Mars fog sectors
  end;
  Pwallrenderinfo32_t = ^wallrenderinfo32_t;

  batchwallrenderinfo32_t = record
    numwalls: integer;
    dc_height: integer;
    walls: array[0..MAXBATCHWALLS - 1] of wallrenderinfo32_t;
  end;
  Pbatchwallrenderinfo32_t = ^batchwallrenderinfo32_t;

  batchwallrenderinfo32_tArray = array[0..$FFF] of batchwallrenderinfo32_t;
  Pbatchwallrenderinfo32_tArray = ^batchwallrenderinfo32_tArray;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererWall32 = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      force_numwallrenderingthreads_32bit: integer = 0;
    class var
      midwalls32: integer;
      lowerwalls32: integer;
      upperwalls32: integer;
      // JVAL: 3d Floors
      midwalls32b: integer;
      lowerwalls32b: integer;
      upperwalls32b: integer;
  public
    //==============================================================================
    //
    // R_StoreWallColumn32
    //
    //==============================================================================
    /// <summary>
    ///   Adds the current column (the dc_ values of the column drawer) to the wall batch whose cache index is at
    ///   AIdx. The batch is flushed first if the new column is not adjacent to the last or the texture height
    ///   differs; when the batch is full it is queued for the wall threads or drawn at once with the batch drawer
    ///   chosen by texture height.
    /// </summary>
    class procedure R_StoreWallColumn32(const AIdx: PInteger); static;
    //==============================================================================
    //
    // R_FlashWallColumns32
    //
    //==============================================================================
    /// <summary>
    ///   Flushes the pending columns of the wall batch at AIdx: queues them for the worker threads when
    ///   multithreading is on, otherwise renders them immediately. Does nothing if the batch is empty.
    /// </summary>
    class procedure R_FlashWallColumns32(const AIdx: PInteger); static;
    //==============================================================================
    //
    // R_InitWallsCache32
    //
    //==============================================================================
    /// <summary>
    ///   Creates the wall batch cache with its six slots (middle, lower and upper walls, and the same three for 3D
    ///   floors) and starts the worker threads: the forced thread count if set, otherwise the number of CPUs minus
    ///   one, kept between 1 and MAXWALLTHREADS32.
    /// </summary>
    class procedure R_InitWallsCache32; static;
    //==============================================================================
    //
    // R_ShutDownWallsCache32
    //
    //==============================================================================
    /// <summary>
    ///   Frees the wall worker threads and the memory of the wall batch cache. Called when the renderer shuts down.
    /// </summary>
    class procedure R_ShutDownWallsCache32; static;
    //==============================================================================
    //
    // R_ClearWallsCache32
    //
    //==============================================================================
    /// <summary>
    ///   Resets the cache for a new frame: the six slot indices (mid, lower, upper and their 3D floor versions) go
    ///   back to 0 to 5 and the cache size to 6, so the batches are reused.
    /// </summary>
    class procedure R_ClearWallsCache32; static;
    //==============================================================================
    //
    // R_RenderMultiThreadWalls32
    //
    //==============================================================================
    /// <summary>
    ///   Adjusts the number of wall threads to the forced or default setting (creating or freeing workers) and
    ///   divides the batches in the cache evenly among the threads by giving each worker a start and stop index. Use
    ///   R_WaitWallsCache32 to wait for completion.
    /// </summary>
    class procedure R_RenderMultiThreadWalls32; static;
    //==============================================================================
    //
    // R_WaitWallsCache32
    //
    //==============================================================================
    /// <summary>
    ///   Blocks until every wall worker thread has finished its part of the cache, using an event wait and not a
    ///   polling loop.
    /// </summary>
    class procedure R_WaitWallsCache32; static;
  end;

implementation

uses
{$IFDEF HEXEN}
  r_data,
{$ENDIF}
  doomdef,
  i_threads,
  i_system,
  r_column,
  r_tallcolumn,
  r_draw,
  r_precalc,
  r_main;

type
  /// <summary>
  ///   The 32 bit batched wall columns (issue #266): the bodies are in R_Wall32_BatchFuncs.inc, one inclusion for each
  ///   texture height; static methods of this unit, no virtual call and no interface
  /// </summary>
  TRendererWallBatch32 = class sealed
  private
    class procedure R_DrawBatchColumnHi8_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi7_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi6_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi5_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi4_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi3_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi2_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi1_TC(const AWalls: Pbatchwallrenderinfo32_t); static;
{$IFNDEF OPTIMIZE_FOR_SIZE}
    class procedure R_DrawBatchColumnHi8_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi7_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi6_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi5_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi4_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi3_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi2_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi1_128(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi8_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi7_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi6_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi5_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi4_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi3_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi2_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi1_256(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi8_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi7_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi6_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi5_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi4_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi3_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi2_512(const AWalls: Pbatchwallrenderinfo32_t); static;
    class procedure R_DrawBatchColumnHi1_512(const AWalls: Pbatchwallrenderinfo32_t); static;
{$ENDIF}
  end;

{$IFNDEF OPTIMIZE_FOR_SIZE}

{$DEFINE WALL32_128}
{$UNDEF WALL32_256}
{$UNDEF WALL32_512}
{$UNDEF WALL32_TC}
{$I R_Wall32_BatchFuncs.inc}

{$UNDEF WALL32_128}
{$DEFINE WALL32_256}
{$UNDEF WALL32_512}
{$UNDEF WALL32_TC}
{$I R_Wall32_BatchFuncs.inc}

{$UNDEF WALL32_128}
{$UNDEF WALL32_256}
{$DEFINE WALL32_512}
{$UNDEF WALL32_TC}
{$I R_Wall32_BatchFuncs.inc}

{$ENDIF}

{$UNDEF WALL32_128}
{$UNDEF WALL32_256}
{$UNDEF WALL32_512}
{$DEFINE WALL32_TC}
{$I R_Wall32_BatchFuncs.inc}

const
  MAXWALLTHREADS32 = 256;

type
  Pwallthreadparms32_t = ^wallthreadparms32_t;
  wallthreadparms32_t = record
    start, stop: integer;
    next: Pwallthreadparms32_t;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererWall32Local = class sealed
  public
    class var
      wallcache: Pbatchwallrenderinfo32_tArray;
      wallcachesize: integer;
      wallcacherealsize: integer;
      wallthreads32: array[0..MAXWALLTHREADS32 - 1] of TDThread;
      numwallthreads32: Integer;
      default_numwallrenderingthreads_32bit: integer;
      parms: array[0..MAXWALLTHREADS32 - 1] of wallthreadparms32_t;
  public
    class procedure R_GrowWallsCache32; static;
    class procedure R_AddWallsToCache32(const AIdx: PInteger); static;
    class procedure R_DrawSingleThreadWall32(const AW: Pwallrenderinfo32_t); static;
    class procedure R_RenderWall32(AWalls: Pbatchwallrenderinfo32_t); static;
    class function _wall_thread_worker32(AParms: Pwallthreadparms32_t): integer; stdcall; static;
  end;

//==============================================================================
//
// R_GrowWallsCache32
//
//==============================================================================
class procedure TRendererWall32Local.R_GrowWallsCache32;
begin
  if wallcachesize >= wallcacherealsize then
  begin
    TDelphiRoutines.realloc(Pointer(wallcache), wallcacherealsize * SizeOf(batchwallrenderinfo32_t), (64 + wallcacherealsize) * SizeOf(batchwallrenderinfo32_t));
    wallcacherealsize := wallcacherealsize + 64;
  end;
end;

//==============================================================================
//
// R_AddWallsToCache32
//
//==============================================================================
class procedure TRendererWall32Local.R_AddWallsToCache32(const AIdx: PInteger);
begin
  R_GrowWallsCache32;
  AIdx^ := wallcachesize;
  wallcache[wallcachesize].numwalls := 0;
  inc(wallcachesize);
end;

//==============================================================================
//
// R_DrawSingleThreadWall32
//
//==============================================================================
class procedure TRendererWall32Local.R_DrawSingleThreadWall32(const AW: Pwallrenderinfo32_t);
begin
  TRendererColumnDrawers.dc_source32 := AW.dc_source32;
  TRendererColumnDrawers.dc_texturefactorbits := AW.dc_texturefactorbits;
  TRendererColumnDrawers.dc_yh := AW.dc_yh;
  TRendererColumnDrawers.dc_yl := AW.dc_yl;
  TRendererColumnDrawers.dc_x := AW.dc_x;
  TRendererColumnDrawers.dc_iscale := AW.dc_iscale;
  TRendererColumnDrawers.dc_texturemid := AW.dc_texturemid;
  TRendererColumnDrawers.dc_lightlevel := AW.dc_lightlevel;
  TRendererColumnDrawers.dc_fog := AW.dc_fog; // JVAL: Mars fog sectors
  TRendererMain.wallcolfunc();
end;

//==============================================================================
//
// R_RenderWall32
//
//==============================================================================
class procedure TRendererWall32Local.R_RenderWall32(AWalls: Pbatchwallrenderinfo32_t);
var
  LNwalls: integer;
  LW: Pwallrenderinfo32_t;
  LI: integer;
{$IFNDEF OPTIMIZE_FOR_SIZE}
  LW_height: integer;
{$ENDIF}
begin
  LNwalls := AWalls.numwalls;
{$IFNDEF OPTIMIZE_FOR_SIZE}
  LW_height := AWalls.dc_height;
{$ENDIF}
  if LNwalls = MAXBATCHWALLS then
  begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
    if LW_height = 128 then
      TRendererWallBatch32.R_DrawBatchColumnHi8_128(AWalls)
    else if LW_height = 256 then
      TRendererWallBatch32.R_DrawBatchColumnHi8_256(AWalls)
    else if LW_height = 512 then
      TRendererWallBatch32.R_DrawBatchColumnHi8_512(AWalls)
    else
{$ENDIF}
      TRendererWallBatch32.R_DrawBatchColumnHi8_TC(AWalls);
    AWalls.numwalls := 0;
  end
  else case LNwalls of
    7:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi7_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi7_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi7_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi7_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    6:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi6_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi6_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi6_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi6_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    5:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi5_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi5_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi5_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi5_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    4:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi4_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi4_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi4_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi4_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    3:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi3_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi3_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi3_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi3_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    2:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi2_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi2_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi2_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi2_TC(AWalls);
        AWalls.numwalls := 0;
      end;
    1:
      begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
        if LW_height = 128 then
          TRendererWallBatch32.R_DrawBatchColumnHi1_128(AWalls)
        else if LW_height = 256 then
          TRendererWallBatch32.R_DrawBatchColumnHi1_256(AWalls)
        else if LW_height = 512 then
          TRendererWallBatch32.R_DrawBatchColumnHi1_512(AWalls)
        else
{$ENDIF}
          TRendererWallBatch32.R_DrawBatchColumnHi1_TC(AWalls);
        AWalls.numwalls := 0;
      end;
  else  // JVAL: unreachable code
    begin
      LW := @AWalls.walls[0];
      for LI := 0 to AWalls.numwalls - 1 do
      begin
        R_DrawSingleThreadWall32(LW);
        inc(LW);
      end;
      AWalls.numwalls := 0;
    end;
  end;
end;
//==============================================================================
//
// R_FlashWallColumns32
//
//==============================================================================
class procedure TRendererWall32.R_FlashWallColumns32(const AIdx: PInteger);
var
  LWalls: Pbatchwallrenderinfo32_t;
begin
  LWalls := @TRendererWall32Local.wallcache[AIdx^];
  if LWalls.numwalls = 0 then
    exit;

  if TSystemRoutines.usemultithread then
  begin
    TRendererWall32Local.R_AddWallsToCache32(AIdx);
    exit;
  end;

  TRendererWall32Local.R_RenderWall32(LWalls);
end;

//==============================================================================
//
// R_StoreWallColumn32
//
//==============================================================================
class procedure TRendererWall32.R_StoreWallColumn32(const AIdx: PInteger);
var
  LW: Pwallrenderinfo32_t;
  LWalls: Pbatchwallrenderinfo32_t;
  LNwalls: integer;
  LW_height: integer;
begin
  LWalls := @TRendererWall32Local.wallcache[AIdx^];
  LNwalls := LWalls.numwalls;
  LW_height := TRendererTallColumnDrawers.dc_height;
  if LNwalls > 0 then
    if (LWalls.walls[LNwalls - 1].dc_x + 1 <> TRendererColumnDrawers.dc_x) or (LWalls.dc_height <> LW_height) then
    begin
      R_FlashWallColumns32(AIdx);
      LWalls := @TRendererWall32Local.wallcache[AIdx^];
      LNwalls := 0;
    end;

  LW := @LWalls.walls[LNwalls];
  LW.dc_source32 := TRendererColumnDrawers.dc_source32;
  LW.dc_texturefactorbits := TRendererColumnDrawers.dc_texturefactorbits;
  LW.dc_yh := TRendererColumnDrawers.dc_yh;
  LW.dc_yl := TRendererColumnDrawers.dc_yl;
  LW.dc_x := TRendererColumnDrawers.dc_x;
  LW.dc_iscale := TRendererColumnDrawers.dc_iscale;
  LW.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  LW.dc_lightlevel := TRendererColumnDrawers.dc_lightlevel;
  LW.dc_fog := TRendererColumnDrawers.dc_fog; // JVAL: Mars fog sectors
  LWalls.dc_height := LW_height;
  inc(LWalls.numwalls);
  if LWalls.numwalls = MAXBATCHWALLS then
  begin
    if TSystemRoutines.usemultithread then
      TRendererWall32Local.R_AddWallsToCache32(AIdx)
    else
    begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
      if TRendererTallColumnDrawers.dc_height = 128 then
        TRendererWallBatch32.R_DrawBatchColumnHi8_128(LWalls)
      else if TRendererTallColumnDrawers.dc_height = 256 then
        TRendererWallBatch32.R_DrawBatchColumnHi8_256(LWalls)
      else if TRendererTallColumnDrawers.dc_height = 512 then
        TRendererWallBatch32.R_DrawBatchColumnHi8_512(LWalls)
      else
{$ENDIF}
        TRendererWallBatch32.R_DrawBatchColumnHi8_TC(LWalls);
      LWalls.numwalls := 0;
    end
  end;
end;

//==============================================================================
//
// _wall_thread_worker32
//
//==============================================================================
class function TRendererWall32Local._wall_thread_worker32(AParms: Pwallthreadparms32_t): integer; stdcall;
var
  LStart, LStop, LPart: integer;
  LI: integer;
begin
  while AParms.start <= AParms.stop do
  begin
    R_RenderWall32(@wallcache[AParms.start]);
    TThreadRoutines.ThreadInc(AParms.start);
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
        R_RenderWall32(@wallcache[LI]);
    end
    else if LPart < 1 then
      Break;
  end;

  result := 0;
end;

//==============================================================================
//
// R_InitWallsCache32
//
//==============================================================================
class procedure TRendererWall32.R_InitWallsCache32;
var
  LI: integer;
begin
  TRendererWall32Local.wallcache := nil;
  TRendererWall32Local.wallcachesize := 0;
  TRendererWall32Local.wallcacherealsize := 0;
  TRendererWall32Local.R_GrowWallsCache32;
  midwalls32 := 0;
  lowerwalls32 := 1;
  upperwalls32 := 2;
  midwalls32b := 3;
  lowerwalls32b := 4;
  upperwalls32b := 5;
  TRendererWall32Local.wallcache[midwalls32].numwalls := 0;
  TRendererWall32Local.wallcache[lowerwalls32].numwalls := 0;
  TRendererWall32Local.wallcache[upperwalls32].numwalls := 0;
  TRendererWall32Local.wallcache[midwalls32b].numwalls := 0;
  TRendererWall32Local.wallcache[lowerwalls32b].numwalls := 0;
  TRendererWall32Local.wallcache[upperwalls32b].numwalls := 0;
  TRendererWall32Local.wallcachesize := 6;

  if force_numwallrenderingthreads_32bit > 0 then
    TRendererWall32Local.numwallthreads32 := force_numwallrenderingthreads_32bit
  else
    TRendererWall32Local.numwallthreads32 := TSystemRoutines.I_GetNumCPUs - 1;

  if TRendererWall32Local.numwallthreads32 < 1 then
    TRendererWall32Local.numwallthreads32 := 1
  else if TRendererWall32Local.numwallthreads32 > MAXWALLTHREADS32 then
    TRendererWall32Local.numwallthreads32 := MAXWALLTHREADS32;

  TRendererWall32Local.default_numwallrenderingthreads_32bit := TRendererWall32Local.numwallthreads32;
  for LI := 0 to TRendererWall32Local.numwallthreads32 - 1 do
    TRendererWall32Local.wallthreads32[LI] := TDThread.Create(@TRendererWall32Local._wall_thread_worker32);
end;

//==============================================================================
//
// R_ShutDownWallsCache32
//
//==============================================================================
class procedure TRendererWall32.R_ShutDownWallsCache32;
var
  LI: integer;
begin
  for LI := 0 to TRendererWall32Local.numwallthreads32 - 1 do
    TRendererWall32Local.wallthreads32[LI].Free;

  TDelphiRoutines.memfree(Pointer(TRendererWall32Local.wallcache), TRendererWall32Local.wallcacherealsize * SizeOf(batchwallrenderinfo32_t));
end;

//==============================================================================
//
// R_ClearWallsCache32
//
//==============================================================================
class procedure TRendererWall32.R_ClearWallsCache32;
begin
  midwalls32 := 0;
  lowerwalls32 := 1;
  upperwalls32 := 2;
  // JVAL: 3d Floors
  midwalls32b := 3;
  lowerwalls32b := 4;
  upperwalls32b := 5;
  TRendererWall32Local.wallcachesize := 6;
end;

//==============================================================================
//
// R_RenderMultiThreadWalls32
//
//==============================================================================
class procedure TRendererWall32.R_RenderMultiThreadWalls32;
var
  LI: integer;
  LNewnumthreads: integer;
  LStep: float;
begin
  if force_numwallrenderingthreads_32bit > 0 then
  begin
    if force_numwallrenderingthreads_32bit <> TRendererWall32Local.numwallthreads32 then
    begin
      LNewnumthreads := force_numwallrenderingthreads_32bit;
      if LNewnumthreads > MAXWALLTHREADS32 then
      begin
        LNewnumthreads := MAXWALLTHREADS32;
        force_numwallrenderingthreads_32bit := MAXWALLTHREADS32;
      end;
    end
    else
      LNewnumthreads := TRendererWall32Local.numwallthreads32;
  end
  else
    LNewnumthreads := TRendererWall32Local.default_numwallrenderingthreads_32bit;

  if LNewnumthreads <= 0 then
  begin
    LNewnumthreads := TSystemRoutines.I_GetNumCPUs - 1;
    if LNewnumthreads <= 0 then
      LNewnumthreads := 1;
  end;

  if LNewnumthreads <> TRendererWall32Local.numwallthreads32 then
  begin
    for LI := TRendererWall32Local.numwallthreads32 to LNewnumthreads - 1 do
      TRendererWall32Local.wallthreads32[LI] := TDThread.Create(@TRendererWall32Local._wall_thread_worker32);
    for LI := LNewnumthreads to TRendererWall32Local.numwallthreads32 - 1 do
      TRendererWall32Local.wallthreads32[LI].Free;
    TRendererWall32Local.numwallthreads32 := LNewnumthreads;
  end;

  LStep := TRendererWall32Local.wallcachesize / TRendererWall32Local.numwallthreads32;
  TRendererWall32Local.parms[0].start := 0;
  for LI := 1 to TRendererWall32Local.numwallthreads32 - 1 do
    TRendererWall32Local.parms[LI].start := Round(LStep * LI);
  for LI := 0 to TRendererWall32Local.numwallthreads32 - 2 do
    TRendererWall32Local.parms[LI].stop := TRendererWall32Local.parms[LI + 1].start - 1;
  TRendererWall32Local.parms[TRendererWall32Local.numwallthreads32 - 1].stop := TRendererWall32Local.wallcachesize - 1;

  for LI := 0 to TRendererWall32Local.numwallthreads32 - 2 do
    TRendererWall32Local.parms[LI].next := @TRendererWall32Local.parms[LI + 1];
  TRendererWall32Local.parms[TRendererWall32Local.numwallthreads32 - 1].next := @TRendererWall32Local.parms[0];

  for LI := 0 to TRendererWall32Local.numwallthreads32 - 1 do
    if TRendererWall32Local.parms[LI].start <= TRendererWall32Local.parms[LI].stop then
      TRendererWall32Local.wallthreads32[LI].Activate(@TRendererWall32Local.parms[LI]);
end;

//==============================================================================
//
// R_WaitWallsCache32
//
//==============================================================================
class procedure TRendererWall32.R_WaitWallsCache32;
var
  LI: integer;
begin
  // The workers wake the waiter with an event: no polling loop
  for LI := 0 to TRendererWall32Local.numwallthreads32 - 1 do
    TRendererWall32Local.wallthreads32[LI].Wait;
end;

end.
