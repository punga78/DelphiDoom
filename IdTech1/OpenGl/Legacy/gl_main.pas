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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  System specific interface stuff.
//  OpenGL DOOM graphics
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_main;

{$I Doom32.inc}

interface

uses
  SysUtils,
  Windows,
  d_delphi,
  DelphiDoom.Engine.Console.Intf,
  DelphiDoom.Video.Intf,
  DelphiDoom.Video.WindowMessages.Intf
{$IFNDEF HEXEN},
  DelphiDoom.Engine.Endoom.Intf
{$ENDIF};

//==============================================================================
//
// GL_ConfigureWindowMessages
// What the window does with its messages. The composition root calls it; without
// it GL_InitGraphics stops with I_Error
//
//==============================================================================
procedure GL_ConfigureWindowMessages(const AMessages: IVideoWindowMessages);

//==============================================================================
//
// GL_ConfigureDisplayModes
// The catalog of the screen modes, filled when the graphics start and cleared when they stop.
// The composition root calls it; without it GL_InitGraphics stops with I_Error
//
//==============================================================================
procedure GL_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);

{$IFNDEF HEXEN}
//==============================================================================
//
// GL_ConfigureEndoom
// The end screen, shown in a texture. The composition root calls it
//
//==============================================================================
procedure GL_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
{$ENDIF}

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
// I_FinishUpdate
//
//==============================================================================
procedure I_FinishUpdate;

//==============================================================================
//
// I_StartUpdate
//
//==============================================================================
procedure I_StartUpdate;

//==============================================================================
//
// I_ReadScreen32
//
//==============================================================================
procedure I_ReadScreen32(ADest: pointer);

//==============================================================================
//
// I_ReverseScreen
//
//==============================================================================
procedure I_ReverseScreen(const APixels: PLongWordArray);

//==============================================================================
//
// I_RestoreWindowPos
//
//==============================================================================
procedure I_RestoreWindowPos;

var
  fixstallhack: boolean = true;

//==============================================================================
//
// DoomMain
//
//==============================================================================
procedure DoomMain;

var
  NATIVEWIDTH: integer;
  NATIVEHEIGHT: integer;

//==============================================================================
//
// GL_ConfigureConsole
// The console, given by the composition root
//
//==============================================================================
procedure GL_ConfigureConsole(const AConsole: IEngineConsole);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The I_ names stay in the interface as delegates, chosen by the uses like i_video
  /// </summary>
  TGlMainRoutines = class sealed
  strict private
    class function GL_Console: IEngineConsole; static;
    class procedure I_EnableAltTab; static;
    class function WindowProc(AWindow: HWND; AMessage: UINT; AWParam: WPARAM;
      ALParam: LPARAM): LRESULT; stdcall; export; static;
  public
    /// <summary>Creates the window and the OpenGL context and loads the renderer</summary>
    class procedure GL_InitGraphics; static;
    /// <summary>Switches between window and full screen</summary>
    class procedure GL_ChangeFullScreen(const AFull: boolean); static;
    /// <summary>Changes the screen size while the game runs</summary>
    class function GL_SetDisplayMode(const ANewWidth, ANewHeight: integer; const AForce: boolean = false): boolean; static;
    /// <summary>Tells the user the screen size in use</summary>
    class procedure GL_NotifyDisplayMode; static;
    /// <summary>Closes the graphics</summary>
    class procedure I_ShutDownGraphics; static;
    /// <summary>Sets the video palette</summary>
    class procedure I_SetPalette(const APalette: PByteArray); static;
    /// <summary>Ends the frame: overlay, wipe and buffer swap</summary>
    class procedure I_FinishUpdate; static;
    /// <summary>Starts a frame</summary>
    class procedure I_StartUpdate; static;
    /// <summary>Copies the screen as 32 bit pixels</summary>
    class procedure I_ReadScreen32(ADest: pointer); static;
    /// <summary>Turns a copy of the screen upside down</summary>
    class procedure I_ReverseScreen(const APixels: PLongWordArray); static;
    /// <summary>Puts the window back in its saved position</summary>
    class procedure I_RestoreWindowPos; static;
    /// <summary>True when the OpenGL context exists</summary>
    class function GL_Initialized: boolean; static;
    /// <summary>Shows the back buffer</summary>
    class procedure GL_SwapBuffers; static;
    /// <summary>Entry point of the OpenGL program</summary>
    class procedure DoomMain; static;
  end;


