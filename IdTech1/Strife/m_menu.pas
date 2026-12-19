//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
//   Menu widget stuff, episode selection and such.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit m_menu;

interface

uses
  DelphiDoom.Video.Intf,
  DelphiDoom.Engine.Screenshot.Intf,
  DelphiDoom.Engine.Renderer.Menu.Intf,
  DelphiDoom.Engine.Platform.Intf,
  d_delphi,
  d_event,
  m_fixed;

//
// MENUS
//

const
  DEFMENUBACKGROUNDFLAT = 'F_TILE02';

type
  menupos_t = record
    x, y: integer;
  end;

type
  PmessageRoutine = function(i: integer): pointer;

type
  menuitem_t = record
    // 0 = no cursor here, 1 = ok, 2 = arrows ok
    status: smallint;

    name: string;
    cmd: string;

    // choice = menu item #.
    // if status = 2,
    //   choice=0:leftarrow,1:rightarrow
    routine: PmessageRoutine;

    // Yes/No location
    pBoolVal: PBoolean;
    // hotkey in menu
    alphaKey: char;
  end;
  Pmenuitem_t = ^menuitem_t;
  menuitem_tArray = packed array[0..$FFFF] of menuitem_t;
  Pmenuitem_tArray = ^menuitem_tArray;

type
  Pmenu_t = ^menu_t;
  menu_t = record
    numitems: smallint;         // # of menu items
    prevMenu: Pmenu_t;          // previous menu
    leftMenu: Pmenu_t;          // left menu
    lefttext: string[20];
    rightMenu: Pmenu_t;         // right menu
    righttext: string[20];
    menuitems: Pmenuitem_tArray;// menu items
    drawproc: PProcedure;       // draw routine
    x: smallint;
    y: smallint;                // x,y of menu
    lastOn: smallint;           // last item user was on in menu
    itemheight: integer;
    texturebk: boolean;
    runonselect: boolean;
  end;

type
//
// DOOM MENU
//
  main_e = (
    mm_newgame,
    mm_options,
    mm_gamefiles,
    mm_readthis,
    mm_quitgame,
    main_end
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMenuRoutines = class sealed
  public
    class var
      menuactive: boolean;
      inhelpscreens: boolean;
      menupause: boolean;     // haleyjd 08/29/10: [STRIFE] New global
      menupausetime: integer; // haleyjd 09/04/10: [STRIFE] New global
      menuindialog: boolean;  // haleyjd 09/04/10: ditto
      itemOn: smallint;             // menu item skull is on
      // current menudef
      currentMenu: Pmenu_t;
      MainMenu: array[0..5] of menuitem_t;
      MainDef: menu_t;
  public
    //==============================================================================
    //
    // M_Responder
    //
    // Called by main loop,
    // saves config file and calls I_Quit when user exits.
    // Even when the menu is not displayed,
    // this can resize the view and change game parameters.
    // Does all the real work of the menu interaction.
    //
    //==============================================================================
    /// <summary>
    ///   Menu event handler: reads keyboard, mouse and joystick events, opens and navigates the menus and returns True
    ///   when the event was consumed (ignored at the end screen).
    /// </summary>
    class function M_Responder(ev: Pevent_t): boolean; static;

    //==============================================================================
    //
    // M_Ticker
    //
    // Called by main loop,
    // only used for menu (skull cursor) animation.
    //
    //==============================================================================
    /// <summary>Menu tick: advances the animated menu cursor to its next of eight frames every five tics.</summary>
    class procedure M_Ticker; static;

    //==============================================================================
    //
    // M_Drawer
    //
    // Called by main loop,
    // draws the menus directly into the screen buffer.
    //
    //==============================================================================
    /// <summary>
    ///   Draws the active menu: the pending message box or the current menu with its title, items, sliders and animated
    ///   cursor.
    /// </summary>
    class procedure M_Drawer; static;

    //==============================================================================
    //
    // M_Init
    //
    // Called by D_DoomMain,
    // loads the config file.
    //
    //==============================================================================
    /// <summary>
    ///   Initializes the menu state (main menu, cursor, screen size, quick save slot), registers console commands and
    ///   lists the extra help screens.
    /// </summary>
    class procedure M_Init; static;

    //==============================================================================
    //
    // M_StartControlPanel
    //
    // Called by intro code to force menu up upon a keypress,
    // does nothing if menu is already up.
    //
    //==============================================================================
    /// <summary>
    ///   Opens the main menu and pauses the game unless the menu is already active, requesting a screenshot for the
    ///   background.
    /// </summary>
    class procedure M_StartControlPanel; static;

    //==============================================================================
    //
    // M_ShutDownMenus
    //
    //==============================================================================
    /// <summary>Frees the menu shader thread and the extra help screen list.</summary>
    class procedure M_ShutDownMenus; static;

    //==============================================================================
    //
    // M_InitMenus
    //
    //==============================================================================
    /// <summary>
    ///   Creates the menu screen shader thread and sets up the gamma message texts and cursor patch names.
    /// </summary>
    class procedure M_InitMenus; static;

    //==============================================================================
    //
    // M_WriteText
    //
    //==============================================================================
    /// <summary>
    ///   Draws a string with the hu font at the given position and zoom, handling line breaks, and returns the position
    ///   after the last character.
    /// </summary>
    class function M_WriteText(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT): menupos_t; static;

    //==============================================================================
    //
    // M_WriteText2
    //
    //==============================================================================
    /// <summary>
    ///   Draws a string with the large yellow font (yfont) at the given position and zoom, stopping at the screen edge.
    /// </summary>
    class procedure M_WriteText2(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT); static;

    //==============================================================================
    //
    // M_WriteText3
    //
    //==============================================================================
    /// <summary>
    ///   Draws an upper-case string with the menu font 3 (letters A-Z and the exclamation mark) at the given position,
    ///   without zoom.
    /// </summary>
    class procedure M_WriteText3(x, y: integer; const str: string; fraczoom: fixed_t = FRACUNIT); static;

    //==============================================================================
    //
    // M_StringWidth
    //
    //==============================================================================
    /// <summary>Returns the pixel width of a string in the hu font, counting unknown characters as 4 pixels.</summary>
    class function M_StringWidth(const str: string): integer; static;

    //==============================================================================
    //
    // M_StringWidth2
    //
    //==============================================================================
    /// <summary>
    ///   Returns the pixel width of a string in the large yfont, counting unknown characters as 8 pixels.
    /// </summary>
    class function M_StringWidth2(const str: string): integer; static;

    //==============================================================================
    //
    // M_StringWidth3
    //
    //==============================================================================
    /// <summary>
    ///   Returns the pixel width of a string in menu font 3, counting characters outside A-Z as 12 pixels.
    /// </summary>
    class function M_StringWidth3(const str: string): integer; static;

    //==============================================================================
    //
    // M_ClearMenus
    //
    //==============================================================================
    /// <summary>Closes the menus and releases the game pause.</summary>
    class procedure M_ClearMenus; static;

    //==============================================================================
    //
    // M_DialogDimMsg
    //
    //==============================================================================
    /// <summary>
    ///   Word-wraps a dialog text to fit the screen width with a margin, measuring with the hu font or the yfont.
    /// </summary>
    class function M_DialogDimMsg(x, y: integer; str: string; useyfont: boolean): string; static;

    //==============================================================================
    //
    // M_SizeDisplay
    //
    //==============================================================================
    /// <summary>
    ///   Changes the screen size by one step (0 smaller, 1 larger) within the limits and recomputes the view size.
    /// </summary>
    class procedure M_SizeDisplay(choice: integer); static;

    //==============================================================================
    //
    // M_SetKeyboardMoveMode
    //
    //==============================================================================
    /// <summary>
    ///   Applies a preset keyboard layout (0 arrows, 1 WASD, 2 ESDF) for movement, inventory and automap keys.
    /// </summary>
    class procedure M_SetKeyboardMoveMode(const mode: integer); static;

    //==============================================================================
    //
    // M_SetupNextMenu
    //
    //==============================================================================
    /// <summary>Makes the given menu current and selects its last used item.</summary>
    class procedure M_SetupNextMenu(menudef: Pmenu_t); static;

    //==============================================================================
    //
    // M_ConfigureDisplayModes
    //
    // The catalog of the screen modes that the menu of the video mode lists, given by the
    // composition root; without it the menu stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Receives the catalog of display modes the video options menu uses to find and change the screen resolution.
    /// </summary>
    class procedure M_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog); static;

    //==============================================================================
    //
    // M_ConfigureScreenshot
    // The screenshots, given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Receives the screenshot service the menu uses to fix the screenshot format when changing video options.
    /// </summary>
    class procedure M_ConfigureScreenshot(const AScreenshot: IEngineScreenshot); static;

    //==============================================================================
    //
    // M_ConfigureRendererMenu
    //
    //==============================================================================
    /// <summary>Gives what the display options ask of the renderer of the program (ComposeEngine)</summary>
    class procedure M_ConfigureRendererMenu(const ARendererMenu: IEngineRendererMenu); static;

    //==============================================================================
    //
    // M_ConfigureFiles
    // The files, given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Receives the file service the menu uses to read save slot files (for example the slot names and thumbnails).
    /// </summary>
    class procedure M_ConfigureFiles(const AFiles: IEngineFiles); static;
  public
    class var
      //
      // defaulted values
      //
      mouseSensitivity: integer;  // has default
      mouseSensitivityX: integer;
      mouseSensitivityY: integer;
      // Show messages has default, 0 = off, 1 = on
      showMessages: integer;
      shademenubackground: integer;
      keepsavegamename: boolean;
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      menubackgroundflat: string = 'F_TILE02';
  end;

implementation

uses
  DelphiDoom.Input.KeyNames,
  deh_main,
  doomdef,
  am_map,
  c_cmds,
  d_englsh,
  d_main,
  d_player,
  d_notifications,
  g_game,
  m_argv,
  m_misc,
  mn_screenshot,
  DelphiDoom.Imaging.SaveThumbnail,
  mt_utils,
  i_system,
  i_threads,
  DelphiDoom.Video.Types,
{$IFDEF OPENGL}
  gl_main,
  gl_defs,
  gl_models,
  gl_voxels,
  gl_lightmaps,
  gl_shadows,
  p_setup,
  gl_tex,
{$ELSE}
  i_video,
  r_batchcolumn,
  r_scale,
  r_slopes, // JVAL: Slopes
{$ENDIF}
  p_mobj_h,
  p_adjust,
  p_obituaries,
  p_playertrace,
  r_aspect,
  r_data,
  r_dynlights,
  r_main,
  r_hires,
  r_lights,
  r_intrpl,
{$IFNDEF OPENGL}
  r_fake3d,
  r_softlights,
  r_voxels,
{$ENDIF}
  r_camera,
  r_draw,
  DelphiDoom.Engine.Texture.Settings,
  v_data,
  v_video,
  hu_stuff,
  sc_states,
  s_sound,
  sounddata,
  m_saves,
  w_wad,
  z_zone;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMenuLocalRoutines = class sealed
  public
    class var
      // temp for screenblocks (0-9)
      m_screensize: integer;
      // -1 = no quicksave slot picked!
      quickSaveSlot: integer;
      // 1 = message to be printed
      messageToPrint: integer;
      messageLastMenuActive: boolean;
      // timed message = no input from user
      messageNeedsInput: boolean;
      messageRoutine: PmessageRoutine;
      // we are going to be entering a savegame string
      saveStringEnter: integer;
      saveSlot: integer;  // which slot to save in
      saveCharIndex: integer; // which char we're editing
      savegameshots: array[0..Ord(load_end) - 1] of menuscreenbuffer_t;
      cursorAnimCounter: smallint;  // skull animation counter
      whichCursor: smallint;        // which skull to draw
      extrahelpscreens: TDNumberList;
      bindkeyEnter: boolean;
      bindkeySlot: integer;
      saveOldkey: integer;
      mdisplaymode_idx: integer;
      aspectratioidx: integer;
      joywait: integer;
      mousewait: integer;
      mmousex: integer;
      mmousey: integer;
      mlastx: integer;
      mlasty: integer;
      m_altdown: boolean;
      threadmenushader: TDThread;
      // given by the composition root
      m_screenshot_ref: IEngineScreenshot;
      m_files_ref: IEngineFiles;
      // given by the composition root (M_ConfigureRendererMenu)
      m_renderermenu_ref: IEngineRendererMenu;
      // given by the composition root (M_ConfigureDisplayModes)
      menu_displaymodes: IDisplayModeCatalog;
      // ...and here is the message string!
      messageString: string;
      gammamsg: array[0..GAMMASIZE - 1] of string;
      cursorname: array[0..7] of string;
      // old save description before edit
      saveOldString: string;
      savegamestrings: array[0..9] of string;
      endstring: string;
  public
    class function M_Screenshot: IEngineScreenshot; static;
    class function M_RendererMenu: IEngineRendererMenu; static;
    class function M_Files: IEngineFiles; static;
    class function M_DisplayModes: IDisplayModeCatalog; static;
    class procedure M_DrawThermo(x, y, thermWidth, thermDot: integer; numdots: integer = -1); static;
    class procedure M_StartMessage(const str: string; routine: PmessageRoutine; const input: boolean); static;
    class function M_StringHeight(const str: string): integer; static;
    class function M_WriteWhiteText(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT): menupos_t; static;
    class procedure M_WriteCenterText2(const s: string; y: integer); static;
    class procedure M_WriteCenterText3(const s: string; y: integer); static;
    class function M_KeyToString(const k: integer): string; static;
    class function M_SetKeyBinding(const slot: integer; key: integer): boolean; static;
    class procedure M_DrawBindings(const m: menu_t; const start, stop: integer); static;
    class procedure M_DrawBindings1; static;
    class procedure M_DrawBindings2; static;
    class procedure M_DrawBindings3; static;
    class procedure M_DrawBindings4; static;
    class procedure M_DrawBindings5; static;
    class procedure M_KeyBindingSelect1(choice: integer); static;
    class procedure M_KeyBindingSelect2(choice: integer); static;
    class procedure M_KeyBindingSelect3(choice: integer); static;
    class procedure M_KeyBindingSelect4(choice: integer); static;
    class procedure M_KeyBindingSelect5(choice: integer); static;
    class procedure M_ReadSaveStrings; static;
    class procedure M_DrawSaveLoadBorder(x, y: integer); static;
    class procedure M_DrawSaveLoadScreenShot(const screenshot: Pmenuscreenbuffer_t; const mnpos: integer); static;
    class procedure M_DrawLoad; static;
    class procedure M_LoadSelect(choice: integer); static;
    class procedure M_LoadGame(choice: integer); static;
    class procedure M_DrawSave; static;
    class procedure M_DoSave(slot: integer); static;
    class procedure M_SaveSelect(choice: integer); static;
    class procedure M_SaveGame(choice: integer); static;
    class procedure M_StartSound(origin: pointer; sfx_id: integer); static;
    class procedure M_QuickSaveResponse(ch: integer); static;
    class procedure M_QuickSave; static;
    class procedure M_QuickLoadResponse(ch: integer); static;
    class procedure M_QuickLoad; static;
    class procedure M_DrawReadThis1; static;
    class procedure M_DrawReadThis2; static;
    class procedure M_DrawReadThisExt; static;
    class procedure M_DrawReadThis3; static;
    class procedure M_DrawSoundVol; static;
    class procedure M_DrawCompatibility; static;
    class function M_GetKeyboardMoveMode: integer; static;
    class procedure M_KeyboardMoveModeArrows(choice: integer); static;
    class procedure M_KeyboardMoveModeWASD(choice: integer); static;
    class procedure M_KeyboardMoveModeESDF(choice: integer); static;
    class procedure M_SwitchKeyboardMoveMode(choice: integer); static;
    class procedure M_CmdKeyboardMoveMode(const parm1, parm2: string); static;
    class procedure M_DrawControls; static;
    class procedure M_DrawSound; static;
    class procedure M_DrawSystem; static;
    class procedure M_OptionsSound(choice: integer); static;
    class procedure M_SoundVolume(choice: integer); static;
    class procedure M_OptionsConrols(choice: integer); static;
    class procedure M_OptionsSensitivity(choice: integer); static;
    class procedure M_OptionsAutorun(choice: integer); static;
    class procedure M_OptionsCompatibility(choice: integer); static;
    class procedure M_OptionsSystem(choice: integer); static;
    class procedure M_OptionsGeneral(choice: integer); static;
    class procedure M_OptionsDisplay(choice: integer); static;
    class procedure M_OptionsDisplayDetail(choice: integer); static;
    class procedure M_SetVideoMode(choice: integer); static;
    class procedure M_OptionsDisplayAutomap(choice: integer); static;
    class procedure M_OptionsDisplayAppearance(choice: integer); static;
    class procedure M_OptionAspectRatio(choice: integer); static;
    class procedure M_OptionCameraShift(choice: integer); static;
{$IFNDEF OPENGL}
    class procedure M_OptionsDisplayLightmap(choice: integer); static;
{$ENDIF}
    class procedure M_OptionsDisplayUncappedFrameRate(choice: integer); static;
    class procedure M_ChangeCameraXY(choice: integer); static;
    class procedure M_ChangeCameraZ(choice: integer); static;
    class procedure M_SwitchForcedAspectRatio(choice: integer); static;
    class function _nearest_aspect_index: integer; static;
    class procedure M_OptionsDisplayAdvanced(choice: integer); static;
    class procedure M_OptionsDisplay32bit(choice: integer); static;
{$IFDEF OPENGL}
    class procedure M_OptionsDisplayOpenGL(choice: integer); static;
    class procedure M_OptionsDisplayOpenGLModels(choice: integer); static;
    class procedure M_OptionsDisplayOpenGLVoxels(choice: integer); static;
    class procedure M_OptionsDisplayOpenGLFilter(choice: integer); static;
    class procedure M_OptionsDisplayOpenGLFog(choice: integer); static;
{$ENDIF}
    class procedure M_SfxVol(choice: integer); static;
    class procedure M_MusicVol(choice: integer); static;
    class procedure M_VoiceVol(choice: integer); static;
    class procedure M_DrawMainMenu; static;
    class procedure M_DrawNewGame; static;
    class procedure M_NewGame(choice: integer); static;
    class procedure M_DrawGameFiles; static;
    class procedure M_VerifyNightmare(ch: integer); static;
    class procedure M_ChooseSkill(choice: integer); static;
    class procedure M_DrawOptions; static;
    class procedure M_DrawGeneralOptions; static;
    class procedure M_DrawSensitivity; static;
    class procedure M_DrawDisplayOptions; static;
    class procedure M_DrawDisplayDetailOptions; static;
    class procedure M_ChangeFullScreen(AChoice: integer); static;
    class procedure M_DrawDisplaySetVideoMode; static;
    class procedure M_SwitchShadeMode(choice: integer); static;
    class procedure M_DrawDisplayAppearanceOptions; static;
    class procedure M_AutomapTraceSize(choice: integer); static;
    class procedure M_DrawDisplayAutomapOptions; static;
    class procedure M_DrawOptionsDisplayAdvanced; static;
    class procedure M_DrawOptionsDisplayAspectRatio; static;
    class procedure M_DrawOptionsDisplayCamera; static;
{$IFNDEF OPENGL}
    class procedure M_ChangeLightmapColorIntensity(choice: integer); static;
    class procedure M_ChangeLightmapFadeoutFunc(choice: integer); static;
    class procedure M_ChangeLightmapLightWidthFactor(choice: integer); static;
    class procedure M_ChangeLightmapVoxelAccuracy(choice: integer); static;
    class procedure M_LightmapDefaults(choice: integer); static;
    class procedure M_DrawOptionsLightmap; static;
{$ENDIF}
    class procedure M_DrawOptionsUncappedFrameRate; static;
    class procedure M_DrawOptionsDisplay32bit; static;
{$IFDEF OPENGL}
    class procedure M_DrawOptionsDisplayOpenGL; static;
    class procedure M_DrawOptionsDisplayOpenGLModels; static;
    class procedure M_ChangeVoxelOptimization(choice: integer); static;
    class procedure M_DrawOptionsDisplayOpenGLVoxels; static;
    class procedure M_ChangeTextureFiltering(choice: integer); static;
    class procedure M_DrawOptionsDisplayOpenGLFilter; static;
    class procedure _ChangeFogDensity(choice: integer; var density: integer); static;
    class procedure M_ChangeFogDensity(choice: integer); static;
    class procedure M_ChangeWhiteFogDensity(choice: integer); static;
    class function _fog_thermo_index(const density: integer): integer; static;
    class procedure M_DrawOptionsDisplayOpenGLFog; static;
{$ENDIF}
    class procedure M_Options(choice: integer); static;
    class procedure M_GameFiles(choice: integer); static;
    class procedure M_ChangeMessages(choice: integer); static;
    class procedure M_EndGameResponse(ch: integer); static;
    class procedure M_CmdEndGame; static;
    class procedure M_EndGame(choice: integer); static;
    class procedure M_ReadThis(choice: integer); static;
    class procedure M_ReadThis2(choice: integer); static;
    class procedure M_ReadThis3(choice: integer); static;
    class procedure M_FinishReadThis(choice: integer); static;
    class procedure M_FinishReadExtThis(choice: integer); static;
    class procedure M_CmdQuit; static;
    class procedure M_QuitResponse(ch: integer); static;
    class procedure M_QuitGame(choice: integer); static;
    class procedure M_ChangeSensitivity(choice: integer); static;
    class procedure M_ChangeSensitivityX(choice: integer); static;
    class procedure M_ChangeSensitivityY(choice: integer); static;
    class procedure M_KeyBindings(choice: integer); static;
    class procedure M_ScreenShotCmd(choice: integer); static;
    class procedure M_ChangeDetail(choice: integer); static;
    class procedure M_ChangeScreenSize(choice: integer); static;
    class procedure M_ApplyScreenSize(choice: integer); static;
    class procedure M_ChangeFlatFiltering(choice: integer); static;
    class procedure M_BoolCmd(choice: integer); static;
    class procedure M_BoolCmdSetSize(choice: integer); static;
    class function M_Thr_ShadeScreen(p: pointer): integer; stdcall; static;
    class procedure M_MenuShader; static;
    class procedure M_FinishUpdate(const height: integer; const wide: boolean); static;
    class procedure M_DrawFlatBackground(const sflat: string); static;
    class procedure M_CmdSetupNextMenu(menudef: Pmenu_t); static;
    class procedure M_CmdMenuMainDef; static;
    class procedure M_CmdMenuNewDef; static;
    class procedure M_CmdMenuOptionsDef; static;
    class procedure M_CmdMenuOptionsGeneralDef; static;
    class procedure M_CmdMenuOptionsDisplayDef; static;
    class procedure M_CmdMenuOptionsDisplayDetailDef; static;
    class procedure M_CmdMenuOptionsDisplayAppearanceDef; static;
    class procedure M_CmdMenuOptionsDisplayAdvancedDef; static;
    class procedure M_CmdMenuOptionsDisplay32bitDef; static;
{$IFDEF OPENGL}
    class procedure M_CmdOptionsDisplayOpenGL; static;
{$ENDIF}
    class procedure M_CmdMenuSoundDef; static;
    class procedure M_CmdMenuSoundVolDef; static;
    class procedure M_CmdMenuCompatibilityDef; static;
    class procedure M_CmdMenuControlsDef; static;
    class procedure M_CmdMenuSystemDef; static;
    class procedure M_CmdMenuLoadDef; static;
    class procedure M_CmdMenuSaveDef; static;
    class procedure M_CmdMenuGameFiles; static;
  end;

//==============================================================================
//
// M_ConfigureScreenshot
//
//==============================================================================
class procedure TMenuRoutines.M_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);
begin
  TMenuLocalRoutines.m_screenshot_ref := AScreenshot;
end;

//==============================================================================
//
// M_Screenshot
//
//==============================================================================
class function TMenuLocalRoutines.M_Screenshot: IEngineScreenshot;
begin
  if m_screenshot_ref = nil then
    I_Error('M_ConfigureScreenshot() was not called: the screenshots are missing');
  result := m_screenshot_ref;
end;

//==============================================================================
//
// M_ConfigureRendererMenu
//
//==============================================================================
class procedure TMenuRoutines.M_ConfigureRendererMenu(const ARendererMenu: IEngineRendererMenu);
begin
  TMenuLocalRoutines.m_renderermenu_ref := ARendererMenu;
end;

//==============================================================================
//
// M_RendererMenu
//
//==============================================================================
class function TMenuLocalRoutines.M_RendererMenu: IEngineRendererMenu;
begin
  if not Assigned(m_renderermenu_ref) then
    I_Error('M_ConfigureRendererMenu() was not called: the options of the renderer are missing');
  Result := m_renderermenu_ref;
end;

//==============================================================================
//
// M_ConfigureFiles
//
//==============================================================================
class procedure TMenuRoutines.M_ConfigureFiles(const AFiles: IEngineFiles);
begin
  TMenuLocalRoutines.m_files_ref := AFiles;
end;

//==============================================================================
//
// M_Files
//
//==============================================================================
class function TMenuLocalRoutines.M_Files: IEngineFiles;
begin
  if m_files_ref = nil then
    I_Error('M_ConfigureFiles() was not called: the files are missing');
  result := m_files_ref;
end;

//==============================================================================
//
// M_ConfigureDisplayModes
//
//==============================================================================
class procedure TMenuRoutines.M_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog);
begin
  TMenuLocalRoutines.menu_displaymodes := ACatalog;
end;

//==============================================================================
//
// M_DisplayModes
//
//==============================================================================
class function TMenuLocalRoutines.M_DisplayModes: IDisplayModeCatalog;
begin
  if menu_displaymodes = nil then
    I_Error('M_ConfigureDisplayModes() was not called: the display modes are missing');
  result := menu_displaymodes;
end;

const
  SAVESTRINGSIZE = 24;

const
  CURSORXOFF = -32;
  CURSORYOFF = -5;
  ARROWXOFF = -24;
  ARROWYOFF = -8;
  LINESELECTXOFF = -8;
  LINEHEIGHT = 22;
  LINEHEIGHT2 = 10;

// haleyjd 08/27/10: [STRIFE] skull* stuff changed to cursor* stuff

//==============================================================================
// M_DrawThermo
//
//      Menu Functions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawThermo(x, y, thermWidth, thermDot: integer; numdots: integer = -1);
var
  xx: integer;
  yy: integer;
  i: integer;
  tmpdot: integer;
