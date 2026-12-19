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
//  Multithreading wall rendering - 8 bit color
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_wall8;

interface

uses
  d_delphi,
  m_fixed,
  r_cache_walls;

type
  wallrenderinfo8_t = record
    dc_source: PByteArray;
    dc_colormap: PByteArray;
    dc_yh, dc_yl, dc_x: Integer;
    dc_iscale: fixed_t;
    dc_texturemid: fixed_t;
  end;
  Pwallrenderinfo8_t = ^wallrenderinfo8_t;

  batchwallrenderinfo8_t = record
    numwalls: integer;
    dc_height: integer;
    walls: array[0..MAXBATCHWALLS - 1] of wallrenderinfo8_t;
  end;
  Pbatchwallrenderinfo8_t = ^batchwallrenderinfo8_t;

  batchwallrenderinfo8_tArray = array[0..$FFF] of batchwallrenderinfo8_t;
  Pbatchwallrenderinfo8_tArray = ^batchwallrenderinfo8_tArray;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererWall8 = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      force_numwallrenderingthreads_8bit: integer = 0;
    class var
      midwalls8: integer;
      lowerwalls8: integer;
      upperwalls8: integer;
      // JVAL: 3d Floors
      midwalls8b: integer;
      lowerwalls8b: integer;
      upperwalls8b: integer;
  public
    //==============================================================================
    //
    // R_StoreWallColumn8
    //
    //==============================================================================
    /// <summary>
    ///   Adds the wall column described by the dc_ registers to the batch at wallcache index AIdx^ (mid, lower or
    ///   upper walls). A batch is flushed when the column is not adjacent to the previous one, the texture height
    ///   changes or MAXBATCHWALLS columns are collected.
    /// </summary>
    class procedure R_StoreWallColumn8(const AIdx: PInteger); static;
    //==============================================================================
    //
    // R_FlashWallColumns8
    //
    //==============================================================================
    /// <summary>
    ///   Sends the batch at wallcache index AIdx^ for drawing, doing nothing if it is empty: queued for the worker
    ///   threads when multithreading is on, drawn at once otherwise.
    /// </summary>
    class procedure R_FlashWallColumns8(const AIdx: PInteger); static;
    //==============================================================================
    //
    // R_InitWallsCache8
    //
    //==============================================================================
    /// <summary>
    ///   Creates the cache of wall column batches (six entries for mid, lower and upper, with the 3D floor variants),
    ///   and starts the worker threads, one fewer than the cpus unless forced (at least 1, at most MAXWALLTHREADS8).
    /// </summary>
    class procedure R_InitWallsCache8; static;
    //==============================================================================
    //
    // R_ShutDownWallsCache8
    //
    //==============================================================================
    /// <summary>
    ///   Frees the wall worker threads and the memory of the wall cache at shutdown.
    /// </summary>
    class procedure R_ShutDownWallsCache8; static;
    //==============================================================================
    //
    // R_ClearWallsCache8
    //
    //==============================================================================
    /// <summary>
    ///   Resets the wall cache for a new frame: restores the six standard batch indexes and a cache size of 6.
    /// </summary>
    class procedure R_ClearWallsCache8; static;
    //==============================================================================
    //
    // R_RenderMultiThreadWalls8
    //
    //==============================================================================
    /// <summary>
    ///   Splits the wall cache batches among the worker threads (creating or freeing threads if the wanted number
    ///   changed) and activates each thread with its range; the threads draw the batches in parallel.
    /// </summary>
    class procedure R_RenderMultiThreadWalls8; static;
    //==============================================================================
    //
    // R_WaitWallsCache8
    //
    //==============================================================================
    /// <summary>
    ///   Waits until every wall worker thread has finished drawing its batches, so the frame can continue with the
    ///   next stage.
    /// </summary>
    class procedure R_WaitWallsCache8; static;
  end;

implementation

uses
  doomdef,
  i_system,
  i_threads,
  r_column,
  r_tallcolumn,
  r_draw,
  r_main;