implementation

uses
  am_map,
  c_con,
  doomdef,
  d_main,
  d_net,
  d_notifications,
  g_game,
  hu_stuff,
{$IFDEF DOOM}
  r_draw,
  st_stuff,
{$ENDIF}
{$IFDEF STRIFE}
  f_fade,
{$ELSE}
  f_wipe,
{$ENDIF}
  r_main,
  mt_utils,
  r_hires,
  i_mainwindow,
  i_system,
  m_argv,
  m_menu,
  psi_overlay,
  dglOpenGL,
  gl_render, // JVAL OPENGL
  gl_tex,
  gl_defs,
  DelphiDoom.Engine.GlContext,
  DelphiDoom.Engine.GlFrameEnder,
  DelphiDoom.GlContext.DisplayModeClamp,
  v_data,
  v_video;

var
  // given by the composition root
  gl_console_ref: IEngineConsole = nil;

const
  ERROR_OFFSET = 20;
  SMissingWindowMessages = 'GL_ConfigureWindowMessages() was not called: the window messages are missing';


procedure I_ShutDownGraphics;
begin
  TGlMainRoutines.I_ShutDownGraphics;
end;

procedure I_SetPalette(const APalette: PByteArray);
begin
  TGlMainRoutines.I_SetPalette(APalette);
end;

procedure I_FinishUpdate;
begin
  TGlMainRoutines.I_FinishUpdate;
end;

procedure I_StartUpdate;
begin
  TGlMainRoutines.I_StartUpdate;
end;

procedure I_ReadScreen32(ADest: pointer);
begin
  TGlMainRoutines.I_ReadScreen32(ADest);
end;

procedure I_ReverseScreen(const APixels: PLongWordArray);
begin
  TGlMainRoutines.I_ReverseScreen(APixels);
end;

procedure I_RestoreWindowPos;
begin
  TGlMainRoutines.I_RestoreWindowPos;
end;

procedure DoomMain;
begin
  TGlMainRoutines.DoomMain;
end;

//==============================================================================
//
// GL_ConfigureConsole
//
//==============================================================================
procedure GL_ConfigureConsole(const AConsole: IEngineConsole);
begin
  gl_console_ref := AConsole;
end;

//==============================================================================
//
// GL_Console
//
//==============================================================================
class function TGlMainRoutines.GL_Console: IEngineConsole;
begin
  if not Assigned(gl_console_ref) then
    I_Error('GL_ConfigureConsole() was not called: the console is missing');
  result := gl_console_ref;
end;


var
  // given by the composition root (GL_ConfigureWindowMessages, GL_ConfigureDisplayModes, GL_ConfigureEndoom)
  gl_windowmessages: IVideoWindowMessages = nil;
  gl_displaymodes: IDisplayModeCatalog = nil;
{$IFNDEF HEXEN}
  gl_endoom: IEngineEndoomScreen = nil;
{$ENDIF}

//==============================================================================
//
// GL_ConfigureWindowMessages
//
//==============================================================================
procedure GL_ConfigureWindowMessages(const AMessages: IVideoWindowMessages);
begin
  gl_windowmessages := AMessages;
end;

//==============================================================================
//
// GL_ConfigureDisplayModes
//
//==============================================================================
procedure GL_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  gl_displaymodes := ACatalog;
end;

{$IFNDEF HEXEN}
//==============================================================================
//
// GL_ConfigureEndoom
//
//==============================================================================
procedure GL_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
begin
  gl_endoom := AScreen;
end;
{$ENDIF}

var
  s_alttab_disabled: boolean = false;

var
  screen: PLongWordArray;
  oscreen: pointer;

//==============================================================================
//
// I_RestoreWindowPos
//
//==============================================================================
class procedure TGlMainRoutines.I_RestoreWindowPos;
var
  LDeltaWidth, LDeltaHeight: integer;