begin
  xx := x;
  yy := y + 6;
  TVideoRoutines.V_DrawPatch(xx, yy, SCN_TMP, 'M_THERML', false);
  xx := xx + 8;
  for i := 0 to thermWidth - 1 do
  begin
    TVideoRoutines.V_DrawPatch(xx, yy, SCN_TMP, 'M_THERMM', false);
    xx := xx + 8;
  end;
  TVideoRoutines.V_DrawPatch(xx, yy, SCN_TMP, 'M_THERMR', false);

  if numdots < 0 then
    numdots := thermWidth;

  tmpdot := thermDot;
  if tmpdot < 0 then
    tmpdot := 0
  else if tmpdot >= numdots then
    tmpdot := numdots - 1;
  TVideoRoutines.V_DrawPatch((x + 8) + (tmpdot * 8 * thermWidth) div numdots, y + 2, SCN_TMP,
    'M_THERMO', false);
end;

//==============================================================================
//
// M_StartMessage
//
//==============================================================================
class procedure TMenuLocalRoutines.M_StartMessage(const str: string; routine: PmessageRoutine; const input: boolean);
begin
  TMenuLocalRoutines.messageLastMenuActive := TMenuRoutines.menuactive;
  TMenuLocalRoutines.messageToPrint := 1;
  messageString := str;
  if Assigned(routine) then
    @TMenuLocalRoutines.messageRoutine := @routine
  else
    TMenuLocalRoutines.messageRoutine := nil;
  TMenuLocalRoutines.messageNeedsInput := input;
  TScreenshotMenuState.mn_makescreenshot := true;
  TMenuRoutines.menuactive := true;
end;

//==============================================================================
// M_StringWidth
//
// Find string width from hu_font chars
//
//==============================================================================
class function TMenuRoutines.M_StringWidth(const str: string): integer;
var
  i: integer;
  c: integer;
begin
  result := 0;
  for i := 1 to Length(str) do
  begin
    c := Ord(TDelphiRoutines.toupper(str[i])) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
      result := result + 4
    else
      result := result + THudRoutines.hu_font[c].width;
  end;
end;

//==============================================================================
// M_StringHeight
//
// Find string height from hu_font chars
//
//==============================================================================
class function TMenuLocalRoutines.M_StringHeight(const str: string): integer;
var
  i: integer;
  height: integer;
begin
  height := THudRoutines.hu_font[0].height;

  result := height;
  for i := 1 to Length(str) do
    if str[i] = #13 then
      result := result + height;
end;

//==============================================================================
// M_WriteText
//
// Write a string using the hu_font
//
//==============================================================================
class function TMenuRoutines.M_WriteText(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT): menupos_t;
var
  w: integer;
  ch: integer;
  c: integer;
  cx: integer;
  cy: integer;
  len: integer;
begin
  len := Length(str);
  if len = 0 then
  begin
    result.x := x;
    result.y := y;
    exit;
  end;

  ch := 1;
  cx := x;
  cy := y;

  while true do
  begin
    if ch > len then
      break;

    c := Ord(str[ch]);
    inc(ch);

    if c = 0 then
      break;

    if c = 10 then
    begin
      cx := x;
      continue;
    end;

    if c = 13 then
    begin
      cy := cy + 12 * fraczoom div FRACUNIT;
      continue;
    end;

    c := Ord(TDelphiRoutines.toupper(Chr(c))) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
    begin
      cx := cx + 4 * fraczoom div FRACUNIT;
      continue;
    end;

    w := THudRoutines.hu_font[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatchZoomed(cx, cy, SCN_TMP, THudRoutines.hu_font[c], false, fraczoom);
    cx := cx + w * fraczoom div FRACUNIT;
  end;

  result.x := cx;
  result.y := cy;
end;

//==============================================================================
//
// M_WriteWhiteText
//
//==============================================================================
class function TMenuLocalRoutines.M_WriteWhiteText(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT): menupos_t;
var
  w: integer;
  ch: integer;
  c: integer;
  cx: integer;
  cy: integer;
  len: integer;
  oldtranslation: PByteArray;
begin
  len := Length(str);
  if len = 0 then
  begin
    result.x := x;
    result.y := y;
    exit;
  end;

  ch := 1;
  cx := x;
  cy := y;

  oldtranslation := TVideoRoutines.v_translation;
  TVideoRoutines.v_translation := TWadRoutines.W_CacheLumpName('TRN_MENU', PU_STATIC);
  while true do
  begin
    if ch > len then
      break;

    c := Ord(str[ch]);
    inc(ch);

    if c = 0 then
      break;

    if c = 10 then
    begin
      cx := x;
      continue;
    end;

    if c = 13 then
    begin
      cy := cy + 12 * fraczoom div FRACUNIT;
      continue;
    end;

    c := Ord(TDelphiRoutines.toupper(Chr(c))) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
    begin
      cx := cx + 4 * fraczoom div FRACUNIT;
      continue;
    end;

    w := THudRoutines.hu_font[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatchZoomed(cx, cy, SCN_TMP, THudRoutines.hu_font[c], false, fraczoom);
    cx := cx + w * fraczoom div FRACUNIT;
  end;
  TZoneRoutines.Z_ChangeTag(TVideoRoutines.v_translation, PU_CACHE);
  TVideoRoutines.v_translation := oldtranslation;

  result.x := cx;
  result.y := cy;
end;

//==============================================================================
// M_StringWidth2
//
// Find string width from yfont chars
//
//==============================================================================
class function TMenuRoutines.M_StringWidth2(const str: string): integer;
var
  i: integer;
  c: integer;
begin
  result := 0;
  for i := 1 to Length(str) do
  begin
    c := Ord(TDelphiRoutines.toupper(str[i])) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
      result := result + 8
    else
      result := result + THudRoutines.yfont[c].width;
  end;
end;

//==============================================================================
//
// M_WriteText2
//
//==============================================================================
class procedure TMenuRoutines.M_WriteText2(x, y: integer; const str: string; const fraczoom: fixed_t = FRACUNIT);
var
  w: integer;
  ch: integer;
  c: integer;
  cx: integer;
  cy: integer;
  len: integer;
begin
  len := Length(str);
  if len = 0 then
    exit;

  ch := 1;
  cx := x;
  cy := y;

  while true do
  begin
    if ch > len then
      break;

    c := Ord(str[ch]);
    inc(ch);

    if c = 0 then
      break;

    if c = 10 then
    begin
      cx := x;
      continue;
    end;

    if c = 13 then
    begin
      cy := cy + 24 * fraczoom div FRACUNIT;
      continue;
    end;

    c := Ord(TDelphiRoutines.toupper(Chr(c))) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
    begin
      cx := cx + 8 * fraczoom div FRACUNIT;
      continue;
    end;

    w := THudRoutines.yfont[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatchZoomed(cx, cy, SCN_TMP, THudRoutines.yfont[c], false, fraczoom);
    cx := cx + w * fraczoom div FRACUNIT;
  end;
end;

//==============================================================================
//
// M_WriteCenterText2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_WriteCenterText2(const s: string; y: integer);
begin
  TMenuRoutines.M_WriteText2((320 - TMenuRoutines.M_StringWidth2(s)) div 2, y, s);
end;

//==============================================================================
// M_StringWidth3
//
// Find string width from yfont chars
//
//==============================================================================
class function TMenuRoutines.M_StringWidth3(const str: string): integer;
var
  i: integer;
  c: char;
begin
  result := 0;
  for i := 1 to Length(str) do
  begin
    c := TDelphiRoutines.toupper(str[i]);
    if c = '!' then
      c := Chr(Ord('Z') + 1)
    else if (Ord(c) > Ord('Z')) or (Ord(c) < Ord('A')) then
    begin
      result := result + 12;
      continue;
    end;
    result := result + THudRoutines.m_font3[c].width;
  end;
end;

//==============================================================================
//
// M_WriteText3
//
//==============================================================================
class procedure TMenuRoutines.M_WriteText3(x, y: integer; const str: string; fraczoom: fixed_t = FRACUNIT);
var
  w: integer;
  ch: integer;
  c: char;
  cx: integer;
  cy: integer;
  len: integer;
begin
  fraczoom := FRACUNIT;
  len := Length(str);
  if len = 0 then
    exit;

  ch := 1;
  cx := x;
  cy := y;

  while true do
  begin
    if ch > len then
      break;

    c := TDelphiRoutines.toupper(str[ch]);

    inc(ch);

    if c = #0 then
      break;

    if c = #10 then
    begin
      cx := x;
      continue;
    end;

    if c = #13 then
    begin
      cy := cy + 24 * fraczoom div FRACUNIT;
      continue;
    end;

    if c = '!' then
      c := Chr(Ord('Z') + 1)
    else
    begin
      if (Ord(c) > Ord('Z')) or (Ord(c) < Ord('A')) then
      begin
        cx := cx + 12 * fraczoom div FRACUNIT;
        continue;
      end;
    end;

    w := THudRoutines.m_font3[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatchZoomed(cx, cy, SCN_TMP, THudRoutines.m_font3[c], false, fraczoom);
    cx := cx + w * fraczoom div FRACUNIT;
  end;
end;

//==============================================================================
//
// M_WriteCenterText3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_WriteCenterText3(const s: string; y: integer);
begin
  TMenuRoutines.M_WriteText3((320 - TMenuRoutines.M_StringWidth3(s)) div 2, y, s);
end;

//==============================================================================
//
// M_ClearMenus
//
//==============================================================================
class procedure TMenuRoutines.M_ClearMenus;
begin
  TMenuRoutines.menuactive := false;
  TMenuRoutines.menupause := false;
end;

//==============================================================================
//
// M_SetupNextMenu
//
//==============================================================================
class procedure TMenuRoutines.M_SetupNextMenu(menudef: Pmenu_t);
begin
  TMenuRoutines.currentMenu := menudef;
  TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
end;

//
// MENU DEFINITIONS
//
type
//
// NEW GAME
//
  newgame_e = (
    newg_killthings,
    newg_toorough,
    newg_hurtme,
    newg_violence,
    newg_nightmare,
    newg_end
  );

type
//
// GAME FILES MENU
//
  gamefiles_e = (
    gf_loadgame,
    gf_savegame,
    gf_end
  );

type
//
// OPTIONS MENU
//
  options_e = (
    opt_general,
    opt_display,
    opt_sound,
    opt_compatibility,
    opt_controls,
    opt_system,
    opt_end
  );

// GENERAL MENU
type
  optionsgeneral_e = (
    endgame,
    messages,
    scrnsize,
    option_empty1,
    mousesens,
    option_empty2,
    optgen_end
  );

// DISPLAY MENU
type
  optionsdisplay_e = (
{$IFDEF OPENGL}
    od_opengl,
{$ELSE}
    od_detail,
{$ENDIF}
    od_automap,
    od_appearance,
    od_advanced,
    od_32bitsetup,
    optdisp_end
  );

// DISPLAY DETAIL MENU
type
  optionsdisplaydetail_e = (
    od_setvideomode,
    od_detaillevel,
    od_allowlowdetails,
    od_allowhidetails,
    optdispdetail_end
  );

type
  optionsdisplayvideomode_e = (
    odm_fullscreen,
    odm_screensize,
    odm_filler1,
    odm_filler2,
    odm_setvideomode,
    optdispvideomode_end
  );

// DISPLAY APPEARANCE MENU
type
  optionsdisplayappearance_e = (
    od_drawfps,
    od_drawcrosshair,
    od_shademenubackground,
    od_displaydiskbusyicon,
    od_displayendscreen,
    od_showobituaries,
    optdispappearance_end
  );

// DISPLAY AUTOMAP MENU
type
  optionsdisplayautomap_e = (
    od_allowautomapoverlay,
    od_allowautomaprotate,
    od_texturedautomap,
    od_automapgrid,
    od_automapplayertrace,
    od_automap_empty1,
    optdispautomap_end
  );

// DISPLAY ADVANCED MENU
type
  optionsdisplayadvanced_e = (
    od_aspect,
    od_camera,
{$IFNDEF OPENGL}
    od_lightmap,
{$ENDIF}
    od_uncapped,
{$IFNDEF OPENGL}
    od_usefake3d,
{$ENDIF}
    od_fixstallhack,
    od_autoadjustmissingtextures,
{$IFNDEF OPENGL}
    od_optimizedcolumnrendering,
    od_optimizedthingsrendering,
    od_precisescalefromglobalangle,
    od_preciseslopedrawing, // JVAL: Slopes
{$ENDIF}
    optdispadvanced_end
  );

// DISPLAY ASPECT RATIO MENU
type
  optionsdisplayaspectratio_e = (
    oda_widescreensupport,
    oda_excludewidescreenplayersprites,
    oda_forceaspectratio,
    oda_intermissionaspect,
    optdispaspect_end
  );

//
// DISPLAY CAMERA MENU
type
  optionsdisplaycamera_e = (
    odc_zaxisshift,
    odc_chasecamera,
    odc_chasecameraxy,
    odc_filler3,
    odc_filler4,
    odc_chasecameraz,
    odc_filler5,
    odc_filler6,
    optdispcamera_end
  );

{$IFNDEF OPENGL}
type
  optionslightmap_e = (
    ol_uselightmaps,
    ol_lightmaponmasked,
    ol_lightmaponemitters,
    ol_lightmapvoxelaccuracy,
    ol_lightmapfunc,
    ol_colorintensity,
    ol_filler1,
    ol_filler2,
    ol_lightwidthfactor,
    ol_filler3,
    ol_filler4,
    od_resettodefaults,
    ol_lightmap_end
  );

{$ENDIF}

type
  optionsuncappedframerate_e = (
    ou_interpolate,
    ou_interpolateoncapped,
    ou_interpolateprecise,
    ou_interpolatereducelag,
    ou_interpolatepolyobjs,
    ou_uncapped_end
  );

// DISPLAY 32 BIT RENDERING MENU
type
  optionsdisplay32bit_e = (
    od_usetransparentsprites,
    od_uselightboost,
    od_forcecolormaps,
    od_32bittexturepaletteeffects,
    od_useexternaltextures,
    od_preferetexturesnamesingamedirectory,
    od_flatfiltering,
    optdisp32bit_end
  );

{$IFDEF OPENGL}
// DISPLAY OPENGL RENDERING MENU
type
  optionsdisplayopengl_e = (
    od_glsetvideomode,
    od_glmodels,
    od_glvoxels,
    od_filter,
    od_usefog,
{$IFDEF DEBUG}
    od_gl_drawsky,
{$ENDIF}
    od_gl_stencilsky,
    od_gl_renderwireframe,
    od_gl_uselightmaps,
    od_gl_drawshadows,
    od_gl_add_all_lines,
    od_gl_useglnodesifavailable,
    od_gl_autoloadgwafiles,
    od_gl_screensync,
    optdispopengl_end
  );

// OpenGL Models
type
  optionsopenglmodels_e = (
    od_glm_drawmodels,
    od_glm_smoothmodelmovement,
    od_glm_precachemodeltextures,
    optglmodels_end
  );

// OpenGL Voxels
type
  optionsopenglvoxels_e = (
    od_glv_drawvoxels,
    od_glv_optimize,
{$IFDEF DEBUG}
    od_glv_pritesfromvoxels,
{$ENDIF}
    optglvoxels_end
  );

// OpenGL Texture Filtering
type
  optionsopenglfilter_e = (
    od_glf_texture_filter,
    od_glf_texture_filter_anisotropic,
    od_glf_linear_hud,
    optglfilter_end
  );

// OpenGL Fog Options
type
  optionsopenglfog_e = (
    od_glf_use_fog,
    od_glf_fog_density,
    od_glf_filler1,
    od_glf_filler2,
    od_glf_use_white_fog,
    od_glf_white_fog_density,
    od_glf_filler3,
    od_glf_filler4,
    optglfog_end
  );

{$ENDIF}

type
//
// Read This! MENU 1, 2 & 3
//
  read_e = (
    rdthsempty1,
    read1_end
  );

type
  read_e2 = (
    rdthsempty2,
    read2_end
  );

type
  read_ext = (
    rdthsemptyext,
    readext_end
  );

type
  read_e3 = (
    rdthsempty3,
    read3_end
  );

type
//
// SOUND MENU
//
  sound_e = (
    snd_volume,
    snd_usemp3,
    snd_preferemp3namesingamedirectory,
    snd_usewav,
    snd_preferewavnamesingamedirectory,
    snd_fullsounds,
    sound_end
  );

type
//
// SOUND VOLUME MENU
//
  soundvol_e = (
    sfx_vol,
    sfx_empty1,
    music_vol,
    sfx_empty2,
    voice_vol,
    sfx_empty3,
    soundvol_end
  );

type
//
// COMPATIBILITY MENU
//
  compatibility_e = (
    cmp_allowplayerjumps,
    cmp_allowplayercrouch,
    cmp_keepcheatsinplayerrebord,
    cmp_spawnrandommonsters,
    cmp_gldefs_as_lightdef,
    cmp_decorate_as_actordef,
    cmp_end
  );

type
//
// CONTROLS MENU
//
  controls_e = (
    ctrl_usemouse,
    ctrl_invertmouselook,
    ctrl_invertmouseturn,
    cttl_mousesensitivity,
    ctrl_usejoystic,
    ctrl_autorun,
    ctrl_keyboardmovemode,
    ctrl_keybindings,
    ctrl_end
  );

type
//
// MOUSE SENSITIVITY MENU
//
  sensitivity_e = (
    sens_mousesensitivity,
    sens_empty1,
    sens_empty2,
    sens_mousesensitivityx,
    sens_empty3,
    sens_empty4,
    sens_mousesensitivityy,
    sens_empty5,
    sens_empty6,
    sens_end
  );

type
//
// KEY BINDINGS MENU
//
  keybindings_e = (
    kb_up,
    kb_down,
    kb_left,
    kb_right,
    kb_strafeleft,
    kb_straferight,
    kb_jump,
    // JVAL: 20211101 - Crouch
    kb_crouch,
    kb_fire,
    kb_use,
    kb_strafe,
    kb_speed,

    kb_lookup,
    kb_lookdown,
    kb_lookcenter,
    kb_lookleft,
    kb_lookright,
    kb_usehealth,
    kb_mission,
    kb_invpop,
    kb_invkey,
    kb_invhome,
    kb_invend,
    kb_invleft,
    kb_invright,
    kb_invquery,

    kb_weapon0,
    kb_weapon1,
    kb_weapon2,
    kb_weapon3,
    kb_weapon4,
    kb_weapon5,
    kb_weapon6,
    kb_weapon7,
    kb_weapon8,
    kb_weapon9,

    kb_am_gobigkey,
    kb_am_followkey,
    kb_am_gridkey,
    kb_am_rotatekey,
    kb_am_texturedautomap,
    kb_am_markkey,
    kb_am_clearmarkkey,

    kb_end
  );

type
  bindinginfo_t = record
    text: string[22];
    pkey: PInteger;
  end;

const
  KeyBindingsInfo: array [0..Ord(kb_end) - 1] of bindinginfo_t = (
    (text: 'Move forward'; pkey: @TGameSession.key_up),
    (text: 'Move backward'; pkey: @TGameSession.key_down),
    (text: 'Turn left'; pkey: @TGameSession.key_left),
    (text: 'Turn right'; pkey: @TGameSession.key_right),
    (text: 'Strafe left'; pkey: @TGameSession.key_strafeleft),
    (text: 'Strafe right'; pkey: @TGameSession.key_straferight),
    (text: 'Jump'; pkey: @TGameSession.key_jump),
    (text: 'Crouch'; pkey: @TGameSession.key_crouch),  // JVAL: 20211101 - Crouch
    (text: 'Fire'; pkey: @TGameSession.key_fire),
    (text: 'Use'; pkey: @TGameSession.key_use),
    (text: 'Strafe'; pkey: @TGameSession.key_strafe),
    (text: 'Run'; pkey: @TGameSession.key_speed),

    (text: 'Look up'; pkey: @TGameSession.key_lookup),
    (text: 'Look down'; pkey: @TGameSession.key_lookdown),
    (text: 'Look center'; pkey: @TGameSession.key_lookcenter),
    (text: 'Look left'; pkey: @TGameSession.key_lookleft),
    (text: 'Look right'; pkey: @TGameSession.key_lookright),

    (text: 'Use health'; pkey: @TGameSession.key_usehealth),
    (text: 'Mission objectives'; pkey: @TGameSession.key_mission),
    (text: 'Weapon/ammo stats'; pkey: @TGameSession.key_invpop),
    (text: 'Toggle keys list'; pkey: @TGameSession.key_invkey),
    (text: 'First inventory item'; pkey: @TGameSession.key_invhome),
    (text: 'Last inventory item'; pkey: @TGameSession.key_invend),
    (text: 'Inventory scroll up'; pkey: @TGameSession.key_invleft),
    (text: 'Inventory scroll down'; pkey: @TGameSession.key_invright),
    (text: 'Query inventory'; pkey: @TGameSession.key_invquery),

    (text: 'Punch Dagger'; pkey: @TGameSession.key_weapon0),
    (text: 'Crossbow'; pkey: @TGameSession.key_weapon1),
    (text: 'Assault Gun'; pkey: @TGameSession.key_weapon2),
    (text: 'Mini-Missile Launcher'; pkey: @TGameSession.key_weapon3),
    (text: 'Flamethrower'; pkey: @TGameSession.key_weapon4),
    (text: 'Grenade Launcher'; pkey: @TGameSession.key_weapon5),
    (text: 'Mauler'; pkey: @TGameSession.key_weapon6),
    (text: 'The Sigil'; pkey: @TGameSession.key_weapon7),
    (text: 'Crossbow (2)'; pkey: @TGameSession.key_weapon8),
    (text: 'Grenade launcher (2)'; pkey: @TGameSession.key_weapon9),

    (text: 'Automap max zoom'; pkey: @TAutomapRoutines.AM_GOBIGKEY),
    (text: 'Automap follow on/off'; pkey: @TAutomapRoutines.AM_FOLLOWKEY),
    (text: 'Automap grid on/off'; pkey: @TAutomapRoutines.AM_GRIDKEY),
    (text: 'Automap rotate on/off'; pkey: @TAutomapRoutines.AM_ROTATEKEY),
    (text: 'Automap texture on/off'; pkey: @TAutomapRoutines.AM_TEXTUREDAUTOMAP),
    (text: 'Automap add mark'; pkey: @TAutomapRoutines.AM_MARKKEY),
    (text: 'Automap clear mark'; pkey: @TAutomapRoutines.AM_CLEARMARKKEY)
  );

type
//
// SYSTEM  MENU
//
  system_e = (
    sys_safemode,
    sys_usemmx,
    sys_criticalcpupriority,
    sys_usemultithread,
    sys_screenshottype,
    sys_end
  );

{$IFDEF OPENGL}
const
  NUMFOGDENSITIES = 20;
{$ENDIF}

type
  /// <summary>
  ///   The menus of this unit and the state of their drawers (issue #279, #281): the old variables of the unit, with
  ///   the same names; the menu tables are filled by M_Init
  /// </summary>
  TMenuData = class sealed
  public
    class var
      NewGameMenu: array[0..Ord(newg_end) - 1] of menuitem_t;
      NewDef: menu_t;
      GameFilesMenu: array[0..Ord(gf_end) - 1] of menuitem_t;
      GameFilesDef: menu_t;
      OptionsMenu: array[0..Ord(opt_end) - 1] of menuitem_t;
      OptionsDef: menu_t;
      OptionsGeneralMenu: array[0..Ord(optgen_end) - 1] of menuitem_t;
      OptionsGeneralDef: menu_t;
      OptionsDisplayMenu: array[0..Ord(optdisp_end) - 1] of menuitem_t;
      OptionsDisplayDef: menu_t;
      OptionsDisplayDetailMenu: array[0..Ord(optdispdetail_end) - 1] of menuitem_t;
      OptionsDisplayDetailDef: menu_t;
      OptionsDisplayVideoModeMenu: array[0..Ord(optdispvideomode_end) - 1] of menuitem_t;
      OptionsDisplayVideoModeDef: menu_t;
      OptionsDisplayAppearanceMenu: array[0..Ord(optdispappearance_end) - 1] of menuitem_t;
      OptionsDisplayAppearanceDef: menu_t;
      OptionsDisplayAutomapMenu: array[0..Ord(optdispautomap_end) - 1] of menuitem_t;
      OptionsDisplayAutomapDef: menu_t;
      OptionsDisplayAdvancedMenu: array[0..Ord(optdispadvanced_end) - 1] of menuitem_t;
      OptionsDisplayAdvancedDef: menu_t;
      OptionsDisplayAspectRatioMenu: array[0..Ord(optdispaspect_end) - 1] of menuitem_t;
      OptionsDisplayAspectRatioDef: menu_t;
      OptionsDisplayCameraMenu: array[0..Ord(optdispcamera_end) - 1] of menuitem_t;
      OptionsDisplayCameraDef: menu_t;
{$IFNDEF OPENGL}
      OptionsLightmapMenu: array[0..Ord(ol_lightmap_end) - 1] of menuitem_t;
      OptionsLightmapDef: menu_t;
{$ENDIF}
      OptionsUncappedFrameRateMenu: array[0..Ord(ou_uncapped_end) - 1] of menuitem_t;
      OptionsUncappedFrameRateDef: menu_t;
      OptionsDisplay32bitMenu: array[0..Ord(optdisp32bit_end) - 1] of menuitem_t;
      OptionsDisplay32bitDef: menu_t;
{$IFDEF OPENGL}
      OptionsDisplayOpenGLMenu: array[0..Ord(optdispopengl_end) - 1] of menuitem_t;
      OptionsDisplayOpenGLDef: menu_t;
      OptionsDisplayOpenGLModelsMenu: array[0..Ord(optglmodels_end) - 1] of menuitem_t;
      OptionsDisplayOpenGLModelsDef: menu_t;
      OptionsDisplayOpenGLVoxelsMenu: array[0..Ord(optglvoxels_end) - 1] of menuitem_t;
      OptionsDisplayOpenGLVoxelsDef: menu_t;
      OptionsDisplayOpenGLFilterMenu: array[0..Ord(optglfilter_end) - 1] of menuitem_t;
      OptionsDisplayOpenGLFilterDef: menu_t;
      OptionsDisplayOpenGLFogMenu: array[0..Ord(optglfog_end) - 1] of menuitem_t;
      OptionsDisplayOpenGLFogDef: menu_t;
{$ENDIF}
      ReadMenu1: array[0..0] of menuitem_t;
      ReadDef1: menu_t;
      ReadMenu2: array[0..0] of menuitem_t;
      ReadDef2: menu_t;
      ReadMenuExt: array[0..0] of menuitem_t;
      ReadDefExt: menu_t;
      ReadMenu3: array[0..0] of menuitem_t;
      ReadDef3: menu_t;
      SoundMenu: array[0..Ord(sound_end) - 1] of menuitem_t;
      SoundDef: menu_t;
      SoundVolMenu: array[0..Ord(soundvol_end) - 1] of menuitem_t;
      SoundVolDef: menu_t;
      CompatibilityMenu: array[0..Ord(cmp_end) - 1] of menuitem_t;
      CompatibilityDef: menu_t;
      ControlsMenu: array[0..Ord(ctrl_end) - 1] of menuitem_t;
      ControlsDef: menu_t;
      SensitivityMenu: array[0..Ord(sens_end) - 1] of menuitem_t;
      SensitivityDef: menu_t;
      KeyBindingsMenu1: array[0..Ord(kb_lookup) - 1] of menuitem_t;
      KeyBindingsDef1: menu_t;
      KeyBindingsMenu2: array[0..Ord(kb_usehealth) - Ord(kb_lookup) - 1] of menuitem_t;
      KeyBindingsDef2: menu_t;
      KeyBindingsMenu3: array[0..Ord(kb_weapon0) - Ord(kb_usehealth) - 1] of menuitem_t;
      KeyBindingsDef3: menu_t;
      KeyBindingsMenu4: array[0..Ord(kb_am_gobigkey) - Ord(kb_weapon0) - 1] of menuitem_t;
      KeyBindingsDef4: menu_t;
      KeyBindingsMenu5: array[0..Ord(kb_end) - Ord(kb_am_gobigkey) - 1] of menuitem_t;
      KeyBindingsDef5: menu_t;
      SystemMenu: array[0..Ord(sys_end) - 1] of menuitem_t;
      SystemDef: menu_t;
      LoadMenu: array[0..Ord(load_end) - 1] of menuitem_t;
      LoadDef: menu_t;
      SaveMenu: array[0..Ord(load_end) - 1] of menuitem_t;
      SaveDef: menu_t;
  public
{$WRITEABLECONST ON}
    const
      //  https://www.doomworld.com/forum/topic/111465-boom-extended-help-screens-an-undocumented-feature/
      // JVAL 20200122 - Extended help screens
      extrahelpscreens_idx: integer = -1;

      msgstatus: array[0..1] of string = ('OFF', 'ON');

      colordepths: array[boolean] of string = ('8', '32');

{$IFNDEF OPENGL}
      lightmapcolorintensityidx: integer = DEFLMCOLORSENSITIVITY div 8;
{$ENDIF}

{$IFDEF OPENGL}
      fogdensities: array[0..NUMFOGDENSITIES - 1] of Integer = (
        25, 50, 75, 100, 125, 150, 175, 200, 225, 250, 275, 300, 325, 350, 375, 400, 425, 450, 475, 500
      );
{$ENDIF}
{$WRITEABLECONST OFF}
  end;

//==============================================================================
//
// M_KeyToString
//
//==============================================================================
class function TMenuLocalRoutines.M_KeyToString(const k: integer): string;
begin
  result := TInputKeyNames.NameOf(k);
end;

//==============================================================================
//
// M_SetKeyBinding
//
//==============================================================================
class function TMenuLocalRoutines.M_SetKeyBinding(const slot: integer; key: integer): boolean;
var
  i: integer;
  oldk: integer;
begin
  if (slot < 0) or (slot >= Ord(kb_end)) then
  begin
    result := false;
    exit;
  end;

  if key = 16 then
    key := KEY_RSHIFT
  else if key = 17 then
    key := KEY_RCTRL
  else if key = 18 then
    key := KEY_RALT;

  result := key in [32..125,
    KEY_RIGHTARROW,
    KEY_LEFTARROW,
    KEY_UPARROW,
    KEY_DOWNARROW,
    KEY_BACKSPACE,
    KEY_RSHIFT,
    KEY_RCTRL,
    KEY_RALT,
    KEY_PAGEDOWN,
    KEY_PAGEUP,
    KEY_INS,
    KEY_HOME,
    KEY_END,
    KEY_DELETE
  ];

  if not result then
    exit;

  oldk := KeyBindingsInfo[slot].pkey^;
  for i := 0 to Ord(kb_end) - 1 do
    if i <> slot then
     if KeyBindingsInfo[i].pkey^ = key then
       KeyBindingsInfo[i].pkey^ := oldk;
  KeyBindingsInfo[slot].pkey^ := key;
end;

//==============================================================================
//
// M_DrawBindings
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings(const m: menu_t; const start, stop: integer);
var
  i: integer;
  ppos: menupos_t;
  drawkey: boolean;
begin
  M_WriteCenterText3('Key Bindings', 15);
  for i := 0 to stop - start - 1 do
  begin
    ppos := TMenuRoutines.M_WriteText(m.x, m.y + m.itemheight * i, KeyBindingsInfo[start + i].text + ': ');
    drawkey := true;
    if TMenuLocalRoutines.bindkeyEnter then
      if i = TMenuLocalRoutines.bindkeySlot - start then
        if (TGameSession.GameTic div 18) mod 2 <> 0 then
          drawkey := false;
    if drawkey then
      M_WriteWhiteText(ppos.x, ppos.y, M_KeyToString(KeyBindingsInfo[start + i].pkey^));
  end;
end;

//==============================================================================
//
// M_DrawBindings1
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings1;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef1, 0, Ord(kb_lookup));
end;

//==============================================================================
//
// M_DrawBindings2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings2;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef2, Ord(kb_lookup), Ord(kb_usehealth));
end;

//==============================================================================
//
// M_DrawBindings3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings3;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef3, Ord(kb_usehealth), Ord(kb_weapon0));
end;

//==============================================================================
//
// M_DrawBindings4
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings4;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef4, Ord(kb_weapon0), Ord(kb_am_gobigkey));
end;

//==============================================================================
//
// M_DrawBindings5
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings5;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef5, Ord(kb_am_gobigkey), Ord(kb_end));
end;

//==============================================================================
// M_KeyBindingSelect1
//
// Select key binding
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect1(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[choice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect2(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_lookup) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_lookup) + choice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect3(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_usehealth) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_usehealth) + choice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect4
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect4(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_weapon0) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_weapon0) + choice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect5
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect5(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_am_gobigkey) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_am_gobigkey) + choice].pkey^;
end;

