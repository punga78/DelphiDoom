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
// GL_ConfigureConsole
// The console, given by the composition root
//
//==============================================================================
procedure GL_ConfigureConsole(const AConsole: IEngineConsole);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. I_ShutDownGraphics, I_SetPalette, I_FinishUpdate and I_ReadScreen32 have a
  ///   software twin in i_video: they are called on the name of this class, never through a free routine with the
  ///   same name, so that the two renderers can be linked in one program (issue #252)
  /// </summary>
  TGlMainRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // the option fixstallhack of the software renderer, kept for the file and the menu (OpenGL does not read it);
      // named apart from the variable of i_video (issue #252)
      soft_fixstallhack: boolean = true;
    class var
      // the size of the desktop when the program starts; named apart from NATIVEWIDTH and NATIVEHEIGHT of i_main
      // (issue #252)
      GLNATIVEWIDTH: integer;
      GLNATIVEHEIGHT: integer;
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
    /// <summary>
    ///   Entry point of the OpenGL program, called by the GL*32.dpr on the name of this class (DoomMain of i_main is
    ///   the software twin)
    /// </summary>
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

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlMainData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root
      gl_console_ref: IEngineConsole = nil;
      // given by the composition root (GL_ConfigureWindowMessages, GL_ConfigureDisplayModes, GL_ConfigureEndoom)
      gl_windowmessages: IVideoWindowMessages = nil;
      gl_displaymodes: IDisplayModeCatalog = nil;
{$IFNDEF HEXEN}
      gl_endoom: IEngineEndoomScreen = nil;
{$ENDIF}
      oldfullscreen: integer = -1;
    class var
      s_alttab_disabled: boolean;
      screen: PLongWordArray;
      oscreen: pointer;
      allocscreensize: integer;
      // the window and the rendering context: created by GL_InitGraphics, released by I_ShutDownGraphics, freed
      // when the program ends (R_ShutDownOpenGL still asks GL_Initialized after the context was released)
      gl_context: TEngineGlContext;
      // the end of a frame (overlay, wipe, ENDOOM): created by GL_InitGraphics, freed when the program ends
      gl_frameender: TEngineGlFrameEnder;
{$IFNDEF HEXEN}
      enterendoom: boolean;
{$ENDIF}
      wipe: boolean;
  end;

const
  ERROR_OFFSET = 20;
  SMissingWindowMessages = 'GL_ConfigureWindowMessages() was not called: the window messages are missing';


//==============================================================================
//
// GL_ConfigureConsole
//
//==============================================================================
procedure GL_ConfigureConsole(const AConsole: IEngineConsole);
begin
  TGlMainData.gl_console_ref := AConsole;
end;

//==============================================================================
//
// GL_Console
//
//==============================================================================
class function TGlMainRoutines.GL_Console: IEngineConsole;
begin
  if not Assigned(TGlMainData.gl_console_ref) then
    I_Error('GL_ConfigureConsole() was not called: the console is missing');
  result := TGlMainData.gl_console_ref;
end;


//==============================================================================
//
// GL_ConfigureWindowMessages
//
//==============================================================================
procedure GL_ConfigureWindowMessages(const AMessages: IVideoWindowMessages);
begin
  TGlMainData.gl_windowmessages := AMessages;
end;

//==============================================================================
//
// GL_ConfigureDisplayModes
//
//==============================================================================
procedure GL_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  TGlMainData.gl_displaymodes := ACatalog;
end;

{$IFNDEF HEXEN}
//==============================================================================
//
// GL_ConfigureEndoom
//
//==============================================================================
procedure GL_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
begin
  TGlMainData.gl_endoom := AScreen;
end;
{$ENDIF}

//==============================================================================
//
// I_RestoreWindowPos
//
//==============================================================================
class procedure TGlMainRoutines.I_RestoreWindowPos;
var
  LDeltaWidth, LDeltaHeight: integer;