begin
  if not fullscreen then
  begin
    SetWindowLong(hMainWnd, GWL_STYLE, Longint(WINDOW_STYLE_W));
    SetWindowPos(hMainWnd, HWND_TOP, windowxpos, windowypos, SCREENWIDTH, SCREENHEIGHT, SWP_SHOWWINDOW);
    I_GetWindowClientOffset(LDeltaWidth, LDeltaHeight);
    SetWindowPos(hMainWnd, HWND_TOP, windowxpos, windowypos, SCREENWIDTH + LDeltaWidth,
      SCREENHEIGHT + LDeltaHeight, SWP_SHOWWINDOW);
  end
  else
  begin
    SetWindowLong(hMainWnd, GWL_STYLE, WINDOW_STYLE_FS);
    SetWindowPos(hMainWnd, HWND_NOTOPMOST, 0, 0, SCREENWIDTH, SCREENHEIGHT, SWP_SHOWWINDOW);
  end;
end;

//==============================================================================
//
// I_EnableAltTab
//
//==============================================================================
class procedure TGlMainRoutines.I_EnableAltTab;
var
  LOld: Boolean;
begin
  if s_alttab_disabled then
  begin
    if Win32Platform = VER_PLATFORM_WIN32_NT then
    begin
      if isLibrary then
        UnregisterHotKey(0, $C000)
      else
        UnregisterHotKey(0, 0)
    end
    else
      SystemParametersInfo(SPI_SCREENSAVERRUNNING, 0, @LOld, 0);

    s_alttab_disabled := false;
  end;
end;

var
  allocscreensize: integer;

var
  // the window and the rendering context: created by GL_InitGraphics, released by I_ShutDownGraphics, freed
  // when the program ends (R_ShutDownOpenGL still asks GL_Initialized after the context was released)
  gl_context: TEngineGlContext = nil;

//==============================================================================
//
// GL_Initialized
//
//==============================================================================
class function TGlMainRoutines.GL_Initialized: boolean;
begin
  result := Assigned(gl_context) and gl_context.Initialized;
end;

//==============================================================================
//
// GL_SwapBuffers
//
//==============================================================================
class procedure TGlMainRoutines.GL_SwapBuffers;
begin
  gl_context.SwapBuffers;
end;

var
  // the end of a frame (overlay, wipe, ENDOOM): created by GL_InitGraphics, freed when the program ends
  gl_frameender: TEngineGlFrameEnder = nil;

//==============================================================================
//
// I_ShutDownGraphics
//
//==============================================================================
class procedure TGlMainRoutines.I_ShutDownGraphics;
begin
  TGlTextureRoutines.gld_ShutDownTextures;
  if Assigned(gl_frameender) then
    gl_frameender.ReleaseTextures;
  if Assigned(gl_context) then
    gl_context.Close;
  TGlMainRoutines.I_EnableAltTab;
  if Assigned(gl_displaymodes) then
    gl_displaymodes.Clear;
  memfree(oscreen, allocscreensize);
end;

{$IFNDEF HEXEN}
var
  enterendoom: boolean = false;
{$ENDIF}

var
  wipe: boolean = false;

//==============================================================================
//
// I_StartUpdate
//
//==============================================================================
class procedure TGlMainRoutines.I_StartUpdate;
begin
  if not wipe then
  begin
    if Ord(TGameSession.GameState) <> wipegamestate then
{$IFNDEF HEXEN}
      if TGameSession.GameState <> GS_ENDOOM then
{$ENDIF}
      begin
        wipe := true;
{$IFDEF STRIFE}TFadeRoutines.fade_StartScreen
{$ELSE}wipe_StartScreen
{$ENDIF};
        wipegamestate := Ord(TGameSession.GameState);
      end;
  end;
//  else
//    printf('I_StartUpdate(): fuck!');
end;

var
  oldfullscreen: integer = -1;

//==============================================================================
//
// I_FinishUpdate
//
//==============================================================================
class procedure TGlMainRoutines.I_FinishUpdate;
var
  LWipeStart: integer;
  LNowTime: integer;
  LTics: integer;
  LDone: boolean;
begin
  if (hMainWnd = 0) or not Assigned(screens[SCN_FG]) or not Assigned(screen32) then
    exit;

  if intval(fullscreen) <> oldfullscreen then
  begin
    D_NotifyGLDisplayMode;
    oldfullscreen := intval(fullscreen);
  end;

  if not fullscreen then
    I_GetWindowPosition(windowxpos, windowypos);