//==============================================================================
//
// M_ReadSaveStrings
//  read the strings from the savegame files
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadSaveStrings;
var
  i, j, len: integer;
  buf: PByteArray;
  fname: string;
begin
  for i := 0 to Ord(load_end) - 1 do
  begin
    TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[i], SizeOf(menuscreenbuffer_t));
    fname := TSaveSlotRoutines.M_SafeFilePath(TArgvRoutines.M_SaveFileName(''), TSaveSlotRoutines.M_MakeStrifeSaveDir(i, '\name'));
    TMenuData.LoadMenu[i].status := 0;
    if TDelphiRoutines.fexists(fname) then
    begin
      len := M_Files.ReadFile(fname, pointer(buf));
      if len = 32 then
      begin
        savegamestrings[i] := '';
        for j := 0 to 31 do
          if buf[j] = 0 then
            break
          else
            savegamestrings[i] := savegamestrings[i] + Chr(buf[j]);
        TMenuData.LoadMenu[i].status := 1;

        fname := TSaveSlotRoutines.M_SafeFilePath(TArgvRoutines.M_SaveFileName(''), TSaveSlotRoutines.M_MakeStrifeSaveDir(i, '\sshot'));
        if TDelphiRoutines.fexists(fname) then
        begin
          TZoneRoutines.Z_Free(buf);
          len := M_Files.ReadFile(fname, pointer(buf));
          if len = SizeOf(menuscreenbuffer_t) then
            TDelphiRoutines.memcpy(@TMenuLocalRoutines.savegameshots[i], buf, SizeOf(menuscreenbuffer_t))
          else
            TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[i], SizeOf(menuscreenbuffer_t));
        end;

      end;
      TZoneRoutines.Z_Free(buf);
    end;
  end;
end;

//==============================================================================
// M_DrawSaveLoadBorder
//
// Draw border for the savegame description
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSaveLoadBorder(x, y: integer);
var
  i: integer;
begin
  TVideoRoutines.V_DrawPatch(x - 8, y + 7, SCN_TMP, 'M_LSLEFT', false);

  for i := 0 to 23 do
  begin
    TVideoRoutines.V_DrawPatch (x, y + 7, SCN_TMP, 'M_LSCNTR', false);
    x := x + 8;
  end;

  TVideoRoutines.V_DrawPatch(x, y + 7, SCN_TMP, 'M_LSRGHT', false);
end;

//==============================================================================
//
// M_DrawSaveLoadScreenShot
// JVAL: 20200303 - Draw Game Screenshot in Load/Save screens
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSaveLoadScreenShot(const screenshot: Pmenuscreenbuffer_t; const mnpos: integer);
const
  SHOT_X = 320 - MN_SCREENSHOTWIDTH - 4;
  SHOT_Y = 34 - MN_SCREENSHOTHEIGHT div 2 - 4;
var
  i, x, y, spos: integer;
  b: byte;
begin
  if screenshot = nil then
    exit;

  if not TImagingSaveThumbnailFormat.IsValid(screenshot^) then
  begin
    for i := 0 to MN_SCREENSHOTSIZE - 1 do
      screenshot.data[i] := TRendererData.aprox_black;
  end
  else
  begin
    for i := 0 to MN_SCREENSHOTSIZE - 1 do
      if screenshot.data[i] = 0 then
        screenshot.data[i] := TRendererData.aprox_black;
  end;

  TVideoRoutines.V_DrawPatch(SHOT_X - 7, SHOT_Y + mnpos * TMenuData.Loaddef.itemheight + TMenuData.Loaddef.itemheight div 2 - 4, SCN_TMP, 'M_SSHOT', false);

  // Draw screenshot starting at (SHOT_X,SHOT_Y) position
  for y := 0 to MN_SCREENSHOTHEIGHT - 1 do
  begin
    spos := (y + SHOT_Y + mnpos * TMenuData.Loaddef.itemheight + TMenuData.Loaddef.itemheight div 2 - 1) * 320 + SHOT_X;
    for x := 0 to MN_SCREENSHOTWIDTH - 1 do
    begin
      b := screenshot.data[y * MN_SCREENSHOTWIDTH + x];
      if b <> 0 then
        TVideoDataRoutines.screens[SCN_TMP][spos] := b;
      inc(spos);
    end;
  end;
end;

//==============================================================================
// M_DrawLoad
//
// M_LoadGame & Cie.
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawLoad;
var
  i: integer;
begin
  TVideoRoutines.V_DrawPatch(72, 8, SCN_TMP, 'M_LOADG', false);

  for i := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + 18 * i);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + 18 * i, savegamestrings[i]);
    if TMenuRoutines.itemon = i then
      M_DrawSaveLoadScreenShot(@TMenuLocalRoutines.savegameshots[i], i);
  end;
end;

//==============================================================================
// M_LoadSelect
//
// User wants to load this game
//
//==============================================================================
class procedure TMenuLocalRoutines.M_LoadSelect(choice: integer);
var
  name: string;
begin
  TGameRoutines.G_WriteSaveName(choice, savegamestrings[choice]);
  TSaveSlotRoutines.M_ToCurr();

  // use safe & portable filepath concatenation for Choco
  name := TSaveSlotRoutines.M_SafeFilePath(TArgvRoutines.M_SaveFileName(''), TSaveSlotRoutines.M_MakeStrifeSaveDir(choice, ''));

  TGameRoutines.G_ReadCurrent(name);
  TMenuLocalRoutines.quickSaveSlot := choice;
  TMenuRoutines.M_ClearMenus;
end;

//==============================================================================
// M_LoadGame
//
// Selected from DOOM menu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_LoadGame(choice: integer);
begin
  if TGameSession.NetGame then
  begin
    M_StartMessage(TStrifeTexts.LOADNET + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  TMenuRoutines.M_SetupNextMenu(@TMenuData.LoadDef);
  M_ReadSaveStrings;
end;

//==============================================================================
// M_DrawSave
//
//  M_SaveGame & Cie.
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSave;
var
  i: integer;
begin
  TVideoRoutines.V_DrawPatch(72, 8, SCN_TMP, 'M_SAVEG', false);
  for i := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + 18 * i);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + 18 * i, savegamestrings[i]);
    if TMenuRoutines.itemon = i then
      M_DrawSaveLoadScreenShot(@TScreenshotMenuState.mn_screenshotbuffer, i);
  end;

  if TMenuLocalRoutines.saveStringEnter <> 0 then
  begin
    i := TMenuRoutines.M_StringWidth(savegamestrings[TMenuLocalRoutines.saveSlot]);
    if (TGameSession.GameTic div 18) mod 2 = 0 then
      TMenuRoutines.M_WriteText(TMenuData.LoadDef.x + i, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * TMenuLocalRoutines.saveSlot, '_');
  end;
end;

//==============================================================================
// M_DoSave
//
// M_Responder calls this when user is finished
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DoSave(slot: integer);
begin
  if slot >= 0 then
  begin
    TGameSession.sendsave := true;
    TGameRoutines.G_WriteSaveName(slot, savegamestrings[slot]);
    TMenuRoutines.M_ClearMenus;
    TMenuLocalRoutines.quickSaveSlot := slot;
    TSaveSlotRoutines.M_ClearSlot;
    TSaveSlotRoutines.M_FromCurr;
  end
  else
    M_StartMessage(TDehMainRoutines.DEH_GetString(TStrifeTexts.QSAVESPOT), nil, false);
end;

//==============================================================================
// M_SaveSelect
//
// User wants to save. Start string input for M_Responder
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SaveSelect(choice: integer);
var
  s: string;
  i: integer;
  c: char;
begin
  // we are going to be intercepting all chars
  TMenuLocalRoutines.saveStringEnter := 1;

  TMenuLocalRoutines.saveSlot := choice;
  TMenuLocalRoutines.quickSaveSlot := choice;
  saveOldString := savegamestrings[choice];
  // JVAL 21/4/2017
  if TMenuRoutines.keepsavegamename then
  begin
    s := '';
    for i := 1 to Length(savegamestrings[choice]) do
    begin
      c := savegamestrings[choice][i];
      if c in [#0, #13, #10, ' '] then
        Break
      else
        s := s + c;
    end;
    savegamestrings[choice] := s;
  end
  else if savegamestrings[choice] <> '' then
    savegamestrings[choice] := '';
  TMenuLocalRoutines.saveCharIndex := Length(savegamestrings[choice]);
end;

//==============================================================================
// M_SaveGame
//
// Selected from DOOM menu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SaveGame(choice: integer);
begin
  // [STRIFE]
  if TGameSession.NetGame then
  begin
    // haleyjd 20110211: Hooray for Rogue's awesome multiplayer support...
    M_StartMessage(TDehMainRoutines.DEH_GetString('You can''t save a netgame'), nil, false);
    exit;
  end;

  if not TGameSession.UserGame then
  begin
    M_StartMessage(TStrifeTexts.SAVEDEAD + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  if TGameSession.GameState <> GS_LEVEL then
    exit;

  // haleyjd 20130301: in 1.31, we can choose a slot again.
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SaveDef);
  M_ReadSaveStrings;
end;

//==============================================================================
//
// M_StartSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_StartSound(origin: pointer; sfx_id: integer);
begin
  if TGameSession.GameState = GS_ENDOOM then
    exit;
  TSoundRoutines.S_StartSound(origin, sfx_id);
end;

//==============================================================================
// M_QuickSaveResponse
//
//      M_QuickSave
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickSaveResponse(ch: integer);
begin
  if ch = Ord('y') then
  begin
    M_DoSave(TMenuLocalRoutines.quickSaveSlot);
    M_StartSound(nil, Ord(sfx_mtalht)); // [STRIFE] sound
  end;
end;

//==============================================================================
//
// M_QuickSave
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickSave;
var
  tempstring: string;
begin
  if TGameSession.NetGame then
  begin
    M_StartMessage(TDehMainRoutines.DEH_GetString('You can''t save a netgame'), nil, false);
    exit;
  end;

  if not TGameSession.UserGame then
  begin
    M_StartSound(nil, Ord(sfx_oof));
    exit;
  end;

  if TGameSession.GameState <> GS_LEVEL then
    exit;

  if TMenuLocalRoutines.quickSaveSlot < 0 then
  begin
    TMenuRoutines.M_StartControlPanel;
    M_ReadSaveStrings;
    TMenuRoutines.M_SetupNextMenu(@TMenuData.SaveDef);
    TMenuLocalRoutines.quickSaveSlot := -2;  // means to pick a slot now
    exit;
  end;

  TDelphiRoutines.sprintf(tempstring, TStrifeTexts.QSPROMPT + #13#10 + TStrifeTexts.PRESSYN, [savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
  M_StartMessage(tempstring, @M_QuickSaveResponse, true);
end;

//==============================================================================
// M_QuickLoadResponse
//
// M_QuickLoad
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickLoadResponse(ch: integer);
begin
  if ch = Ord('y') then
  begin
    M_LoadSelect(TMenuLocalRoutines.quickSaveSlot);
    M_StartSound(nil, Ord(sfx_mtalht)); // [STRIFE] sound
  end;
end;

//==============================================================================
//
// M_QuickLoad
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickLoad;
var
  tempstring: string;
begin
  if TGameSession.NetGame then
  begin
    M_StartMessage(TStrifeTexts.QLOADNET + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  if TMenuLocalRoutines.quickSaveSlot < 0 then
  begin
    M_StartMessage(TStrifeTexts.QSAVESPOT + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  TDelphiRoutines.sprintf(tempstring, TStrifeTexts.QLPROMPT + #13#10 + TStrifeTexts.PRESSYN, [savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
  M_StartMessage(tempstring, @M_QuickLoadResponse, true);
end;

//==============================================================================
// M_DrawReadThis1
//
// Read This Menus
// Had a "quick hack to fix romero bug"
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawReadThis1;
begin
  TMenuRoutines.inhelpscreens := true;
  TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP1);
end;

//==============================================================================
// M_DrawReadThis2
//
// Read This Menus - optional second page.
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawReadThis2;
begin
  TMenuRoutines.inhelpscreens := true;
  TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP2);
end;

//==============================================================================
//
// M_DrawReadThisExt
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawReadThisExt;
begin
  TMenuRoutines.inhelpscreens := true;
  TVideoRoutines.V_PageDrawer(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(TMenuLocalRoutines.extrahelpscreens.Numbers[TMenuData.extrahelpscreens_idx])));
end;

//==============================================================================
// M_DrawReadThis3
//
// Read This Menus - third page.
// haleyjd 08/28/10: [STRIFE] New function to draw HELP3.
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawReadThis3;
begin
  TMenuRoutines.inhelpscreens := true;
  TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP3);
end;

//==============================================================================
// M_DrawSoundVol
//
// Change Sfx & Music volumes
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSoundVol;
begin
  TVideoRoutines.V_DrawPatch(60, 34, SCN_TMP, 'M_SVOL', false);

  M_DrawThermo(
    TMenuData.SoundVolDef.x, TMenuData.SoundVolDef.y + LINEHEIGHT * (Ord(sfx_vol) + 1), 16, TSoundRoutines.snd_SfxVolume);

  M_DrawThermo(
    TMenuData.SoundVolDef.x, TMenuData.SoundVolDef.y + LINEHEIGHT * (Ord(music_vol) + 1), 16, TSoundRoutines.snd_MusicVolume);

  M_DrawThermo(
    TMenuData.SoundVolDef.x, TMenuData.SoundVolDef.y + LINEHEIGHT * (Ord(voice_vol) + 1), 16, TSoundRoutines.snd_VoiceVolume);

end;

//==============================================================================
//
// M_DrawCompatibility
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawCompatibility;
begin
  M_WriteCenterText3('Compatibility', 15);
end;

const
  mkeyboardmodes: array[0..3] of string = ('ARROWS', 'WASD', 'ESDF', 'CUSTOM');

//==============================================================================
//
// M_SetKeyboardMoveMode
//
//==============================================================================
class procedure TMenuRoutines.M_SetKeyboardMoveMode(const mode: integer);
begin
  if mode = 0 then
  begin
    TGameSession.key_up := 173;
    TGameSession.key_down := 175;
    TGameSession.key_strafeleft := 44;
    TGameSession.key_straferight := 46;
    TGameSession.key_right := KEY_RIGHTARROW;
    TGameSession.key_left := KEY_LEFTARROW;
    TGameSession.key_jump := Ord('a');
    TGameSession.key_crouch := Ord('s');
    TGameSession.key_fire := KEY_RCTRL;
    TGameSession.key_use := Ord(' ');
    TGameSession.key_strafe := KEY_RALT;
    TGameSession.key_speed := KEY_RSHIFT;
    TGameSession.key_lookup := KEY_PAGEUP;
    TGameSession.key_lookdown := KEY_PAGEDOWN;
    TGameSession.key_lookcenter := Ord('*');
    TGameSession.key_lookright := Ord(']');
    TGameSession.key_lookleft := Ord('[');
    TGameSession.key_invuse := KEY_ENTER;
    TGameSession.key_invdrop := KEY_BACKSPACE;
    TGameSession.key_usehealth := Ord('h');
    TGameSession.key_mission := Ord('w');
    TGameSession.key_invpop := Ord('z');
    TGameSession.key_invkey := Ord('k');
    TGameSession.key_invhome := KEY_HOME;
    TGameSession.key_invend := KEY_END;
    TGameSession.key_invleft := KEY_INS;
    TGameSession.key_invright := KEY_DELETE;
    TGameSession.key_invquery := Ord('q');
    TAutomapRoutines.AM_GOBIGKEY := Ord('o');
    TAutomapRoutines.AM_FOLLOWKEY := Ord('f');
    TAutomapRoutines.AM_GRIDKEY := Ord('g');
    TAutomapRoutines.AM_ROTATEKEY := Ord('r');
    TAutomapRoutines.AM_TEXTUREDAUTOMAP := Ord('t');
    TAutomapRoutines.AM_MARKKEY := Ord('m');
    TAutomapRoutines.AM_CLEARMARKKEY := Ord('c');
  end
  else if mode = 1 then
  begin
    TGameSession.key_up := 119;
    TGameSession.key_down := 115;
    TGameSession.key_strafeleft := 97;
    TGameSession.key_straferight := 100;
    TGameSession.key_right := KEY_RIGHTARROW;
    TGameSession.key_left := KEY_LEFTARROW;
    TGameSession.key_jump := Ord('e');
    TGameSession.key_crouch := Ord('r');
    TGameSession.key_fire := KEY_RCTRL;
    TGameSession.key_use := Ord(' ');
    TGameSession.key_strafe := KEY_RALT;
    TGameSession.key_speed := KEY_RSHIFT;
    TGameSession.key_lookup := KEY_PAGEUP;
    TGameSession.key_lookdown := KEY_PAGEDOWN;
    TGameSession.key_lookcenter := Ord('*');
    TGameSession.key_lookright := Ord(']');
    TGameSession.key_lookleft := Ord('[');
    TGameSession.key_invuse := KEY_ENTER;
    TGameSession.key_invdrop := KEY_BACKSPACE;
    TGameSession.key_usehealth := Ord('h');
    TGameSession.key_mission := Ord('m');
    TGameSession.key_invpop := Ord('z');
    TGameSession.key_invkey := Ord('k');
    TGameSession.key_invhome := KEY_HOME;
    TGameSession.key_invend := KEY_END;
    TGameSession.key_invleft := KEY_INS;
    TGameSession.key_invright := KEY_DELETE;
    TGameSession.key_invquery := Ord('q');
    TAutomapRoutines.AM_GOBIGKEY := Ord('o');
    TAutomapRoutines.AM_FOLLOWKEY := Ord('f');
    TAutomapRoutines.AM_GRIDKEY := Ord('g');
    TAutomapRoutines.AM_ROTATEKEY := Ord('r');
    TAutomapRoutines.AM_TEXTUREDAUTOMAP := Ord('t');
    TAutomapRoutines.AM_MARKKEY := Ord('m');
    TAutomapRoutines.AM_CLEARMARKKEY := Ord('c');
  end
  else if mode = 2 then
  begin
    TGameSession.key_up := 101;
    TGameSession.key_down := 100;
    TGameSession.key_strafeleft := 115;
    TGameSession.key_straferight := 102;
    TGameSession.key_right := KEY_RIGHTARROW;
    TGameSession.key_left := KEY_LEFTARROW;
    TGameSession.key_jump := Ord('r');
    TGameSession.key_crouch := Ord('t');
    TGameSession.key_fire := KEY_RCTRL;
    TGameSession.key_use := Ord(' ');
    TGameSession.key_strafe := KEY_RALT;
    TGameSession.key_speed := KEY_RSHIFT;
    TGameSession.key_lookup := KEY_PAGEUP;
    TGameSession.key_lookdown := KEY_PAGEDOWN;
    TGameSession.key_lookcenter := Ord('*');
    TGameSession.key_lookright := Ord(']');
    TGameSession.key_lookleft := Ord('[');
    TGameSession.key_invuse := KEY_ENTER;
    TGameSession.key_invdrop := KEY_BACKSPACE;
    TGameSession.key_usehealth := Ord('h');
    TGameSession.key_mission := Ord('w');
    TGameSession.key_invpop := Ord('z');
    TGameSession.key_invkey := Ord('k');
    TGameSession.key_invhome := KEY_HOME;
    TGameSession.key_invend := KEY_END;
    TGameSession.key_invleft := KEY_INS;
    TGameSession.key_invright := KEY_DELETE;
    TGameSession.key_invquery := Ord('q');
    TAutomapRoutines.AM_GOBIGKEY := Ord('o');
    TAutomapRoutines.AM_FOLLOWKEY := Ord('l');
    TAutomapRoutines.AM_GRIDKEY := Ord('g');
    TAutomapRoutines.AM_ROTATEKEY := Ord('r');
    TAutomapRoutines.AM_TEXTUREDAUTOMAP := Ord('t');
    TAutomapRoutines.AM_MARKKEY := Ord('m');
    TAutomapRoutines.AM_CLEARMARKKEY := Ord('c');
  end;
end;

//==============================================================================
//
// M_GetKeyboardMoveMode
//
//==============================================================================
class function TMenuLocalRoutines.M_GetKeyboardMoveMode: integer;
begin
  if (TGameSession.key_up = 173) and
     (TGameSession.key_down = 175) and
     (TGameSession.key_strafeleft = 44) and
     (TGameSession.key_straferight = 46) and
     (TGameSession.key_right = KEY_RIGHTARROW) and
     (TGameSession.key_left = KEY_LEFTARROW) and
     (TGameSession.key_jump = Ord('a')) and
     (TGameSession.key_crouch = Ord('s')) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = KEY_RCTRL) and
     (TGameSession.key_use = Ord(' ')) and
     (TGameSession.key_strafe = KEY_RALT) and
     (TGameSession.key_speed = KEY_RSHIFT) and
     (TGameSession.key_lookup = KEY_PAGEUP) and
     (TGameSession.key_lookdown = KEY_PAGEDOWN) and
     (TGameSession.key_lookcenter = Ord('*')) and
     (TGameSession.key_lookright = Ord(']')) and
     (TGameSession.key_lookleft = Ord('[')) and
     (TGameSession.key_invuse = KEY_ENTER) and
     (TGameSession.key_invdrop = KEY_BACKSPACE) and
     (TGameSession.key_usehealth = Ord('h')) and
     (TGameSession.key_mission = Ord('w')) and
     (TGameSession.key_invpop = Ord('z')) and
     (TGameSession.key_invkey = Ord('k')) and
     (TGameSession.key_invhome = KEY_HOME) and
     (TGameSession.key_invend = KEY_END) and
     (TGameSession.key_invleft = KEY_INS) and
     (TGameSession.key_invright = KEY_DELETE) and
     (TGameSession.key_invquery = Ord('q')) and
     (TAutomapRoutines.AM_GOBIGKEY = Ord('o')) and
     (TAutomapRoutines.AM_FOLLOWKEY = Ord('f')) and
     (TAutomapRoutines.AM_GRIDKEY = Ord('g')) and
     (TAutomapRoutines.AM_ROTATEKEY = Ord('r')) and
     (TAutomapRoutines.AM_TEXTUREDAUTOMAP = Ord('t')) and
     (TAutomapRoutines.AM_MARKKEY = Ord('m')) and
     (TAutomapRoutines.AM_CLEARMARKKEY = Ord('c')) then
  begin
    result := 0;
    exit;
  end;

  if (TGameSession.key_up = 119) and
     (TGameSession.key_down = 115) and
     (TGameSession.key_strafeleft = 97) and
     (TGameSession.key_straferight = 100) and
     (TGameSession.key_right = KEY_RIGHTARROW) and
     (TGameSession.key_left = KEY_LEFTARROW) and
     (TGameSession.key_jump = Ord('e')) and
     (TGameSession.key_crouch = Ord('r')) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = KEY_RCTRL) and
     (TGameSession.key_use = Ord(' ')) and
     (TGameSession.key_strafe = KEY_RALT) and
     (TGameSession.key_speed = KEY_RSHIFT) and
     (TGameSession.key_lookup = KEY_PAGEUP) and
     (TGameSession.key_lookdown = KEY_PAGEDOWN) and
     (TGameSession.key_lookcenter = Ord('*')) and
     (TGameSession.key_lookright = Ord(']')) and
     (TGameSession.key_lookleft = Ord('[')) and
     (TGameSession.key_invuse = KEY_ENTER) and
     (TGameSession.key_invdrop = KEY_BACKSPACE) and
     (TGameSession.key_usehealth = Ord('h')) and
     (TGameSession.key_mission = Ord('m')) and
     (TGameSession.key_invpop = Ord('z')) and
     (TGameSession.key_invkey = Ord('k')) and
     (TGameSession.key_invhome = KEY_HOME) and
     (TGameSession.key_invend = KEY_END) and
     (TGameSession.key_invleft = KEY_INS) and
     (TGameSession.key_invright = KEY_DELETE) and
     (TGameSession.key_invquery = Ord('q')) and
     (TAutomapRoutines.AM_GOBIGKEY = Ord('o')) and
     (TAutomapRoutines.AM_FOLLOWKEY = Ord('f')) and
     (TAutomapRoutines.AM_GRIDKEY = Ord('g')) and
     (TAutomapRoutines.AM_ROTATEKEY = Ord('r')) and
     (TAutomapRoutines.AM_TEXTUREDAUTOMAP = Ord('t')) and
     (TAutomapRoutines.AM_MARKKEY = Ord('m')) and
     (TAutomapRoutines.AM_CLEARMARKKEY = Ord('c')) then
  begin
    result := 1;
    exit;
  end;

  if (TGameSession.key_up = 101) and
     (TGameSession.key_down = 100) and
     (TGameSession.key_strafeleft = 115) and
     (TGameSession.key_straferight = 102) and
     (TGameSession.key_right = KEY_RIGHTARROW) and
     (TGameSession.key_left = KEY_LEFTARROW) and
     (TGameSession.key_jump = Ord('r')) and
     (TGameSession.key_crouch = Ord('t')) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = KEY_RCTRL) and
     (TGameSession.key_use = Ord(' ')) and
     (TGameSession.key_strafe = KEY_RALT) and
     (TGameSession.key_speed = KEY_RSHIFT) and
     (TGameSession.key_lookup = KEY_PAGEUP) and
     (TGameSession.key_lookdown = KEY_PAGEDOWN) and
     (TGameSession.key_lookcenter = Ord('*')) and
     (TGameSession.key_lookright = Ord(']')) and
     (TGameSession.key_lookleft = Ord('[')) and
     (TGameSession.key_invuse = KEY_ENTER) and
     (TGameSession.key_invdrop = KEY_BACKSPACE) and
     (TGameSession.key_usehealth = Ord('h')) and
     (TGameSession.key_mission = Ord('w')) and
     (TGameSession.key_invpop = Ord('z')) and
     (TGameSession.key_invkey = Ord('k')) and
     (TGameSession.key_invhome = KEY_HOME) and
     (TGameSession.key_invend = KEY_END) and
     (TGameSession.key_invleft = KEY_INS) and
     (TGameSession.key_invright = KEY_DELETE) and
     (TGameSession.key_invquery = Ord('q')) and
     (TAutomapRoutines.AM_GOBIGKEY = Ord('o')) and
     (TAutomapRoutines.AM_FOLLOWKEY = Ord('l')) and
     (TAutomapRoutines.AM_GRIDKEY = Ord('g')) and
     (TAutomapRoutines.AM_ROTATEKEY = Ord('r')) and
     (TAutomapRoutines.AM_TEXTUREDAUTOMAP = Ord('t')) and
     (TAutomapRoutines.AM_MARKKEY = Ord('m')) and
     (TAutomapRoutines.AM_CLEARMARKKEY = Ord('c')) then
  begin
    result := 2;
    exit;
  end;

  result := 3;