begin
  if not TGameDefState.gl_fullscreen then
  begin
    SetWindowLong(TGameWindowRoutines.hMainWnd, GWL_STYLE, Integer(WINDOW_STYLE_W));
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_TOP, TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, SWP_SHOWWINDOW);
    TGameWindowRoutines.I_GetWindowClientOffset(LDeltaWidth, LDeltaHeight);
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_TOP, TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos, TGameDefState.SCREENWIDTH + LDeltaWidth,
      TGameDefState.SCREENHEIGHT + LDeltaHeight, SWP_SHOWWINDOW);
  end
  else
  begin
    SetWindowLong(TGameWindowRoutines.hMainWnd, GWL_STYLE, WINDOW_STYLE_FS);
    SetWindowPos(TGameWindowRoutines.hMainWnd, HWND_NOTOPMOST, 0, 0, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, SWP_SHOWWINDOW);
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
  if TGlMainData.s_alttab_disabled then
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

    TGlMainData.s_alttab_disabled := false;
  end;
end;

//==============================================================================
//
// GL_Initialized
//
//==============================================================================
class function TGlMainRoutines.GL_Initialized: boolean;
begin
  result := Assigned(TGlMainData.gl_context) and TGlMainData.gl_context.Initialized;
end;

//==============================================================================
//
// GL_SwapBuffers
//
//==============================================================================
class procedure TGlMainRoutines.GL_SwapBuffers;
begin
  TGlMainData.gl_context.SwapBuffers;
end;

//==============================================================================
//
// I_ShutDownGraphics
//
//==============================================================================
class procedure TGlMainRoutines.I_ShutDownGraphics;
begin
  TGlTextureRoutines.gld_ShutDownTextures;
  if Assigned(TGlMainData.gl_frameender) then
    TGlMainData.gl_frameender.ReleaseTextures;
  if Assigned(TGlMainData.gl_context) then
    TGlMainData.gl_context.Close;
  TGlMainRoutines.I_EnableAltTab;
  if Assigned(TGlMainData.gl_displaymodes) then
    TGlMainData.gl_displaymodes.Clear;
  TDelphiRoutines.memfree(TGlMainData.oscreen, TGlMainData.allocscreensize);
end;

//==============================================================================
//
// I_StartUpdate
//
//==============================================================================
class procedure TGlMainRoutines.I_StartUpdate;
begin
  if not TGlMainData.wipe then
  begin
    if Ord(TGameSession.GameState) <> TMainRoutines.wipegamestate then
{$IFNDEF HEXEN}
      if TGameSession.GameState <> GS_ENDOOM then
{$ENDIF}
      begin
        TGlMainData.wipe := true;
{$IFDEF STRIFE}TFadeRoutines.fade_StartScreen
{$ELSE}TWipeRoutines.wipe_StartScreen
{$ENDIF};
        TMainRoutines.wipegamestate := Ord(TGameSession.GameState);
      end;
  end;
//  else
//    printf('I_StartUpdate(): fuck!');
end;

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
  if (TGameWindowRoutines.hMainWnd = 0) or not Assigned(TVideoDataRoutines.screens[SCN_FG]) or not Assigned(TVideoDataRoutines.screen32) then
    exit;

  if TDelphiRoutines.intval(TGameDefState.gl_fullscreen) <> TGlMainData.oldfullscreen then
  begin
    D_NotifyGLDisplayMode;
    TGlMainData.oldfullscreen := TDelphiRoutines.intval(TGameDefState.gl_fullscreen);
  end;

  if not TGameDefState.gl_fullscreen then
    TGameWindowRoutines.I_GetWindowPosition(TGameWindowRoutines.windowxpos, TGameWindowRoutines.windowypos);