{$IFNDEF HEXEN}
  if (TGameSession.GameState = GS_ENDOOM) or enterendoom then
  begin
    enterendoom := true;
    gl_frameender.FinishEndoom;
    exit;
  end;
{$ENDIF}

  gl_frameender.FinishOverlay(not wipe);  // Will also flush

  if not wipe then
    exit;

  // wipe update
{$IFDEF STRIFE}
  TFadeRoutines.fade_EndScreen;
{$ELSE}
  wipe_EndScreen;
{$ENDIF}

  wipedisplay := true;
  LWipeStart := I_GetTime - 1;

  firstinterpolation := true;

  repeat
    repeat
      LNowTime := I_GetTime;
      LTics := LNowTime - LWipeStart;
      I_WaitVBL(1);
    until LTics <> 0;
    LWipeStart := LNowTime;
    LDone :=
{$IFDEF STRIFE}TFadeRoutines.fade_Ticker
{$ELSE}wipe_Ticker
{$ENDIF}(LTics);
    MT_ZeroMemory(screen32, V_GetScreenWidth(SCN_FG) * V_GetScreenHeight(SCN_FG) * 4);
    TMenuRoutines.M_Drawer;         // Menu is drawn even on top of wipes
    TGlMainRoutines.GL_Console.Draw;         // Console draw on top of wipes and menus
    gl_frameender.FinishWipe;
    THudRoutines.HU_DoFPSStuff;
  until LDone;
{$IFDEF STRIFE}
  TFadeRoutines.fade_ClearMemory;
{$ELSE}
  wipe_ClearMemory;
{$ENDIF}
  wipedisplay := false;
  wipe := false;
end;

//==============================================================================
//
// Palette stuff.
//
// I_SetPalette
//
//==============================================================================
class procedure TGlMainRoutines.I_SetPalette(const APalette: PByteArray);
begin
  I_VideoServices.Palette.Convert(System.PByte(APalette), System.PByte(@gammatable[usegamma]),
    System.PCardinal(@curpal[0]));
end;

