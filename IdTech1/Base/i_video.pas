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
  DelphiDoom.Engine.Video.FramePresenter.Intf;

//==============================================================================
//
// I_ConfigureVideoOutput
// Where the frame goes (the window) and who changes the resolution of the screen.
// The composition root calls it; without it I_InitGraphics stops with I_Error
//
//==============================================================================
procedure I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter;
  const AResolution: IEngineDisplayResolution);

//==============================================================================
//
// I_ConfigureDisplayModes
// The catalog of the screen modes, filled when the graphics start and cleared when they stop.
// The composition root calls it; without it I_InitGraphics stops with I_Error
//
//==============================================================================
procedure I_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);

//==============================================================================
// I_InitGraphics
//
// Called by D_DoomMain,
// determines the hardware configuration
// and sets up the video mode
//
//==============================================================================
procedure I_InitGraphics;

//==============================================================================
//
// I_ChangeFullScreen
//
//==============================================================================
procedure I_ChangeFullScreen(const ANewmode: integer);

//==============================================================================
//
// I_ShutDownGraphics
//
//==============================================================================
procedure I_ShutDownGraphics;

//==============================================================================
// I_SetPalette
//
// Takes full 8 bit values.
//
//==============================================================================
procedure I_SetPalette(const APalette: PByteArray);

//==============================================================================
//
// IV_SetPalette
//
//==============================================================================
procedure IV_SetPalette(const APalette: PByteArray);

//==============================================================================
//
// I_BlitBuffer
//
//==============================================================================
procedure I_BlitBuffer;

//==============================================================================
//
// I_FinishUpdate
//
//==============================================================================
procedure I_FinishUpdate;

//==============================================================================
//
// I_ReadScreen32
//
//==============================================================================
procedure I_ReadScreen32(ADest: pointer);

//==============================================================================
//
// I_SetPalette64
//
//==============================================================================
procedure I_SetPalette64;

var
  fixstallhack: boolean = true;
  r_blitmultiplier: integer = 1;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TVideoOutputRoutines = class sealed
  strict private
    class function I_DisplayModes: IDisplayModeCatalog; static;
    class function I_ModeChanger: IVideoModeChanger; static;
    class procedure I_FinishUpdate8_64; static;
    class function I_FinishUpdate8_64a(AP: pointer): integer; stdcall; static;
  public
    /// <summary>Receives the frame presenter and the resolution changer from the composition root</summary>
    class procedure I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter;
      const AResolution: IEngineDisplayResolution); static;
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
    /// <summary>Converts the palette and gives it to the video unit too</summary>
    class procedure IV_SetPalette(const APalette: PByteArray); static;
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

var
  // given by the composition root (I_ConfigureDisplayModes)
  video_displaymodes: IDisplayModeCatalog = nil;
  // given by the composition root (I_ConfigureVideoOutput)
  video_presenter: IEngineFramePresenter = nil;
  video_resolution: IEngineDisplayResolution = nil;

type
  finishupdate8param_t = record // stile-ok: S06 historic record name
    start, finish: integer;
  end;
  Pfinishupdate8param_t = ^finishupdate8param_t;

procedure I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter; const AResolution: IEngineDisplayResolution);
begin
  TVideoOutputRoutines.I_ConfigureVideoOutput(APresenter, AResolution);
end;

procedure I_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  TVideoOutputRoutines.I_ConfigureDisplayModes(ACatalog);
end;

procedure I_InitGraphics;
begin
  TVideoOutputRoutines.I_InitGraphics;
end;

procedure I_ChangeFullScreen(const ANewmode: integer);
begin
  TVideoOutputRoutines.I_ChangeFullScreen(ANewmode);
end;

procedure I_ShutDownGraphics;
begin
  TVideoOutputRoutines.I_ShutDownGraphics;
end;

procedure I_SetPalette(const APalette: PByteArray);
begin
  TVideoOutputRoutines.I_SetPalette(APalette);
end;