end;

//==============================================================================
//
// M_KeyboardMoveModeArrows
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardMoveModeArrows(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMoveMode(0);
end;

//==============================================================================
//
// M_KeyboardMoveModeWASD
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardMoveModeWASD(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMoveMode(1);
end;

//==============================================================================
//
// M_KeyboardMoveModeESDF
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardMoveModeESDF(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMoveMode(2);
end;

//==============================================================================
//
// M_SwitchKeyboardMoveMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchKeyboardMoveMode(choice: integer);
var
  old: integer;
begin
  old := M_GetKeyboardMoveMode;
  case old of
    0: M_KeyboardMoveModeWASD(choice);
    1: M_KeyboardMoveModeESDF(choice);
  else
    M_KeyboardMoveModeArrows(choice);
  end;
end;

//==============================================================================
//
// M_CmdKeyboardMoveMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdKeyboardMoveMode(const parm1, parm2: string);
var
  wrongparms: boolean;
  sparm1: string;
begin
  wrongparms := false;

  if (parm1 = '') or (parm2 <> '') then
    wrongparms := true;

  sparm1 := TDelphiRoutines.strupper(parm1);

  if (parm1 <> '0') and (parm1 <> '1')and (parm1 <> '2') and
     (sparm1 <> 'ARROWS') and (sparm1 <> 'WASD')  and (sparm1 <> 'ESDF') then
    wrongparms := true;

  if wrongparms then
  begin
    TDelphiRoutines.printf('Specify the keyboard move mode:'#13#10);
    TDelphiRoutines.printf('  0: Arrows'#13#10);
    TDelphiRoutines.printf('  1: WASD'#13#10);
    TDelphiRoutines.printf('  2: ESDF'#13#10);
    exit;
  end;

  if (parm1 = '0') or (sparm1 = 'ARROWS') then
    TMenuRoutines.M_SetKeyboardMoveMode(0)
  else if (parm1 = '1') or (sparm1 = 'WASD') then
    TMenuRoutines.M_SetKeyboardMoveMode(1)
  else if (parm1 = '2') or (sparm1 = 'ESDF') then
    TMenuRoutines.M_SetKeyboardMoveMode(2);
end;

const
  mautorunstrings: array[0..2] of string = ('OFF', 'ON', 'USE CAPS LOCK');

//==============================================================================
//
// M_DrawControls
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawControls;
var
  ppos: menupos_t;
begin
  M_WriteCenterText3('Controls', 15);

  TGameSession.autorunmode := TDelphiRoutines.GetIntegerInRange(TGameSession.autorunmode, 0, 2);
  ppos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_autorun), 'Always run: ');
  M_WriteWhiteText(ppos.x, ppos.y, mautorunstrings[TGameSession.autorunmode]);

  ppos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_keyboardmovemode),
      'Keyboard movement: ');
  M_WriteWhiteText(ppos.x, ppos.y, mkeyboardmodes[M_GetKeyboardMoveMode]);
end;

//==============================================================================
//
// M_DrawSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSound;
begin
  M_WriteCenterText3('Sound', 15);
end;

//==============================================================================
//
// M_DrawSystem
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSystem;
var
  ppos: menupos_t;
begin
  M_WriteCenterText3('System', 15);

  M_Screenshot.FixFormat;
  ppos := TMenuRoutines.M_WriteText(TMenuData.SystemDef.x, TMenuData.SystemDef.y + TMenuData.SystemDef.itemheight * Ord(sys_screenshottype), 'Screenshot format: ');
  M_WriteWhiteText(ppos.x, ppos.y, TMiscState.screenshotformat);
end;

//==============================================================================
//
// M_OptionsSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSound(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SoundDef);
end;

//==============================================================================
//
// M_SoundVolume
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SoundVolume(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SoundVolDef);
end;

//==============================================================================
//
// M_OptionsConrols
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsConrols(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ControlsDef);
end;

//==============================================================================
//
// M_OptionsSensitivity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSensitivity(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SensitivityDef);
end;

//==============================================================================
//
// M_OptionsAutorun
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsAutorun(choice: integer);
begin
  TGameSession.autorunmode := TDelphiRoutines.GetIntegerInRange(TGameSession.autorunmode, 0, 2);
  inc(TGameSession.autorunmode);
  if TGameSession.autorunmode = 3 then
    TGameSession.autorunmode := 0;
end;

//==============================================================================
//
// M_OptionsCompatibility
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsCompatibility(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.CompatibilityDef);
end;

//==============================================================================
//
// M_OptionsSystem
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSystem(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SystemDef);
end;

//==============================================================================
//
// M_OptionsGeneral
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsGeneral(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsGeneralDef);
end;

//==============================================================================
//
// M_OptionsDisplay
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplay(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayDef);
end;

//==============================================================================
//
// M_OptionsDisplayDetail
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayDetail(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayDetailDef);
end;

//==============================================================================
//
// M_SetVideoMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SetVideoMode(choice: integer);
var
  idx: integer;
begin
  idx := M_DisplayModes.NearestIndex(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
  if idx >= 0 then
    TMenuLocalRoutines.mdisplaymode_idx := idx;
  TMenuData.OptionsDisplayVideoModeDef.lastOn := 0;
  TMenuRoutines.itemOn := 0;
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayVideoModeDef);
end;

//==============================================================================
//
// M_OptionsDisplayAutomap
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAutomap(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAutomapDef);
end;

//==============================================================================
//
// M_OptionsDisplayAppearance
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAppearance(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAppearanceDef);
end;

//==============================================================================
//
// M_OptionAspectRatio
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionAspectRatio(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAspectRatioDef);
end;

//==============================================================================
//
// M_OptionCameraShift
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionCameraShift(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayCameraDef);
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// M_OptionsDisplayLightmap
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayLightmap(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsLightmapDef);
end;
{$ENDIF}

//==============================================================================
//
// M_OptionsDisplayUncappedFrameRate
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayUncappedFrameRate(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsUncappedFrameRateDef);
end;

//==============================================================================
//
// M_ChangeCameraXY
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeCameraXY(choice: integer);
begin
  case choice of
    0: TRendererCameras.chasecamera_viewxy := TRendererCameras.chasecamera_viewxy - 8;
    1: TRendererCameras.chasecamera_viewxy := TRendererCameras.chasecamera_viewxy + 8;
  end;
  TRendererCameras.chasecamera_viewxy := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewxy, CHASECAMERA_XY_MIN, CHASECAMERA_XY_MAX);
end;

//==============================================================================
//
// M_ChangeCameraZ
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeCameraZ(choice: integer);
begin
  case choice of
    0: TRendererCameras.chasecamera_viewz := TRendererCameras.chasecamera_viewz - 4;
    1: TRendererCameras.chasecamera_viewz := TRendererCameras.chasecamera_viewz + 4;
  end;
  TRendererCameras.chasecamera_viewz := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewz, CHASECAMERA_Z_MIN, CHASECAMERA_Z_MAX);
end;

const
  NUMSTRASPECTRATIOS = 5;
  straspectratios: array[0..NUMSTRASPECTRATIOS - 1] of string =
    ('AUTO', '4:3', '16:10', '16:9', '1.85:1');

//==============================================================================
//
// M_SwitchForcedAspectRatio
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchForcedAspectRatio(choice: integer);
begin
  TMenuLocalRoutines.aspectratioidx := (TMenuLocalRoutines.aspectratioidx + 1) mod NUMSTRASPECTRATIOS;
  if TMenuLocalRoutines.aspectratioidx = 0 then
    TRendererAspect.forcedaspectstr := '0'
  else
  begin
    TRendererAspect.widescreensupport := true;
    TRendererAspect.forcedaspectstr := straspectratios[TMenuLocalRoutines.aspectratioidx];
  end;
  TRendererMain.setsizeneeded := true;
end;

//==============================================================================
//
// _nearest_aspect_index
//
//==============================================================================
class function TMenuLocalRoutines._nearest_aspect_index: integer;
var
  asp: single;
  i: integer;
  diff, test, mx: single;
  ar, par: string;
begin
  result := 0;

  asp := TRendererAspect.R_ForcedAspect;
  if asp < 1.0 then
    exit;

  mx := 100000000.0;

  for i := 1 to NUMSTRASPECTRATIOS - 1 do
  begin
    TDelphiRoutines.splitstring(straspectratios[i], ar, par, [':', '/']);
    if par = '' then
      test := TDelphiRoutines.atof(ar)
    else
      test := TDelphiRoutines.atof(ar) / TDelphiRoutines.atof(par);
    diff := TDelphiRoutines.fabs(test - asp);
    if diff = 0 then
    begin
      result := i;
      exit;
    end;
    if diff < mx then
    begin
      result := i;
      mx := diff;
    end;
  end;
end;

//==============================================================================
//
// M_OptionsDisplayAdvanced
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAdvanced(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAdvancedDef);
end;

//==============================================================================
//
// M_OptionsDisplay32bit
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplay32bit(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplay32bitDef);
end;

{$IFDEF OPENGL}

//==============================================================================
//
// M_OptionsDisplayOpenGL
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGL(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLModels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLModels(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLModelsDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLVoxels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLVoxels(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLVoxelsDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLFilter
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLFilter(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLFilterDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLFog
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLFog(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLFogDef);
end;
{$ENDIF}

//==============================================================================
//
// M_SfxVol
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SfxVol(choice: integer);
begin
  case choice of
    0: if TSoundRoutines.snd_SfxVolume <> 0 then dec(TSoundRoutines.snd_SfxVolume);
    1: if TSoundRoutines.snd_SfxVolume < 15 then inc(TSoundRoutines.snd_SfxVolume);
  end;
  TSoundRoutines.S_SetSfxVolume(TSoundRoutines.snd_SfxVolume);
end;

//==============================================================================
//
// M_MusicVol
//
//==============================================================================
class procedure TMenuLocalRoutines.M_MusicVol(choice: integer);
begin
  case choice of
    0: if TSoundRoutines.snd_MusicVolume <> 0 then dec(TSoundRoutines.snd_MusicVolume);
    1: if TSoundRoutines.snd_MusicVolume < 15 then inc(TSoundRoutines.snd_MusicVolume);
  end;
  TSoundRoutines.S_SetMusicVolume(TSoundRoutines.snd_MusicVolume);
end;

//==============================================================================
//
// M_VoiceVol
//
//==============================================================================
class procedure TMenuLocalRoutines.M_VoiceVol(choice: integer);
begin
  case choice of
    0: if TSoundRoutines.snd_VoiceVolume > 0 then dec(TSoundRoutines.snd_VoiceVolume);
    1: if TSoundRoutines.snd_VoiceVolume < 15 then inc(TSoundRoutines.snd_VoiceVolume);
  end;
  TSoundRoutines.S_SetVoiceVolume(TSoundRoutines.snd_VoiceVolume);
end;

//==============================================================================
//
// M_DrawMainMenu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawMainMenu;
begin
  TVideoRoutines.V_DrawPatch(84, 2, SCN_TMP, 'M_STRIFE', false);
end;

//==============================================================================
// M_DrawNewGame
//
// M_NewGame
//
// haleyjd 08/31/10: [STRIFE] Changed M_NEWG -> M_NGAME
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawNewGame;
begin
  TVideoRoutines.V_DrawPatch(96, 14, SCN_TMP, TDehMainRoutines.DEH_GetString('M_NGAME'), false);
  TVideoRoutines.V_DrawPatch(54, 38, SCN_TMP, TDehMainRoutines.DEH_GetString('M_SKILL'), false);
end;

//==============================================================================
//
// M_NewGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_NewGame(choice: integer);
begin
  if TGameSession.NetGame and not TGameSession.DemoPlayback then
  begin
    M_StartMessage(TStrifeTexts.SNEWGAME + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  TMenuRoutines.M_SetupNextMenu(@TMenuData.NewDef);
end;

//==============================================================================
//
// M_DrawGameFiles
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawGameFiles;
begin
  M_WriteCenterText3('Game Files', 24);
end;

//==============================================================================
//
// M_VerifyNightmare
//
//==============================================================================
class procedure TMenuLocalRoutines.M_VerifyNightmare(ch: integer);
var
  map: integer;
begin
  if ch <> Ord('y') then
    exit;

  if TMainRoutines.isdemoversion then
    map := 33
  else
    map := 2;

  TMainRoutines.defaultskill := Ord(sk_nightmare);

  TGameRoutines.G_DeferedInitNew(sk_nightmare, map); // JVAL nightmare become sk_nightmare
  TMenuRoutines.M_ClearMenus;
end;

//==============================================================================
//
// M_ChooseSkill
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChooseSkill(choice: integer);
var
  map: integer;
begin
  if choice = Ord(newg_nightmare) then
  begin
    M_StartMessage(TStrifeTexts.SNIGHTMARE + #13#10 + TStrifeTexts.PRESSYN, @M_VerifyNightmare, true);
    exit;
  end;

  if TMainRoutines.isdemoversion then
    map := 33
  else
    map := 2;

  TMainRoutines.defaultskill := choice;

  TGameRoutines.G_DeferedInitNew(skill_t(choice), map);
  TMenuRoutines.M_ClearMenus;
end;

//
// M_Options
//
//==============================================================================
//
// M_DrawOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptions;
begin
  TVideoRoutines.V_DrawPatch(108, 15, SCN_TMP, 'M_OPTION', false);
end;

//==============================================================================
//
// M_DrawGeneralOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawGeneralOptions;
var
  stmp: string;
begin
  TVideoRoutines.V_DrawPatch(108, 15, SCN_TMP, 'M_OPTION', false);

  TDelphiRoutines.sprintf(stmp, 'Messages: %s', [TMenuData.msgstatus[TMenuRoutines.showMessages]]);
  TMenuRoutines.M_WriteText3(TMenuData.OptionsGeneralDef.x, TMenuData.OptionsGeneralDef.y + TMenuData.OptionsGeneralDef.itemheight * Ord(messages), stmp);

  M_DrawThermo(
    TMenuData.OptionsGeneralDef.x, TMenuData.OptionsGeneralDef.y + TMenuData.OptionsGeneralDef.itemheight * (Ord(scrnsize) + 1), 9, TMenuLocalRoutines.m_screensize);

  M_DrawThermo(
    TMenuData.OptionsGeneralDef.x, TMenuData.OptionsGeneralDef.y + TMenuData.OptionsGeneralDef.itemheight * (Ord(mousesens) + 1), 20, TMenuRoutines.mouseSensitivity);
end;

//==============================================================================
//
// M_DrawSensitivity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSensitivity;
begin
  M_WriteCenterText3('Mouse Sensitivity', 15);
  M_DrawThermo(
    TMenuData.SensitivityDef.x, TMenuData.SensitivityDef.y + TMenuData.SensitivityDef.itemheight * (Ord(sens_mousesensitivity) + 1), 20, TMenuRoutines.mouseSensitivity);

  M_DrawThermo(
    TMenuData.SensitivityDef.x, TMenuData.SensitivityDef.y + TMenuData.SensitivityDef.itemheight * (Ord(sens_mousesensitivityx) + 1), 11, TMenuRoutines.mouseSensitivityX);

  M_DrawThermo(
    TMenuData.SensitivityDef.x, TMenuData.SensitivityDef.y + TMenuData.SensitivityDef.itemheight * (Ord(sens_mousesensitivityy) + 1), 11, TMenuRoutines.mouseSensitivityY);
end;

//==============================================================================
//
// M_DrawDisplayOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawDisplayOptions;
begin
  M_WriteCenterText3('Display Options', 15);
end;

//==============================================================================
//
// M_DrawDisplayDetailOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawDisplayDetailOptions;
var
  LText: string;
  LPosition: menupos_t;
begin
  M_DrawDisplayOptions;

  LPosition := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayDetailDef.x, TMenuData.OptionsDisplayDetailDef.y + TMenuData.OptionsDisplayDetailDef.itemheight * Ord(od_detaillevel), 'Detail level: ');
  TDelphiRoutines.sprintf(LText, '%s (%dx%dx%s)', [detailStrings[TRendererHires.detailLevel], TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT,
    TMenuLocalRoutines.M_RendererMenu.ColorDepthText(TMenuData.colordepths[False], TMenuData.colordepths[True])]);
  M_WriteWhiteText(LPosition.x, LPosition.y, LText);
end;

//==============================================================================
//
// M_ChangeFullScreen
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeFullScreen(AChoice: integer);
begin
  TMenuLocalRoutines.M_RendererMenu.ToggleFullScreen;
end;

//==============================================================================
//
// M_DrawDisplaySetVideoMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawDisplaySetVideoMode;
var
  LText: string;
  LPosition: menupos_t;
begin
  M_DrawDisplayOptions;

  LPosition := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * Ord(odm_fullscreen), 'FullScreen: ');
  // the renderer first brings soft_fullscreen back into its modes, as the menu did before writing
  M_WriteWhiteText(LPosition.x, LPosition.y, TMenuLocalRoutines.M_RendererMenu.FullScreenText);

  if TMenuLocalRoutines.mdisplaymode_idx < 0 then
    TMenuLocalRoutines.mdisplaymode_idx := 0
  else if TMenuLocalRoutines.mdisplaymode_idx >= M_DisplayModes.Count then
    TMenuLocalRoutines.mdisplaymode_idx := M_DisplayModes.Count - 1;
  LPosition := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * Ord(odm_screensize), 'Screen Size: ');
  TDelphiRoutines.sprintf(LText, '(%dx%d)', [M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height]);
  M_WriteWhiteText(LPosition.x, LPosition.y, LText);

  M_DrawThermo(
    TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * (Ord(odm_screensize) + 1), 30, TMenuLocalRoutines.mdisplaymode_idx, M_DisplayModes.Count);

  if (M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width = TGameDefState.SCREENWIDTH) and (M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height = TGameDefState.SCREENHEIGHT) then
    LText := 'No change'
  else
    TDelphiRoutines.sprintf(LText, 'Set video mode to %dx%d...', [M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height]);
  TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * Ord(odm_setvideomode), LText);
end;

//==============================================================================
//
// M_SwitchShadeMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchShadeMode(choice: integer);
begin
  TMenuRoutines.shademenubackground := (TMenuRoutines.shademenubackground + 1) mod 3;
end;

const
  menubackrounds: array[0..2] of string =
    ('NONE', 'SHADOW', 'TEXTURE');

//==============================================================================
//
// M_DrawDisplayAppearanceOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawDisplayAppearanceOptions;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayAppearanceDef.x, TMenuData.OptionsDisplayAppearanceDef.y + TMenuData.OptionsDisplayAppearanceDef.itemheight * Ord(od_shademenubackground), 'Menu background: ');
  M_WriteWhiteText(ppos.x, ppos.y, menubackrounds[TMenuRoutines.shademenubackground mod 3]);
end;

//==============================================================================
//
// M_AutomapTraceSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_AutomapTraceSize(choice: integer);
begin
  case choice of
    0: TAutomapRoutines.automaptraceplayer := TAutomapRoutines.automaptraceplayer - 64;
    1: TAutomapRoutines.automaptraceplayer := TAutomapRoutines.automaptraceplayer + 64;
  end;

  TAutomapRoutines.automaptraceplayer := TDelphiRoutines.ibetween(TAutomapRoutines.automaptraceplayer, 0, NUMPLAYERTRACEHISTORY - 1);
end;

//==============================================================================
//
// M_DrawDisplayAutomapOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawDisplayAutomapOptions;
begin
  M_DrawDisplayOptions;

  TAutomapRoutines.automaptraceplayer := TDelphiRoutines.ibetween(TAutomapRoutines.automaptraceplayer, 0, NUMPLAYERTRACEHISTORY - 1);
  M_DrawThermo(
    TMenuData.OptionsDisplayAutomapDef.x, TMenuData.OptionsDisplayAutomapDef.y + TMenuData.OptionsDisplayAutomapDef.itemheight * (Ord(od_automapplayertrace) + 1), 16, (TAutomapRoutines.automaptraceplayer + 31) div 64);
end;

//==============================================================================
//
// M_DrawOptionsDisplayAdvanced
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayAdvanced;
begin
  M_DrawDisplayOptions;
end;

//==============================================================================
//
// M_DrawOptionsDisplayAspectRatio
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayAspectRatio;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  TMenuLocalRoutines.aspectratioidx := _nearest_aspect_index;
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayAspectRatioDef.x, TMenuData.OptionsDisplayAspectRatioDef.y + TMenuData.OptionsDisplayAspectRatioDef.itemheight * Ord(oda_forceaspectratio), 'Force Aspect Ratio: ');
  M_WriteWhiteText(ppos.x, ppos.y, straspectratios[_nearest_aspect_index]);
end;

//==============================================================================
//
// M_DrawOptionsDisplayCamera
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayCamera;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  TRendererCameras.chasecamera_viewxy := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewxy, CHASECAMERA_XY_MIN, CHASECAMERA_XY_MAX);
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraxy), 'Chase Camera XY position: ');
  M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewxy));

  TRendererCameras.chasecamera_viewz := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewz, CHASECAMERA_Z_MIN, CHASECAMERA_Z_MAX);
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraz), 'Chase Camera Z position: ');
  M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewz));

  M_DrawThermo(
    TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * (Ord(odc_chasecameraxy) + 1), 21, (TRendererCameras.chasecamera_viewxy - CHASECAMERA_XY_MIN) div 8, (CHASECAMERA_XY_MAX - CHASECAMERA_XY_MIN) div 8 + 1);

  M_DrawThermo(
    TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * (Ord(odc_chasecameraz) + 1), 21, (TRendererCameras.chasecamera_viewz - CHASECAMERA_Z_MIN) div 4, (CHASECAMERA_Z_MAX - CHASECAMERA_Z_MIN) div 4 + 1);