//==============================================================================
//
// WindowProc
//
//==============================================================================
class function TGlMainRoutines.WindowProc(AWindow: HWND; AMessage: UINT; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT; stdcall; export;
begin
  // no handler only after the finalization of the units: the window behaves like any other
  if Assigned(gl_windowmessages) then
    if gl_windowmessages.Handle(AWindow, AMessage, AWParam, fullscreen, Result) then
      Exit;

  Result := DefWindowProc(AWindow, AMessage, AWParam, ALParam);
end;

//==============================================================================
// GL_InitGraphics
//
// Called by D_DoomMain,
// determines the hardware configuration
// and sets up the video mode
//
//==============================================================================
class procedure TGlMainRoutines.GL_InitGraphics;
begin
  printf('GL_InitGraphics: Initializing OpenGL.'#13#10);

  if not Assigned(gl_windowmessages) then
    I_Error(SMissingWindowMessages);
  if not Assigned(gl_displaymodes) then
    I_Error('GL_ConfigureDisplayModes() was not called: the display modes are missing');
  gl_displaymodes.Refresh(MAXWIDTH, MAXHEIGHT);

  if not Assigned(gl_context) then
    gl_context := TEngineGlContext.Create;
  gl_context.Open(TFNWndProc(@TGlMainRoutines.WindowProc));

  if not Assigned(gl_frameender) then
    gl_frameender := TEngineGlFrameEnder.Create(TGlMainRoutines.GL_Console
{$IFNDEF HEXEN}, gl_endoom
{$ENDIF});

  // Ensure the OpenGL window is resized properly
  TEngineGlContext.ResizeViewport;
  TEngineGlContext.InitState;

  TGlRenderRoutines.gld_Init(SCREENWIDTH, SCREENHEIGHT);

  allocscreensize := 2048 * (1536 + ERROR_OFFSET) * SizeOf(LongWord) and not (4095);
  screen := mallocA(allocscreensize, $10000, oscreen); // JVAL: Memory padding may increase performance until 4%
  screen32 := screen;
  // malloc does not clear the memory: the overlay texture (GLDRAWTEXWIDTH x GLDRAWTEXHEIGHT) is uploaded
  // from the start of this buffer and its size is bigger than the part the engine draws on, so
  // the rest of the texture was whatever the heap had (it changed from a run to another)
  ZeroMemory(screen, allocscreensize - $10000);

  gl_frameender.CreateOverlayTexture;
  gl_frameender.ResetHudFilter;

  GL_NotifyDisplayMode;
end;

//==============================================================================
//
// GL_ChangeFullScreen
//
//==============================================================================
class procedure TGlMainRoutines.GL_ChangeFullScreen(const AFull: boolean);
begin
  I_RestoreWindowPos;
  gl_context.ApplyFullScreen(AFull);
  I_RestoreWindowPos;
end;

//==============================================================================
//
// GL_SetDisplayMode
//
//==============================================================================
class function TGlMainRoutines.GL_SetDisplayMode(const ANewWidth, ANewHeight: integer; const AForce: boolean = false): boolean;
var
  LWidth, LHeight: integer;
  LLimits: TGlDisplayModeLimits;
begin
  result := false;

  if not AForce then
    if (SCREENWIDTH = ANewWidth) and (SCREENHEIGHT = ANewHeight) then
      exit;

  LLimits.MinWidth := MINWIDTH;
  LLimits.MaxWidth := MAXWIDTH;
  LLimits.MinHeight := MINHEIGHT;
  LLimits.MaxHeight := MAXHEIGHT;
  TGlDisplayModeClamp.Clamp(ANewWidth, ANewHeight, LLimits, LWidth, LHeight);

  if AForce or (SCREENWIDTH <> LWidth) or (SCREENHEIGHT <> LHeight) then
  begin
    MT_WaitTasks;           // Wait for running tasks to stop
    AM_Stop;                // Stop the automap

    SCREENWIDTH := LWidth;
    SCREENHEIGHT := LHeight;

    V_ReInit;
    gl_frameender.DeleteOverlayTexture;
    gl_frameender.CreateOverlayTexture;

    GL_ChangeFullScreen(fullscreen);

    TEngineGlContext.ResizeViewport;
    TEngineGlContext.InitState;
    glViewport(0, 0, SCREENWIDTH, SCREENHEIGHT);

    AM_Start;               // Start the automap
    TGlMainRoutines.GL_Console.AdjustScreenSize;
    TRendererMain.R_ExecuteSetViewSize;   // Set-up new SCREENWIDTH & SCREENHEIGHT
    overlay.ReCalcOverlayLookUp;
    result := true;
  end;
end;

//==============================================================================
//
// GL_NotifyDisplayMode
//
//==============================================================================
class procedure TGlMainRoutines.GL_NotifyDisplayMode;
begin
  GL_ChangeFullScreen(fullscreen);

  TEngineGlContext.ResizeViewport;
  TEngineGlContext.InitState;
  glViewport(0, 0, SCREENWIDTH, SCREENHEIGHT);
end;

//==============================================================================
//
// I_ReadScreen32
//
//==============================================================================
class procedure TGlMainRoutines.I_ReadScreen32(ADest: pointer);
begin
  glReadPixels(0, 0, SCREENWIDTH, SCREENHEIGHT, GL_BGRA, GL_UNSIGNED_BYTE, ADest);
end;

//==============================================================================
//
// I_ReverseScreen
//
//==============================================================================
class procedure TGlMainRoutines.I_ReverseScreen(const APixels: PLongWordArray);
var
  LSource, LTarget: PLongWordArray;
  LPixel: LongWord;
  LRow, LColumn: integer;
begin
  for LRow := 0 to SCREENHEIGHT div 2 do
  begin
    LSource := @APixels[LRow * SCREENWIDTH];
    LTarget := @APixels[(SCREENHEIGHT - LRow - 1) * SCREENWIDTH];
    for LColumn := 0 to SCREENWIDTH - 1 do
    begin
      LPixel := LTarget[LColumn];
      LTarget[LColumn] := LSource[LColumn];
      LSource[LColumn] := LPixel;
    end;
  end;
end;

//==============================================================================
//
// DoomMain
//
//==============================================================================
class procedure TGlMainRoutines.DoomMain;
begin
  I_SetDPIAwareness;

  NATIVEWIDTH := I_ScreenWidth;
  NATIVEHEIGHT := I_ScreenHeight;

  TMainRoutines.D_DoomMain;
end;

initialization

finalization
  FreeAndNil(gl_frameender);
  FreeAndNil(gl_context);

end.