procedure IV_SetPalette(const APalette: PByteArray);
begin
  TVideoOutputRoutines.IV_SetPalette(APalette);
end;

procedure I_BlitBuffer;
begin
  TVideoOutputRoutines.I_BlitBuffer;
end;

procedure I_FinishUpdate;
begin
  TVideoOutputRoutines.I_FinishUpdate;
end;

procedure I_ReadScreen32(ADest: pointer);
begin
  TVideoOutputRoutines.I_ReadScreen32(ADest);
end;

procedure I_SetPalette64;
begin
  TVideoOutputRoutines.I_SetPalette64;
end;

//==============================================================================
//
// I_ConfigureVideoOutput
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ConfigureVideoOutput(const APresenter: IEngineFramePresenter;
  const AResolution: IEngineDisplayResolution);
begin
  video_presenter := APresenter;
  video_resolution := AResolution;
end;

//==============================================================================
//
// I_ConfigureDisplayModes
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  video_displaymodes := ACatalog;
end;

//==============================================================================
//
// I_DisplayModes
//
//==============================================================================
class function TVideoOutputRoutines.I_DisplayModes: IDisplayModeCatalog;
begin
  if not Assigned(video_displaymodes) then
    I_Error('I_ConfigureDisplayModes() was not called: the display modes are missing');
  result := video_displaymodes;
end;

var
  graphics_started: boolean = false;
  // the sequences of the full screen modes (DelphiDoom.Video.ModeChanger): made at the first use, they need the
  // display modes and the resolution given by the composition root
  video_modechanger: IVideoModeChanger = nil;

var
  screen: PLongWordArray;
  oscreen: pointer;

var
  allocscreensize: integer;

//==============================================================================
//
// I_ModeChanger
//
//==============================================================================
class function TVideoOutputRoutines.I_ModeChanger: IVideoModeChanger;
begin
  if not Assigned(video_modechanger) then
  begin
    if not Assigned(video_resolution) then
      I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');
    video_modechanger := TVideoFactory.CreateModeChanger(
      TEngineVideoModeHost.Create(I_DisplayModes, video_resolution,
        function: Boolean
        begin
          Result := fixstallhack;
        end));
  end;
  Result := video_modechanger;
end;

//==============================================================================
//
// I_ShutDownGraphics
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ShutDownGraphics;
begin
  // the screen goes back to the resolution of the desktop
  if Assigned(video_modechanger) then
    video_modechanger.Release;
  graphics_started := false;
  if Assigned(video_displaymodes) then
    video_displaymodes.Clear;
  memfree(oscreen, allocscreensize);
end;