{$IFNDEF HEXEN}
  if (TGameSession.GameState = GS_ENDOOM) or TGlMainData.enterendoom then
  begin
    TGlMainData.enterendoom := true;
    TGlMainData.gl_frameender.FinishEndoom;
    exit;
  end;
{$ENDIF}

  TGlMainData.gl_frameender.FinishOverlay(not TGlMainData.wipe);  // Will also flush

  if not TGlMainData.wipe then
    exit;

  // wipe update
{$IFDEF STRIFE}
  TFadeRoutines.fade_EndScreen;
{$ELSE}
  TWipeRoutines.wipe_EndScreen;
{$ENDIF}

  TMainRoutines.wipedisplay := true;
  LWipeStart := TSystemRoutines.I_GetTime - 1;

  TNetLoopState.firstinterpolation := true;

  repeat
    repeat
      LNowTime := TSystemRoutines.I_GetTime;
      LTics := LNowTime - LWipeStart;
      TSystemRoutines.I_WaitVBL(1);
    until LTics <> 0;
    LWipeStart := LNowTime;
    LDone :=
{$IFDEF STRIFE}TFadeRoutines.fade_Ticker
{$ELSE}TWipeRoutines.wipe_Ticker
{$ENDIF}(LTics);
    TWorkerRoutines.MT_ZeroMemory(TVideoDataRoutines.screen32, TVideoRoutines.V_GetScreenWidth(SCN_FG) * TVideoRoutines.V_GetScreenHeight(SCN_FG) * 4);
    TMenuRoutines.M_Drawer;         // Menu is drawn even on top of wipes
    TGlMainRoutines.GL_Console.Draw;         // Console draw on top of wipes and menus
    TGlMainData.gl_frameender.FinishWipe;
    THudRoutines.HU_DoFPSStuff;
  until LDone;
{$IFDEF STRIFE}
  TFadeRoutines.fade_ClearMemory;
{$ELSE}
  TWipeRoutines.wipe_ClearMemory;
{$ENDIF}
  TMainRoutines.wipedisplay := false;
  TGlMainData.wipe := false;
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
  TSystemRoutines.I_VideoServices.Palette.Convert(System.PByte(APalette), System.PByte(@TVideoRoutines.gammatable[TVideoRoutines.usegamma]),
    System.PCardinal(@TVideoRoutines.curpal[0]));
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
  if Assigned(TGlMainData.gl_windowmessages) then
    if TGlMainData.gl_windowmessages.Handle(AWindow, AMessage, AWParam, TGameDefState.gl_fullscreen, Result) then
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
  TConsolePrinter.Printf('GL_InitGraphics: Initializing OpenGL.'#13#10);

  if not Assigned(TGlMainData.gl_windowmessages) then
    I_Error(SMissingWindowMessages);
  if not Assigned(TGlMainData.gl_displaymodes) then
    I_Error('GL_ConfigureDisplayModes() was not called: the display modes are missing');
  TGlMainData.gl_displaymodes.Refresh(MAXWIDTH, MAXHEIGHT);

  if not Assigned(TGlMainData.gl_context) then
    TGlMainData.gl_context := TEngineGlContext.Create;
  TGlMainData.gl_context.Open(TFNWndProc(@TGlMainRoutines.WindowProc));

  if not Assigned(TGlMainData.gl_frameender) then
    TGlMainData.gl_frameender := TEngineGlFrameEnder.Create(TGlMainRoutines.GL_Console
{$IFNDEF HEXEN}, TGlMainData.gl_endoom
{$ENDIF});

  // Ensure the OpenGL window is resized properly
  TEngineGlContext.ResizeViewport;
  TEngineGlContext.InitState;

  TGlRenderRoutines.gld_Init(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

  TGlMainData.allocscreensize := 2048 * (1536 + ERROR_OFFSET) * SizeOf(Cardinal) and not (4095);
  TGlMainData.screen := TDelphiRoutines.mallocA(TGlMainData.allocscreensize, $10000, TGlMainData.oscreen); // JVAL: Memory padding may increase performance until 4%
  TVideoDataRoutines.screen32 := TGlMainData.screen;
  // malloc does not clear the memory: the overlay texture (GLDRAWTEXWIDTH x GLDRAWTEXHEIGHT) is uploaded
  // from the start of this buffer and its size is bigger than the part the engine draws on, so
  // the rest of the texture was whatever the heap had (it changed from a run to another)
  ZeroMemory(TGlMainData.screen, TGlMainData.allocscreensize - $10000);

  TGlMainData.gl_frameender.CreateOverlayTexture;
  TGlMainData.gl_frameender.ResetHudFilter;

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
  TGlMainData.gl_context.ApplyFullScreen(AFull);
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
    if (TGameDefState.SCREENWIDTH = ANewWidth) and (TGameDefState.SCREENHEIGHT = ANewHeight) then
      exit;

  LLimits.MinWidth := MINWIDTH;
  LLimits.MaxWidth := MAXWIDTH;
  LLimits.MinHeight := MINHEIGHT;
  LLimits.MaxHeight := MAXHEIGHT;
  TGlDisplayModeClamp.Clamp(ANewWidth, ANewHeight, LLimits, LWidth, LHeight);

  if AForce or (TGameDefState.SCREENWIDTH <> LWidth) or (TGameDefState.SCREENHEIGHT <> LHeight) then
  begin
    TWorkerRoutines.MT_WaitTasks;           // Wait for running tasks to stop
    TAutomapRoutines.AM_Stop;                // Stop the automap

    TGameDefState.SCREENWIDTH := LWidth;
    TGameDefState.SCREENHEIGHT := LHeight;

    TVideoRoutines.V_ReInit;
    TGlMainData.gl_frameender.DeleteOverlayTexture;
    TGlMainData.gl_frameender.CreateOverlayTexture;

    GL_ChangeFullScreen(TGameDefState.gl_fullscreen);

    TEngineGlContext.ResizeViewport;
    TEngineGlContext.InitState;
    glViewport(0, 0, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

    TAutomapRoutines.AM_Start;               // Start the automap
    TGlMainRoutines.GL_Console.AdjustScreenSize;
    TRendererMain.R_ExecuteSetViewSize;   // Set-up new SCREENWIDTH & SCREENHEIGHT
    TScriptOverlayImports.overlay.ReCalcOverlayLookUp;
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
  GL_ChangeFullScreen(TGameDefState.gl_fullscreen);

  TEngineGlContext.ResizeViewport;
  TEngineGlContext.InitState;
  glViewport(0, 0, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
end;

//==============================================================================
//
// I_ReadScreen32
//
//==============================================================================
class procedure TGlMainRoutines.I_ReadScreen32(ADest: pointer);
begin
  glReadPixels(0, 0, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, GL_BGRA, GL_UNSIGNED_BYTE, ADest);
end;

//==============================================================================
//
// I_ReverseScreen
//
//==============================================================================
class procedure TGlMainRoutines.I_ReverseScreen(const APixels: PLongWordArray);
var
  LSource, LTarget: PLongWordArray;
  LPixel: Cardinal;
  LRow, LColumn: integer;
begin
  for LRow := 0 to TGameDefState.SCREENHEIGHT div 2 do
  begin
    LSource := @APixels[LRow * TGameDefState.SCREENWIDTH];
    LTarget := @APixels[(TGameDefState.SCREENHEIGHT - LRow - 1) * TGameDefState.SCREENWIDTH];
    for LColumn := 0 to TGameDefState.SCREENWIDTH - 1 do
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
  TSystemRoutines.I_SetDPIAwareness;

  GLNATIVEWIDTH := TSystemRoutines.I_ScreenWidth;
  GLNATIVEHEIGHT := TSystemRoutines.I_ScreenHeight;

  TMainRoutines.D_DoomMain;
end;

initialization

finalization
  FreeAndNil(TGlMainData.gl_frameender);
  FreeAndNil(TGlMainData.gl_context);

end.