type
  /// <summary>
  ///   The 8 bit batched wall columns (issue #266): the bodies are in R_Wall8_BatchFuncs.inc, one inclusion for each
  ///   texture height; static methods of this unit, no virtual call and no interface
  /// </summary>
  TRendererWallBatch8 = class sealed
  private
    class procedure R_DrawBatchColumn8_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn7_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn6_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn5_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn4_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn3_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn2_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn1_TC(const AWalls: Pbatchwallrenderinfo8_t); static;
{$IFNDEF OPTIMIZE_FOR_SIZE}
    class procedure R_DrawBatchColumn8_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn7_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn6_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn5_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn4_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn3_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn2_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn1_128(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn8_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn7_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn6_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn5_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn4_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn3_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn2_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn1_256(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn8_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn7_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn6_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn5_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn4_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn3_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn2_512(const AWalls: Pbatchwallrenderinfo8_t); static;
    class procedure R_DrawBatchColumn1_512(const AWalls: Pbatchwallrenderinfo8_t); static;
{$ENDIF}
  end;

{$IFNDEF OPTIMIZE_FOR_SIZE}

{$DEFINE WALL8_128}
{$UNDEF WALL8_256}
{$UNDEF WALL8_512}
{$UNDEF WALL8_TC}
{$I R_Wall8_BatchFuncs.inc}

{$UNDEF WALL8_128}
{$DEFINE WALL8_256}
{$UNDEF WALL8_512}
{$UNDEF WALL8_TC}
{$I R_Wall8_BatchFuncs.inc}

{$UNDEF WALL8_128}
{$UNDEF WALL8_256}
{$DEFINE WALL8_512}
{$UNDEF WALL8_TC}
{$I R_Wall8_BatchFuncs.inc}

{$ENDIF}

{$UNDEF WALL8_128}
{$UNDEF WALL8_256}
{$UNDEF WALL8_512}
{$DEFINE WALL8_TC}
{$I R_Wall8_BatchFuncs.inc}

const
  MAXWALLTHREADS8 = 256;

type
  Pwallthreadparms8_t = ^wallthreadparms8_t;
  wallthreadparms8_t = record
    start, stop: integer;
    next: Pwallthreadparms8_t;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererWall8Local = class sealed
  public
    class var
      wallcache: Pbatchwallrenderinfo8_tArray;
      wallcachesize: integer;
      wallcacherealsize: integer;
      wallthreads8: array[0..MAXWALLTHREADS8 - 1] of TDThread;
      numwallthreads8: Integer;
      default_numwallrenderingthreads_8bit: integer;
      parms: array[0..MAXWALLTHREADS8 - 1] of wallthreadparms8_t;
  public
    class procedure R_GrowWallsCache8; static;
    class procedure R_AddWallsToCache8(const AIdx: PInteger); static;
    class procedure R_RenderWall8(AWalls: Pbatchwallrenderinfo8_t); static;
    class function _wall_thread_worker8(AParms: Pwallthreadparms8_t): integer; stdcall; static;
  end;

//==============================================================================
//
// R_GrowWallsCache8
//
//==============================================================================
class procedure TRendererWall8Local.R_GrowWallsCache8;
begin
  if wallcachesize >= wallcacherealsize then
  begin
    TDelphiRoutines.realloc(Pointer(wallcache), wallcacherealsize * SizeOf(batchwallrenderinfo8_t), (64 + wallcacherealsize) * SizeOf(batchwallrenderinfo8_t));
    wallcacherealsize := wallcacherealsize + 64;
  end;
end;

//==============================================================================
//
// R_AddWallsToCache8
//
//==============================================================================
class procedure TRendererWall8Local.R_AddWallsToCache8(const AIdx: PInteger);
begin
  R_GrowWallsCache8;
  AIdx^ := wallcachesize;
  wallcache[wallcachesize].numwalls := 0;
  inc(wallcachesize);
end;

//==============================================================================
//
// R_RenderWall8
//
//==============================================================================
class procedure TRendererWall8Local.R_RenderWall8(AWalls: Pbatchwallrenderinfo8_t);
var
  LNwalls: integer;
{$IFNDEF OPTIMIZE_FOR_SIZE}
  LW_height: integer;
{$ENDIF}
begin
  LNwalls := AWalls.numwalls;
{$IFNDEF OPTIMIZE_FOR_SIZE}
  LW_height := AWalls.dc_height;
  if LW_height = 128 then
  begin
    if LNwalls = MAXBATCHWALLS then
    begin
      TRendererWallBatch8.R_DrawBatchColumn8_128(AWalls);
      AWalls.numwalls := 0;
    end
    else case LNwalls of
      7:
        begin
          TRendererWallBatch8.R_DrawBatchColumn7_128(AWalls);
          AWalls.numwalls := 0;
        end;
      6:
        begin
          TRendererWallBatch8.R_DrawBatchColumn6_128(AWalls);
          AWalls.numwalls := 0;
        end;
      5:
        begin
          TRendererWallBatch8.R_DrawBatchColumn5_128(AWalls);
          AWalls.numwalls := 0;
        end;
      4:
        begin
          TRendererWallBatch8.R_DrawBatchColumn4_128(AWalls);
          AWalls.numwalls := 0;
        end;
      3:
        begin
          TRendererWallBatch8.R_DrawBatchColumn3_128(AWalls);
          AWalls.numwalls := 0;
        end;
      2:
        begin
          TRendererWallBatch8.R_DrawBatchColumn2_128(AWalls);
          AWalls.numwalls := 0;
        end;
      1:
        begin
          TRendererWallBatch8.R_DrawBatchColumn1_128(AWalls);
          AWalls.numwalls := 0;
        end;
    end;
  end
  else if LW_height = 256 then
  begin
    if LNwalls = MAXBATCHWALLS then
    begin
      TRendererWallBatch8.R_DrawBatchColumn8_256(AWalls);
      AWalls.numwalls := 0;
    end
    else case LNwalls of
      7:
        begin
          TRendererWallBatch8.R_DrawBatchColumn7_256(AWalls);
          AWalls.numwalls := 0;
        end;
      6:
        begin
          TRendererWallBatch8.R_DrawBatchColumn6_256(AWalls);
          AWalls.numwalls := 0;
        end;
      5:
        begin
          TRendererWallBatch8.R_DrawBatchColumn5_256(AWalls);
          AWalls.numwalls := 0;
        end;
      4:
        begin
          TRendererWallBatch8.R_DrawBatchColumn4_256(AWalls);
          AWalls.numwalls := 0;
        end;
      3:
        begin
          TRendererWallBatch8.R_DrawBatchColumn3_256(AWalls);
          AWalls.numwalls := 0;
        end;
      2:
        begin
          TRendererWallBatch8.R_DrawBatchColumn2_256(AWalls);
          AWalls.numwalls := 0;
        end;
      1:
        begin
          TRendererWallBatch8.R_DrawBatchColumn1_256(AWalls);
          AWalls.numwalls := 0;
        end;
    end;
  end
  else if LW_height = 512 then
  begin
    if LNwalls = MAXBATCHWALLS then
    begin
      TRendererWallBatch8.R_DrawBatchColumn8_512(AWalls);
      AWalls.numwalls := 0;
    end
    else case LNwalls of
      7:
        begin
          TRendererWallBatch8.R_DrawBatchColumn7_512(AWalls);
          AWalls.numwalls := 0;
        end;
      6:
        begin
          TRendererWallBatch8.R_DrawBatchColumn6_512(AWalls);
          AWalls.numwalls := 0;
        end;
      5:
        begin
          TRendererWallBatch8.R_DrawBatchColumn5_512(AWalls);
          AWalls.numwalls := 0;
        end;
      4:
        begin
          TRendererWallBatch8.R_DrawBatchColumn4_512(AWalls);
          AWalls.numwalls := 0;
        end;
      3:
        begin
          TRendererWallBatch8.R_DrawBatchColumn3_512(AWalls);
          AWalls.numwalls := 0;
        end;
      2:
        begin
          TRendererWallBatch8.R_DrawBatchColumn2_512(AWalls);
          AWalls.numwalls := 0;
        end;
      1:
        begin
          TRendererWallBatch8.R_DrawBatchColumn1_512(AWalls);
          AWalls.numwalls := 0;
        end;
    end;
  end
  else
{$ENDIF}
  begin
    if LNwalls = MAXBATCHWALLS then
    begin
      TRendererWallBatch8.R_DrawBatchColumn8_TC(AWalls);
      AWalls.numwalls := 0;
    end
    else case LNwalls of
      7:
        begin
          TRendererWallBatch8.R_DrawBatchColumn7_TC(AWalls);
          AWalls.numwalls := 0;
        end;
      6:
        begin
          TRendererWallBatch8.R_DrawBatchColumn6_TC(AWalls);
          AWalls.numwalls := 0;
        end;
      5:
        begin
          TRendererWallBatch8.R_DrawBatchColumn5_TC(AWalls);
          AWalls.numwalls := 0;
        end;
      4:
        begin
          TRendererWallBatch8.R_DrawBatchColumn4_TC(AWalls);
          AWalls.numwalls := 0;
        end;
      3:
      begin
        TRendererWallBatch8.R_DrawBatchColumn3_TC(AWalls);
        AWalls.numwalls := 0;
      end;
      2:
        begin
          TRendererWallBatch8.R_DrawBatchColumn2_TC(AWalls);
          AWalls.numwalls := 0;
        end;
      1:
        begin
          TRendererWallBatch8.R_DrawBatchColumn1_TC(AWalls);
          AWalls.numwalls := 0;
        end;
    end;
  end;
end;

//==============================================================================
//
// R_FlashWallColumns8
//
//==============================================================================
class procedure TRendererWall8.R_FlashWallColumns8(const AIdx: PInteger);
var
  LWalls: Pbatchwallrenderinfo8_t;
begin
  LWalls := @TRendererWall8Local.wallcache[AIdx^];
  if LWalls.numwalls = 0 then
    exit;

  if TSystemRoutines.usemultithread then
  begin
    TRendererWall8Local.R_AddWallsToCache8(AIdx);
    exit;
  end;

  TRendererWall8Local.R_RenderWall8(LWalls);
end;

//==============================================================================
//
// R_StoreWallColumn8
//
//==============================================================================
class procedure TRendererWall8.R_StoreWallColumn8(const AIdx: PInteger);
var
  LW: Pwallrenderinfo8_t;
  LWalls: Pbatchwallrenderinfo8_t;
  LNwalls: integer;
  LW_height: integer;
begin
  LWalls := @TRendererWall8Local.wallcache[AIdx^];
  LNwalls := LWalls.numwalls;
  LW_height := TRendererTallColumnDrawers.dc_height;
  if LNwalls > 0 then
    if (LWalls.walls[LNwalls - 1].dc_x + 1 <> TRendererColumnDrawers.dc_x) or (LWalls.dc_height <> LW_height) then
    begin
      R_FlashWallColumns8(AIdx);
      LWalls := @TRendererWall8Local.wallcache[AIdx^];
      LNwalls := 0;
    end;

  LW := @LWalls.walls[LNwalls];
  LW.dc_source := TRendererColumnDrawers.dc_source;
  LW.dc_colormap := TRendererColumnDrawers.dc_colormap;
  LW.dc_yh := TRendererColumnDrawers.dc_yh;
  LW.dc_yl := TRendererColumnDrawers.dc_yl;
  LW.dc_x := TRendererColumnDrawers.dc_x;
  LW.dc_iscale := TRendererColumnDrawers.dc_iscale;
  LW.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  LWalls.dc_height := LW_height;
  inc(LWalls.numwalls);
  if LWalls.numwalls = MAXBATCHWALLS then
  begin
    if TSystemRoutines.usemultithread then
      TRendererWall8Local.R_AddWallsToCache8(AIdx)
    else
    begin
{$IFNDEF OPTIMIZE_FOR_SIZE}
      if TRendererTallColumnDrawers.dc_height = 128 then
        TRendererWallBatch8.R_DrawBatchColumn8_128(LWalls)
      else if TRendererTallColumnDrawers.dc_height = 256 then
        TRendererWallBatch8.R_DrawBatchColumn8_256(LWalls)
      else if TRendererTallColumnDrawers.dc_height = 512 then
        TRendererWallBatch8.R_DrawBatchColumn8_512(LWalls)
      else
{$ENDIF}
        TRendererWallBatch8.R_DrawBatchColumn8_TC(LWalls);
      LWalls.numwalls := 0;
    end
  end;
end;

//==============================================================================
//
// _wall_thread_worker8
//
//==============================================================================
class function TRendererWall8Local._wall_thread_worker8(AParms: Pwallthreadparms8_t): integer; stdcall;
var
  LStart, LStop, LPart: integer;
  LI: integer;
begin
  while AParms.start <= AParms.stop do
  begin
    R_RenderWall8(@wallcache[AParms.start]);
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
        R_RenderWall8(@wallcache[LI]);
    end
    else if LPart < 1 then
      Break;
  end;

  result := 0;
end;

//==============================================================================
//
// R_InitWallsCache8
//
//==============================================================================
class procedure TRendererWall8.R_InitWallsCache8;
var
  LI: integer;
begin
  TRendererWall8Local.wallcache := nil;
  TRendererWall8Local.wallcachesize := 0;
  TRendererWall8Local.wallcacherealsize := 0;
  TRendererWall8Local.R_GrowWallsCache8;
  midwalls8 := 0;
  lowerwalls8 := 1;
  upperwalls8 := 2;
  // JVAL: 3d Floors
  midwalls8b := 3;
  lowerwalls8b := 4;
  upperwalls8b := 5;
  TRendererWall8Local.wallcache[midwalls8].numwalls := 0;
  TRendererWall8Local.wallcache[lowerwalls8].numwalls := 0;
  TRendererWall8Local.wallcache[upperwalls8].numwalls := 0;
  TRendererWall8Local.wallcache[midwalls8b].numwalls := 0;
  TRendererWall8Local.wallcache[lowerwalls8b].numwalls := 0;
  TRendererWall8Local.wallcache[upperwalls8b].numwalls := 0;
  TRendererWall8Local.wallcachesize := 6;

  if force_numwallrenderingthreads_8bit > 0 then
    TRendererWall8Local.numwallthreads8 := force_numwallrenderingthreads_8bit
  else
    TRendererWall8Local.numwallthreads8 := TSystemRoutines.I_GetNumCPUs - 1;

  if TRendererWall8Local.numwallthreads8 < 1 then
    TRendererWall8Local.numwallthreads8 := 1
  else if TRendererWall8Local.numwallthreads8 > MAXWALLTHREADS8 then
    TRendererWall8Local.numwallthreads8 := MAXWALLTHREADS8;

  TRendererWall8Local.default_numwallrenderingthreads_8bit := TRendererWall8Local.numwallthreads8;
  for LI := 0 to TRendererWall8Local.numwallthreads8 - 1 do
    TRendererWall8Local.wallthreads8[LI] := TDThread.Create(@TRendererWall8Local._wall_thread_worker8);
end;

//==============================================================================
//
// R_ShutDownWallsCache8
//
//==============================================================================
class procedure TRendererWall8.R_ShutDownWallsCache8;
var
  LI: integer;
begin
  for LI := 0 to TRendererWall8Local.numwallthreads8 - 1 do
    TRendererWall8Local.wallthreads8[LI].Free;

  TDelphiRoutines.memfree(Pointer(TRendererWall8Local.wallcache), TRendererWall8Local.wallcacherealsize * SizeOf(batchwallrenderinfo8_t));
end;

//==============================================================================
//
// R_ClearWallsCache8
//
//==============================================================================
class procedure TRendererWall8.R_ClearWallsCache8;
begin
  midwalls8 := 0;
  lowerwalls8 := 1;
  upperwalls8 := 2;
  // JVAL: 3d Floors
  midwalls8b := 3;
  lowerwalls8b := 4;
  upperwalls8b := 5;
  TRendererWall8Local.wallcachesize := 6;
end;

//==============================================================================
//
// R_RenderMultiThreadWalls8
//
//==============================================================================
class procedure TRendererWall8.R_RenderMultiThreadWalls8;
var
  LI: integer;
  LNewnumthreads: integer;
  LStep: float;
begin
  if force_numwallrenderingthreads_8bit > 0 then
  begin
    if force_numwallrenderingthreads_8bit <> TRendererWall8Local.numwallthreads8 then
    begin
      LNewnumthreads := force_numwallrenderingthreads_8bit;
      if LNewnumthreads > MAXWALLTHREADS8 then
      begin
        LNewnumthreads := MAXWALLTHREADS8;
        force_numwallrenderingthreads_8bit := MAXWALLTHREADS8;
      end;
    end
    else
      LNewnumthreads := TRendererWall8Local.numwallthreads8;
  end
  else
    LNewnumthreads := TRendererWall8Local.default_numwallrenderingthreads_8bit;

  if LNewnumthreads <= 0 then
  begin
    LNewnumthreads := TSystemRoutines.I_GetNumCPUs - 1;
    if LNewnumthreads <= 0 then
      LNewnumthreads := 1;
  end;

  if LNewnumthreads <> TRendererWall8Local.numwallthreads8 then
  begin
    for LI := TRendererWall8Local.numwallthreads8 to LNewnumthreads - 1 do
      TRendererWall8Local.wallthreads8[LI] := TDThread.Create(@TRendererWall8Local._wall_thread_worker8);
    for LI := LNewnumthreads to TRendererWall8Local.numwallthreads8 - 1 do
      TRendererWall8Local.wallthreads8[LI].Free;
    TRendererWall8Local.numwallthreads8 := LNewnumthreads;
  end;

  LStep := TRendererWall8Local.wallcachesize / TRendererWall8Local.numwallthreads8;
  TRendererWall8Local.parms[0].start := 0;
  for LI := 1 to TRendererWall8Local.numwallthreads8 - 1 do
    TRendererWall8Local.parms[LI].start := Round(LStep * LI);
  for LI := 0 to TRendererWall8Local.numwallthreads8 - 2 do
    TRendererWall8Local.parms[LI].stop := TRendererWall8Local.parms[LI + 1].start - 1;
  TRendererWall8Local.parms[TRendererWall8Local.numwallthreads8 - 1].stop := TRendererWall8Local.wallcachesize - 1;

  for LI := 0 to TRendererWall8Local.numwallthreads8 - 2 do
    TRendererWall8Local.parms[LI].next := @TRendererWall8Local.parms[LI + 1];
  TRendererWall8Local.parms[TRendererWall8Local.numwallthreads8 - 1].next := @TRendererWall8Local.parms[0];

  for LI := 0 to TRendererWall8Local.numwallthreads8 - 1 do
    if TRendererWall8Local.parms[LI].start <= TRendererWall8Local.parms[LI].stop then
      TRendererWall8Local.wallthreads8[LI].Activate(@TRendererWall8Local.parms[LI]);
end;

//==============================================================================
//
// R_WaitWallsCache8
//
//==============================================================================
class procedure TRendererWall8.R_WaitWallsCache8;
var
  LI: integer;
begin
  // The workers wake the waiter with an event: no polling loop
  for LI := 0 to TRendererWall8Local.numwallthreads8 - 1 do
    TRendererWall8Local.wallthreads8[LI].Wait;
end;

end.