var
  curpal64: array[0..$FFFF] of Int64;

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
    LPitem.longword1 := curpal[LI];
    for LJ := 0 to 255 do
    begin
      LIdx.byte2 := LJ;
      LPitem.longword2 := curpal[LJ];
      curpal64[PWord(@LIdx)^] := PInt64(@LPitem)^;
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
  LSrc := @(screens[SCN_FG][0]);
  LSrcstop := @(screens[SCN_FG][SCREENWIDTH * SCREENHEIGHT - 1]);

  LDest := @screen[0];
  while NativeInt(LSrc) < NativeInt(LSrcstop) do
  begin
    LDest^ := curpal64[LSrc^];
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
  LSrc := @(screens[SCN_FG][Pfinishupdate8param_t(AP).start]);
  LSrcstop := @(screens[SCN_FG][Pfinishupdate8param_t(AP).finish]);

  LDest := @screen[Pfinishupdate8param_t(AP).start];
  while NativeInt(LSrc) < NativeInt(LSrcstop) do
  begin
    LDest^ := curpal64[LSrc^];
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
  if (hMainWnd = 0) or not Assigned(screens[SCN_FG]) or not Assigned(screen32) then
    exit;

  // In 32 bit mode the renderer draws directly in the frame: nothing to do.
  // The desktop depth does not matter: GDI converts the 32 bit frame when it shows it
  if videomode <> vm32bit then
  begin
    if usemultithread then
    begin
      // The bounds of the slices are TVideoBlitSlices (Framework\Video); the conversion loops stay here
      LSlicecount := TVideoBlitSlices.SliceCount(I_GetNumCPUs);
      for LI := 0 to LSlicecount - 1 do
      begin
        LSlice := TVideoBlitSlices.Slice(SCREENWIDTH * SCREENHEIGHT, LSlicecount, LI);
        LP[LI].start := LSlice.Start;
        LP[LI].finish := LSlice.Finish;
      end;
      case LSlicecount of
        2:
          MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1]
          );
        3:
          MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[2]
          );
        4:
          MT_Execute(
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[0],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[1],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[2],
            @TVideoOutputRoutines.I_FinishUpdate8_64a, @LP[3]
          );
      else
        MT_Execute(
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

  if not Assigned(video_presenter) then
    I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');

  r_blitmultiplier := TDelphiRoutines.GetIntegerInRange(r_blitmultiplier, 1, 4);

  // the frame goes to the client area of the window, stretched when the window has another size
  LDestrect.Left := 0;
  LDestrect.Top := 0;
  LDestrect.Right := WINDOWWIDTH;
  LDestrect.Bottom := WINDOWHEIGHT;

  // the position of the window is saved in the configuration
  if fullscreen = FULLSCREEN_OFF then
    I_GetWindowPosition(windowxpos, windowypos);

  video_presenter.Present(screen32, SCREENWIDTH, SCREENHEIGHT, LDestrect, r_blitmultiplier);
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
  I_VideoServices.Palette.Convert(System.PByte(APalette), System.PByte(@gammatable[usegamma]), System.PCardinal(@curpal[0]));
  if videomode = vm8bit then
    I_SetPalette64;
end;

//==============================================================================
//
// IV_SetPalette
//
//==============================================================================
class procedure TVideoOutputRoutines.IV_SetPalette(const APalette: PByteArray);
begin
  I_VideoServices.Palette.Convert(System.PByte(APalette), System.PByte(@gammatable[usegamma]), System.PCardinal(@curpal[0]));
  if videomode = vm8bit then
    I_SetPalette64;
  V_SetPalette(APalette);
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
  if graphics_started then
    exit;

  if not Assigned(video_presenter) or not Assigned(video_resolution) then
    I_Error('I_ConfigureVideoOutput() was not called: the video output is missing');

  ShowWindow(hMainWnd, SW_SHOW);
  UpdateWindow(hMainWnd);

  printf('I_InitGraphics: Initializing the GDI display.'#13#10);

  TVideoOutputRoutines.I_DisplayModes.Refresh(MAXWIDTH, MAXHEIGHT);

  // the window, the full screen mode and the resolution: DelphiDoom.Video.ModeChanger
  TVideoOutputRoutines.I_ModeChanger.Initialize(fullscreen);

  // The frame is always 32 bits: GDI converts it to the depth of the desktop
  allocscreensize := TVideoScreenLayout.FrameBufferSize(SCREENWIDTH, SCREENHEIGHT);
  screen := TDelphiRoutines.mallocA(allocscreensize, $10000, oscreen); // JVAL: Memory padding may increase performance until 4%
  screen32 := screen;

  graphics_started := true;
end;

//==============================================================================
//
// I_ChangeFullScreen
//
//==============================================================================
class procedure TVideoOutputRoutines.I_ChangeFullScreen(const ANewmode: integer);
begin
  TVideoOutputRoutines.I_ModeChanger.ChangeFullScreen(ANewmode, fullscreen);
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
  if videomode = vm8bit then
  begin
    LSrc := @(screens[SCN_FG]^);
    LDestl := ADest;
    for LI := 0 to SCREENWIDTH * SCREENHEIGHT - 1 do
    begin
      LDestl^ := curpal[LSrc^];
      inc(LDestl);
      inc(LSrc);
    end;
  end
  else
    MT_memcpy(ADest, screen32, SCREENWIDTH * SCREENHEIGHT * SizeOf(LongWord));
end;

end.