end;

{$IFNDEF OPENGL}
//==============================================================================
//
// M_ChangeLightmapColorIntensity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeLightmapColorIntensity(choice: integer);
begin
  case choice of
    0: if TMenuData.lightmapcolorintensityidx > 0 then
         dec(TMenuData.lightmapcolorintensityidx);
    1: if TMenuData.lightmapcolorintensityidx < (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div 8 then
         inc(TMenuData.lightmapcolorintensityidx);
  end;
  TRendererSoftLights.lightmapcolorintensity := MINLMCOLORSENSITIVITY + TMenuData.lightmapcolorintensityidx * 8;
end;

//==============================================================================
//
// M_ChangeLightmapFadeoutFunc
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeLightmapFadeoutFunc(choice: integer);
begin
  TRendererSoftLights.r_lightmapfadeoutfunc :=  (TRendererSoftLights.r_lightmapfadeoutfunc + 1) mod NUMLIGHTMAPFADEOUTFUNCS;
end;

//==============================================================================
//
// M_ChangeLightmapLightWidthFactor
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeLightmapLightWidthFactor(choice: integer);
begin
  case choice of
    0: if TRendererSoftLights.lightwidthfactor > MINLIGHTWIDTHFACTOR then
         dec(TRendererSoftLights.lightwidthfactor);
    1: if TRendererSoftLights.lightwidthfactor < MAXLIGHTWIDTHFACTOR then
         inc(TRendererSoftLights.lightwidthfactor);
  end;
end;

//==============================================================================
//
// M_ChangeLightmapVoxelAccuracy
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeLightmapVoxelAccuracy(choice: integer);
begin
  TRendererVoxels.r_voxellightmapaccuracy := TRendererVoxels.r_voxellightmapaccuracy + 1;
  if TRendererVoxels.r_voxellightmapaccuracy < 0 then
    TRendererVoxels.r_voxellightmapaccuracy := 2
  else if TRendererVoxels.r_voxellightmapaccuracy > 2 then
    TRendererVoxels.r_voxellightmapaccuracy := 0;
end;

//==============================================================================
//
// M_LightmapDefaults
//
//==============================================================================
class procedure TMenuLocalRoutines.M_LightmapDefaults(choice: integer);
begin
  TRendererSoftLights.lightmapcolorintensity := DEFLMCOLORSENSITIVITY;
  TRendererSoftLights.lightwidthfactor := DEFLIGHTWIDTHFACTOR;
  TRendererSoftLights.r_lightmaponmasked := true;
  TRendererVoxels.r_voxellightmapaccuracy := 1;
  TRendererSoftLights.r_lightmaponemitters := false;
  TRendererSoftLights.r_lightmapfadeoutfunc := 0;
end;

const
  strlightmapvoxelaccuracy: array[0..2] of string =
    ('LOW', 'NORMAL', 'HIGH');

const
  strlightmapfadefunc: array[0..NUMLIGHTMAPFADEOUTFUNCS - 1] of string =
    ('LINEAR', 'CURVED', 'PERSIST', 'COSINE', 'SIGMOID');

//==============================================================================
//
// M_DrawOptionsLightmap
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsLightmap;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  TRendererVoxels.r_voxellightmapaccuracy := TDelphiRoutines.ibetween(TRendererVoxels.r_voxellightmapaccuracy, 0, 2);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapvoxelaccuracy), 'Voxel illumination accuracy: ');
  M_WriteWhiteText(ppos.x, ppos.y, strlightmapvoxelaccuracy[TRendererVoxels.r_voxellightmapaccuracy]);

  TRendererSoftLights.r_lightmapfadeoutfunc := TDelphiRoutines.ibetween(TRendererSoftLights.r_lightmapfadeoutfunc, 0, NUMLIGHTMAPFADEOUTFUNCS - 1);
  TMenuData.lightmapcolorintensityidx := (TRendererSoftLights.lightmapcolorintensity - 32) div 8;

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapfunc), 'Fadeout function: ');
  M_WriteWhiteText(ppos.x, ppos.y, strlightmapfadefunc[TRendererSoftLights.r_lightmapfadeoutfunc]);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_colorintensity), 'Color intensity: ');
  M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightmapcolorintensity * 100) div DEFLMCOLORSENSITIVITY) + '%');
  M_DrawThermo(
    TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * (Ord(ol_colorintensity) + 1), 21, TMenuData.lightmapcolorintensityidx, (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div 8 + 1);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightwidthfactor), 'Distance from source: ');
  M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightwidthfactor * 100) div DEFLIGHTWIDTHFACTOR) + '%');
  M_DrawThermo(
    TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * (Ord(ol_lightwidthfactor) + 1), 21, TRendererSoftLights.lightwidthfactor, MAXLIGHTWIDTHFACTOR + 1);
end;
{$ENDIF}

//==============================================================================
//
// M_DrawOptionsUncappedFrameRate
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsUncappedFrameRate;
begin
  M_DrawDisplayOptions;
end;

//==============================================================================
//
// M_DrawOptionsDisplay32bit
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplay32bit;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplay32bitDef.x, TMenuData.OptionsDisplay32bitDef.y + TMenuData.OptionsDisplay32bitDef.itemheight * Ord(od_flatfiltering),
    'Flat filtering: ');
  M_WriteWhiteText(ppos.x, ppos.y, flatfilteringstrings[TRendererHires.extremeflatfiltering]);
end;

{$IFDEF OPENGL}

//==============================================================================
//
// M_DrawOptionsDisplayOpenGL
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayOpenGL;
begin
  M_DrawDisplayOptions;
end;

//==============================================================================
//
// M_DrawOptionsDisplayOpenGLModels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLModels;
begin
  M_DrawDisplayOptions;
end;

//==============================================================================
//
// M_ChangeVoxelOptimization
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeVoxelOptimization(choice: integer);
begin
  TGlVoxelRoutines.vx_maxoptimizerpasscount := TDelphiRoutines.GetIntegerInRange(TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  if TGlVoxelRoutines.vx_maxoptimizerpasscount = MAX_VX_OPTIMIZE then
    TGlVoxelRoutines.vx_maxoptimizerpasscount := 0
  else
    TGlVoxelRoutines.vx_maxoptimizerpasscount := TGlVoxelRoutines.vx_maxoptimizerpasscount + 1;
end;

const
  str_voxeloptimizemethod: array[0..MAX_VX_OPTIMIZE] of string = (
    'FAST', 'GOOD', 'BETTER', 'BEST'
  );

//==============================================================================
//
// M_DrawOptionsDisplayOpenGLVoxels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLVoxels;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  TGlVoxelRoutines.vx_maxoptimizerpasscount := TDelphiRoutines.GetIntegerInRange(TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayOpenGLVoxelsDef.x, TMenuData.OptionsDisplayOpenGLVoxelsDef.y + TMenuData.OptionsDisplayOpenGLVoxelsDef.itemheight * Ord(od_glv_optimize), 'Voxel mesh optimization: ');
  M_WriteWhiteText(ppos.x, ppos.y, str_voxeloptimizemethod[TGlVoxelRoutines.vx_maxoptimizerpasscount]);
end;

//==============================================================================
//
// M_ChangeTextureFiltering
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeTextureFiltering(choice: integer);
begin
  TGlTextureRoutines.gld_SetCurrTexFiltering(gl_filter_t((Ord(TGlTextureRoutines.gld_GetCurrTexFiltering) + 1) mod Ord(NUM_GL_FILTERS)));
  TGlTextureRoutines.gld_ClearTextureMemory;
end;

//==============================================================================
//
// M_DrawOptionsDisplayOpenGLFilter
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLFilter;
var
  ppos: menupos_t;
begin
  M_DrawDisplayOptions;

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayOpenGLFilterDef.x, TMenuData.OptionsDisplayOpenGLFilterDef.y + TMenuData.OptionsDisplayOpenGLFilterDef.itemheight * Ord(od_glf_texture_filter), 'Filter: ');
  M_WriteWhiteText(ppos.x, ppos.y, TGlDefsState.gl_tex_filter_string);
end;

//==============================================================================
//
// _ChangeFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines._ChangeFogDensity(choice: integer; var density: integer);
begin
  density := TDelphiRoutines.GetIntegerInRange(density, TMenuData.fogdensities[0], TMenuData.fogdensities[NUMFOGDENSITIES - 1]);
  if choice = 0 then
    density := density - 25
  else
    density := density + 25;
  density := TDelphiRoutines.GetIntegerInRange(density, TMenuData.fogdensities[0], TMenuData.fogdensities[NUMFOGDENSITIES - 1]);
end;

//==============================================================================
//
// M_ChangeFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeFogDensity(choice: integer);
begin
  _ChangeFogDensity(choice, TGlDefsState.fog_density);
end;

//==============================================================================
//
// M_ChangeWhiteFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeWhiteFogDensity(choice: integer);
begin
  _ChangeFogDensity(choice, TGlDefsState.white_fog_density);
end;

//==============================================================================
//
// _fog_thermo_index
//
//==============================================================================
class function TMenuLocalRoutines._fog_thermo_index(const density: integer): integer;
var
  i: integer;
  dist: integer;
  mx: integer;
begin
  mx := MAXINT;
  result := 0;
  for i := 0 to NUMFOGDENSITIES - 1 do
  begin
    dist := abs(density - TMenuData.fogdensities[i]);
    if dist < mx then
    begin
      result := i;
      mx := dist;
    end;
  end;
end;

//==============================================================================
//
// M_DrawOptionsDisplayOpenGLFog
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLFog;
begin
  M_DrawDisplayOptions;

  M_DrawThermo(
    TMenuData.OptionsDisplayOpenGLFogDef.x, TMenuData.OptionsDisplayOpenGLFogDef.y + TMenuData.OptionsDisplayOpenGLFogDef.itemheight * (Ord(od_glf_fog_density) + 1),
    25, _fog_thermo_index(TGlDefsState.fog_density), NUMFOGDENSITIES);
  M_DrawThermo(
    TMenuData.OptionsDisplayOpenGLFogDef.x, TMenuData.OptionsDisplayOpenGLFogDef.y + TMenuData.OptionsDisplayOpenGLFogDef.itemheight * (Ord(od_glf_white_fog_density) + 1),
    25, _fog_thermo_index(TGlDefsState.white_fog_density), NUMFOGDENSITIES);
end;
{$ENDIF}

//==============================================================================
//
// M_Options
//
//==============================================================================
class procedure TMenuLocalRoutines.M_Options(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDef);
end;

//==============================================================================
//
// M_GameFiles
//
//==============================================================================
class procedure TMenuLocalRoutines.M_GameFiles(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.GameFilesDef);
end;

//==============================================================================
// M_ChangeMessages
//
//      Toggle messages on/off
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeMessages(choice: integer);
begin
  TMenuRoutines.showMessages := 1 - TMenuRoutines.showMessages;

  if TMenuRoutines.showMessages = 0 then
    TGameSession.Players[TGameSession.ConsolePlayer]._message := TStrifeTexts.MSGOFF
  else
    TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.MSGON);

  THudRoutines.message_dontfuckwithme := true;

  M_StartSound(nil, Ord(sfx_swtchn));
end;

//==============================================================================
// M_EndGameResponse
//
// M_EndGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_EndGameResponse(ch: integer);
begin
  if ch <> Ord('y') then
    exit;

  TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
  TMenuRoutines.M_ClearMenus;
  TMainRoutines.D_StartTitle;
end;

//==============================================================================
//
// M_CmdEndGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdEndGame;
begin
  if not TGameSession.UserGame then
  begin
    M_StartSound(nil, Ord(sfx_oof));
    exit;
  end;

  if TGameSession.NetGame then
  begin
    M_StartMessage(TStrifeTexts.NETEND + #13#10 + TStrifeTexts.PRESSKEY, nil, false);
    exit;
  end;

  M_StartMessage(TStrifeTexts.SENDGAME + #13#10 + TStrifeTexts.PRESSYN, @M_EndGameResponse, true);
  TConsoleCommandRoutines.C_ExecuteCmd('closeconsole', '1');
end;

//==============================================================================
//
// M_EndGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_EndGame(choice: integer);
begin
  M_CmdEndGame;
end;

//==============================================================================
//
// M_ReadThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadThis(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef1);
end;

//==============================================================================
//
// M_ReadThis2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadThis2(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef2);
end;

//==============================================================================
//
// M_ReadThis3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadThis3(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef3);
end;

//==============================================================================
//
// M_FinishReadThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishReadThis(choice: integer);
begin
  if TMenuLocalRoutines.extrahelpscreens.Count > 0 then
  begin
    TMenuData.extrahelpscreens_idx := 0;
    TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDefExt);
  end
  else
    TMenuRoutines.M_SetupNextMenu(@TMenuRoutines.MainDef);
end;

//==============================================================================
//
// M_FinishReadExtThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishReadExtThis(choice: integer);
begin
  inc(TMenuData.extrahelpscreens_idx);
  if TMenuData.extrahelpscreens_idx >= TMenuLocalRoutines.extrahelpscreens.Count then
  begin
    TMenuData.extrahelpscreens_idx := 0;
    TMenuRoutines.M_SetupNextMenu(@TMenuRoutines.MainDef);
  end;
end;

//==============================================================================
// M_CmdQuit
//
// M_QuitGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdQuit;
begin
  if not TGameSession.NetGame then
  begin
    M_StartSound(nil, Ord(sfx_swtchn));
    TSystemRoutines.I_WaitVBL(1000);
  end;
  TGameRoutines.G_Quit;
end;

//==============================================================================
//
// M_QuitResponse
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuitResponse(ch: integer);
begin
  if ch <> Ord('y') then
    exit;

  M_CmdQuit;
end;

//==============================================================================
//
// M_QuitGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuitGame(choice: integer);
begin
  TDelphiRoutines.sprintf(endstring, '%s'#13#10#13#10 + TStrifeTexts.DOSY, [TStrifeTexts.QUITMSG]);

  M_StartMessage(endstring, @M_QuitResponse, true);
end;

//==============================================================================
//
// M_ChangeSensitivity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeSensitivity(choice: integer);
begin
  case choice of
    0:
      if TMenuRoutines.mouseSensitivity > 0 then
        dec(TMenuRoutines.mouseSensitivity);
    1:
      if TMenuRoutines.mouseSensitivity < 19 then
        inc(TMenuRoutines.mouseSensitivity);
  end;
end;

//==============================================================================
//
// M_ChangeSensitivityX
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeSensitivityX(choice: integer);
begin
  case choice of
    0:
      if TMenuRoutines.mouseSensitivityX > 0 then
        dec(TMenuRoutines.mouseSensitivityX);
    1:
      if TMenuRoutines.mouseSensitivityX < 10 then
        inc(TMenuRoutines.mouseSensitivityX);
  end;
end;

//==============================================================================
//
// M_ChangeSensitivityY
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeSensitivityY(choice: integer);
begin
  case choice of
    0:
      if TMenuRoutines.mouseSensitivityY > 0 then
        dec(TMenuRoutines.mouseSensitivityY);
    1:
      if TMenuRoutines.mouseSensitivityY < 10 then
        inc(TMenuRoutines.mouseSensitivityY);
  end;
end;

//==============================================================================
//
// M_KeyBindings
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindings(choice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.KeyBindingsDef1);
end;

//==============================================================================
//
// M_ScreenShotCmd
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ScreenShotCmd(choice: integer);
begin
  M_Screenshot.FixFormat;
  if TDelphiRoutines.strupper(TMiscState.screenshotformat) = 'PNG' then
    TMiscState.screenshotformat := 'JPG'
  else if TDelphiRoutines.strupper(TMiscState.screenshotformat) = 'JPG' then
    TMiscState.screenshotformat := 'TGA'
  else if TDelphiRoutines.strupper(TMiscState.screenshotformat) = 'TGA' then
    TMiscState.screenshotformat := 'PNG'
  else
    TMiscState.screenshotformat := 'PNG';
end;

//==============================================================================
//
// M_ChangeDetail
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeDetail(choice: integer);
begin
  TRendererHires.detailLevel := (TRendererHires.detailLevel + 1) mod DL_NUMRESOLUTIONS;

  TRendererMain.R_SetViewSize;

  case TRendererHires.detailLevel of
    DL_LOWEST:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILLOWEST);
    DL_LOW:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILLOW);
    DL_MEDIUM:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILMED);
    DL_NORMAL:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILNORM);
    DL_HIRES:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILHI);
    DL_ULTRARES:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TStrifeTexts.DETAILULTRA);
  end;

end;

//==============================================================================
//
// M_ChangeScreenSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeScreenSize(choice: integer);
begin
  case choice of
    0:
      if TMenuLocalRoutines.mdisplaymode_idx > 0 then
        dec(TMenuLocalRoutines.mdisplaymode_idx);
    1:
      if TMenuLocalRoutines.mdisplaymode_idx < M_DisplayModes.Count - 1 then
        inc(TMenuLocalRoutines.mdisplaymode_idx);
  end;
end;

//==============================================================================
//
// M_ApplyScreenSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ApplyScreenSize(choice: integer);
begin
  if TMenuLocalRoutines.mdisplaymode_idx < 0 then
    TMenuLocalRoutines.mdisplaymode_idx := 0
  else if TMenuLocalRoutines.mdisplaymode_idx >= M_DisplayModes.Count then
    TMenuLocalRoutines.mdisplaymode_idx := M_DisplayModes.Count - 1;

  TMenuData.OptionsDisplayVideoModeDef.lastOn := 0;
  TMenuRoutines.itemOn := 0;

  D_NotifyVideoModeChange(M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height);
end;

//==============================================================================
//
// M_ChangeFlatFiltering
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeFlatFiltering(choice: integer);
begin
  TConsoleCommandRoutines.C_ExecuteCmd('extremeflatfiltering', TMiscState.yesnoStrings[not TRendererHires.extremeflatfiltering]);
end;

//==============================================================================
//
// M_BoolCmd
//
//==============================================================================
class procedure TMenuLocalRoutines.M_BoolCmd(choice: integer);
var
  s: string;
begin
  s := TMenuRoutines.currentMenu.menuitems[choice].cmd;
  if length(s) = 0 then
    I_Error('M_BoolCmd(): Unknown option');
  TConsoleCommandRoutines.C_ExecuteCmd(s, TMiscState.yesnoStrings[not TMenuRoutines.currentMenu.menuitems[choice].pBoolVal^]);
end;

//==============================================================================
//
// M_BoolCmdSetSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_BoolCmdSetSize(choice: integer);
begin
  M_BoolCmd(choice);
  TRendererMain.setsizeneeded := true;
end;

//==============================================================================
//
// M_SizeDisplay
//
//==============================================================================
class procedure TMenuRoutines.M_SizeDisplay(choice: integer);
begin
  case choice of
    0:
      begin
        if TMenuLocalRoutines.m_screensize > 0 then
        begin
          dec(TRendererMain.screenblocks);
          dec(TMenuLocalRoutines.m_screensize);
        end;
      end;
    1:
      begin
        if TMenuLocalRoutines.m_screensize < 8 then
        begin
          inc(TRendererMain.screenblocks);
          inc(TMenuLocalRoutines.m_screensize);
        end;
      end;
  end;

  TRendererMain.R_SetViewSize;
end;

//
// CONTROL PANEL
//

//
// M_Responder
//

//==============================================================================
//
// M_Responder
//
//==============================================================================
class function TMenuRoutines.M_Responder(ev: Pevent_t): boolean;
var
  ch: integer;
  i: integer;
  palette: PByteArray;
