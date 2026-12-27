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
//  DESCRIPTION:
//   System specific interface stuff.
//   GDI DOOM graphics
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_video;

{$I Doom32.inc}

interface

uses
  SysUtils,
  Windows,
  d_delphi,
  DelphiDoom.Video.Intf,
  DelphiDoom.Video.ModeChanger.Intf,
  DelphiDoom.Engine.RunMode.Intf,
  DelphiDoom.Engine.Video.FramePresenter.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TVideoOutputRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variable first
      fixstallhack: boolean = true;
      r_blitmultiplier: integer = 1;
  strict private
    class function I_DisplayModes: IDisplayModeCatalog; static;
    class function I_ModeChanger: IVideoModeChanger; static;
    class procedure I_FinishUpdate8_64; static;
    class function I_FinishUpdate8_64a(AP: pointer): integer; stdcall; static;
  public
    /// <summary>
    ///   Receives the frame presenter, the resolution changer and the run mode (with a window or without one:
    ///   -nowindow) from the composition root
    /// </summary>
    class procedure I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter;
      const AResolution: IEngineDisplayResolution; const ARunMode: IEngineRunMode); static;
    /// <summary>Receives the catalog of the screen modes from the composition root</summary>
    class procedure I_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog); static;
    /// <summary>Sets up the window, the video mode and the frame buffer</summary>
    class procedure I_InitGraphics; static;
    /// <summary>Switches between windowed and full screen modes</summary>
    class procedure I_ChangeFullScreen(const ANewmode: integer); static;
    /// <summary>Restores the desktop resolution and frees the frame buffer</summary>
    class procedure I_ShutDownGraphics; static;
    /// <summary>Converts the palette with the current gamma</summary>
    class procedure I_SetPalette(const APalette: PByteArray); static;
    /// <summary>Converts the 8 bit screen into the 32 bit frame</summary>
    class procedure I_BlitBuffer; static;
    /// <summary>Presents the frame in the window</summary>
    class procedure I_FinishUpdate; static;
    /// <summary>Copies the current screen as 32 bit pixels</summary>
    class procedure I_ReadScreen32(ADest: pointer); static;
    /// <summary>Builds the table of pixel pairs used by the 8 bit conversion</summary>
    class procedure I_SetPalette64; static;
  end;

implementation

uses
  doomdef,
  mt_utils,
  i_system,
  i_main,
  i_mainwindow,
  r_hires,
  v_data,
  v_video,
  DelphiDoom.Video.BlitSlices,
  DelphiDoom.Video.Factory,
  DelphiDoom.Video.ScreenLayout,
  DelphiDoom.Video.Types,
  DelphiDoom.Engine.Video.ModeHost;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TVideoOutputData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (I_ConfigureDisplayModes)
      video_displaymodes: IDisplayModeCatalog = nil;
      // given by the composition root (I_ConfigureVideoOutput)
      video_presenter: IEngineFramePresenter = nil;
      video_resolution: IEngineDisplayResolution = nil;
      video_runmode: IEngineRunMode = nil;
      // the sequences of the full screen modes (DelphiDoom.Video.ModeChanger): made at the first use, they need the
      // display modes and the resolution given by the composition root
      video_modechanger: IVideoModeChanger = nil;
    class var
      graphics_started: boolean;
      screen: PLongWordArray;
      oscreen: pointer;
      allocscreensize: integer;
      curpal64: array[0..$FFFF] of Int64;
  end;

type
  finishupdate8param_t = record // stile-ok: S06 historic record name
    start, finish: integer;
  end;
  Pfinishupdate8param_t = ^finishupdate8param_t;

//==============================================================================
//
// I_ConfigureVideoOutput
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter;
  const AResolution: IEngineDisplayResolution; const ARunMode: IEngineRunMode);
begin
  TVideoOutputData.video_presenter := APresenter;
  TVideoOutputData.video_resolution := AResolution;
  TVideoOutputData.video_runmode := ARunMode;
end;

//==============================================================================
//
// I_ConfigureDisplayModes
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  TVideoOutputData.video_displaymodes := ACatalog;
end;

//==============================================================================
//
// I_DisplayModes
//
//==============================================================================
class function TVideoOutputRoutines.I_DisplayModes: IDisplayModeCatalog;
begin
  if not Assigned(TVideoOutputData.video_displaymodes) then
    I_Error('I_ConfigureDisplayModes() was not called: the display modes are missing');
  result := TVideoOutputData.video_displaymodes;
end;

