{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - parallel work of the software renderer                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Parallel;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_visplanes;

type
  /// <summary>
  ///   The parallel work of the single thread frame of the software renderer (issue #269, E19), on only with
  ///   -renderparallel N. The frame stays the one of R_DoRenderPlayerView_SingleThread; R_DrawPlanes stores the flat
  ///   spans in the span cache of the multithread renderer (r_flat8/r_flat32) and N threads of MT_Iterate
  ///   (Framework\Threading) draw them, each one a set of rows in the order of the cache, so every pixel gets its
  ///   planes in the order of the single thread frame. A sky or a sloped plane, drawn at once, first waits for the
  ///   spans stored before it; at the end the stage waits for all of them, and what follows (3D floors, masked
  ///   things, player sprites) is drawn in the main thread on a finished picture. Nothing here is per column, span
  ///   or pixel: a few calls per frame and one per sky or sloped plane.
  ///   The walls stay in the main thread: the queue of r_wall8/r_wall32 keeps the batches in the order they were
  ///   opened, not in the one the single thread frame draws them, two batches can share a pixel (the first row of
  ///   a_f2_map02 of Freedoom 2) and the order is decided inside R_StoreWallColumn8/32 and R_FlashWallColumns8/32,
  ///   the per column routines that this switch must not change. With usemultithread on, the old multithread frame
  ///   runs and the option does nothing
  /// </summary>
  TEngineRendererParallel = class sealed
  strict private
    class var
      FThreadCount: Integer;
      FParallelSpan: PProcedure;
      FParallelRippleSpan: PProcedure;
      FParallelSpanWorker: PPointerParmProcedure;
      FParallelRippleSpanWorker: PPointerParmProcedure;
      FSavedMultithread: Boolean;
      FSavedSpan: PProcedure;
      FSavedBaseSpan: PProcedure;
      FSavedRippleSpan: PProcedure;
      FSavedSpanWorker: PPointerParmProcedure;
      FSavedBaseSpanWorker: PPointerParmProcedure;
      FSavedRippleSpanWorker: PPointerParmProcedure;
    class procedure BeginFlats; static;
    class procedure FlushSpans; static;
    class procedure EndFlats; static;
    class function DrawsAtOnce(const APlane: Pvisplane_t): Boolean; static;
  public
    /// <summary>
    ///   Reads -renderparallel N from the command line (R_Init); without the option the parallel work stays off.
    ///   A value that is not a number from 2 gives a warning and leaves it off
    /// </summary>
    class procedure ConfigureFromCommandLine; static;
    /// <summary>
    ///   Turns the parallel work on with AThreadCount workers (2..16), or off with 0
    /// </summary>
    class procedure Configure(const AThreadCount: Integer); static;
    /// <summary>The number of workers, 0 when the parallel work is off</summary>
    class function ThreadCount: Integer; static;
    /// <summary>True when -renderparallel was given</summary>
    class function Enabled: Boolean; static;
    /// <summary>
    ///   Takes the span functions that the multithread renderer uses at the detail level ADetail (the ones that
    ///   store a span in the cache, and the workers that draw it) from the table of the drawing functions, then
    ///   applies the table again for the single thread frame. Called after R_SetRenderingFunctions
    /// </summary>
    class procedure CaptureSpanFunctions(const ADetail: Integer); static;
    /// <summary>
    ///   R_DrawPlanes with the flat spans stored in the span cache and drawn by the workers. A plane that draws at
    ///   once (a sky, a slope) first waits for the spans stored before it, so every pixel gets its planes in the
    ///   order of R_DrawPlanes; the call returns when every span is drawn
    /// </summary>
    class procedure DrawPlanes; static;
  end;

implementation

uses
  doomdef,
  i_system,
  m_argv,
  r_defs,
  r_fake3d,
  r_flat8,
  r_flat32,
  r_hires,
  r_plane,
  r_sky,
  r_slopes,
  r_main,
  DelphiDoom.Engine.Renderer.FunctionTable,
  DelphiDoom.Renderer.ParallelOptions;

const
  // PL_SKYFLAT of r_plane, declared only for Doom
  SKY_FLAT_BIT = $80000000;
  SInvalidThreadCount = 'R_InitParallelRendering(): "%s" is not a number of threads from %d, the parallel work stays off';
  SParallelOn = 'R_InitParallelRendering(): %d threads for the flats'#13#10;

{ TEngineRendererParallel }

//==============================================================================
//
// TEngineRendererParallel.ConfigureFromCommandLine
//
//==============================================================================
class procedure TEngineRendererParallel.ConfigureFromCommandLine;
var
  LIndex: Integer;
  LText: string;
  LCount: Integer;
begin
  LIndex := TArgvRoutines.M_CheckParm(TRendererParallelOptions.ParameterName);
  if LIndex <= 0 then
    Exit;
  LText := '';
  if LIndex < TArgvRoutines.myargc - 1 then
    LText := TArgvRoutines.myargv[LIndex + 1];
  if TRendererParallelOptions.TryParseThreadCount(LText, LCount) then
    Configure(LCount)
  else
    TSystemRoutines.I_Warning(SInvalidThreadCount, [LText, TRendererParallelOptions.MinThreadCount]);
end;

//==============================================================================
//
// TEngineRendererParallel.Configure
//
//==============================================================================
class procedure TEngineRendererParallel.Configure(const AThreadCount: Integer);
begin
  FThreadCount := AThreadCount;
  if FThreadCount > 0 then
  begin
    TDelphiRoutines.printf(SParallelOn, [FThreadCount]);
    // the table was already applied by R_InitData: take the span functions now
    CaptureSpanFunctions(TRendererHires.setdetail);
  end;
end;

//==============================================================================
//
// TEngineRendererParallel.ThreadCount
//
//==============================================================================
class function TEngineRendererParallel.ThreadCount: Integer;
begin
  Result := FThreadCount;
end;

//==============================================================================
//
// TEngineRendererParallel.Enabled
//
//==============================================================================
class function TEngineRendererParallel.Enabled: Boolean;
begin
  Result := FThreadCount > 0;
end;

//==============================================================================
//
// TEngineRendererParallel.CaptureSpanFunctions
//
//==============================================================================
class procedure TEngineRendererParallel.CaptureSpanFunctions(const ADetail: Integer);
var
  LMultithread: Boolean;
begin
  LMultithread := TSystemRoutines.usemultithread;
  TSystemRoutines.usemultithread := True;
  TEngineRendererFunctionTable.Apply(ADetail);
  FParallelSpan := TRendererMain.basespanfunc;
  FParallelRippleSpan := TRendererMain.ripplespanfunc;
  FParallelSpanWorker := TRendererMain.basespanfuncMT;
  FParallelRippleSpanWorker := TRendererMain.ripplespanfuncMT;
  TSystemRoutines.usemultithread := LMultithread;
  // the same table with the same flags: every variable is again the one of the single thread frame
  TEngineRendererFunctionTable.Apply(ADetail);
end;

//==============================================================================
//
// TEngineRendererParallel.BeginFlats
//
//==============================================================================
class procedure TEngineRendererParallel.BeginFlats;
begin
  // usemultithread makes the 32 bit flat cache flush the stored spans before it reuses a slot (R_ReadDS32Cache)
  FSavedMultithread := TSystemRoutines.usemultithread;
  TSystemRoutines.usemultithread := True;
  FSavedSpan := TRendererMain.spanfunc;
  FSavedBaseSpan := TRendererMain.basespanfunc;
  FSavedRippleSpan := TRendererMain.ripplespanfunc;
  FSavedSpanWorker := TRendererMain.spanfuncMT;
  FSavedBaseSpanWorker := TRendererMain.basespanfuncMT;
  FSavedRippleSpanWorker := TRendererMain.ripplespanfuncMT;
  // R_DrawPlane takes spanfunc and spanfuncMT from these four for every plane; the slopes keep drawing at once
  TRendererMain.spanfunc := FParallelSpan;
  TRendererMain.basespanfunc := FParallelSpan;
  TRendererMain.ripplespanfunc := FParallelRippleSpan;
  TRendererMain.spanfuncMT := FParallelSpanWorker;
  TRendererMain.basespanfuncMT := FParallelSpanWorker;
  TRendererMain.ripplespanfuncMT := FParallelRippleSpanWorker;
end;

//==============================================================================
//
// TEngineRendererParallel.FlushSpans
//
//==============================================================================
class procedure TEngineRendererParallel.FlushSpans;
begin
  // by rows, not by ranges of the cache as R_RenderMultiThreadFlats8/32: if two planes share a pixel the
  // row keeps the order of the cache, that is the one of R_DrawPlanes. MT_Iterate returns when every
  // thread has finished; an empty cache returns at once
  if TRendererHires.videomode = vm8bit then
    TRendererFlats8.R_RenderRowsParallelFlats8(FThreadCount)
  else
    TRendererFlats32.R_RenderRowsParallelFlats32(FThreadCount);
end;

//==============================================================================
//
// TEngineRendererParallel.DrawsAtOnce
//
//==============================================================================
class function TEngineRendererParallel.DrawsAtOnce(const APlane: Pvisplane_t): Boolean;
var
  LSpan: PProcedure;
begin
  // the sky test of R_DoDrawPlane (the bit is set only by Doom, in the other games it is never there: a wait more,
  // never a wait less) and the slopes, drawn with the slope functions of the single thread frame
  Result := (APlane.renderflags and SRF_SLOPED <> 0) or (APlane.picnum = TRendererSky.skyflatnum) or
    (APlane.picnum and SKY_FLAT_BIT <> 0);
  if Result then
    Exit;
  // a flat whose span function draws at once even in the multithread table (the fog of 32 bit spans is one: the
  // row of the table is the same with and without usemultithread)
  if APlane.renderflags and SRF_RIPPLE <> 0 then
    LSpan := FParallelRippleSpan
  else
    LSpan := FParallelSpan;
  Result := (@LSpan <> @TRendererFlats8.R_StoreFlatSpan8) and (@LSpan <> @TRendererFlats32.R_StoreFlatSpan32);
end;

//==============================================================================
//
// TEngineRendererParallel.DrawPlanes
//
//==============================================================================
class procedure TEngineRendererParallel.DrawPlanes;
var
  LIndex: Integer;
  LPlane: Pvisplane_t;
begin
  BeginFlats;
  try
    // the loop of R_DrawPlanes, with its first line
    TRendererPlane.checkfake3dspanpresent := TRendererFake3D.usefake3d and TGameDefState.zaxisshift and
      Assigned(TRendererFake3D.fake3dspanpresent);
    for LIndex := 0 to TRendererPlane.lastvisplane - 1 do
    begin
      LPlane := @TRendererPlane.visplanes[LIndex];
      // a sky or a slope can share pixels with a flat stored before it
      if DrawsAtOnce(LPlane) then
        FlushSpans;
      if LPlane.renderflags and SRF_SLOPED = 0 then
        TRendererPlane.R_DoDrawPlane(LPlane)
      else
        TRendererSlopes.R_DoDrawSlope(LPlane);
    end;
  finally
    EndFlats;
  end;
end;

//==============================================================================
//
// TEngineRendererParallel.EndFlats
//
//==============================================================================
class procedure TEngineRendererParallel.EndFlats;
begin
  try
    FlushSpans;
  finally
    TRendererMain.spanfunc := FSavedSpan;
    TRendererMain.basespanfunc := FSavedBaseSpan;
    TRendererMain.ripplespanfunc := FSavedRippleSpan;
    TRendererMain.spanfuncMT := FSavedSpanWorker;
    TRendererMain.basespanfuncMT := FSavedBaseSpanWorker;
    TRendererMain.ripplespanfuncMT := FSavedRippleSpanWorker;
    TSystemRoutines.usemultithread := FSavedMultithread;
  end;
end;

end.