begin
  if TGameSession.GameState = GS_ENDOOM then
  begin
    result := false;
    exit;
  end;

  if (ev.data1 = KEY_RALT) or (ev.data1 = KEY_LALT) then
  begin
    TMenuLocalRoutines.m_altdown := ev._type = ev_keydown;
    result := false;
    exit;
  end;

  ch := -1;

  if (ev._type = ev_joystick) and (TMenuLocalRoutines.joywait < TSystemRoutines.I_GetTime) then
  begin
    if ev.data3 < 0 then
    begin
      ch := KEY_UPARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end
    else if ev.data3 > 0 then
    begin
      ch := KEY_DOWNARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;

    if ev.data2 < 0 then
    begin
      ch := KEY_LEFTARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 2;
    end
    else if ev.data2 > 0 then
    begin
      ch := KEY_RIGHTARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 2;
    end;

    if ev.data1 and 1 <> 0 then
    begin
      ch := KEY_ENTER;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;
    if ev.data1 and 2 <> 0 then
    begin
      ch := KEY_BACKSPACE;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;
  end
  else if (ev._type = ev_mouse) and (TMenuLocalRoutines.mousewait < TSystemRoutines.I_GetTime) then
  begin
    TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mmousey + ev.data3;
    if TMenuLocalRoutines.mmousey < TMenuLocalRoutines.mlasty - 30 then
    begin
      ch := KEY_DOWNARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlasty := TMenuLocalRoutines.mlasty - 30;
      TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mlasty;
    end
    else if TMenuLocalRoutines.mmousey > TMenuLocalRoutines.mlasty + 30 then
    begin
      ch := KEY_UPARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlasty := TMenuLocalRoutines.mlasty + 30;
      TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mlasty;
    end;

    TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mmousex + ev.data2;
    if TMenuLocalRoutines.mmousex < TMenuLocalRoutines.mlastx - 30 then
    begin
      ch := KEY_LEFTARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlastx := TMenuLocalRoutines.mlastx - 30;
      TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mlastx;
    end
    else if TMenuLocalRoutines.mmousex > TMenuLocalRoutines.mlastx + 30 then
    begin
      ch := KEY_RIGHTARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlastx := TMenuLocalRoutines.mlastx + 30;
      TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mlastx;
    end;

    if ev.data1 and 1 <> 0 then
    begin
      ch := KEY_ENTER;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 15;
    end;

    if ev.data1 and 2 <> 0 then
    begin
      ch := KEY_BACKSPACE;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 15;
    end
  end
  else if ev._type = ev_keydown then
    ch := ev.data1;

  if ch = -1 then
  begin
    result := false;
    exit;
  end;

  // Save Game string input
  if TMenuLocalRoutines.saveStringEnter <> 0 then
  begin
    case ch of
      KEY_BACKSPACE:
        begin
          if TMenuLocalRoutines.saveCharIndex > 0 then
          begin
            dec(TMenuLocalRoutines.saveCharIndex);
            SetLength(TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot], TMenuLocalRoutines.saveCharIndex);
          end;
        end;
      KEY_ESCAPE:
        begin
          TMenuLocalRoutines.saveStringEnter := 0;
          TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] := TMenuLocalRoutines.saveOldString;
        end;
      KEY_ENTER:
        begin
          TMenuLocalRoutines.saveStringEnter := 0;
          if TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] <> '' then
            TMenuLocalRoutines.M_DoSave(TMenuLocalRoutines.saveSlot);
        end
    else
      begin
        ch := Ord(TDelphiRoutines.toupper(Chr(ch)));
        if ch <> 32 then
        if (ch - Ord(HU_FONTSTART) < 0) or (ch - Ord(HU_FONTSTART) >= HU_FONTSIZE) then
        else
        begin
          if (ch >= 32) and (ch <= 127) and
             (TMenuLocalRoutines.saveCharIndex < SAVESTRINGSIZE - 1) and
             (M_StringWidth(TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot]) < (SAVESTRINGSIZE - 2) * 8) then
          begin
            inc(TMenuLocalRoutines.saveCharIndex);
            TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] := TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] + Chr(ch);
          end;
        end;
      end;
    end;
    result := true;
    exit;
  end;

  // Key bindings
  if TMenuLocalRoutines.bindkeyEnter then
  begin
    case ch of
      KEY_ESCAPE:
        begin
          TMenuLocalRoutines.bindkeyEnter := false;
          KeyBindingsInfo[TMenuLocalRoutines.bindkeySlot].pkey^ := TMenuLocalRoutines.saveOldkey;
        end;
      KEY_ENTER:
        begin
          TMenuLocalRoutines.bindkeyEnter := false;
        end;
    else
      TMenuLocalRoutines.M_SetKeyBinding(TMenuLocalRoutines.bindkeySlot, ch);
      TMenuLocalRoutines.bindkeyEnter := false;
    end;
    result := true;
    exit;
  end;

  // Take care of any messages that need input
  if TMenuLocalRoutines.messageToPrint <> 0 then
  begin
    if TMenuLocalRoutines.messageNeedsInput and ( not(
      (ch = Ord(' ')) or (ch = Ord('n')) or (ch = Ord('y')) or (ch = KEY_ESCAPE))) then
    begin
      result := false;
      exit;
    end;

    TMenuRoutines.menuactive := TMenuLocalRoutines.messageLastMenuActive;
    TMenuLocalRoutines.messageToPrint := 0;
    if Assigned(TMenuLocalRoutines.messageRoutine) then
      TMenuLocalRoutines.messageRoutine(ch);

    result := true;

    if TSystemRoutines.I_GameFinished then
      exit;

    TMenuRoutines.menupause := false;
    TMenuRoutines.menuactive := false;
    TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
    exit;
  end;

  // F-Keys
  if not TMenuRoutines.menuactive then
    case ch of
      KEY_MINUS:    // Screen size down
        begin
          if (TAutomapRoutines.amstate = am_only) or THudRoutines.chat_on then
          begin
            result := false;
            exit;
          end;
          M_SizeDisplay(0);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          result := true;
          exit;
        end;
      KEY_EQUALS, Ord('+'):   // Screen size up
        begin
          if (TAutomapRoutines.amstate = am_only) or THudRoutines.chat_on then
          begin
            result := false;
            exit;
          end;
          M_SizeDisplay(1);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          result := true;
          exit;
        end;
      KEY_F1:      // Help key
        begin
          M_StartControlPanel;
          TMenuRoutines.currentMenu := @TMenuData.ReadDef1;
          TMenuRoutines.itemOn := 0;
          result := true;
          exit;
        end;
      KEY_F2:  // Save
        begin
          M_StartControlPanel;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuLocalRoutines.M_SaveGame(0);
          result := true;
          exit;
        end;
      KEY_F3:  // Load
        begin
          M_StartControlPanel;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuLocalRoutines.M_LoadGame(0);
          result := true;
          exit;
        end;
      KEY_F4:   // Sound Volume
        begin
          M_StartControlPanel;
          TMenuRoutines.currentMenu := @TMenuData.SoundVolDef;
          TMenuRoutines.itemOn := Ord(sfx_vol);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          result := true;
          exit;
        end;
      KEY_F5:   // Detail toggle
        begin
          TMenuLocalRoutines.M_ChangeDetail(0);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          result := true;
          exit;
        end;
      KEY_F6:   // Quicksave
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuLocalRoutines.M_QuickSave;
          result := true;
          exit;
        end;
      KEY_F7:   // End game
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuLocalRoutines.M_EndGame(0);
          result := true;
          exit;
        end;
      KEY_F8:   // Toggle messages
        begin
          TMenuLocalRoutines.M_ChangeMessages(0);
          result := true;
          exit;
        end;
      KEY_F9:   // Quickload
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_mtalht));
          TMenuLocalRoutines.M_QuickLoad;
          result := true;
          exit;
        end;
      KEY_F10:  // Quit Strife
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuLocalRoutines.M_QuitGame(0);
          result := true;
          exit;
        end;
      KEY_F11:  // gamma toggle
        begin
          inc(TVideoRoutines.usegamma);
          if TVideoRoutines.usegamma >= GAMMASIZE then
            TVideoRoutines.usegamma := 0;
          TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TMenuLocalRoutines.gammamsg[TVideoRoutines.usegamma]);
          palette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
          TVideoRoutines.V_SetDisplayPalette(palette);
          TVideoRoutines.V_SetPalette(palette);
          TZoneRoutines.Z_ChangeTag(palette, PU_CACHE);
          result := true;
          exit;
        end;
      KEY_ENTER:
        begin
          if TMenuLocalRoutines.m_altdown then
          begin
            TMenuLocalRoutines.M_RendererMenu.ToggleFullScreen;
            result := true;
            exit;
          end;
        end;
    end;

  // Pop-up menu?
  if not TMenuRoutines.menuactive then
  begin
    if ch = KEY_ESCAPE then
    begin
      M_StartControlPanel;
      TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
      result := true;
      exit;
    end;
    result := false;
    exit;
  end;

  // Keys usable within menu
  case ch of
    KEY_PAGEUP:
      begin
        TMenuRoutines.itemOn := -1;
        repeat
          inc(TMenuRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        until TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_PAGEDOWN:
      begin
        TMenuRoutines.itemOn := TMenuRoutines.currentMenu.numitems;
        repeat
          dec(TMenuRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        until TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_DOWNARROW:
      begin
        repeat
          if TMenuRoutines.itemOn + 1 > TMenuRoutines.currentMenu.numitems - 1 then
            TMenuRoutines.itemOn := 0
          else
            inc(TMenuRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        until TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_UPARROW:
      begin
        repeat
          if TMenuRoutines.itemOn = 0 then
            TMenuRoutines.itemOn := TMenuRoutines.currentMenu.numitems - 1
          else
            dec(TMenuRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        until TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_LEFTARROW:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status = 2) then
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(0);
        end
        else if (TMenuRoutines.currentMenu.leftMenu <> nil) and not (ev._type in [ev_mouse, ev_joystick]) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.leftMenu;
          TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        end;
        result := true;
        exit;
      end;
    KEY_RIGHTARROW:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status = 2) then
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(1);
        end
        else if (TMenuRoutines.currentMenu.rightMenu <> nil) and not (ev._type in [ev_mouse, ev_joystick]) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.rightMenu;
          TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        end;
        result := true;
        exit;
      end;
    KEY_ENTER:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status <> 0) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
          if TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status = 2 then
          begin
            TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(1); // right arrow
          end
          else
          begin
            TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(TMenuRoutines.itemOn);
          end;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        end;
        result := true;
        exit;
      end;
    KEY_ESCAPE:
      begin
        TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
        M_ClearMenus;
        TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        result := true;
        exit;
      end;
    KEY_BACKSPACE:
      begin
        TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
        // JVAL 20200122 - Extended help screens
        if (TMenuRoutines.currentMenu = @TMenuData.ReadDefExt) and (TMenuData.extrahelpscreens_idx > 0) then
        begin
          dec(TMenuData.extrahelpscreens_idx);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        end
        else if TMenuRoutines.currentMenu.prevMenu <> nil then
        begin
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.prevMenu;
          TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
        end;
        result := true;
        exit;
      end;
  else
    begin
      for i := TMenuRoutines.itemOn + 1 to TMenuRoutines.currentMenu.numitems - 1 do
        if TMenuRoutines.currentMenu.menuitems[i].alphaKey = Chr(ch) then
        begin
          TMenuRoutines.itemOn := i;

          // JVAL: 20211126 - Handle runonselect flag
          // This is for simple dialogs, or any other use in the future
          if TMenuRoutines.currentMenu.runonselect then
            if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine) and
              (TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status = 1) then
            begin
              TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
              TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(TMenuRoutines.itemOn);
            end;

          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          result := true;
          exit;
        end;
      for i := 0 to TMenuRoutines.itemOn do
        if TMenuRoutines.currentMenu.menuitems[i].alphaKey = Chr(ch) then
        begin
          TMenuRoutines.itemOn := i;

          // JVAL: 20211126 - Handle runonselect flag
          // This is for simple dialogs, or any other use in the future
          if TMenuRoutines.currentMenu.runonselect then
            if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine) and
              (TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].status = 1) then
            begin
              TMenuRoutines.currentMenu.lastOn := TMenuRoutines.itemOn;
              TMenuRoutines.currentMenu.menuitems[TMenuRoutines.itemOn].routine(TMenuRoutines.itemOn);
            end;

          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_swtchn));
          result := true;
          exit;
        end;
    end;
  end;

  result := false;
end;

//==============================================================================
//
// M_StartControlPanel
//
//==============================================================================
class procedure TMenuRoutines.M_StartControlPanel;
begin
  // intro might call this repeatedly
  if TMenuRoutines.menuactive then
    exit;

  TScreenshotMenuState.mn_makescreenshot := true;
  TMenuRoutines.menuactive := true;
  TMenuRoutines.menupause := true;
  TMenuRoutines.currentMenu := @MainDef;// JDC
  TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn; // JDC
end;

//==============================================================================
// M_Thr_ShadeScreen
//
// JVAL
// Threaded shades the half screen
//
//==============================================================================
class function TMenuLocalRoutines.M_Thr_ShadeScreen(p: pointer): integer; stdcall;
var
  half: integer;
begin
{$IFDEF OPENGL}
  half := TVideoRoutines.V_GetScreenWidth(SCN_FG) * TVideoRoutines.V_GetScreenHeight(SCN_FG) div 2;
  TVideoRoutines.V_ShadeBackground(half, TVideoRoutines.V_GetScreenWidth(SCN_FG) * TVideoRoutines.V_GetScreenHeight(SCN_FG) - half);
{$ELSE}
  half := TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 2;
  TVideoRoutines.V_ShadeScreen(SCN_FG, half, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT - half);
{$ENDIF}
  result := 0;
end;

//==============================================================================
//
// M_MenuShader
//
//==============================================================================
class procedure TMenuLocalRoutines.M_MenuShader;
begin
  TMenuRoutines.shademenubackground := TMenuRoutines.shademenubackground mod 3;
  if not TMainRoutines.wipedisplay and ((TMenuRoutines.shademenubackground = 1) or ((TMenuRoutines.shademenubackground > 1) and not TMenuRoutines.currentMenu.texturebk)) then
  begin
    if TSystemRoutines.usemultithread then
    begin
    // JVAL
      TMenuLocalRoutines.threadmenushader.Activate(nil);
{$IFDEF OPENGL}
      TVideoRoutines.V_ShadeBackground(0, TVideoRoutines.V_GetScreenWidth(SCN_FG) * TVideoRoutines.V_GetScreenHeight(SCN_FG) div 2);
{$ELSE}
      TVideoRoutines.V_ShadeScreen(SCN_FG, 0, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT div 2);
{$ENDIF}
      // Wait for extra thread to terminate.
      TMenuLocalRoutines.threadmenushader.Wait;
    end
    else
{$IFDEF OPENGL}
      TVideoRoutines.V_ShadeBackground;
{$ELSE}
      TVideoRoutines.V_ShadeScreen(SCN_FG);
{$ENDIF}
  end;
end;

//==============================================================================
//
// M_FinishUpdate
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishUpdate(const height: integer; const wide: boolean);
var
  srcx: integer;
  srcy: integer;
  srcw: integer;
  srch: integer;
  destx: integer;
  desty: integer;
  destw: integer;
  desth: integer;
  pct, l: integer;
  w, h: integer;
begin
  // JVAL
  // Menu is no longer drawn to primary surface,
  // Instead we use SCN_TMP and after the drawing we blit to primary surface
  if wide and TRendererAspect.widescreensupport then
  begin
    while True do
    begin
      srcx := 0;
      srcy := 0;
      srcw := 320;
      srch := height;

      w := TVideoRoutines.V_GetScreenWidth(SCN_FG);
      h := TVideoRoutines.V_GetScreenHeight(SCN_FG);

      pct := round((1 - (4 / 3) / (w / h)) * 100);
      if (pct <= 0) or (pct >= 100) then
        Break;

      l := ((pct div 2) * 320) div 100;
      destx := l * w div 320;
      desty := 0;
      destw := w - 2 * destx;
      desth := height * h div 200;
      if TMenuRoutines.inhelpscreens then
      begin
        TVideoRoutines.V_CopyRectTransparentEx(srcx, srcy, SCN_TMP, srcw, 200, destx, desty, SCN_FG, destw, desth);
        TMenuRoutines.inhelpscreens := false;
      end
      else
      begin
        M_MenuShader;
        TVideoRoutines.V_CopyRectTransparentEx(srcx, srcy, SCN_TMP, srcw, srch, destx, desty, SCN_FG, destw, desth);
      end;
      Exit;
    end;
  end;

  if TMenuRoutines.inhelpscreens then
  begin
    TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
    TMenuRoutines.inhelpscreens := false;
  end
  else
  begin
    M_MenuShader;
    TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_TMP, 320, height, 0, 0, SCN_FG, true);
  end;
end;

//==============================================================================
//
// M_DrawFlatBackground
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawFlatBackground(const sflat: string);
var
  x, y: integer;
  src: PByteArray;
  dest: integer;
  iflat: integer;
begin
  iflat := TRendererData.R_FlatNumForName(sflat);
  if iflat < 0 then
  begin
    iflat := TRendererData.R_FlatNumForName(DEFMENUBACKGROUNDFLAT);
    if iflat < 0 then
      exit;
  end;

  src := TWadRoutines.W_CacheLumpNum(TRendererData.R_GetLumpForFlat(iflat), PU_STATIC);
  dest := 0;

  for y := 0 to 200 - 1 do
  begin
    for x := 0 to (320 div 64) - 1 do
    begin
      TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, dest], @src[TDelphiRoutines._SHL(y and 63, 6)], 64);
      dest := dest + 64;
    end;

    if 320 and 63 <> 0 then
    begin
      TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, dest], @src[TDelphiRoutines._SHL(y and 63, 6)], 320 and 63);
      dest := dest + (320 and 63);
    end;
  end;
  TZoneRoutines.Z_ChangeTag(src, PU_CACHE);
end;

//==============================================================================
//
// M_Drawer
// Called after the view has been rendered,
// but before it has been blitted.
//
//==============================================================================
class procedure TMenuRoutines.M_Drawer;
var
  i: integer;
  max: integer;
  str: string;
  len: integer;
  x, y: integer;
  mheight: integer;
  ppos: menupos_t;
  lstr: string;
  rstr: string;
  rlen: integer;
begin
  // Horiz. & Vertically center string and print it.
  if TMenuLocalRoutines.messageToPrint <> 0 then
  begin

    mheight := TMenuLocalRoutines.M_StringHeight(TMenuLocalRoutines.messageString);
    y := (200 - mheight) div 2;
    mheight := y + mheight + 20;
    if mheight < 132 then
      mheight := 132;

    TWorkerRoutines.MT_ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * mheight);

    len := Length(TMenuLocalRoutines.messageString);
    str := '';
    for i := 1 to len do
    begin
      if TMenuLocalRoutines.messageString[i] = #13 then
        y := y + THudRoutines.hu_font[0].height
      else if TMenuLocalRoutines.messageString[i] = #10 then
      begin
        x := (320 - M_StringWidth(str)) div 2;
        M_WriteText(x, y, str);
        str := '';
      end
      else
        str := str + TMenuLocalRoutines.messageString[i];
    end;
    if str <> '' then
    begin
      x := (320 - M_StringWidth(str)) div 2;
      y := y + THudRoutines.hu_font[0].height;
      M_WriteText(x, y, str);
    end;

    TMenuLocalRoutines.M_FinishUpdate(mheight, true);
    exit;
  end;

  if not TMenuRoutines.menuactive then
    exit;

  if (TMenuRoutines.shademenubackground = 2) and TMenuRoutines.currentMenu.texturebk then
  begin
    TMenuLocalRoutines.M_DrawFlatBackground(TMenuRoutines.menubackgroundflat);
    TMenuLocalRoutines.M_FinishUpdate(200, false);
  end;

  TWorkerRoutines.MT_ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * 200);

  if Assigned(TMenuRoutines.currentMenu.drawproc) then
    TMenuRoutines.currentMenu.drawproc; // call Draw routine

  // DRAW MENU
  x := TMenuRoutines.currentMenu.x;
  y := TMenuRoutines.currentMenu.y;
  max := TMenuRoutines.currentMenu.numitems;

  for i := 0 to max - 1 do
  begin
    str := TMenuRoutines.currentMenu.menuitems[i].name;
    if str <> '' then
    begin
      if str[1] = '@' then // Draw text
      begin
        delete(str, 1, 1);
        M_WriteText(x, y, str, 2 * FRACUNIT);
      end
      else if str[1] = '%' then // Draw center big text
      begin
        delete(str, 1, 1);
        TMenuLocalRoutines.M_WriteCenterText3(str, y);
      end
      else if str[1] = '/' then // Draw not centered big text
      begin
        delete(str, 1, 1);
        M_WriteText3(x, y, str);
      end
      else if str[1] = '!' then // Draw small text with Yes/No
      begin
        delete(str, 1, 1);
        if TMenuRoutines.currentMenu.menuitems[i].pBoolVal <> nil then
        begin
          ppos := M_WriteText(x, y, str + ': ');
          TMenuLocalRoutines.M_WriteWhiteText(ppos.x, ppos.y, TMiscState.yesnoStrings[TMenuRoutines.currentMenu.menuitems[i].pBoolVal^]);
        end
        else
          M_WriteText(x, y, str);
      end
      else // Else name holds the patch name of the menu item
        TVideoRoutines.V_DrawPatch(x, y, SCN_TMP,
          TMenuRoutines.currentMenu.menuitems[i].name, false);
    end;
    y := y + TMenuRoutines.currentMenu.itemheight;
  end;

  if TMenuRoutines.currentMenu.leftMenu <> nil then
  begin
    if TMenuRoutines.currentMenu.lefttext = '' then
      lstr := '<<'
    else
      lstr := string(TMenuRoutines.currentMenu.lefttext);
    TMenuLocalRoutines.M_WriteWhiteText(5, 158, lstr);
  end;

  if TMenuRoutines.currentMenu.rightMenu <> nil then
  begin
    if TMenuRoutines.currentMenu.righttext = '' then
      rstr := '>>'
    else
      rstr := string(TMenuRoutines.currentMenu.righttext);
    rlen := M_StringWidth(rstr);
    TMenuLocalRoutines.M_WriteWhiteText(315 - rlen, 158, rstr);
  end;

  if TMenuRoutines.currentMenu.itemheight <= LINEHEIGHT2 then
    TMenuLocalRoutines.M_WriteWhiteText(x + LINESELECTXOFF, TMenuRoutines.currentMenu.y + TMenuRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, '-')
  else
    // DRAW SKULL
    TVideoRoutines.V_DrawPatch(x + CURSORXOFF, TMenuRoutines.currentMenu.y + CURSORYOFF + TMenuRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, SCN_TMP,
      TMenuLocalRoutines.cursorname[TMenuLocalRoutines.whichCursor], false);

  TMenuLocalRoutines.M_FinishUpdate(200, true);
end;

//==============================================================================
//
// M_Ticker
//
//==============================================================================
class procedure TMenuRoutines.M_Ticker;
begin
  dec(TMenuLocalRoutines.cursorAnimCounter);
  if TMenuLocalRoutines.cursorAnimCounter <= 0 then
  begin
    TMenuLocalRoutines.whichCursor := (TMenuLocalRoutines.whichCursor + 1) mod 8;
    TMenuLocalRoutines.cursorAnimCounter := 5;
  end;
end;

//==============================================================================
//
// M_CmdSetupNextMenu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdSetupNextMenu(menudef: Pmenu_t);
begin
  TMenuRoutines.menuactive := true;
  if (menudef = @TMenuData.LoadDef) or (menudef = @TMenuData.SaveDef) then
    M_ReadSaveStrings;
  TMenuRoutines.M_SetupNextMenu(menudef);
  TConsoleCommandRoutines.C_ExecuteCmd('closeconsole');
end;

//==============================================================================
//
// M_CmdMenuMainDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuMainDef;
begin
  M_CmdSetupNextMenu(@TMenuRoutines.MainDef);
end;

//==============================================================================
//
// M_CmdMenuNewDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuNewDef;
begin
  M_CmdSetupNextMenu(@TMenuData.NewDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsGeneralDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsGeneralDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsGeneralDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDisplayDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDisplayDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplayDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDisplayDetailDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDisplayDetailDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplayDetailDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDisplayAppearanceDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDisplayAppearanceDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplayAppearanceDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDisplayAdvancedDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDisplayAdvancedDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplayAdvancedDef);
end;

//==============================================================================
//
// M_CmdMenuOptionsDisplay32bitDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuOptionsDisplay32bitDef;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplay32bitDef);
end;

{$IFDEF OPENGL}

//==============================================================================
//
// M_CmdOptionsDisplayOpenGL
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdOptionsDisplayOpenGL;
begin
  M_CmdSetupNextMenu(@TMenuData.OptionsDisplayOpenGLDef);
end;
{$ENDIF}

//==============================================================================
//
// M_CmdMenuSoundDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuSoundDef;
begin
  M_CmdSetupNextMenu(@TMenuData.SoundDef);
end;

//==============================================================================
//
// M_CmdMenuSoundVolDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuSoundVolDef;
begin
  M_CmdSetupNextMenu(@TMenuData.SoundVolDef);
end;

//==============================================================================
//
// M_CmdMenuCompatibilityDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuCompatibilityDef;
begin
  M_CmdSetupNextMenu(@TMenuData.CompatibilityDef);
end;

//==============================================================================
//
// M_CmdMenuControlsDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuControlsDef;
begin
  M_CmdSetupNextMenu(@TMenuData.ControlsDef);
end;

//==============================================================================
//
// M_CmdMenuSystemDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuSystemDef;
begin
  M_CmdSetupNextMenu(@TMenuData.SystemDef);
end;

//==============================================================================
//
// M_CmdMenuLoadDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuLoadDef;
begin
  M_CmdSetupNextMenu(@TMenuData.LoadDef);
end;

//==============================================================================
//
// M_CmdMenuSaveDef
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuSaveDef;
begin
  M_CmdSetupNextMenu(@TMenuData.SaveDef);
end;

//==============================================================================
//
// M_CmdMenuGameFiles
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdMenuGameFiles;
begin
  M_CmdSetupNextMenu(@TMenuData.GameFilesDef);
end;

//==============================================================================
//
// M_Init
//
//==============================================================================
class procedure TMenuRoutines.M_Init;
var
  i: integer;
  lump: integer;
begin
  TMenuRoutines.currentMenu := @MainDef;
  TMenuRoutines.menuactive := false;
  TMenuRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
  TMenuLocalRoutines.whichCursor := 0;
  TMenuLocalRoutines.m_screensize := TRendererMain.screenblocks - 4;
  TMenuLocalRoutines.messageToPrint := 0;
  TMenuLocalRoutines.messageString := '';
  TMenuLocalRoutines.messageLastMenuActive := TMenuRoutines.menuactive;
  TMenuLocalRoutines.quickSaveSlot := -1;

  TConsoleCommandRoutines.C_AddCmd('keyboardmovemode', @TMenuLocalRoutines.M_CmdKeyboardMoveMode);

  // JVAL 20200122 - Extended help screens
  TMenuLocalRoutines.extrahelpscreens := TDNumberList.Create;
  for i := 1 to 99 do
  begin
    lump := TWadRoutines.W_CheckNumForName('HELP' + TDelphiRoutines.IntToStrZfill(2, i));
    if lump >= 0 then
      TMenuLocalRoutines.extrahelpscreens.Add(lump);
  end;
  TMenuData.extrahelpscreens_idx := 0;
  TConsoleCommandRoutines.C_AddCmd('exit, quit', @TMenuLocalRoutines.M_CmdQuit);
  TConsoleCommandRoutines.C_AddCmd('halt', @TSystemRoutines.I_Quit);
  TConsoleCommandRoutines.C_AddCmd('endgame', @TMenuLocalRoutines.M_CmdEndGame);
  TConsoleCommandRoutines.C_AddCmd('menu_main', @TMenuLocalRoutines.M_CmdMenuMainDef);
  TConsoleCommandRoutines.C_AddCmd('menu_newgame, menu_new', @TMenuLocalRoutines.M_CmdMenuNewDef);
  TConsoleCommandRoutines.C_AddCmd('menu_options', @TMenuLocalRoutines.M_CmdMenuOptionsDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionsgeneral, menu_generaloptions', @TMenuLocalRoutines.M_CmdMenuOptionsGeneralDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplay, menu_displayoptions, menu_display', @TMenuLocalRoutines.M_CmdMenuOptionsDisplayDef);
{$IFDEF OPENGL}
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplayopengl, menu_optionsopengl, menu_opengl', @TMenuLocalRoutines.M_CmdOptionsDisplayOpenGL);
{$ELSE}
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplaydetail, menu_displaydetailoptions', @TMenuLocalRoutines.M_CmdMenuOptionsDisplayDetailDef);
{$ENDIF}
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplayappearence, menu_displayappearenceoptions, menu_displayappearence', @TMenuLocalRoutines.M_CmdMenuOptionsDisplayAppearanceDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplayadvanced, menu_displayadvancedoptions, menu_displayadvanced', @TMenuLocalRoutines.M_CmdMenuOptionsDisplayAdvancedDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionsdisplay32bit, menu_display32bitoptions, menu_display32bit', @TMenuLocalRoutines.M_CmdMenuOptionsDisplay32bitDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionssound, menu_soundoptions, menu_sound', @TMenuLocalRoutines.M_CmdMenuSoundDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionssoundvol, menu_soundvoloptions, menu_soundvol', @TMenuLocalRoutines.M_CmdMenuSoundVolDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionscompatibility, menu_compatibilityoptions, menu_compatibility', @TMenuLocalRoutines.M_CmdMenuCompatibilityDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionscontrols, menu_controlsoptions, menu_controls', @TMenuLocalRoutines.M_CmdMenuControlsDef);
  TConsoleCommandRoutines.C_AddCmd('menu_optionssystem, menu_systemoptions, menu_system', @TMenuLocalRoutines.M_CmdMenuSystemDef);
  TConsoleCommandRoutines.C_AddCmd('menu_load, menu_loadgame', @TMenuLocalRoutines.M_CmdMenuLoadDef);
  TConsoleCommandRoutines.C_AddCmd('menu_save, menu_savegame', @TMenuLocalRoutines.M_CmdMenuSaveDef);
  TConsoleCommandRoutines.C_AddCmd('menu_gamefiles', @TMenuLocalRoutines.M_CmdMenuGameFiles);
end;

//==============================================================================
//
// M_ShutDownMenus
//
//==============================================================================
class procedure TMenuRoutines.M_ShutDownMenus;
begin
  TMenuLocalRoutines.threadmenushader.Free;
  TMenuLocalRoutines.extrahelpscreens.Free;
end;

//==============================================================================
//
// M_InitMenus
//
//==============================================================================
class procedure TMenuRoutines.M_InitMenus;
var
  i: integer;
  pmi: Pmenuitem_t;
begin
  TMenuLocalRoutines.threadmenushader := TDThread.Create(TMenuLocalRoutines.M_Thr_ShadeScreen);

////////////////////////////////////////////////////////////////////////////////
//gammamsg
  TMenuLocalRoutines.gammamsg[0] := TStrifeTexts.GAMMALVL0;
  TMenuLocalRoutines.gammamsg[1] := TStrifeTexts.GAMMALVL1;
  TMenuLocalRoutines.gammamsg[2] := TStrifeTexts.GAMMALVL2;
  TMenuLocalRoutines.gammamsg[3] := TStrifeTexts.GAMMALVL3;
  TMenuLocalRoutines.gammamsg[4] := TStrifeTexts.GAMMALVL4;