//==============================================================================
//
// I_ModeChanger
//
//==============================================================================
class function TVideoOutputRoutines.I_ModeChanger: IVideoModeChanger;
begin
  if not Assigned(TVideoOutputData.video_modechanger) then
  begin
    if not Assigned(TVideoOutputData.video_resolution) or not Assigned(TVideoOutputData.video_runmode) then
      I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');
    TVideoOutputData.video_modechanger := TVideoFactory.CreateModeChanger(
      TEngineVideoModeHost.Create(I_DisplayModes, TVideoOutputData.video_resolution,
        function: Boolean
        begin
          Result := TVideoOutputRoutines.fixstallhack;
        end, TVideoOutputData.video_runmode));
  end;
  Result := TVideoOutputData.video_modechanger;
end;

//==============================================================================
//
// I_ShutDownGraphics
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ShutDownGraphics;
begin
  // the screen goes back to the resolution of the desktop
  if Assigned(TVideoOutputData.video_modechanger) then
    TVideoOutputData.video_modechanger.Release;
  TVideoOutputData.graphics_started := false;
  if Assigned(TVideoOutputData.video_displaymodes) then
    TVideoOutputData.video_displaymodes.Clear;
  TDelphiRoutines.memfree(TVideoOutputData.oscreen, TVideoOutputData.allocscreensize);
end;

//==============================================================================
// I_SetPalette64
//
// JVAL: Create extended pallete of int64 values for fast update in 8 bid color mode
//
//==============================================================================
class procedure TVideoOutputRoutines.I_SetPalette64;
var
  LIdx: twobytes_t;
  LPitem: twolongwords_t;
  LI, LJ: integer;
begin
  for LI := 0 to 255 do
  begin
    LIdx.byte1 := LI;
    LPitem.longword1 := TVideoRoutines.curpal[LI];
    for LJ := 0 to 255 do
    begin
      LIdx.byte2 := LJ;
      LPitem.longword2 := TVideoRoutines.curpal[LJ];
      TVideoOutputData.curpal64[PWord(@LIdx)^] := PInt64(@LPitem)^;
    end;
  end;
end;

//==============================================================================
//
// I_FinishUpdate8_64
//
//==============================================================================
class procedure TVideoOutputRoutines.I_FinishUpdate8_64;
var
  LDest: PInt64;
  LSrc: PWord;
  LSrcstop: PByte;
begin
  LSrc := @(TVideoDataRoutines.screens[SCN_FG][0]);
  LSrcstop := @(TVideoDataRoutines.screens[SCN_FG][TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - 1]);

  LDest := @TVideoOutputData.screen[0];
  while NativeInt(LSrc) < NativeInt(LSrcstop) do
  begin
    LDest^ := TVideoOutputData.curpal64[LSrc^];
    inc(LDest);
    inc(LSrc);
  end;
end;

//==============================================================================
//
// I_FinishUpdate8_64a
//
//==============================================================================
class function TVideoOutputRoutines.I_FinishUpdate8_64a(AP: pointer): integer; stdcall;
var
  LDest: PInt64;
  LSrc: PWord;
  LSrcstop: PByte;
begin
  LSrc := @(TVideoDataRoutines.screens[SCN_FG][Pfinishupdate8param_t(AP).start]);
  LSrcstop := @(TVideoDataRoutines.screens[SCN_FG][Pfinishupdate8param_t(AP).finish]);

  LDest := @TVideoOutputData.screen[Pfinishupdate8param_t(AP).start];
  while NativeInt(LSrc) < NativeInt(LSrcstop) do
  begin
    LDest^ := TVideoOutputData.curpal64[LSrc^];
    inc(LDest);
    inc(LSrc);
  end;
  result := 0;
end;

//==============================================================================
//
// I_BlitBuffer
//
//==============================================================================
class procedure TVideoOutputRoutines.I_BlitBuffer;
var
  LP: array[0..7] of finishupdate8param_t;
  LSlicecount: integer;
  LSlice: TVideoBlitSlice;
  LI: integer;
begin
  if (TGameWindowRoutines.hMainWnd = 0) or not Assigned(TVideoDataRoutines.screens[SCN_FG]) or not Assigned(TVideoDataRoutines.screen32) then
    exit;

  // In 32 bit mode the renderer draws directly in the frame: nothing to do.
  // The desktop depth does not matter: GDI converts the 32 bit frame when it shows it
  if TRendererHires.videomode <> vm32bit then
  begin
    if TSystemRoutines.usemultithread then
    begin
      // The bounds of the slices are TVideoBlitSlices (Framework\Sistema\Video); the conversion loops stay here
      LSlicecount := TVideoBlitSlices.SliceCount(TSystemRoutines.I_GetNumCPUs);
      for LI := 0 to LSlicecount - 1 do
      begin
        LSlice := TVideoBlitSlices.Slice(TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT, LSlicecount, LI);
        LP[LI].start := LSlice.Start;
        LP[LI].finish := LSlice.Finish;
      end;
      case LSlicecount of
        2:
          TWorkerRoutines.MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1]
          );
        3:
          TWorkerRoutines.MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[2]
          );
        4:
          TWorkerRoutines.MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[2],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[3]
          );
      else
        TWorkerRoutines.MT_Execute(
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[2],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[3],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[4],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[5],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[6],
          @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[7]
        );
      end;
    end
    else
      TVideoOutputRoutines.I_FinishUpdate8_64;
  end;