////////////////////////////////////////////////////////////////////////////////
//cursorName
  TMenuLocalRoutines.cursorName[0] := 'M_CURS1';
  TMenuLocalRoutines.cursorName[1] := 'M_CURS2';
  TMenuLocalRoutines.cursorName[2] := 'M_CURS3';
  TMenuLocalRoutines.cursorName[3] := 'M_CURS4';
  TMenuLocalRoutines.cursorName[4] := 'M_CURS5';
  TMenuLocalRoutines.cursorName[5] := 'M_CURS6';
  TMenuLocalRoutines.cursorName[6] := 'M_CURS7';
  TMenuLocalRoutines.cursorName[7] := 'M_CURS8';

////////////////////////////////////////////////////////////////////////////////
// MainMenu
  pmi := @MainMenu[0];
  pmi.status := 1;
  pmi.name := '/New Game';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_NewGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'n';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Options';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Options;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'o';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Game Files';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_GameFiles;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'g';

  // Another hickup with Special edition.
  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Help!';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ReadThis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Quit Game';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_QuitGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'q';

////////////////////////////////////////////////////////////////////////////////
//MainDef
  MainDef.numitems := Ord(main_end);
  MainDef.prevMenu := nil;
  MainDef.menuitems := Pmenuitem_tArray(@MainMenu);
  MainDef.drawproc := @TMenuLocalRoutines.M_DrawMainMenu;  // draw routine
  MainDef.x := 80;
  MainDef.y := 56;
  MainDef.lastOn := 0;
  MainDef.itemheight := LINEHEIGHT;
  MainDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//GameFilesMenu
  pmi := @TMenuData.GameFilesMenu[0];
  pmi.status := 1;
  pmi.name := '%Load Game';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_LoadGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '%Save Game';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SaveGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  TMenuData.GameFilesDef.numitems := Ord(gf_end); // # of menu items
  TMenuData.GameFilesDef.prevMenu := @MainDef; // previous menu
  TMenuData.GameFilesDef.menuitems := Pmenuitem_tArray(@TMenuData.GameFilesMenu);  // menu items
  TMenuData.GameFilesDef.drawproc := @TMenuLocalRoutines.M_DrawGameFiles;  // draw routine
  TMenuData.GameFilesDef.x := 80;
  TMenuData.GameFilesDef.y := 56; // x,y of menu
  TMenuData.GameFilesDef.lastOn := Ord(gf_loadgame); // last item user was on in menu
  TMenuData.GameFilesDef.itemheight := LINEHEIGHT;
  TMenuData.GameFilesDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//NewGameMenu
  pmi := @TMenuData.NewGameMenu[0];
  pmi.status := 1;
  pmi.name := 'M_JKILL';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '1';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_ROUGH';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '2';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_HURT';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '3';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_ULTRA';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '4';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_NMARE';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '5';

////////////////////////////////////////////////////////////////////////////////
//NewDef
  TMenuData.NewDef.numitems := Ord(newg_end); // # of menu items
  TMenuData.NewDef.prevMenu := @MainDef; // previous menu
  TMenuData.NewDef.menuitems := Pmenuitem_tArray(@TMenuData.NewGameMenu);  // menu items
  TMenuData.NewDef.drawproc := @TMenuLocalRoutines.M_DrawNewGame;  // draw routine
  TMenuData.NewDef.x := 48;
  TMenuData.NewDef.y := 63; // x,y of menu
  TMenuData.NewDef.lastOn := TMainRoutines.defaultskill;  // lastOn - haleyjd [STRIFE]: default to skill 1
  TMenuData.NewDef.itemheight := LINEHEIGHT;
  TMenuData.NewDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsMenu
  pmi := @TMenuData.OptionsMenu[0];
  pmi.status := 1;
  pmi.name := '/General';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsGeneral;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Display';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplay;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Sound';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsSound;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Compatibility';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsCompatibility;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Controls';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsConrols;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/System';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsSystem;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'y';

////////////////////////////////////////////////////////////////////////////////
//OptionsDef
  TMenuData.OptionsDef.numitems := Ord(opt_end); // # of menu items
  TMenuData.OptionsDef.prevMenu := @MainDef; // previous menu
  TMenuData.OptionsDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsMenu);  // menu items
  TMenuData.OptionsDef.drawproc := @TMenuLocalRoutines.M_DrawOptions;  // draw routine
  TMenuData.OptionsDef.x := 80;
  TMenuData.OptionsDef.y := 56; // x,y of menu
  TMenuData.OptionsDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDef.itemheight := LINEHEIGHT;
  TMenuData.OptionsDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsGeneralMenu
  pmi := @TMenuData.OptionsGeneralMenu[0];
  pmi.status := 1;
  pmi.name := '/End Game';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_EndGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'e';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '%';  // Messages
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeMessages;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '/Screen Size';
  pmi.cmd := '';
  pmi.routine := @M_SizeDisplay;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '/Mouse Sensitivity';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeSensitivity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//OptionsGeneralDef
  TMenuData.OptionsGeneralDef.numitems := Ord(optgen_end); // # of menu items
  TMenuData.OptionsGeneralDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.OptionsGeneralDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsGeneralMenu);  // menu items
  TMenuData.OptionsGeneralDef.drawproc := @TMenuLocalRoutines.M_DrawGeneralOptions;  // draw routine
  TMenuData.OptionsGeneralDef.x := 40;
  TMenuData.OptionsGeneralDef.y := 56; // x,y of menu
  TMenuData.OptionsGeneralDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsGeneralDef.itemheight := LINEHEIGHT;
  TMenuData.OptionsGeneralDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayMenu
  pmi := @TMenuData.OptionsDisplayMenu[0];
  pmi.status := 1;
{$IFDEF OPENGL}
  pmi.name := '/OpenGL';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGL;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'o';
{$ELSE}
  pmi.name := '/Detail';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayDetail;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';
{$ENDIF}

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Automap';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAutomap;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Appearance';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAppearance;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/Advanced';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAdvanced;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '/True Color';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplay32bit;
  pmi.pBoolVal := nil;
  pmi.alphaKey := '3';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayDef
  TMenuData.OptionsDisplayDef.numitems := Ord(optdisp_end); // # of menu items
  TMenuData.OptionsDisplayDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.OptionsDisplayDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayMenu);  // menu items
  TMenuData.OptionsDisplayDef.drawproc := @TMenuLocalRoutines.M_DrawDisplayOptions;  // draw routine
  TMenuData.OptionsDisplayDef.x := 80;
  TMenuData.OptionsDisplayDef.y := 56; // x,y of menu
  TMenuData.OptionsDisplayDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayDef.itemheight := LINEHEIGHT;
  TMenuData.OptionsDisplayDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayDetailMenu
  pmi := @TMenuData.OptionsDisplayDetailMenu[0];
  pmi.status := 1;
  pmi.name := '!Set video mode...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SetVideoMode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeDetail;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Low details';
  pmi.cmd := 'allowlowdetails';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.allowlowdetails;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!High details';
  pmi.cmd := 'allowhidetails';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.allowhidetails;
  pmi.alphaKey := 'h';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayDetailDef
  TMenuData.OptionsDisplayDetailDef.numitems := Ord(optdispdetail_end); // # of menu items
  TMenuData.OptionsDisplayDetailDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplayDetailDef.leftMenu := @TMenuData.OptionsDisplay32bitDef; // left menu
  TMenuData.OptionsDisplayDetailDef.rightMenu := @TMenuData.OptionsDisplayAutomapDef; // right menu
  TMenuData.OptionsDisplayDetailDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayDetailMenu);  // menu items
  TMenuData.OptionsDisplayDetailDef.drawproc := @TMenuLocalRoutines.M_DrawDisplayDetailOptions;  // draw routine
  TMenuData.OptionsDisplayDetailDef.x := 30;
  TMenuData.OptionsDisplayDetailDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayDetailDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayDetailDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayDetailDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayVideoModeMenu
  pmi := @TMenuData.OptionsDisplayVideoModeMenu[0];
  pmi.status := 1;
  pmi.name := '!Fullscreen';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeFullScreen;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeScreenSize;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ApplyScreenSize;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayVideoModeDef
  TMenuData.OptionsDisplayVideoModeDef.numitems := Ord(optdispvideomode_end); // # of menu items
  TMenuData.OptionsDisplayVideoModeDef.prevMenu :=
{$IFDEF OPENGL}@TMenuData.OptionsDisplayOpenGLDef
{$ELSE}@TMenuData.OptionsDisplayDetailDef
{$ENDIF}; // previous menu
  TMenuData.OptionsDisplayVideoModeDef.leftMenu :=
{$IFDEF OPENGL}@TMenuData.OptionsDisplayOpenGLDef
{$ELSE}@TMenuData.OptionsDisplayDetailDef
{$ENDIF}; // left menu
  TMenuData.OptionsDisplayVideoModeDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayVideoModeMenu);  // menu items
  TMenuData.OptionsDisplayVideoModeDef.drawproc := @TMenuLocalRoutines.M_DrawDisplaySetVideoMode;  // draw routine
  TMenuData.OptionsDisplayVideoModeDef.x := 30;
  TMenuData.OptionsDisplayVideoModeDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayVideoModeDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayVideoModeDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayVideoModeDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAutomapMenu
  pmi := @TMenuData.OptionsDisplayAutomapMenu[0];
  pmi.status := 1;
  pmi.name := '!Allow automap overlay';
  pmi.cmd := 'allowautomapoverlay';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TAutomapRoutines.allowautomapoverlay;
  pmi.alphaKey := 'o';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Allow automap rotation';
  pmi.cmd := 'allowautomaprotate';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TAutomapRoutines.allowautomaprotate;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Textured Automap';
  pmi.cmd := 'texturedautomap';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TAutomapRoutines.texturedautomap;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Automap grid';
  pmi.cmd := 'automapgrid';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TAutomapRoutines.automapgrid;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Player trace distance';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_AutomapTraceSize;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAutomapDef
  TMenuData.OptionsDisplayAutomapDef.numitems := Ord(optdispautomap_end); // # of menu items
  TMenuData.OptionsDisplayAutomapDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplayAutomapDef.leftMenu :=
{$IFDEF OPENGL}@TMenuData.OptionsDisplayOpenGLDef
{$ELSE}@TMenuData.OptionsDisplayDetailDef
{$ENDIF}; // left menu
  TMenuData.OptionsDisplayAutomapDef.rightMenu := @TMenuData.OptionsDisplayAppearanceDef; // right menu
  TMenuData.OptionsDisplayAutomapDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayAutomapMenu);  // menu items
  TMenuData.OptionsDisplayAutomapDef.drawproc := @TMenuLocalRoutines.M_DrawDisplayAutomapOptions;  // draw routine
  TMenuData.OptionsDisplayAutomapDef.x := 30;
  TMenuData.OptionsDisplayAutomapDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayAutomapDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayAutomapDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayAutomapDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAppearanceMenu
  pmi := @TMenuData.OptionsDisplayAppearanceMenu[0];
  pmi.status := 1;
  pmi.name := '!Display fps';
  pmi.cmd := 'drawfps';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @THudRoutines.drawfps;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Display Crosshair';
  pmi.cmd := 'drawcrosshair';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @THudRoutines.drawcrosshair;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Menu background';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SwitchShadeMode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'b';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Display disk busy icon';
  pmi.cmd := 'displaydiskbusyicon';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererDraw.displaydiskbusyicon;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Display ENDTEXT screen';
  pmi.cmd := 'displayendscreen';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameDefState.displayendscreen;
  pmi.alphaKey := 'e';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Show obituaries';
  pmi.cmd := 'show_obituaries';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TObituaryRoutines.show_obituaries;
  pmi.alphaKey := 'o';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAppearanceDef
  TMenuData.OptionsDisplayAppearanceDef.numitems := Ord(optdispappearance_end); // # of menu items
  TMenuData.OptionsDisplayAppearanceDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplayAppearanceDef.leftMenu := @TMenuData.OptionsDisplayAutomapDef; // left menu
  TMenuData.OptionsDisplayAppearanceDef.rightMenu := @TMenuData.OptionsDisplayAdvancedDef; // rightmenu
  TMenuData.OptionsDisplayAppearanceDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayAppearanceMenu);  // menu items
  TMenuData.OptionsDisplayAppearanceDef.drawproc := @TMenuLocalRoutines.M_DrawDisplayAppearanceOptions;  // draw routine
  TMenuData.OptionsDisplayAppearanceDef.x := 30;
  TMenuData.OptionsDisplayAppearanceDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayAppearanceDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayAppearanceDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayAppearanceDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAdvancedMenu
  pmi := @TMenuData.OptionsDisplayAdvancedMenu[0];
  pmi.status := 1;
  pmi.name := '!Aspect Ratio...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionAspectRatio;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Camera...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionCameraShift;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'c';

{$IFNDEF OPENGL}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Lightmap...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayLightmap;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'l';
{$ENDIF}

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Uncapped framerate...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayUncappedFrameRate;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'u';

{$IFNDEF OPENGL}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!True 3d emulation';
  pmi.cmd := 'usefake3d';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererFake3D.usefake3d;
  pmi.alphaKey := 'f';
{$ENDIF}

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Auto fix memory stall';
  pmi.cmd := 'fixstallhack';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
{$IFDEF OPENGL}
  pmi.pBoolVal := @TGlMainRoutines.soft_fixstallhack;
{$ELSE}
  pmi.pBoolVal := @TVideoOutputRoutines.fixstallhack;
{$ENDIF}
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Auto-adjust missing textures';
  pmi.cmd := 'autoadjustmissingtextures';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TTextureAdjustRoutines.autoadjustmissingtextures;
  pmi.alphaKey := 'a';

{$IFNDEF OPENGL}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Optimized column rendering';
  pmi.cmd := 'optimizedcolumnrendering';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.optimizedcolumnrendering;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Optimized things rendering';
  pmi.cmd := 'optimizedthingsrendering';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererBatchColumnDrawers.optimizedthingsrendering;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Precise ScaleFromGlobalAngle';
  pmi.cmd := 'precisescalefromglobalangle';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererScales.precisescalefromglobalangle;
  pmi.alphaKey := 'p';

  // JVAL: Slopes
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Precise but slow slope drawing';
  pmi.cmd := 'preciseslopedrawing';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererSlopes.preciseslopedrawing;
  pmi.alphaKey := 's';

{$ENDIF}

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAdvancedDef
  TMenuData.OptionsDisplayAdvancedDef.numitems := Ord(optdispadvanced_end); // # of menu items
  TMenuData.OptionsDisplayAdvancedDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplayAdvancedDef.leftMenu := @TMenuData.OptionsDisplayAppearanceDef; // left menu
  TMenuData.OptionsDisplayAdvancedDef.rightMenu := @TMenuData.OptionsDisplay32bitDef; // right menu
  TMenuData.OptionsDisplayAdvancedDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayAdvancedMenu);  // menu items
  TMenuData.OptionsDisplayAdvancedDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayAdvanced;  // draw routine
  TMenuData.OptionsDisplayAdvancedDef.x := 30;
  TMenuData.OptionsDisplayAdvancedDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayAdvancedDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayAdvancedDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayAdvancedDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAspectRatioMenu
  pmi := @TMenuData.OptionsDisplayAspectRatioMenu[0];
  pmi.status := 1;
  pmi.name := '!Widescreen support';
  pmi.cmd := 'widescreensupport';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmdSetSize;
  pmi.pBoolVal := @TRendererAspect.widescreensupport;
  pmi.alphaKey := 'w';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Player Sprites Stretch';
  pmi.cmd := 'excludewidescreenplayersprites';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererAspect.excludewidescreenplayersprites;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Force Aspect Ratio';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SwitchForcedAspectRatio;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Intermission screens resize';
  pmi.cmd := 'intermissionstretch';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TVideoRoutines.intermissionstretch;
  pmi.alphaKey := 'i';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayAspectRatioDef
  TMenuData.OptionsDisplayAspectRatioDef.numitems := Ord(optdispaspect_end); // # of menu items
  TMenuData.OptionsDisplayAspectRatioDef.prevMenu := @TMenuData.OptionsDisplayAdvancedDef; // previous menu
  TMenuData.OptionsDisplayAspectRatioDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayAspectRatioMenu);  // menu items
  TMenuData.OptionsDisplayAspectRatioDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayAspectRatio;  // draw routine
  TMenuData.OptionsDisplayAspectRatioDef.x := 32;
  TMenuData.OptionsDisplayAspectRatioDef.y := 68; // x,y of menu
  TMenuData.OptionsDisplayAspectRatioDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayAspectRatioDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayAspectRatioDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayCameraMenu
  pmi := @TMenuData.OptionsDisplayCameraMenu[0];
  pmi.status := 1;
  pmi.name := '!Look Up/Down';
  pmi.cmd := 'zaxisshift';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameDefState.zaxisshift;
  pmi.alphaKey := 'z';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Chase camera';
  pmi.cmd := 'chasecamera';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererCameras.chasecamera;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Chase Camera XY position';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeCameraXY;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'x';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Chase Camera Z position';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeCameraZ;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'z';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayCameraDef
  TMenuData.OptionsDisplayCameraDef.numitems := Ord(optdispcamera_end); // # of menu items
  TMenuData.OptionsDisplayCameraDef.prevMenu := @TMenuData.OptionsDisplayAdvancedDef; // previous menu
  TMenuData.OptionsDisplayCameraDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayCameraMenu);  // menu items
  TMenuData.OptionsDisplayCameraDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayCamera;  // draw routine
  TMenuData.OptionsDisplayCameraDef.x := 32;
  TMenuData.OptionsDisplayCameraDef.y := 68; // x,y of menu
  TMenuData.OptionsDisplayCameraDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayCameraDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayCameraDef.texturebk := true;

{$IFNDEF OPENGL}
////////////////////////////////////////////////////////////////////////////////
//OptionsLightmapMenu
  pmi := @TMenuData.OptionsLightmapMenu[0];

  pmi.status := 1;
  pmi.name := '!Light effects';
  pmi.cmd := 'r_uselightmaps';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererSoftLights.r_uselightmaps;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Lightmap on masked';
  pmi.cmd := 'r_lightmaponmasked';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererSoftLights.r_lightmaponmasked;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Always cast light to its emitter';
  pmi.cmd := 'r_lightmaponemitters';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererSoftLights.r_lightmaponemitters;
  pmi.alphaKey := 'e';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Voxel illumination accuracy';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeLightmapVoxelAccuracy;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Fadeout function';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeLightmapFadeoutFunc;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Color intensity';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeLightmapColorIntensity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Distance from source';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeLightmapLightWidthFactor;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Reset to default...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_LightmapDefaults;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'r';

////////////////////////////////////////////////////////////////////////////////
//OptionsLightmapDef
  TMenuData.OptionsLightmapDef.numitems := Ord(ol_lightmap_end); // # of menu items
  TMenuData.OptionsLightmapDef.prevMenu := @TMenuData.OptionsDisplayAdvancedDef; // previous menu
  TMenuData.OptionsLightmapDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsLightmapMenu);  // menu items
  TMenuData.OptionsLightmapDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsLightmap;  // draw routine
  TMenuData.OptionsLightmapDef.x := 32;
  TMenuData.OptionsLightmapDef.y := 68; // x,y of menu
  TMenuData.OptionsLightmapDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsLightmapDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsLightmapDef.texturebk := true;
{$ENDIF}
////////////////////////////////////////////////////////////////////////////////
//OptionsUncappedFrameRateMenu
  pmi := @TMenuData.OptionsUncappedFrameRateMenu[0];

  pmi.status := 1;
  pmi.name := '!Uncapped framerate';
  pmi.cmd := 'interpolate';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererInterpolation.interpolate;
  pmi.alphaKey := 'u';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Interpolate on capped';
  pmi.cmd := 'interpolateoncapped';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererInterpolation.interpolateoncapped;
  pmi.alphaKey := 'i';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Precise timing';
  pmi.cmd := 'interpolateprecise';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererInterpolation.interpolateprecise;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Reduce lag';
  pmi.cmd := 'interpolatereducelag';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererInterpolation.interpolatereducelag;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Interpolate polyobjs';
  pmi.cmd := 'interpolatepolyobjs';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererInterpolation.interpolatepolyobjs;
  pmi.alphaKey := 'o';
////////////////////////////////////////////////////////////////////////////////
//OptionsUncappedFrameRateDef
  TMenuData.OptionsUncappedFrameRateDef.numitems := Ord(ou_uncapped_end); // # of menu items
  TMenuData.OptionsUncappedFrameRateDef.prevMenu := @TMenuData.OptionsDisplayAdvancedDef; // previous menu
  TMenuData.OptionsUncappedFrameRateDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsUncappedFrameRateMenu);  // menu items
  TMenuData.OptionsUncappedFrameRateDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsUncappedFrameRate;  // draw routine
  TMenuData.OptionsUncappedFrameRateDef.x := 32;
  TMenuData.OptionsUncappedFrameRateDef.y := 68; // x,y of menu
  TMenuData.OptionsUncappedFrameRateDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsUncappedFrameRateDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsUncappedFrameRateDef.texturebk := true;
////////////////////////////////////////////////////////////////////////////////
//OptionsDisplay32bitMenu
  pmi := @TMenuData.OptionsDisplay32bitMenu[0];
  pmi.status := 1;
  pmi.name := '!Transparent sprites';
  pmi.cmd := 'usetransparentsprites';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.usetransparentsprites;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Glow light effects';
  pmi.cmd := 'uselightboost';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererLights.uselightboost;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use 32 bit colormaps';
  pmi.cmd := 'forcecolormaps';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererMain.forcecolormaps;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!32 bit palette effect simulation';
  pmi.cmd := '32bittexturepaletteeffects';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.dc_32bittexturepaletteeffects;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use external textures';
  pmi.cmd := 'useexternaltextures';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.useexternaltextures;
  pmi.alphaKey := 'x';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Search texture paths in PK3';
  pmi.cmd := 'preferetexturesnamesingamedirectory';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TEngineTextureSettings.PreferGameDirectory;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeFlatFiltering;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplay32bitDef
  TMenuData.OptionsDisplay32bitDef.numitems := Ord(optdisp32bit_end); // # of menu items
  TMenuData.OptionsDisplay32bitDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplay32bitDef.leftMenu := @TMenuData.OptionsDisplayAdvancedDef; // left menu
  TMenuData.OptionsDisplay32bitDef.rightMenu :=
{$IFDEF OPENGL}@TMenuData.OptionsDisplayOpenGLDef
{$ELSE}@TMenuData.OptionsDisplayDetailDef
{$ENDIF}; // right menu
  TMenuData.OptionsDisplay32bitDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplay32bitMenu);  // menu items
  TMenuData.OptionsDisplay32bitDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplay32bit;  // draw routine
  TMenuData.OptionsDisplay32bitDef.x := 30;
  TMenuData.OptionsDisplay32bitDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplay32bitDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplay32bitDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplay32bitDef.texturebk := true;

{$IFDEF OPENGL}
////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLMenu
  pmi := @TMenuData.OptionsDisplayOpenGLMenu[0];
  pmi.status := 1;
  pmi.name := '!Set video mode...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SetVideoMode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Models...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLModels;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Voxels...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLVoxels;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Texture filtering...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLFilter;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Fog...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLFog;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'f';

{$IFDEF DEBUG}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Draw Sky';
  pmi.cmd := 'gl_drawsky';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_drawsky;
  pmi.alphaKey := 's';
{$ENDIF}

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use stencil buffer for sky';
  pmi.cmd := 'gl_stencilsky';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_stencilsky;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Render wireframe';
  pmi.cmd := 'gl_renderwireframe';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_renderwireframe;
  pmi.alphaKey := 'w';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use lightmaps';
  pmi.cmd := 'gl_uselightmaps';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlLightmapRoutines.gl_uselightmaps;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Draw shadows';
  pmi.cmd := 'gl_drawshadows';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlShadowRoutines.gl_drawshadows;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Draw all linedefs';
  pmi.cmd := 'gl_add_all_lines';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_add_all_lines;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use GL_NODES if available';
  pmi.cmd := 'useglnodesifavailable';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSetupBaseRoutines.useglnodesifavailable;
  pmi.alphaKey := 'u';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Automatically load GWA files';
  pmi.cmd := 'autoloadgwafiles';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TMainRoutines.autoloadgwafiles;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Limit framerate to screen sync';
  pmi.cmd := 'gl_screensync';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_screensync;
  pmi.alphaKey := 'y';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLDef
  TMenuData.OptionsDisplayOpenGLDef.numitems := Ord(optdispopengl_end); // # of menu items
  TMenuData.OptionsDisplayOpenGLDef.prevMenu := @TMenuData.OptionsDisplayDef; // previous menu
  TMenuData.OptionsDisplayOpenGLDef.leftMenu := @TMenuData.OptionsDisplay32bitDef; // left menu
  TMenuData.OptionsDisplayOpenGLDef.rightMenu := @TMenuData.OptionsDisplayAutomapDef; // right menu
  TMenuData.OptionsDisplayOpenGLDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayOpenGLMenu);  // menu items
  TMenuData.OptionsDisplayOpenGLDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayOpenGL;  // draw routine
  TMenuData.OptionsDisplayOpenGLDef.x := 30;
  TMenuData.OptionsDisplayOpenGLDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayOpenGLDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayOpenGLDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayOpenGLDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLModelsMenu
  pmi := @TMenuData.OptionsDisplayOpenGLModelsMenu[0];
  pmi.status := 1;
  pmi.name := '!Draw models instead of sprites';
  pmi.cmd := 'gl_drawmodels';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlModelRoutines.gl_drawmodels;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Smooth md2 model movement';
  pmi.cmd := 'gl_smoothmodelmovement';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlModelRoutines.gl_smoothmodelmovement;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Precache model textures';
  pmi.cmd := 'gl_precachemodeltextures';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlModelRoutines.gl_precachemodeltextures;
  pmi.alphaKey := 'p';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLModelsDef
  TMenuData.OptionsDisplayOpenGLModelsDef.numitems := Ord(optglmodels_end); // # of menu items
  TMenuData.OptionsDisplayOpenGLModelsDef.prevMenu := @TMenuData.OptionsDisplayOpenGLDef; // previous menu
  TMenuData.OptionsDisplayOpenGLModelsDef.leftMenu := @TMenuData.OptionsDisplayOpenGLDef; // left menu
  TMenuData.OptionsDisplayOpenGLModelsDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayOpenGLModelsMenu);  // menu items
  TMenuData.OptionsDisplayOpenGLModelsDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLModels;  // draw routine
  TMenuData.OptionsDisplayOpenGLModelsDef.x := 30;
  TMenuData.OptionsDisplayOpenGLModelsDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayOpenGLModelsDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayOpenGLModelsDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayOpenGLModelsDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLVoxelsMenu
  pmi := @TMenuData.OptionsDisplayOpenGLVoxelsMenu[0];
  pmi.status := 1;
  pmi.name := '!Draw voxels instead of sprites';
  pmi.cmd := 'gl_drawvoxels';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlVoxelRoutines.gl_drawvoxels;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Voxel mesh optimization';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeVoxelOptimization;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

{$IFDEF DEBUG}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Generate sprites from voxels';
  pmi.cmd := 'r_generatespritesfromvoxels';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlVoxelRoutines.gl_generatespritesfromvoxels;
  pmi.alphaKey := 'g';
{$ENDIF}

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLVoxelsDef
  TMenuData.OptionsDisplayOpenGLVoxelsDef.numitems := Ord(optglvoxels_end); // # of menu items
  TMenuData.OptionsDisplayOpenGLVoxelsDef.prevMenu := @TMenuData.OptionsDisplayOpenGLDef; // previous menu
  TMenuData.OptionsDisplayOpenGLVoxelsDef.leftMenu := @TMenuData.OptionsDisplayOpenGLDef; // left menu
  TMenuData.OptionsDisplayOpenGLVoxelsDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayOpenGLVoxelsMenu);  // menu items
  TMenuData.OptionsDisplayOpenGLVoxelsDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLVoxels;  // draw routine
  TMenuData.OptionsDisplayOpenGLVoxelsDef.x := 30;
  TMenuData.OptionsDisplayOpenGLVoxelsDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayOpenGLVoxelsDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayOpenGLVoxelsDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayOpenGLVoxelsDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLFilterMenu
  pmi := @TMenuData.OptionsDisplayOpenGLFilterMenu[0];
  pmi.status := 1;
  pmi.name := '!Filter';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeTextureFiltering;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Anisotropic texture filtering';
  pmi.cmd := 'gl_texture_filter_anisotropic';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_texture_filter_anisotropic;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Linear HUD filtering';
  pmi.cmd := 'gl_linear_hud';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.gl_linear_hud;
  pmi.alphaKey := 'l';

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLFilterDef
  TMenuData.OptionsDisplayOpenGLFilterDef.numitems := Ord(optglfilter_end); // # of menu items
  TMenuData.OptionsDisplayOpenGLFilterDef.prevMenu := @TMenuData.OptionsDisplayOpenGLDef; // previous menu
  TMenuData.OptionsDisplayOpenGLFilterDef.leftMenu := @TMenuData.OptionsDisplayOpenGLDef; // left menu
  TMenuData.OptionsDisplayOpenGLFilterDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayOpenGLFilterMenu);  // menu items
  TMenuData.OptionsDisplayOpenGLFilterDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLFilter;  // draw routine
  TMenuData.OptionsDisplayOpenGLFilterDef.x := 30;
  TMenuData.OptionsDisplayOpenGLFilterDef.y := 40; // x,y of menu
  TMenuData.OptionsDisplayOpenGLFilterDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayOpenGLFilterDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayOpenGLFilterDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLFogMenu
  pmi := @TMenuData.OptionsDisplayOpenGLFogMenu[0];
  pmi.status := 1;
  pmi.name := '!Normal fog';
  pmi.cmd := 'use_fog';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.use_fog;
  pmi.alphaKey := 'n';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Normal fog density';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeFogDensity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'n';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!White sector fog';
  pmi.cmd := 'use_white_fog';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGlDefsState.use_white_fog;
  pmi.alphaKey := 'w';

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!White fog density';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeWhiteFogDensity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'w';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayOpenGLFogDef
  TMenuData.OptionsDisplayOpenGLFogDef.numitems := Ord(optglfog_end); // # of menu items
  TMenuData.OptionsDisplayOpenGLFogDef.prevMenu := @TMenuData.OptionsDisplayOpenGLDef; // previous menu
  TMenuData.OptionsDisplayOpenGLFogDef.leftMenu := @TMenuData.OptionsDisplayOpenGLDef; // left menu
  TMenuData.OptionsDisplayOpenGLFogDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsDisplayOpenGLFogMenu);  // menu items
  TMenuData.OptionsDisplayOpenGLFogDef.drawproc := @TMenuLocalRoutines.M_DrawOptionsDisplayOpenGLFog;  // draw routine
  TMenuData.OptionsDisplayOpenGLFogDef.x := 30;
  TMenuData.OptionsDisplayOpenGLFogDef.y := 40;
  TMenuData.OptionsDisplayOpenGLFogDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDisplayOpenGLFogDef.itemheight := LINEHEIGHT2;
  TMenuData.OptionsDisplayOpenGLFogDef.texturebk := true;
{$ENDIF}

////////////////////////////////////////////////////////////////////////////////
//ReadMenu1
  pmi := @TMenuData.ReadMenu1[0];
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ReadThis2;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//ReadDef1
  TMenuData.ReadDef1.numitems := Ord(read1_end); // # of menu items
  TMenuData.ReadDef1.prevMenu := @MainDef; // previous menu
  TMenuData.ReadDef1.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenu1);  // menu items
  TMenuData.ReadDef1.drawproc := @TMenuLocalRoutines.M_DrawReadThis1;  // draw routine
  TMenuData.ReadDef1.x := 310;
  TMenuData.ReadDef1.y := 175; // x,y of menu
  TMenuData.ReadDef1.lastOn := 0; // last item user was on in menu
  TMenuData.ReadDef1.itemheight := LINEHEIGHT;
  TMenuData.ReadDef1.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//ReadMenu2
  pmi := @TMenuData.ReadMenu2[0];
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ReadThis3;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//ReadDef2
  TMenuData.ReadDef2.numitems := Ord(read2_end); // # of menu items
  TMenuData.ReadDef2.prevMenu := @TMenuData.ReadDef1; // previous menu
  TMenuData.ReadDef2.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenu2);  // menu items
  TMenuData.ReadDef2.drawproc := @TMenuLocalRoutines.M_DrawReadThis2;  // draw routine
  TMenuData.ReadDef2.x := 310;
  TMenuData.ReadDef2.y := 175; // x,y of menu
  TMenuData.ReadDef2.lastOn := 0; // last item user was on in menu
  TMenuData.ReadDef2.itemheight := LINEHEIGHT;
  TMenuData.ReadDef2.texturebk := false;

// JVAL 20200122 - Extended help screens
////////////////////////////////////////////////////////////////////////////////
//ReadMenuExt
  pmi := @TMenuData.ReadMenuExt[0];
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_FinishReadExtThis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//ReadDefExt
  TMenuData.ReadDefExt.numitems := Ord(readext_end); // # of menu items
  TMenuData.ReadDefExt.prevMenu := @TMenuData.ReadDef2; // previous menu
  TMenuData.ReadDefExt.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenuExt);  // menu items
  TMenuData.ReadDefExt.drawproc := @TMenuLocalRoutines.M_DrawReadThisExt;  // draw routine
  TMenuData.ReadDefExt.x := 330;
  TMenuData.ReadDefExt.y := 165; // x,y of menu
  TMenuData.ReadDefExt.lastOn := 0; // last item user was on in menu
  TMenuData.ReadDefExt.itemheight := LINEHEIGHT;
  TMenuData.ReadDefExt.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//ReadMenu3
  pmi := @TMenuData.ReadMenu3[0];
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_FinishReadThis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//ReadDef3
  TMenuData.ReadDef3.numitems := Ord(read3_end); // # of menu items
  TMenuData.ReadDef3.prevMenu := @TMenuData.ReadDef2; // previous menu
  TMenuData.ReadDef3.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenu3);  // menu items
  TMenuData.ReadDef3.drawproc := @TMenuLocalRoutines.M_DrawReadThis3;  // draw routine
  TMenuData.ReadDef3.x := 310;
  TMenuData.ReadDef3.y := 175; // x,y of menu
  TMenuData.ReadDef3.lastOn := 0; // last item user was on in menu
  TMenuData.ReadDef3.itemheight := LINEHEIGHT;
  TMenuData.ReadDef3.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//SoundMenu
  pmi := @TMenuData.SoundMenu[0];
  pmi.status := 1;
  pmi.name := '!Volume Control...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SoundVolume;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use external MP3 files';
  pmi.cmd := 'usemp3';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSoundRoutines.usemp3;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Search MP3 paths in PK3';
  pmi.cmd := 'preferemp3namesingamedirectory';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSoundRoutines.preferemp3namesingamedirectory;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use external WAV files';
  pmi.cmd := 'useexternalwav';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSoundRoutines.useexternalwav;
  pmi.alphaKey := 'w';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Search WAV paths in PK3';
  pmi.cmd := 'preferewavnamesingamedirectory';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSoundRoutines.preferewavnamesingamedirectory;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Removed Actors finish sounds';
  pmi.cmd := 'full_sounds';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSoundRoutines.full_sounds;
  pmi.alphaKey := 'r';

////////////////////////////////////////////////////////////////////////////////
//SoundDef
  TMenuData.SoundDef.numitems := Ord(sound_end); // # of menu items
  TMenuData.SoundDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.SoundDef.leftMenu := @TMenuData.SystemDef; // left menu
  TMenuData.SoundDef.rightMenu := @TMenuData.CompatibilityDef; // left menu
  TMenuData.SoundDef.menuitems := Pmenuitem_tArray(@TMenuData.SoundMenu);  // menu items
  TMenuData.SoundDef.drawproc := @TMenuLocalRoutines.M_DrawSound;  // draw routine
  TMenuData.SoundDef.x := 32;
  TMenuData.SoundDef.y := 48; // x,y of menu
  TMenuData.SoundDef.lastOn := 0; // last item user was on in menu
  TMenuData.SoundDef.itemheight := LINEHEIGHT2;
  TMenuData.SoundDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//SoundVolMenu
  pmi := @TMenuData.SoundVolMenu[0];
  pmi.status := 2;
  pmi.name := '%SFX VOLUME';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SfxVol;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '%MUSIC VOLUME';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_MusicVol;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '%VOICE VOLUME';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_VoiceVol;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//SoundVolDef
  TMenuData.SoundVolDef.numitems := Ord(soundvol_end); // # of menu items
  TMenuData.SoundVolDef.prevMenu := @TMenuData.SoundDef; // previous menu
  TMenuData.SoundVolDef.menuitems := Pmenuitem_tArray(@TMenuData.SoundVolMenu);  // menu items
  TMenuData.SoundVolDef.drawproc := @TMenuLocalRoutines.M_DrawSoundVol;  // draw routine
  TMenuData.SoundVolDef.x := 80;
  TMenuData.SoundVolDef.y := 64; // x,y of menu
  TMenuData.SoundVolDef.lastOn := 0; // last item user was on in menu
  TMenuData.SoundVolDef.itemheight := LINEHEIGHT;
  TMenuData.SoundVolDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//CompatibilityMenu
  pmi := @TMenuData.CompatibilityMenu[0];
  pmi.status := 1;
  pmi.name := '!Allow player jumps';
  pmi.cmd := 'allowplayerjumps';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.allowplayerjumps;
  pmi.alphaKey := 'j';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Allow player crouching';
  pmi.cmd := 'allowplayercrouch';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.allowplayercrouch;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Keep cheats when reborn';
  pmi.cmd := 'keepcheatsinplayerreborn';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.keepcheatsinplayerreborn;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Spawn random monsters';
  pmi.cmd := 'spawnrandommonsters';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TMobjOptionsData.spawnrandommonsters;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Treat gldefs as lightdef';
  pmi.cmd := 'gldefs_as_lightdef';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererDynLights.gldefs_as_lightdef;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Treat decorate as actordef';
  pmi.cmd := 'decorate_as_actordef';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TStateNamesRoutines.decorate_as_actordef;
  pmi.alphaKey := 'd';

////////////////////////////////////////////////////////////////////////////////
//CompatibilityDef
  TMenuData.CompatibilityDef.numitems := Ord(cmp_end); // # of menu items
  TMenuData.CompatibilityDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.CompatibilityDef.leftMenu := @TMenuData.SoundDef; // left menu
  TMenuData.CompatibilityDef.rightMenu := @TMenuData.ControlsDef; // right menu
  TMenuData.CompatibilityDef.menuitems := Pmenuitem_tArray(@TMenuData.CompatibilityMenu);  // menu items
  TMenuData.CompatibilityDef.drawproc := @TMenuLocalRoutines.M_DrawCompatibility;  // draw routine
  TMenuData.CompatibilityDef.x := 32;
  TMenuData.CompatibilityDef.y := 48; // x,y of menu
  TMenuData.CompatibilityDef.lastOn := 0; // last item user was on in menu
  TMenuData.CompatibilityDef.itemheight := LINEHEIGHT2;
  TMenuData.CompatibilityDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//ControlsMenu
  pmi := @TMenuData.ControlsMenu[0];
  pmi.status := 1;
  pmi.name := '!Use mouse';
  pmi.cmd := 'use_mouse';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.usemouse;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Invert mouse up/down look';
  pmi.cmd := 'invertmouselook';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.invertmouselook;
  pmi.alphaKey := 'i';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Invert mouse turn left/right';
  pmi.cmd := 'invertmouseturn';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.invertmouseturn;
  pmi.alphaKey := 'i';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Mouse sensitivity...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsSensitivity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use joystick';
  pmi.cmd := 'use_joystick';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.usejoystick;
  pmi.alphaKey := 'j';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Always run';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsAutorun;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SwitchKeyboardMoveMode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'k';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Key bindings...';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_KeyBindings;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'b';

////////////////////////////////////////////////////////////////////////////////
//ControlsDef
  TMenuData.ControlsDef.numitems := Ord(ctrl_end); // # of menu items
  TMenuData.ControlsDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.ControlsDef.leftMenu := @TMenuData.CompatibilityDef; // left menu
  TMenuData.ControlsDef.rightMenu := @TMenuData.SystemDef; // left menu
  TMenuData.ControlsDef.menuitems := Pmenuitem_tArray(@TMenuData.ControlsMenu);  // menu items
  TMenuData.ControlsDef.drawproc := @TMenuLocalRoutines.M_DrawControls;  // draw routine
  TMenuData.ControlsDef.x := 32;
  TMenuData.ControlsDef.y := 48; // x,y of menu
  TMenuData.ControlsDef.lastOn := 0; // last item user was on in menu
  TMenuData.ControlsDef.itemheight := LINEHEIGHT2;
  TMenuData.ControlsDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//SensitivityMenu
  pmi := @TMenuData.SensitivityMenu[0];
  pmi.status := 2;
  pmi.name := '!Global sensitivity';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeSensitivity;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'x';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!X Axis sensitivity';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeSensitivityX;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'x';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 2;
  pmi.name := '!Y Axis sensitivity';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeSensitivityY;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'y';

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := -1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := nil;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//SensitivityDef
  TMenuData.SensitivityDef.numitems := Ord(sens_end); // # of menu items
  TMenuData.SensitivityDef.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.SensitivityDef.menuitems := Pmenuitem_tArray(@TMenuData.SensitivityMenu);  // menu items
  TMenuData.SensitivityDef.drawproc := @TMenuLocalRoutines.M_DrawSensitivity;  // draw routine
  TMenuData.SensitivityDef.x := 32;
  TMenuData.SensitivityDef.y := 68; // x,y of menu
  TMenuData.SensitivityDef.lastOn := 0; // last item user was on in menu
  TMenuData.SensitivityDef.itemheight := LINEHEIGHT2;
  TMenuData.SensitivityDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//SystemMenu
  pmi := @TMenuData.SystemMenu[0];
  pmi.status := 1;
  pmi.name := '!Safe mode';
  pmi.cmd := 'safemode';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSystemRoutines.safemode;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Use mmx/AMD 3D-Now';
  pmi.cmd := 'mmx';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSystemRoutines.usemmx;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Time critical CPU priority';
  pmi.cmd := 'criticalcpupriority';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSystemRoutines.criticalcpupriority;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Multithreading functions';
  pmi.cmd := 'usemultithread';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSystemRoutines.usemultithread;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Screenshot format';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ScreenShotCmd;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

////////////////////////////////////////////////////////////////////////////////
//SystemDef
  TMenuData.SystemDef.numitems := Ord(sys_end); // # of menu items
  TMenuData.SystemDef.prevMenu := @TMenuData.OptionsDef; // previous menu
  TMenuData.SystemDef.leftMenu := @TMenuData.ControlsDef; // left menu
  TMenuData.SystemDef.rightMenu := @TMenuData.SoundDef; // right menu
  TMenuData.SystemDef.menuitems := Pmenuitem_tArray(@TMenuData.SystemMenu);  // menu items
  TMenuData.SystemDef.drawproc := @TMenuLocalRoutines.M_DrawSystem;  // draw routine
  TMenuData.SystemDef.x := 32;
  TMenuData.SystemDef.y := 48; // x,y of menu
  TMenuData.SystemDef.lastOn := 0; // last item user was on in menu
  TMenuData.SystemDef.itemheight := LINEHEIGHT2;
  TMenuData.SystemDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu
  pmi := @TMenuData.KeyBindingsMenu1[0];
  for i := 0 to Ord(kb_lookup) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '!' + KeyBindingsInfo[i].text + ': ';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect1;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef1
  TMenuData.KeyBindingsDef1.numitems := Ord(kb_lookup); // # of menu items
  TMenuData.KeyBindingsDef1.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef1.leftmenu := nil; // left menu
  TMenuData.KeyBindingsDef1.rightmenu := @TMenuData.KeyBindingsDef2; // right menu
  TMenuData.KeyBindingsDef1.righttext := 'next >>';
  TMenuData.KeyBindingsDef1.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu1);  // menu items
  TMenuData.KeyBindingsDef1.drawproc := @TMenuLocalRoutines.M_DrawBindings1;  // draw routine
  TMenuData.KeyBindingsDef1.x := 32;
  TMenuData.KeyBindingsDef1.y := 48; // x,y of menu
  TMenuData.KeyBindingsDef1.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef1.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef1.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu2
  pmi := @TMenuData.KeyBindingsMenu2[0];
  for i := 0 to Ord(kb_usehealth) - Ord(kb_lookup) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '!' + KeyBindingsInfo[Ord(kb_lookup) + i].text + ': ';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect2;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef2
  TMenuData.KeyBindingsDef2.numitems := Ord(kb_usehealth) - Ord(kb_lookup); // # of menu items
  TMenuData.KeyBindingsDef2.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef2.leftmenu := @TMenuData.KeyBindingsDef1; // left menu
  TMenuData.KeyBindingsDef2.lefttext := '<< prev';
  TMenuData.KeyBindingsDef2.rightmenu := @TMenuData.KeyBindingsDef3; // right menu
  TMenuData.KeyBindingsDef2.righttext := 'next >>';
  TMenuData.KeyBindingsDef2.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu2);  // menu items
  TMenuData.KeyBindingsDef2.drawproc := @TMenuLocalRoutines.M_DrawBindings2;  // draw routine
  TMenuData.KeyBindingsDef2.x := 32;
  TMenuData.KeyBindingsDef2.y := 48; // x,y of menu
  TMenuData.KeyBindingsDef2.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef2.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef2.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu3
  pmi := @TMenuData.KeyBindingsMenu3[0];
  for i := 0 to Ord(kb_weapon0) - Ord(kb_usehealth) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '!' + KeyBindingsInfo[Ord(kb_usehealth) + i].text + ': ';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect3;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef3
  TMenuData.KeyBindingsDef3.numitems := Ord(kb_weapon0) - Ord(kb_usehealth); // # of menu items
  TMenuData.KeyBindingsDef3.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef3.leftmenu := @TMenuData.KeyBindingsDef2; // left menu
  TMenuData.KeyBindingsDef3.lefttext := '<< prev';
  TMenuData.KeyBindingsDef3.rightmenu := @TMenuData.KeyBindingsDef4; // left menu
  TMenuData.KeyBindingsDef3.righttext := 'next >>';
  TMenuData.KeyBindingsDef3.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu3);  // menu items
  TMenuData.KeyBindingsDef3.drawproc := @TMenuLocalRoutines.M_DrawBindings3;  // draw routine
  TMenuData.KeyBindingsDef3.x := 32;
  TMenuData.KeyBindingsDef3.y := 48; // x,y of menu
  TMenuData.KeyBindingsDef3.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef3.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef3.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu4
  pmi := @TMenuData.KeyBindingsMenu4[0];
  for i := 0 to Ord(kb_am_gobigkey) - Ord(kb_weapon0) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '!' + KeyBindingsInfo[Ord(kb_weapon0) + i].text + ': ';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect4;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef4
  TMenuData.KeyBindingsDef4.numitems := Ord(kb_am_gobigkey) - Ord(kb_weapon0); // # of menu items
  TMenuData.KeyBindingsDef4.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef4.leftmenu := @TMenuData.KeyBindingsDef3; // left menu
  TMenuData.KeyBindingsDef4.lefttext := '<< prev';
  TMenuData.KeyBindingsDef3.rightmenu := @TMenuData.KeyBindingsDef5; // left menu
  TMenuData.KeyBindingsDef3.righttext := 'next >>';
  TMenuData.KeyBindingsDef4.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu4);  // menu items
  TMenuData.KeyBindingsDef4.drawproc := @TMenuLocalRoutines.M_DrawBindings4;  // draw routine
  TMenuData.KeyBindingsDef4.x := 32;
  TMenuData.KeyBindingsDef4.y := 48; // x,y of menu
  TMenuData.KeyBindingsDef4.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef4.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef4.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu5
  pmi := @TMenuData.KeyBindingsMenu5[0];
  for i := 0 to Ord(kb_end) - Ord(kb_am_gobigkey) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '!' + KeyBindingsInfo[Ord(kb_am_gobigkey) + i].text + ': ';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect5;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef5
  TMenuData.KeyBindingsDef5.numitems := Ord(kb_end) - Ord(kb_am_gobigkey); // # of menu items
  TMenuData.KeyBindingsDef5.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef5.leftmenu := @TMenuData.KeyBindingsDef4; // left menu
  TMenuData.KeyBindingsDef5.lefttext := '<< prev';
  TMenuData.KeyBindingsDef5.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu5);  // menu items
  TMenuData.KeyBindingsDef5.drawproc := @TMenuLocalRoutines.M_DrawBindings5;  // draw routine
  TMenuData.KeyBindingsDef5.x := 32;
  TMenuData.KeyBindingsDef5.y := 48; // x,y of menu
  TMenuData.KeyBindingsDef5.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef5.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef5.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//LoadMenu
  pmi := @TMenuData.LoadMenu[0];
  for i := 0 to Ord(load_end) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_LoadSelect;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//LoadDef
  TMenuData.LoadDef.numitems := Ord(load_end); // # of menu items
  TMenuData.LoadDef.prevMenu := @MainDef; // previous menu
  TMenuData.LoadDef.menuitems := Pmenuitem_tArray(@TMenuData.LoadMenu);  // menu items
  TMenuData.LoadDef.drawproc := @TMenuLocalRoutines.M_DrawLoad;  // draw routine
  TMenuData.LoadDef.x := 35;
  TMenuData.LoadDef.y := 34; // x,y of menu
  TMenuData.LoadDef.lastOn := 0; // last item user was on in menu
  TMenuData.LoadDef.itemheight := 18;
  TMenuData.LoadDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//SaveMenu
  pmi := @TMenuData.SaveMenu[0];
  for i := 0 to Ord(load_end) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_SaveSelect;
    pmi.alphaKey := Chr(Ord('1') + i);
    pmi.pBoolVal := nil;
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//SaveDef
  TMenuData.SaveDef.numitems := Ord(load_end); // # of menu items
  TMenuData.SaveDef.prevMenu := @MainDef; // previous menu
  TMenuData.SaveDef.menuitems := Pmenuitem_tArray(@TMenuData.SaveMenu);  // menu items
  TMenuData.SaveDef.drawproc := TMenuLocalRoutines.M_DrawSave;  // draw routine
  TMenuData.SaveDef.x := 35;
  TMenuData.SaveDef.y := 34; // x,y of menu
  TMenuData.SaveDef.lastOn := 0; // last item user was on in menu
  TMenuData.SaveDef.itemheight := 18;
  TMenuData.SaveDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
  TMenuLocalRoutines.joywait := 0;
  TMenuLocalRoutines.mousewait := 0;
  TMenuLocalRoutines.mmousex := 0;
  TMenuLocalRoutines.mmousey := 0;
  TMenuLocalRoutines.mlastx := 0;
  TMenuLocalRoutines.mlasty := 0;

end;

//==============================================================================
//
// M_DialogDimMsg
//
// [STRIFE] New function
// haleyjd 09/04/10: Painstakingly transformed from the assembly code, as the
// decompiler could not touch it. Redimensions a string to fit on screen, leaving
// at least a 20 pixel margin on the right side. The string passed in must be
// writable.
//
// JVAL: rewritten
//
//==============================================================================
class function TMenuRoutines.M_DialogDimMsg(x, y: integer; str: string; useyfont: boolean): string;
var
  maxwidth: integer;
  i, j: integer;
  lst, lst2: TDStringList;
  line, s, s1, s2: string;

  function _StringWidth(const s: string): integer;
  begin
    if useyfont then
      result := M_StringWidth2(s) // yfont
    else
      result := M_StringWidth(s);
  end;

begin
  maxwidth := 320 - 2 * x;

  result := '';

  if str = '' then
    exit;

  lst := TDStringList.Create;

  lst.Text := TDelphiRoutines.strupper(str);

  for i := 0 to lst.Count - 1 do
  begin
    lst2 := TDStringList.Create;
    s := lst.Strings[i];
    repeat
      TDelphiRoutines.splitstring_ch(s, s1, s2);
      lst2.Add(s1);
      s := s2;
    until s = '';

    line := '';
    for j := 0 to lst2.Count - 1 do
    begin
      if (_StringWidth(line + lst2.Strings[j]) <= maxwidth) or (line = '') then
      begin
        if line = '' then
          line := lst2.Strings[j]
        else
          line := line + ' ' + lst2.Strings[j];
      end
      else
      begin
        result := result + line + #13#10;
        line := lst2.Strings[j];
      end;
    end;
    lst2.Free;
    if line <> '' then
    begin
      result := result + line;
      if i <> lst.Count - 1 then
        result := result + #13#10;
    end;
  end;
  lst.Free;
end;

end.