end;
//==============================================================================
//
// I_FinishUpdate
//
//==============================================================================
class procedure TVideoOutputRoutines.I_FinishUpdate;
var
  LDestrect: TRect;
begin
  I_BlitBuffer;

  if not Assigned(TVideoOutputData.video_presenter) then
    I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');

  r_blitmultiplier := TDelphiRoutines.GetIntegerInRange(r_blitmultiplier, 1, 4);

  // the frame goes to the client area of the window, stretched when the window has another size
  LDestrect.Left := 0;
  LDestrect.Top := 0;
  LDestrect.Right := TGameDefState.WINDOWWIDTH;
  LDestrect.Bottom := TGameDefState.WINDOWHEIGHT;

  // the position of the window is saved in the configuration
  if TGameDefState.soft_fullscreen = FULLSCREEN_OFF then
    TGameWindowRoutines.I_GetWindowPosition(TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos);

  TVideoOutputData.video_presenter.Present(TVideoDataRoutines.screen32, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, LDestrect, r_blitmultiplier);
end;

//==============================================================================
//
// Palette stuff.
//
// I_SetPalette
//
//==============================================================================
class procedure TVideoOutputRoutines.I_SetPalette(const APalette: PByteArray);
begin
  TSystemRoutines.I_VideoServices.Palette.Convert(System.PByte(APalette), System.PByte(@TVideoRoutines.gammatable[TVideoRoutines.usegamma]), System.PCardinal(@TVideoRoutines.curpal[0]));
  if TRendererHires.videomode = vm8bit then
    I_SetPalette64;
end;

//==============================================================================
// I_InitGraphics
//
// Called by D_DoomMain,
// determines the hardware configuration
// and sets up the video mode
//
//==============================================================================
class procedure TVideoOutputRoutines.I_InitGraphics;
begin
  if TVideoOutputData.graphics_started then
    exit;

  if not Assigned(TVideoOutputData.video_presenter) or not Assigned(TVideoOutputData.video_resolution) then
    I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');

  ShowWindow(TGameWindowRoutines.hMainWnd, SW_SHOW);
  UpdateWindow(TGameWindowRoutines.hMainWnd);

  TConsolePrinter.Printf('I_InitGraphics: Initializing the GDI display.'#13#10);

  TVideoOutputRoutines.I_DisplayModes.Refresh(MAXWIDTH, MAXHEIGHT);

  // the window, the full screen mode and the resolution: DelphiDoom.Video.ModeChanger
  TVideoOutputRoutines.I_ModeChanger.Initialize(TGameDefState.soft_fullscreen);

  // The frame is always 32 bits: GDI converts it to the depth of the desktop
  TVideoOutputData.allocscreensize := TVideoScreenLayout.FrameBufferSize(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
  TVideoOutputData.screen := TDelphiRoutines.mallocA(TVideoOutputData.allocscreensize, $10000, TVideoOutputData.oscreen); // JVAL: Memory padding may increase performance until 4%
  TVideoDataRoutines.screen32 := TVideoOutputData.screen;

  TVideoOutputData.graphics_started := true;
end;

//==============================================================================
//
// I_ChangeFullScreen
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ChangeFullScreen(const ANewmode: integer);
begin
  TVideoOutputRoutines.I_ModeChanger.ChangeFullScreen(ANewmode, TGameDefState.soft_fullscreen);
end;

//==============================================================================
//
// I_ReadScreen32
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ReadScreen32(ADest: pointer);
var
  LI: integer;
  LDestl: PLongWord;
  LSrc: PByte;
begin
  if TRendererHires.videomode = vm8bit then
  begin
    LSrc := @(TVideoDataRoutines.screens[SCN_FG]^);
    LDestl := ADest;
    for LI := 0 to TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - 1 do
    begin
      LDestl^ := TVideoRoutines.curpal[LSrc^];
      inc(LDestl);
      inc(LSrc);
    end;
  end
  else
    TWorkerRoutines.MT_memcpy(ADest, TVideoDataRoutines.screen32, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * SizeOf(Cardinal));
end;

end.
