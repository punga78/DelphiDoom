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
  d_delphi,
  d_event;

//
// MENUS
//

const
  DEFMENUBACKGROUNDFLAT = 'FLOOR4_6';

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
    alttext: string[30];
  end;
  Pmenuitem_t = ^menuitem_t;
  menuitem_tArray = packed array[0..$FFFF] of menuitem_t;
  Pmenuitem_tArray = ^menuitem_tArray;

  Pmenu_t = ^menu_t;
  menu_t = record
    numitems: smallint;         // # of menu items
    prevMenu: Pmenu_t;          // previous menu
    leftMenu: Pmenu_t;          // left menu
    rightMenu: Pmenu_t;         // right menu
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
  menupos_t = record
    x, y: integer;
  end;

const
  MAXMENUEXTRABINDINGS = 8;

type
  bindinginfo_t = record
    text: string[25];
    pkey: PInteger;
  end;
  Pbindinginfo_t = ^bindinginfo_t;

  menustrings_t = array[0..9] of string;
  Pmenustrings_t = ^menustrings_t;

  // The menus that a game with its own look may want to change (see menuextension_t.init)
  menuset_t = record
    main: Pmenu_t;
    episode: Pmenu_t;
    newgame: Pmenu_t;
    options: Pmenu_t;
    load: Pmenu_t;
    save: Pmenu_t;
  end;

  // What the screens of load and save show (see menuextension_t.loadsave)
  menuloadsave_t = record
    saving: boolean;          // the save screen (else the load screen)
    entering: boolean;        // the description of slot is being typed
    slot: integer;            // the slot that is being typed
    itemon: integer;          // the slot under the cursor
    numslots: integer;
    descriptions: Pmenustrings_t; // numslots descriptions
    screenshot: pointer;      // Pmenuscreenbuffer_t of the slot under the cursor (the view, when saving)
  end;

  // A game with its own look of the menus (Radix) gives these with M_ConfigureExtension.
  // Every field may be nil (or zero): the menu then does what it did before.
  menuextension_t = record
    // in place of a patch of a menu (a title, a state): true = drawn, the patch is not
    patch: function(const x, y: integer; const name: string): boolean;
    // in place of an item that is not a "!" item: true = drawn (or hidden)
    item: function(const menu: Pmenu_t; const idx, x, y: integer; const selected: boolean): boolean;
    // in place of the skull or of the arrow beside the item under the cursor: true = drawn (or hidden)
    cursor: function(const menu: Pmenu_t; const idx: integer): boolean;
    // in place of a slider: true = drawn
    thermo: function(const x, y, thermWidth, thermDot, numdots: integer): boolean;
    // in place of the border of a description of the load and save screens: true = drawn
    saveloadborder: function(const x, y: integer): boolean;
    // in place of the whole screen of load or save: true = drawn
    loadsave: function(const info: menuloadsave_t): boolean;
    // a key while a menu is open, before the menu sees it: true = eaten
    responder: function(const ch: integer): boolean;
    // after M_SetKeyboardMode has set the keys of a preset
    keyboardmode: procedure(const mode: integer);
    // the text of a key binding of the engine, to rename it ('' = keep)
    bindingtext: function(const text: string): string;
    // at the end of M_Init: the game may change items, sizes and links of the menus
    init: procedure(const menus: menuset_t);
    // how many of the pages HELP01.. take the place of the help pages of Doom (0, 1 or 2);
    // the extended help screens start after them
    helppages: integer;
    // key bindings of the game, shown in a page of their own after the pages of the engine
    numbindings: integer;
    bindings: array[0..MAXMENUEXTRABINDINGS - 1] of bindinginfo_t;
  end;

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
      // current menudef
      currentMenu: Pmenu_t;
      EpiCustom: boolean;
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
    ///   Menu input handler: offers the event to the menu (keys, mouse and joystick), opens or closes it on the escape
    ///   and function keys and answers pending confirmation messages; returns True when the event was consumed.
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
    /// <summary>Per-tic menu update: animates the skull cursor by toggling its frame every 8 tics.</summary>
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
    ///   Draws the menu on screen: the pending confirmation message when there is one, otherwise the title of the
    ///   current menu, its items, and the skull cursor at the selected item.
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
    ///   Initialises the menu system at startup: selects the main menu, resets the cursor and message state and adapts
    ///   the main and episode menus to the game mode (shareware, registered, commercial).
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
    ///   Opens the main menu (ignored when it is already open) and requests a screenshot of the underlying screen for
    ///   the shaded background.
    /// </summary>
    class procedure M_StartControlPanel; static;

    //==============================================================================
    //
    // M_ShutDownMenus
    //
    //==============================================================================
    /// <summary>Releases the threads and screens allocated by the menus at shutdown.</summary>
    class procedure M_ShutDownMenus; static;

    //==============================================================================
    //
    // M_InitMenus
    //
    //==============================================================================
    /// <summary>
    ///   Creates the background shading thread and loads the gamma message texts; called once before the menus are
    ///   used.
    /// </summary>
    class procedure M_InitMenus; static;

    //==============================================================================
    //
    // M_SetKeyboardMode
    //
    //==============================================================================
    /// <summary>
    ///   Applies one of the predefined key layouts (0 = arrow keys, otherwise the alternative layout) to the movement,
    ///   strafe, look and weapon keys of the game session.
    /// </summary>
    class procedure M_SetKeyboardMode(const mode: integer); static;

    //==============================================================================
    //
    // M_SetupNextMenu
    //
    //==============================================================================
    /// <summary>Makes the given menu current and moves the cursor to its last selected item.</summary>
    class procedure M_SetupNextMenu(menudef: Pmenu_t); static;

    //==============================================================================
    //
    // M_WriteText
    //
    //==============================================================================
    /// <summary>
    ///   Draws a string with the menu font at the given position, handling line breaks, and returns the position where
    ///   the next text would be written.
    /// </summary>
    class function M_WriteText(x, y: integer; const str: string): menupos_t; static;

    //==============================================================================
    //
    // M_StringWidth
    //
    //==============================================================================
    /// <summary>
    ///   Returns the width in pixels of a string drawn with the menu font (the widest line when it contains line
    ///   breaks).
    /// </summary>
    class function M_StringWidth(const str: string): integer; static;

    //==============================================================================
    //
    // M_StringHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the height in pixels of a string drawn with the menu font, counting one more line for every line
    ///   break.
    /// </summary>
    class function M_StringHeight(const str: string): integer; static;

    //==============================================================================
    //
    // M_ClearEpisodes
    //
    //==============================================================================
    /// <summary>
    ///   Empties the episode menu so the episodes can be rebuilt (by M_AddEpisode, e.g. from MAPINFO) and points the
    ///   new-game menu back to the main menu.
    /// </summary>
    class procedure M_ClearEpisodes; static;

    //==============================================================================
    //
    // M_AddEpisode
    //
    //==============================================================================
    /// <summary>
    ///   Adds a custom episode to the episode menu (up to 8): stores its first map, title graphic, text and shortcut
    ///   key, and recentres the menu vertically.
    /// </summary>
    class procedure M_AddEpisode(const map: string; const gfx: string; const txt: string; const alpha: char); static;

    //==============================================================================
    //
    // M_ConfigureDisplayModes
    //
    // The catalog of the screen modes that the menu of the video mode lists, given by the
    // composition root; without it the menu stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the catalog of the video modes shown by the display options; called by the composition root.
    /// </summary>
    class procedure M_ConfigureDisplayModes(const ACatalog: IDisplayModeCatalog); static;

    //==============================================================================
    //
    // M_ConfigureScreenshot
    // The screenshots, given by the composition root
    //
    //==============================================================================
    /// <summary>Injects the screenshot service used for the menu background; called by the composition root.</summary>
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
    // M_WriteWhiteText
    //
    //==============================================================================
    /// <summary>
    ///   Draws a string with the menu font like M_WriteText but using the white translation table (lump TRN_MENU).
    /// </summary>
    class function M_WriteWhiteText(x, y: integer; const str: string): menupos_t; static;

    //==============================================================================
    //
    // M_ConfigureExtension
    //
    // The look and the extra items of the menus of a game that is not Doom, given by the
    // composition root before M_Init. Never called for Doom: every menu is drawn as before.
    //
    //==============================================================================
    /// <summary>
    ///   Sets the extension of the menus (look and extra items) for the games other than Doom; called by the
    ///   composition root before M_Init.
    /// </summary>
    class procedure M_ConfigureExtension(const extension: menuextension_t); static;

    //==============================================================================
    //
    // M_ItemOn
    //
    // The item of the current menu under the cursor
    //
    //==============================================================================
    /// <summary>Returns the index of the item of the current menu under the cursor.</summary>
    class function M_ItemOn: integer; static;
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
      menubackgroundflat: string = 'FLOOR4_6';
  end;

implementation

uses
  DelphiDoom.Input.KeyNames,
  d_check,
  doomstat,
  doomdef,
  am_map,
  c_cmds,
  dstrings,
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
  gl_tex,
{$ELSE}
  i_video,
  r_batchcolumn,
  r_scale,
  r_slopes, // JVAL: Slopes
{$ENDIF}
  p_setup,
  p_mobj_h,
  p_local,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_user,
  DelphiDoom.Engine.World.PlayerExtras,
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
  w_wad,
  z_zone;

{$IFDEF OPENGL}
const
  NUMFOGDENSITIES = 20;
{$ENDIF}

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMenuLocalRoutines = class sealed
  public
    class var
      // given by the composition root
      m_screenshot_ref: IEngineScreenshot;
      // given by the composition root (M_ConfigureRendererMenu)
      m_renderermenu_ref: IEngineRendererMenu;
      // given by the composition root (M_ConfigureDisplayModes)
      menu_displaymodes: IDisplayModeCatalog;
      // ...and here is the message string!
      messageString: string;
      gammamsg: array[0..GAMMASIZE - 1] of string;
      // old save description before edit
      saveOldString: string;
      savegamestrings: menustrings_t;
      endstring: string;
      // graphic name of skulls
      // warning: initializer-string for array of chars is too long
      skullName: array[0..1] of string;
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
      itemOn: smallint;             // menu item skull is on
      skullAnimCounter: smallint;   // skull animation counter
      whichSkull: smallint;         // which skull to draw
      // The look of the menus of a game that is not Doom (all nil for Doom)
      menuext: menuextension_t;
      extrahelpscreens: TDNumberList;
      bindkeyEnter: boolean;
      bindkeySlot: integer;
      saveOldkey: integer;
      mdisplaymode_idx: integer;
      aspectratioidx: integer;
      epi: integer;
      joywait: integer;
      mousewait: integer;
      mmousex: integer;
      mmousey: integer;
      mlastx: integer;
      mlasty: integer;
      m_altdown: boolean;
      threadmenushader: TDThread;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      // JVAL 20200122 - Extended help screens
      extrahelpscreens_idx: integer = -1;
      // JVAL: 20200303 - Draw Game Screenshot in Load/Save screens
      sspatch: integer = -2;
      // This is for customized episode menus
      EpiMenuMap: array[0..7] of Integer = (1, 1, 1, 1, -1, -1, -1, -1);
      EpiMenuEpi: array[0..7] of Integer = (1, 2, 3, 4, -1, -1, -1, -1);
      lumpepi: integer = -2;
      msgNames: array[0..1] of string = ('M_MSGOFF', 'M_MSGON');
      colordepths: array[boolean] of string = ('8bit', '32bit');
{$IFNDEF OPENGL}
      lightmapcolorintensityidx: integer = DEFLMCOLORSENSITIVITY div 8;
{$ENDIF}
{$IFDEF OPENGL}
      fogdensities: array[0..NUMFOGDENSITIES - 1] of Integer = (
        25, 50, 75, 100, 125, 150, 175, 200, 225, 250, 275, 300, 325, 350, 375, 400, 425, 450, 475, 500
      );
{$ENDIF}
  public
    class function M_Screenshot: IEngineScreenshot; static;
    class function M_RendererMenu: IEngineRendererMenu; static;
    class function M_DisplayModes: IDisplayModeCatalog; static;
    class function M_ExtPatch(const x, y: integer; const name: string): boolean; static;
    class procedure M_DrawMenuPatch(const x, y: integer; const name: string); static;
    class procedure M_DrawThermo(x, y, thermWidth, thermDot: integer; numdots: integer = -1); static;
    class procedure M_StartMessage(const str: string; routine: PmessageRoutine; const input: boolean); static;
    class procedure M_ClearMenus; static;
    class function M_KeyToString(const k: integer): string; static;
    class function M_NumBindings: integer; static;
    class function M_BindingInfo(const slot: integer): Pbindinginfo_t; static;
    class function M_SetKeyBinding(const slot: integer; key: integer): boolean; static;
    class procedure M_DrawBindings(const m: menu_t; const start, stop: integer); static;
    class procedure M_DrawBindings1; static;
    class procedure M_DrawBindings2; static;
    class procedure M_DrawBindings3; static;
    class procedure M_DrawBindings4; static;
    class procedure M_KeyBindingSelect1(choice: integer); static;
    class procedure M_KeyBindingSelect2(choice: integer); static;
    class procedure M_KeyBindingSelect3(choice: integer); static;
    class procedure M_KeyBindingSelect4(choice: integer); static;
    class procedure M_DrawBindings5; static;
    class procedure M_KeyBindingSelect5(choice: integer); static;
    class procedure M_ReadSaveStrings; static;
    class procedure M_DrawSaveLoadBorder(x, y: integer); static;
    class function ss_patch: integer; static;
    class procedure M_DrawSaveLoadScreenShot(const screenshot: Pmenuscreenbuffer_t; const mnpos: integer); static;
    class function M_ExtLoadSave(const saving: boolean): boolean; static;
    class procedure M_DrawLoad; static;
    class procedure M_LoadSelect(choice: integer); static;
    class procedure M_LoadGame(choice: integer); static;
    class procedure M_DrawSave; static;
    class procedure M_DoSave(slot: integer); static;
    class procedure M_SaveSelect(choice: integer); static;
    class procedure M_SaveGame(choice: integer); static;
    class procedure M_StartSound(origin: pointer; sfx_id: integer); static;
    class procedure M_SwtchnSound; static;
    class procedure M_SwtchxSound; static;
    class procedure M_QuickSaveResponse(ch: integer); static;
    class procedure M_QuickSave; static;
    class procedure M_QuickLoadResponse(ch: integer); static;
    class procedure M_QuickLoad; static;
    class procedure M_DrawReadThis1; static;
    class procedure M_DrawReadThis2; static;
    class procedure M_DrawReadThisExt; static;
    class procedure M_DrawSoundVol; static;
    class procedure M_ChangeDogs(choice: integer); static;
    class procedure M_DrawCompatibility; static;
    class function M_GetKeyboardMode: integer; static;
    class procedure M_KeyboardModeArrows(choice: integer); static;
    class procedure M_KeyboardModeWASD(choice: integer); static;
    class procedure M_KeyboardModeESDF(choice: integer); static;
    class procedure M_SwitchKeyboardMode(choice: integer); static;
    class procedure M_CmdKeyboardMode(const parm1, parm2: string); static;
    class procedure M_DrawControls; static;
    class procedure M_DrawSound; static;
    class procedure M_DrawSystem; static;
    class procedure M_OptionsSound(choice: integer); static;
    class procedure M_SoundVolume(choice: integer); static;
    class procedure M_OptionsConrols(choice: integer); static;
    class procedure M_OptionsSensitivity(choice: integer); static;
    class procedure M_YMouseAxis(choice: integer); static;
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
    class procedure M_DrawMainMenu; static;
    class procedure M_DrawNewGame; static;
    class procedure M_NewGame(choice: integer); static;
    class procedure M_DrawEpisode; static;
    class procedure M_VerifyNightmare(ch: integer); static;
    class procedure M_ChooseSkill(choice: integer); static;
    class procedure M_Episode(choice: integer); static;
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
    class procedure M_ChangeMessages(choice: integer); static;
    class procedure M_EndGameResponse(ch: integer); static;
    class procedure M_CmdEndGame; static;
    class procedure M_EndGame(choice: integer); static;
    class procedure M_ReadThis(choice: integer); static;
    class procedure M_ReadThis2(choice: integer); static;
    class procedure M_FinishReadThis(choice: integer); static;
    class procedure M_FinishReadExtThis(choice: integer); static;
    class procedure M_CmdQuit; static;
    class procedure M_QuitResponse(ch: integer); static;
    class function M_SelectEndMessage: string; static;
    class procedure M_QuitDOOM(choice: integer); static;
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
    class procedure M_SizeDisplay(choice: integer); static;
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
  if TMenuLocalRoutines.m_screenshot_ref = nil then
    I_Error('M_ConfigureScreenshot() was not called: the screenshots are missing');
  result := TMenuLocalRoutines.m_screenshot_ref;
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
  if not Assigned(TMenuLocalRoutines.m_renderermenu_ref) then
    I_Error('M_ConfigureRendererMenu() was not called: the options of the renderer are missing');
  Result := TMenuLocalRoutines.m_renderermenu_ref;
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
  if TMenuLocalRoutines.menu_displaymodes = nil then
    I_Error('M_ConfigureDisplayModes() was not called: the display modes are missing');
  result := TMenuLocalRoutines.menu_displaymodes;
end;

const
  SKULLXOFF = -32;
  SKULLYOFF = -5;
  ARROWXOFF = -8;
  LINEHEIGHT = 16;
  LINEHEIGHT2 = 8;

//==============================================================================
//
// M_ConfigureExtension
//
//==============================================================================
class procedure TMenuRoutines.M_ConfigureExtension(const extension: menuextension_t);
begin
  TMenuLocalRoutines.menuext := extension;
end;

//==============================================================================
//
// M_ItemOn
//
//==============================================================================
class function TMenuRoutines.M_ItemOn: integer;
begin
  result := TMenuLocalRoutines.itemOn;
end;

//==============================================================================
//
// M_ExtPatch
//
// True when the extension has drawn something in place of the patch
//
//==============================================================================
class function TMenuLocalRoutines.M_ExtPatch(const x, y: integer; const name: string): boolean;
begin
  result := Assigned(TMenuLocalRoutines.menuext.patch) and TMenuLocalRoutines.menuext.patch(x, y, name);
end;

//==============================================================================
//
// M_DrawMenuPatch
//
// A patch of a menu (a title, a state), or what the extension draws in its place
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawMenuPatch(const x, y: integer; const name: string);
begin
  if not M_ExtPatch(x, y, name) then
    TVideoRoutines.V_DrawPatch(x, y, SCN_TMP, name, false);
end;

//==============================================================================
// M_DrawThermo
//
//      Menu Functions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawThermo(x, y, thermWidth, thermDot: integer; numdots: integer = -1);
var
  xx: integer;
  i: integer;
  tmpdot: integer;
begin
  if Assigned(TMenuLocalRoutines.menuext.thermo) then
    if TMenuLocalRoutines.menuext.thermo(x, y, thermWidth, thermDot, numdots) then
      exit;

  xx := x;
  TVideoRoutines.V_DrawPatch(xx, y, SCN_TMP, 'M_THERML', false);
  xx := xx + 8;
  for i := 0 to thermWidth - 1 do
  begin
    TVideoRoutines.V_DrawPatch(xx, y, SCN_TMP, 'M_THERMM', false);
    xx := xx + 8;
  end;
  TVideoRoutines.V_DrawPatch(xx, y, SCN_TMP, 'M_THERMR', false);

  if numdots < 0 then
    numdots := thermWidth;

  tmpdot := thermDot;
  if tmpdot < 0 then
    tmpdot := 0
  else if tmpdot >= numdots then
    tmpdot := numdots - 1;
  TVideoRoutines.V_DrawPatch((x + 8) + (tmpdot * 8 * thermWidth) div numdots, y, SCN_TMP,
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
  TMenuLocalRoutines.messageString := str;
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
class function TMenuRoutines.M_StringHeight(const str: string): integer;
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
class function TMenuRoutines.M_WriteText(x, y: integer; const str: string): menupos_t;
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
      cy := cy + 12;
      continue;
    end;

    c := Ord(TDelphiRoutines.toupper(Chr(c))) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
    begin
      cx := cx + 4;
      continue;
    end;

    w := THudRoutines.hu_font[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatch(cx, cy, SCN_TMP, THudRoutines.hu_font[c], false);
    cx := cx + w;
  end;

  result.x := cx;
  result.y := cy;
end;

//==============================================================================
//
// M_WriteWhiteText
//
//==============================================================================
class function TMenuRoutines.M_WriteWhiteText(x, y: integer; const str: string): menupos_t;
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
      cy := cy + 12;
      continue;
    end;

    c := Ord(TDelphiRoutines.toupper(Chr(c))) - Ord(HU_FONTSTART);
    if (c < 0) or (c >= HU_FONTSIZE) then
    begin
      cx := cx + 4;
      continue;
    end;

    w := THudRoutines.hu_font[c].width;
    if (cx + w) > 320 then
      break;
    TVideoRoutines.V_DrawPatch(cx, cy, SCN_TMP, THudRoutines.hu_font[c], false);
    cx := cx + w;
  end;
  TZoneRoutines.Z_ChangeTag(TVideoRoutines.v_translation, PU_CACHE);
  TVideoRoutines.v_translation := oldtranslation;

  result.x := cx;
  result.y := cy;
end;

//==============================================================================
//
// M_ClearMenus
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ClearMenus;
begin
  TMenuRoutines.menuactive := false;
end;

//==============================================================================
//
// M_SetupNextMenu
//
//==============================================================================
class procedure TMenuRoutines.M_SetupNextMenu(menudef: Pmenu_t);
begin
  TMenuRoutines.currentMenu := menudef;
  TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
end;

//
// MENU DEFINITIONS
//
type
//
// DOOM MENU
//
  main_e = (
    mm_newgame,
    mm_options,
    mm_loadgame,
    mm_savegame,
    mm_readthis,
    mm_quitdoom,
    main_end
  );

type
//
// EPISODE SELECT
//
  episodes_e = (
    ep1,
    ep2,
    ep3,
    ep4,
    ep_end
  );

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
    od_showdemoplaybackprogress,
    od_showobituaries,
    od_confcoloredblood,
    optdispappearance_end
  );

// DISPLAY AUTOMAP MENU
type
  optionsdisplayautomap_e = (
    od_allowautomapoverlay,
    od_allowautomaprotate,
    od_texturedautomap,
    od_automapgrid,
    od_automapstats,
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
    od_usetransparentsprites,
{$IFNDEF OPENGL}
    od_diher8bittransparency,
{$ENDIF}
{$IFNDEF OPENGL}
    od_usefake3d,
{$ENDIF}
    od_fixstallhack,
    od_hidedoublicatedbarrels,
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
    oda_statusbaraspect,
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
    od_uselightboost,
    od_uselightboostgodmode,
    od_forcecolormaps,
    od_32bittexturepaletteeffects,
    od_use32bitfuzzeffect,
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
// Read This! MENU 1 & 2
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

//  https://www.doomworld.com/forum/topic/111465-boom-extended-help-screens-an-undocumented-feature/
// JVAL 20200122 - Extended help screens
type
  read_ext = (
    rdthsemptyext,
    readext_end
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
    soundvol_end
  );

type
//
// COMPATIBILITY MENU
//
  compatibility_e = (
    cmp_allowplayerjumps,
    cmp_allowplayercrouch,
    cmp_allowplayerbreath,
    cmp_keepcheatsinplayerrebord,
    cmp_majorbossdeathendsdoom1level,
    cmp_spawnrandommonsters,
    cmp_allowterrainsplashes,
    cmp_continueafterplayerdeath,
    cmp_dogs,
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
    cttl_mousemove,
    cttl_mousesensitivity,
    ctrl_usejoystic,
    ctrl_autorun,
    ctrl_keyboardmode,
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

    kb_weapon0,
    kb_weapon1,
    kb_weapon2,
    kb_weapon3,
    kb_weapon4,
    kb_weapon5,
    kb_weapon6,
    kb_weapon7,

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

type
  /// <summary>The tables of the menus, filled by M_Init (issue #279)</summary>
  TMenuData = class sealed
  public
    class var
      MainMenu: array[0..Ord(main_end) - 1] of menuitem_t;
      MainDef: menu_t;
      EpisodeMenu: array[0..7] of menuitem_t;
      EpiDef: menu_t;
      NewGameMenu: array[0..Ord(newg_end) - 1] of menuitem_t;
      NewDef: menu_t;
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
      KeyBindingsMenu2: array[0..Ord(kb_weapon0) - Ord(kb_lookup) - 1] of menuitem_t;
      KeyBindingsDef2: menu_t;
      KeyBindingsMenu3: array[0..Ord(kb_am_gobigkey) - Ord(kb_weapon0) - 1] of menuitem_t;
      KeyBindingsDef3: menu_t;
      KeyBindingsMenu4: array[0..Ord(kb_end) - Ord(kb_am_gobigkey) - 1] of menuitem_t;
      KeyBindingsDef4: menu_t;
      // the key bindings of the game (menuext.bindings): a page only when there are some
      KeyBindingsMenu5: array[0..MAXMENUEXTRABINDINGS - 1] of menuitem_t;
      KeyBindingsDef5: menu_t;
      SystemMenu: array[0..Ord(sys_end) - 1] of menuitem_t;
      SystemDef: menu_t;
      LoadMenu: array[0..Ord(load_end) - 1] of menuitem_t;
      LoadDef: menu_t;
      SaveMenu: array[0..Ord(load_end) - 1] of menuitem_t;
      SaveDef: menu_t;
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

    (text: 'Fists/Chainsaw'; pkey: @TGameSession.key_weapon0),
    (text: 'Pistol'; pkey: @TGameSession.key_weapon1),
    (text: 'Shotgun'; pkey: @TGameSession.key_weapon2),
    (text: 'Chaingun'; pkey: @TGameSession.key_weapon3),
    (text: 'Rocket launcher'; pkey: @TGameSession.key_weapon4),
    (text: 'Plasma gun'; pkey: @TGameSession.key_weapon5),
    (text: 'BFG 9000'; pkey: @TGameSession.key_weapon6),
    (text: 'Chainsaw'; pkey: @TGameSession.key_weapon7),

    (text: 'Automap max zoom'; pkey: @TAutomapRoutines.AM_GOBIGKEY),
    (text: 'Automap follow on/off'; pkey: @TAutomapRoutines.AM_FOLLOWKEY),
    (text: 'Automap grid on/off'; pkey: @TAutomapRoutines.AM_GRIDKEY),
    (text: 'Automap rotate on/off'; pkey: @TAutomapRoutines.AM_ROTATEKEY),
    (text: 'Automap texture on/off'; pkey: @TAutomapRoutines.AM_TEXTUREDAUTOMAP),
    (text: 'Automap add mark'; pkey: @TAutomapRoutines.AM_MARKKEY),
    (text: 'Automap clear mark'; pkey: @TAutomapRoutines.AM_CLEARMARKKEY)
  );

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
// M_NumBindings
//
// The key bindings of the engine and, after them, the ones of the game (none for Doom)
//
//==============================================================================
class function TMenuLocalRoutines.M_NumBindings: integer;
begin
  result := Ord(kb_end) + TMenuLocalRoutines.menuext.numbindings;
end;

//==============================================================================
//
// M_BindingInfo
//
//==============================================================================
class function TMenuLocalRoutines.M_BindingInfo(const slot: integer): Pbindinginfo_t;
begin
  if slot < Ord(kb_end) then
    result := @KeyBindingsInfo[slot]
  else
    result := @TMenuLocalRoutines.menuext.bindings[slot - Ord(kb_end)];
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
  if (slot < 0) or (slot >= M_NumBindings) then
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

  oldk := M_BindingInfo(slot).pkey^;
  for i := 0 to M_NumBindings - 1 do
    if i <> slot then
     if M_BindingInfo(i).pkey^ = key then
       M_BindingInfo(i).pkey^ := oldk;
  M_BindingInfo(slot).pkey^ := key;
end;

//==============================================================================
//
// M_DrawBindings
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings(const m: menu_t; const start, stop: integer);
var
  i: integer;
  len: integer;
  s, s2: string;
  drawkey: boolean;
begin
  M_DrawMenuPatch(81, 15, 'MENU_KEY');
  for i := 0 to stop - start - 1 do
  begin
    s := string(M_BindingInfo(start + i).text);
    if Assigned(TMenuLocalRoutines.menuext.bindingtext) then
    begin
      s2 := TMenuLocalRoutines.menuext.bindingtext(s);
      if s2 <> '' then
        s := s2;
    end;
    s := s + ': ';
    len := TMenuRoutines.M_StringWidth(s);
    TMenuRoutines.M_WriteText(m.x, m.y + m.itemheight * i, s);
    drawkey := true;
    if TMenuLocalRoutines.bindkeyEnter then
      if i = TMenuLocalRoutines.bindkeySlot - start then
        if (TGameSession.GameTic div 18) mod 2 <> 0 then
          drawkey := false;
    if drawkey then
      TMenuRoutines.M_WriteWhiteText(m.x + len, m.y + m.itemheight * i, M_KeyToString(M_BindingInfo(start + i).pkey^));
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
  M_DrawBindings(TMenuData.KeyBindingsDef2, Ord(kb_lookup), Ord(kb_weapon0));
end;

//==============================================================================
//
// M_DrawBindings3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings3;
begin
  case TGameStatState.customgame of
    cg_hacx:
      begin
        KeyBindingsInfo[Ord(kb_weapon0)].text := 'Kick/Hoig Reznator';
        KeyBindingsInfo[Ord(kb_weapon1)].text := 'Pistol';
        KeyBindingsInfo[Ord(kb_weapon2)].text := 'Tazer/Cryogun';
        KeyBindingsInfo[Ord(kb_weapon3)].text := 'Uzi';
        KeyBindingsInfo[Ord(kb_weapon4)].text := 'Photon ''zooka';
        KeyBindingsInfo[Ord(kb_weapon5)].text := 'Stick';
        KeyBindingsInfo[Ord(kb_weapon6)].text := 'Nuker';
        KeyBindingsInfo[Ord(kb_weapon7)].text := 'Hoig Reznator';
      end;
    cg_chex, cg_chex2:
      begin
        KeyBindingsInfo[Ord(kb_weapon0)].text := 'Bootspoon/Super Bootspork';
        KeyBindingsInfo[Ord(kb_weapon1)].text := 'Mini-zorcher';
        KeyBindingsInfo[Ord(kb_weapon2)].text := 'Large zorcher';
        KeyBindingsInfo[Ord(kb_weapon3)].text := 'Rapid zorcher';
        KeyBindingsInfo[Ord(kb_weapon4)].text := 'Zorch propulsor';
        KeyBindingsInfo[Ord(kb_weapon5)].text := 'Phasing zorcher';
        KeyBindingsInfo[Ord(kb_weapon6)].text := 'LAZ Device';
        KeyBindingsInfo[Ord(kb_weapon7)].text := 'Super Bootspork';
      end;
  else
    KeyBindingsInfo[Ord(kb_weapon0)].text := 'Fists/Chainsaw';
    KeyBindingsInfo[Ord(kb_weapon1)].text := 'Pistol';
    KeyBindingsInfo[Ord(kb_weapon2)].text := 'Shotgun';
    KeyBindingsInfo[Ord(kb_weapon3)].text := 'Chaingun';
    KeyBindingsInfo[Ord(kb_weapon4)].text := 'Rocket launcher';
    KeyBindingsInfo[Ord(kb_weapon5)].text := 'Plasma gun';
    KeyBindingsInfo[Ord(kb_weapon6)].text := 'BFG 9000';
    KeyBindingsInfo[Ord(kb_weapon7)].text := 'Chainsaw';
  end;

  M_DrawBindings(TMenuData.KeyBindingsDef3, Ord(kb_weapon0), Ord(kb_am_gobigkey));
end;

//==============================================================================
//
// M_DrawBindings4
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings4;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef4, Ord(kb_am_gobigkey), Ord(kb_end));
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

  TMenuLocalRoutines.bindkeySlot := Ord(kb_weapon0) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_weapon0) + choice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect4
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect4(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_am_gobigkey) + choice;

  TMenuLocalRoutines.saveOldkey := KeyBindingsInfo[Ord(kb_am_gobigkey) + choice].pkey^;
end;

//==============================================================================
//
// M_DrawBindings5
//
// The key bindings of the game (menuext.bindings)
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings5;
begin
  M_DrawBindings(TMenuData.KeyBindingsDef5, Ord(kb_end), M_NumBindings);
end;

//==============================================================================
//
// M_KeyBindingSelect5
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect5(choice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_end) + choice;

  TMenuLocalRoutines.saveOldkey := M_BindingInfo(TMenuLocalRoutines.bindkeySlot).pkey^;
end;

//==============================================================================
//
// M_ReadSaveStrings
//  read the strings from the savegame files
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadSaveStrings;
var
  handle: file;
  i: integer;
  name: string;
  adesc: AnsiString;
  numread: integer;
begin
  for i := 0 to Ord(load_end) - 1 do
  begin
    TDelphiRoutines.sprintf(name, TArgvRoutines.M_SaveFileName(TWadCheckRoutines.D_GetSavePath + TStringsState.SAVEGAMENAME) + '%d.dsg', [i]);

    if not TDelphiRoutines.fopen(handle, name, fOpenReadOnly) then
    begin
      TMenuLocalRoutines.savegamestrings[i] := '';
      TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[i], SizeOf(menuscreenbuffer_t));
      TMenuData.LoadMenu[i].status := 0;
      continue;
    end;
    // The description is stored as 8 bit text
    SetLength(adesc, SAVESTRINGSIZE);
    BlockRead(handle, (@adesc[1])^, SAVESTRINGSIZE);
    TMenuLocalRoutines.savegamestrings[i] := string(adesc);
    seek(handle, SAVESTRINGSIZE + SAVEVERSIONSIZE);
    BlockRead(handle, TMenuLocalRoutines.savegameshots[i], SizeOf(menuscreenbuffer_t), numread);
    if numread <> SizeOf(menuscreenbuffer_t) then
      TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[i], SizeOf(menuscreenbuffer_t));
    close(handle);
    TMenuData.LoadMenu[i].status := 1;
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
  if Assigned(TMenuLocalRoutines.menuext.saveloadborder) then
    if TMenuLocalRoutines.menuext.saveloadborder(x, y) then
      exit;

  TVideoRoutines.V_DrawPatch(x - 8, y + 7, SCN_TMP, 'M_LSLEFT', false);

  for i := 0 to 23 do
  begin
    TVideoRoutines.V_DrawPatch (x, y + 7, SCN_TMP, 'M_LSCNTR', false);
    x := x + 8;
  end;

  TVideoRoutines.V_DrawPatch(x, y + 7, SCN_TMP, 'M_LSRGHT', false);
end;

//
// M_DrawSaveLoadScreenShot
// JVAL: 20200303 - Draw Game Screenshot in Load/Save screens
//
//==============================================================================
//
// ss_patch
//
//==============================================================================
class function TMenuLocalRoutines.ss_patch: integer;
begin
  if TMenuLocalRoutines.sspatch <> -2 then
  begin
    result := TMenuLocalRoutines.sspatch;
    exit;
  end;

  if TGameStatState.customgame = cg_hacx then
    result := TWadRoutines.W_CheckNumForName('M_SSHOTH')
  else if TGameStatState.customgame in [cg_chex, cg_chex2] then
    result := TWadRoutines.W_CheckNumForName('M_SSHOTC')
  else
    result := TWadRoutines.W_CheckNumForName('M_SSHOT');
  TMenuLocalRoutines.sspatch := result;
end;

//==============================================================================
//
// M_DrawSaveLoadScreenShot
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSaveLoadScreenShot(const screenshot: Pmenuscreenbuffer_t; const mnpos: integer);
const
  SHOT_X = 320 - MN_SCREENSHOTWIDTH - 4;
  SHOT_Y = 34 - MN_SCREENSHOTHEIGHT div 2 - 4;
var
  i, x, y, spos: integer;
  b: byte;
  patchno: integer;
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

  patchno := ss_patch;
  if patchno >= 0 then
    TVideoRoutines.V_DrawPatch(SHOT_X - 8, SHOT_Y + mnpos * TMenuData.Loaddef.itemheight + TMenuData.Loaddef.itemheight div 2 - 3, SCN_TMP, patchno, false);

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
//
// M_ExtLoadSave
//
// True when the extension has drawn the whole screen of load or save
//
//==============================================================================
class function TMenuLocalRoutines.M_ExtLoadSave(const saving: boolean): boolean;
var
  info: menuloadsave_t;
begin
  result := false;
  if not Assigned(TMenuLocalRoutines.menuext.loadsave) then
    exit;

  info.saving := saving;
  info.entering := saving and (TMenuLocalRoutines.saveStringEnter <> 0);
  info.slot := TMenuLocalRoutines.saveSlot;
  info.itemon := TMenuLocalRoutines.itemOn;
  info.numslots := Ord(load_end);
  info.descriptions := @TMenuLocalRoutines.savegamestrings;
  if saving then
    info.screenshot := @TScreenshotMenuState.mn_screenshotbuffer
  else if (TMenuLocalRoutines.itemOn >= 0) and (TMenuLocalRoutines.itemOn < Ord(load_end)) then
    info.screenshot := @TMenuLocalRoutines.savegameshots[TMenuLocalRoutines.itemOn]
  else
    info.screenshot := nil;
  result := TMenuLocalRoutines.menuext.loadsave(info);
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
  if M_ExtLoadSave(false) then
    exit;

  M_DrawMenuPatch(72, TMenuData.LoadDef.y - 26, 'M_LOADG');
  for i := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * i);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * i, TMenuLocalRoutines.savegamestrings[i]);
    if TMenuLocalRoutines.itemon = i then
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
  TDelphiRoutines.sprintf(name, TArgvRoutines.M_SaveFileName(TWadCheckRoutines.D_GetSavePath + TStringsState.SAVEGAMENAME) + '%d.dsg', [choice]);
  TGameRoutines.G_LoadGame(name);
  M_ClearMenus;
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
    M_StartMessage(TDoomTexts.LOADNET + #13#10 + TDoomTexts.PRESSKEY, nil, false);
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
  if M_ExtLoadSave(true) then
    exit;

  M_DrawMenuPatch(72, TMenuData.LoadDef.y - 28, 'M_SAVEG');
  for i := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * i);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * i, TMenuLocalRoutines.savegamestrings[i]);
    if TMenuLocalRoutines.itemon = i then
      M_DrawSaveLoadScreenShot(@TScreenshotMenuState.mn_screenshotbuffer, i);
  end;

  if TMenuLocalRoutines.saveStringEnter <> 0 then
  begin
    i := TMenuRoutines.M_StringWidth(TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot]);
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
  TGameRoutines.G_SaveGame(slot, TMenuLocalRoutines.savegamestrings[slot]);
  M_ClearMenus;

  // PICK QUICKSAVE SLOT YET?
  if TMenuLocalRoutines.quickSaveSlot = -2 then
    TMenuLocalRoutines.quickSaveSlot := slot;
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
  TMenuLocalRoutines.saveOldString := TMenuLocalRoutines.savegamestrings[choice];
  // JVAL 21/4/2017
  if TMenuRoutines.keepsavegamename then
  begin
    s := '';
    for i := 1 to Length(TMenuLocalRoutines.savegamestrings[choice]) do
    begin
      c := TMenuLocalRoutines.savegamestrings[choice][i];
      if c in [#0, #13, #10, ' '] then
        Break
      else
        s := s + c;
    end;
    TMenuLocalRoutines.savegamestrings[choice] := s;
  end
  else if TMenuLocalRoutines.savegamestrings[choice] <> '' then
    TMenuLocalRoutines.savegamestrings[choice] := '';
  TMenuLocalRoutines.saveCharIndex := Length(TMenuLocalRoutines.savegamestrings[choice]);
end;

//==============================================================================
// M_SaveGame
//
// Selected from DOOM menu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SaveGame(choice: integer);
begin
  if not TGameSession.UserGame then
  begin
    M_StartMessage(TDoomTexts.SAVEDEAD + #13#10 + TDoomTexts.PRESSKEY, nil, false);
    exit;
  end;

  if TGameSession.GameState <> GS_LEVEL then
    exit;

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
// M_SwtchnSound
//
//      M_QuickSave
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwtchnSound;
begin
  M_StartSound(nil, Ord(sfx_swtchn));
end;

//==============================================================================
//
// M_SwtchxSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwtchxSound;
begin
  M_StartSound(nil, Ord(sfx_swtchx));
end;

//==============================================================================
//
// M_QuickSaveResponse
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickSaveResponse(ch: integer);
begin
  if ch = Ord('y') then
  begin
    M_DoSave(TMenuLocalRoutines.quickSaveSlot);
    M_SwtchxSound;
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

  TDelphiRoutines.sprintf(tempstring, TDoomTexts.QSPROMPT + #13#10 + TDoomTexts.PRESSYN, [TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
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
    M_SwtchxSound;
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
    M_StartMessage(TDoomTexts.QLOADNET + #13#10 + TDoomTexts.PRESSKEY, nil, false);
    exit;
  end;

  if TMenuLocalRoutines.quickSaveSlot < 0 then
  begin
    M_StartMessage(TDoomTexts.QSAVESPOT + #13#10 + TDoomTexts.PRESSKEY, nil, false);
    exit;
  end;

  TDelphiRoutines.sprintf(tempstring, TDoomTexts.QLPROMPT + #13#10 + TDoomTexts.PRESSYN, [TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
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
  if TMenuLocalRoutines.menuext.helppages >= 1 then
  begin
    TVideoRoutines.V_PageDrawer('HELP01');
    exit;
  end;
  case TGameStatState.gamemode of
    commercial:
      TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP);
    shareware,
    registered,
    retail:
      TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP1);
  end;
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
  if TMenuLocalRoutines.menuext.helppages >= 2 then
  begin
    TVideoRoutines.V_PageDrawer('HELP02');
    exit;
  end;
  case TGameStatState.gamemode of
    retail,
    commercial:
      // This hack keeps us from having to change menus.
      TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_CREDIT);
    shareware,
    registered:
      TVideoRoutines.V_PageDrawer(TVideoDataRoutines.pg_HELP2);
  end;
end;

//==============================================================================
//
// M_DrawReadThisExt
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawReadThisExt;
begin
  TMenuRoutines.inhelpscreens := true;
  TVideoRoutines.V_PageDrawer(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(TMenuLocalRoutines.extrahelpscreens.Numbers[TMenuLocalRoutines.extrahelpscreens_idx])));
end;

//==============================================================================
// M_DrawSoundVol
//
// Change Sfx & Music volumes
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSoundVol;
begin
  M_DrawMenuPatch(60, 38, 'M_SVOL');

  M_DrawThermo(
    TMenuData.SoundVolDef.x, TMenuData.SoundVolDef.y + TMenuData.SoundVolDef.itemheight * (Ord(sfx_vol) + 1), 16, TSoundRoutines.snd_SfxVolume);

  M_DrawThermo(
    TMenuData.SoundVolDef.x, TMenuData.SoundVolDef.y + TMenuData.SoundVolDef.itemheight * (Ord(music_vol) + 1), 16, TSoundRoutines.snd_MusicVolume);
end;

//==============================================================================
//
// M_ChangeDogs
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeDogs(choice: integer);
begin
  TGameSession.dogs := TDelphiRoutines.GetIntegerInRange(TGameSession.dogs, 0, MAXPLAYERS - 1);
  inc(TGameSession.dogs);
  if TGameSession.dogs >= MAXPLAYERS then
    TGameSession.dogs := 0;
end;

//==============================================================================
//
// M_DrawCompatibility
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawCompatibility;
var
  ppos: menupos_t;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_COM');

  TGameSession.dogs := TDelphiRoutines.GetIntegerInRange(TGameSession.dogs, 0, MAXPLAYERS - 1);
  ppos := TMenuRoutines.M_WriteText(TMenuData.CompatibilityDef.x, TMenuData.CompatibilityDef.y + TMenuData.CompatibilityDef.itemheight * Ord(cmp_dogs), 'Dogs (Marine Best Friend): ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa(TGameSession.dogs));
end;

const
  mkeyboardmodes: array[0..3] of string = ('ARROWS', 'WASD', 'ESDF', 'CUSTOM');
  mmouseyoptions: array[boolean] of string = ('FREE LOOK', 'PLAYER MOVE');

//==============================================================================
//
// M_SetKeyboardMode
//
//==============================================================================
class procedure TMenuRoutines.M_SetKeyboardMode(const mode: integer);
begin
  if mode = 0 then
  begin
    TGameSession.key_right := 174;
    TGameSession.key_left := 172;
    TGameSession.key_up := 173;
    TGameSession.key_down := 175;
    TGameSession.key_strafeleft := 44;
    TGameSession.key_straferight := 46;
    TGameSession.key_jump := 97;
    // JVAL: 20211101 - Crouch
    TGameSession.key_crouch := 122;
    TGameSession.key_fire := 157;
    TGameSession.key_use := 32;
    TGameSession.key_strafe := 184;
    TGameSession.key_speed := 182;
    TGameSession.key_lookup := 197;
    TGameSession.key_lookdown := 202;
    TGameSession.key_lookcenter := 199;
    TGameSession.key_lookright := 198;
    TGameSession.key_lookleft := 200;
    TGameSession.key_lookforward := 13;
    TGameSession.key_weapon0 := Ord('1');
    TGameSession.key_weapon1 := Ord('2');
    TGameSession.key_weapon2 := Ord('3');
    TGameSession.key_weapon3 := Ord('4');
    TGameSession.key_weapon4 := Ord('5');
    TGameSession.key_weapon5 := Ord('6');
    TGameSession.key_weapon6 := Ord('7');
    TGameSession.key_weapon7 := Ord('8');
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
    TGameSession.key_right := 174;
    TGameSession.key_left := 172;
    TGameSession.key_up := 119;
    TGameSession.key_down := 115;
    TGameSession.key_strafeleft := 97;
    TGameSession.key_straferight := 100;
    TGameSession.key_jump := 101;
    TGameSession.key_crouch := 113;  // JVAL: 20211101 - Crouch
    TGameSession.key_fire := 157;
    TGameSession.key_use := 32;
    TGameSession.key_strafe := 184;
    TGameSession.key_speed := 182;
    TGameSession.key_lookup := 197;
    TGameSession.key_lookdown := 202;
    TGameSession.key_lookcenter := 199;
    TGameSession.key_lookright := 198;
    TGameSession.key_lookleft := 200;
    TGameSession.key_lookforward := 13;
    TGameSession.key_weapon0 := Ord('1');
    TGameSession.key_weapon1 := Ord('2');
    TGameSession.key_weapon2 := Ord('3');
    TGameSession.key_weapon3 := Ord('4');
    TGameSession.key_weapon4 := Ord('5');
    TGameSession.key_weapon5 := Ord('6');
    TGameSession.key_weapon6 := Ord('7');
    TGameSession.key_weapon7 := Ord('8');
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
    TGameSession.key_right := 174;
    TGameSession.key_left := 172;
    TGameSession.key_up := 101;
    TGameSession.key_down := 100;
    TGameSession.key_strafeleft := 115;
    TGameSession.key_straferight := 102;
    TGameSession.key_jump := 97;
    TGameSession.key_crouch := 122;  // JVAL: 20211101 - Crouch
    TGameSession.key_fire := 157;
    TGameSession.key_use := 32;
    TGameSession.key_strafe := 184;
    TGameSession.key_speed := 182;
    TGameSession.key_lookup := 197;
    TGameSession.key_lookdown := 202;
    TGameSession.key_lookcenter := 199;
    TGameSession.key_lookright := 198;
    TGameSession.key_lookleft := 200;
    TGameSession.key_lookforward := 13;
    TGameSession.key_weapon0 := Ord('1');
    TGameSession.key_weapon1 := Ord('2');
    TGameSession.key_weapon2 := Ord('3');
    TGameSession.key_weapon3 := Ord('4');
    TGameSession.key_weapon4 := Ord('5');
    TGameSession.key_weapon5 := Ord('6');
    TGameSession.key_weapon6 := Ord('7');
    TGameSession.key_weapon7 := Ord('8');
    TAutomapRoutines.AM_GOBIGKEY := Ord('o');
    TAutomapRoutines.AM_FOLLOWKEY := Ord('l');
    TAutomapRoutines.AM_GRIDKEY := Ord('g');
    TAutomapRoutines.AM_ROTATEKEY := Ord('r');
    TAutomapRoutines.AM_TEXTUREDAUTOMAP := Ord('t');
    TAutomapRoutines.AM_MARKKEY := Ord('m');
    TAutomapRoutines.AM_CLEARMARKKEY := Ord('c');
  end;

  if Assigned(TMenuLocalRoutines.menuext.keyboardmode) then
    TMenuLocalRoutines.menuext.keyboardmode(mode);
end;

//==============================================================================
//
// M_GetKeyboardMode
//
//==============================================================================
class function TMenuLocalRoutines.M_GetKeyboardMode: integer;
begin
  if (TGameSession.key_right = 174) and
     (TGameSession.key_left = 172) and
     (TGameSession.key_up = 173) and
     (TGameSession.key_down = 175) and
     (TGameSession.key_strafeleft = 44) and
     (TGameSession.key_straferight = 46) and
     (TGameSession.key_jump = 97) and
     (TGameSession.key_crouch = 122) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = 157) and
     (TGameSession.key_use = 32) and
     (TGameSession.key_strafe = 184) and
     (TGameSession.key_speed = 182) and
     (TGameSession.key_lookup = 197) and
     (TGameSession.key_lookdown = 202) and
     (TGameSession.key_lookcenter = 199) and
     (TGameSession.key_lookright = 198) and
     (TGameSession.key_lookleft = 200) and
     (TGameSession.key_lookforward = 13) and
     (TGameSession.key_weapon0 = Ord('1')) and
     (TGameSession.key_weapon1 = Ord('2')) and
     (TGameSession.key_weapon2 = Ord('3')) and
     (TGameSession.key_weapon3 = Ord('4')) and
     (TGameSession.key_weapon4 = Ord('5')) and
     (TGameSession.key_weapon5 = Ord('6')) and
     (TGameSession.key_weapon6 = Ord('7')) and
     (TGameSession.key_weapon7 = Ord('8')) and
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

  if (TGameSession.key_right = 174) and
     (TGameSession.key_left = 172) and
     (TGameSession.key_up = 119) and
     (TGameSession.key_down = 115) and
     (TGameSession.key_strafeleft = 97) and
     (TGameSession.key_straferight = 100) and
     (TGameSession.key_jump = 101) and
     (TGameSession.key_crouch = 113) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = 157) and
     (TGameSession.key_use = 32) and
     (TGameSession.key_strafe = 184) and
     (TGameSession.key_speed = 182) and
     (TGameSession.key_lookup = 197) and
     (TGameSession.key_lookdown = 202) and
     (TGameSession.key_lookcenter = 199) and
     (TGameSession.key_lookright = 198) and
     (TGameSession.key_lookleft = 200) and
     (TGameSession.key_lookforward = 13) and
     (TGameSession.key_weapon0 = Ord('1')) and
     (TGameSession.key_weapon1 = Ord('2')) and
     (TGameSession.key_weapon2 = Ord('3')) and
     (TGameSession.key_weapon3 = Ord('4')) and
     (TGameSession.key_weapon4 = Ord('5')) and
     (TGameSession.key_weapon5 = Ord('6')) and
     (TGameSession.key_weapon6 = Ord('7')) and
     (TGameSession.key_weapon7 = Ord('8')) and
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

  if (TGameSession.key_right = 174) and
     (TGameSession.key_left = 172) and
     (TGameSession.key_up = 101) and
     (TGameSession.key_down = 100) and
     (TGameSession.key_strafeleft = 115) and
     (TGameSession.key_straferight = 102) and
     (TGameSession.key_jump = 97) and
     (TGameSession.key_crouch = 122) and // JVAL: 20211101 - Crouch
     (TGameSession.key_fire = 157) and
     (TGameSession.key_use = 32) and
     (TGameSession.key_strafe = 184) and
     (TGameSession.key_speed = 182) and
     (TGameSession.key_lookup = 197) and
     (TGameSession.key_lookdown = 202) and
     (TGameSession.key_lookcenter = 199) and
     (TGameSession.key_lookright = 198) and
     (TGameSession.key_lookleft = 200) and
     (TGameSession.key_lookforward = 13) and
     (TGameSession.key_weapon0 = Ord('1')) and
     (TGameSession.key_weapon1 = Ord('2')) and
     (TGameSession.key_weapon2 = Ord('3')) and
     (TGameSession.key_weapon3 = Ord('4')) and
     (TGameSession.key_weapon4 = Ord('5')) and
     (TGameSession.key_weapon5 = Ord('6')) and
     (TGameSession.key_weapon6 = Ord('7')) and
     (TGameSession.key_weapon7 = Ord('8')) and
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
// M_KeyboardModeArrows
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardModeArrows(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(0);
end;

//==============================================================================
//
// M_KeyboardModeWASD
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardModeWASD(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(1);
end;

//==============================================================================
//
// M_KeyboardModeESDF
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardModeESDF(choice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(2);
end;

//==============================================================================
//
// M_SwitchKeyboardMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchKeyboardMode(choice: integer);
var
  old: integer;
begin
  old := M_GetKeyboardMode;
  case old of
    0: M_KeyboardModeWASD(choice);
    1: M_KeyboardModeESDF(choice);
  else
    M_KeyboardModeArrows(choice);
  end;
end;

//==============================================================================
//
// M_CmdKeyboardMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdKeyboardMode(const parm1, parm2: string);
var
  wrongparms: boolean;
  sparm1: string;
begin
  wrongparms := false;

  if (parm1 = '') or (parm2 <> '') then
    wrongparms := true;

  sparm1 := TDelphiRoutines.strupper(parm1);

  if (parm1 <> '0') and (parm1 <> '1') and (parm1 <> '2') and
     (sparm1 <> 'ARROWS') and (sparm1 <> 'WASD') and (sparm1 <> 'ESDF') then
    wrongparms := true;

  if wrongparms then
  begin
    TDelphiRoutines.printf('Specify the keyboard mode:'#13#10);
    TDelphiRoutines.printf('  0: Arrows'#13#10);
    TDelphiRoutines.printf('  1: WASD'#13#10);
    TDelphiRoutines.printf('  2: ESDF'#13#10);
    exit;
  end;

  if (parm1 = '0') or (sparm1 = 'ARROWS') then
    TMenuRoutines.M_SetKeyboardMode(0)
  else if (parm1 = '1') or (sparm1 = 'WASD') then
    TMenuRoutines.M_SetKeyboardMode(1)
  else
    TMenuRoutines.M_SetKeyboardMode(2);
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
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_CON');

  ppos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(cttl_mousemove), 'Y mouse axis: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, mmouseyoptions[TGameDefState.mousemove]);

  TGameSession.autorunmode := TDelphiRoutines.GetIntegerInRange(TGameSession.autorunmode, 0, 2);
  ppos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_autorun), 'Always run: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, mautorunstrings[TGameSession.autorunmode]);

  ppos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_keyboardmode), 'Keyboard preset: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, mkeyboardmodes[M_GetKeyboardMode]);
end;

//==============================================================================
//
// M_DrawSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSound;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_SOU');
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
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_SYS');

  M_Screenshot.FixFormat;
  ppos := TMenuRoutines.M_WriteText(TMenuData.SystemDef.x, TMenuData.SystemDef.y + TMenuData.SystemDef.itemheight * Ord(sys_screenshottype), 'Screenshot format: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TMiscState.screenshotformat);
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
// M_YMouseAxis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_YMouseAxis(choice: integer);
begin
  TGameDefState.mousemove := not TGameDefState.mousemove;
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
  TMenuLocalRoutines.itemOn := 0;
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
// M_DrawMainMenu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawMainMenu;
begin
  M_DrawMenuPatch(94, 2, 'M_DOOM');
end;

//==============================================================================
// M_DrawNewGame
//
// M_NewGame
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawNewGame;
begin
  M_DrawMenuPatch(96, 14, 'M_NEWG');
  M_DrawMenuPatch(54, 38, 'M_SKILL');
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
    M_StartMessage(TDoomTexts.SNEWGAME + #13#10 + TDoomTexts.PRESSKEY, nil, false);
    exit;
  end;

  if ((TGameStatState.gamemode = commercial) and not TMenuRoutines.EpiCustom) or (TMenuData.EpiDef.numitems = 0) then
  begin
    if TGameDefState.oldsharewareversion then
    begin
      TMenuData.NewDef.numitems := Ord(newg_nightmare); // No nightmare in old shareware
      if TMenuData.NewDef.lastOn = Ord(newg_nightmare) then
        dec(TMenuData.NewDef.lastOn);
    end;
    TMenuRoutines.M_SetupNextMenu(@TMenuData.NewDef);
  end
  else
  begin
      // JVAL: Chex Support
    if TGameStatState.customgame in [cg_chex, cg_chex2] then
      TMenuRoutines.M_SetupNextMenu(@TMenuData.NewDef)
    else
      TMenuRoutines.M_SetupNextMenu(@TMenuData.EpiDef);
  end;
end;

// This is for customized episode menus (TMenuLocalRoutines.EpiMenuMap, EpiMenuEpi)

//==============================================================================
//
// M_ClearEpisodes
//
//==============================================================================
class procedure TMenuRoutines.M_ClearEpisodes;
begin
  TMenuData.EpiDef.numitems := 0;
  TMenuData.NewDef.prevMenu := @TMenuData.MainDef;
end;

//==============================================================================
//
// M_AddEpisode
//
//==============================================================================
class procedure TMenuRoutines.M_AddEpisode(const map: string; const gfx: string; const txt: string; const alpha: char);
var
  episd, mapnum: integer;
begin
  if not TMenuRoutines.EpiCustom then
  begin
    TMenuRoutines.EpiCustom := true;
    TMenuData.NewDef.prevMenu := @TMenuData.EpiDef;

    if TGameStatState.gamemode = commercial then
      TMenuData.EpiDef.numitems := 0;
  end;

  if TMenuData.EpiDef.numitems >= 8 then
    exit;
  TGameRoutines.G_ValidateMapName(map, @episd, @mapnum);
  TMenuLocalRoutines.EpiMenuEpi[TMenuData.EpiDef.numitems] := episd;
  TMenuLocalRoutines.EpiMenuMap[TMenuData.EpiDef.numitems] := mapnum;
  if gfx = '' then
    TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].name := '-'
  else
    TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].name := gfx;
  TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].alttext := ShortString(txt);
  TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].alphaKey := alpha;
  inc(TMenuData.EpiDef.numitems);

  if TMenuData.EpiDef.numitems <= 4 then
    TMenuData.EpiDef.y := 63
  else
    TMenuData.EpiDef.y := 63 - (TMenuData.EpiDef.numitems - 5) * (LINEHEIGHT div 2);
end;

//
//      M_Episode
//
//==============================================================================
//
// M_DrawEpisode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawEpisode;
begin
  if M_ExtPatch(54, 38, 'M_EPISOD') then
    exit;

  if TMenuLocalRoutines.lumpepi = -2 then
    TMenuLocalRoutines.lumpepi := TWadRoutines.W_CheckNumForName('M_EPISOD');
  if TMenuLocalRoutines.lumpepi >= 0 then
    TVideoRoutines.V_DrawPatch(54, 38, SCN_TMP, TMenuLocalRoutines.lumpepi, false)
  else
    TMenuRoutines.M_WriteText(54, 38, 'Which Episode?');
end;

//==============================================================================
//
// M_VerifyNightmare
//
//==============================================================================
class procedure TMenuLocalRoutines.M_VerifyNightmare(ch: integer);
begin
  if ch <> Ord('y') then
    exit;

  TMainRoutines.defaultskill := Ord(sk_nightmare);

  TGameRoutines.G_DeferedInitNew(sk_nightmare, TMenuLocalRoutines.epi + 1, 1); // JVAL nightmare become sk_nightmare
  M_ClearMenus;
end;

//==============================================================================
//
// M_ChooseSkill
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChooseSkill(choice: integer);
begin
  if choice = Ord(newg_nightmare) then
  begin
    M_StartMessage(TDoomTexts.SNIGHTMARE + #13#10 + TDoomTexts.PRESSYN, @M_VerifyNightmare, true);
    exit;
  end;

  TMainRoutines.defaultskill := choice;

  if not TMenuRoutines.EpiCustom then
    TGameRoutines.G_DeferedInitNew(skill_t(choice), TMenuLocalRoutines.epi + 1, 1)
  else
    TGameRoutines.G_DeferedInitNew(skill_t(choice), TMenuLocalRoutines.EpiMenuEpi[TMenuLocalRoutines.epi], TMenuLocalRoutines.EpiMenuMap[TMenuLocalRoutines.epi]);
  M_ClearMenus;
end;

//==============================================================================
//
// M_Episode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_Episode(choice: integer);
begin
  if not TMenuRoutines.EpiCustom then
  begin
    if (TGameStatState.gamemode = shareware) and (choice <> 0) then
    begin
      M_StartMessage(TDoomTexts.SWSTRING + #13#10 + TDoomTexts.PRESSKEY, nil, false);
      TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef1);
      exit;
    end;

    // Yet another hack...
    if (TGameStatState.gamemode = registered) and (choice > 2) then
    begin
      I_Warning('M_Episode(): 4th episode requires UltimateDOOM'#13#10);
      choice := 0;
    end;

    if TGameDefState.oldsharewareversion then
      TMenuData.NewDef.numitems := Ord(newg_nightmare); // No nightmare in old shareware shareware
  end;

  TMenuLocalRoutines.epi := choice;
  TMenuRoutines.M_SetupNextMenu(@TMenuData.NewDef);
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
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
end;

//==============================================================================
//
// M_DrawGeneralOptions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawGeneralOptions;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');

  M_DrawMenuPatch(TMenuData.OptionsGeneralDef.x + 120, TMenuData.OptionsGeneralDef.y + TMenuData.OptionsGeneralDef.itemheight * Ord(messages),
    TMenuLocalRoutines.msgNames[TMenuRoutines.showMessages]);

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
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'M_MSENS');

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
var
  lump: integer;
begin
  if M_ExtPatch(52, 15, 'M_DISOPT') then
    exit;

  lump := TWadRoutines.W_CheckNumForName('M_DISOPT');
  if lump >= 0 then
    TVideoRoutines.V_DrawPatch(52, 15, SCN_TMP, lump, false)
  else
    M_DrawMenuPatch(108, 15, 'M_OPTTTL');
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
    TMenuLocalRoutines.M_RendererMenu.ColorDepthText(TMenuLocalRoutines.colordepths[False], TMenuLocalRoutines.colordepths[True])]);
  TMenuRoutines.M_WriteWhiteText(LPosition.x, LPosition.y, LText);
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
  TMenuRoutines.M_WriteWhiteText(LPosition.x, LPosition.y, TMenuLocalRoutines.M_RendererMenu.FullScreenText);

  if TMenuLocalRoutines.mdisplaymode_idx < 0 then
    TMenuLocalRoutines.mdisplaymode_idx := 0
  else if TMenuLocalRoutines.mdisplaymode_idx >= M_DisplayModes.Count then
    TMenuLocalRoutines.mdisplaymode_idx := M_DisplayModes.Count - 1;
  LPosition := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * Ord(odm_screensize), 'Screen Size: ');
  TDelphiRoutines.sprintf(LText, '(%dx%d)', [M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height]);
  TMenuRoutines.M_WriteWhiteText(LPosition.x, LPosition.y, LText);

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
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, menubackrounds[TMenuRoutines.shademenubackground mod 3]);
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
  M_DrawMenuPatch(20, 48, 'MENU_ASP');

  TMenuLocalRoutines.aspectratioidx := _nearest_aspect_index;
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayAspectRatioDef.x, TMenuData.OptionsDisplayAspectRatioDef.y + TMenuData.OptionsDisplayAspectRatioDef.itemheight * Ord(oda_forceaspectratio), 'Force Aspect Ratio: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, straspectratios[_nearest_aspect_index]);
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
  M_DrawMenuPatch(20, 48, 'MENU_CAM');

  TRendererCameras.chasecamera_viewxy := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewxy, CHASECAMERA_XY_MIN, CHASECAMERA_XY_MAX);
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraxy), 'Chase Camera XY position: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewxy));

  TRendererCameras.chasecamera_viewz := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewz, CHASECAMERA_Z_MIN, CHASECAMERA_Z_MAX);
  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraz), 'Chase Camera Z position: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewz));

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
    0: if TMenuLocalRoutines.lightmapcolorintensityidx > 0 then
         dec(TMenuLocalRoutines.lightmapcolorintensityidx);
    1: if TMenuLocalRoutines.lightmapcolorintensityidx < (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div 8 then
         inc(TMenuLocalRoutines.lightmapcolorintensityidx);
  end;
  TRendererSoftLights.lightmapcolorintensity := MINLMCOLORSENSITIVITY + TMenuLocalRoutines.lightmapcolorintensityidx * 8;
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
  M_DrawMenuPatch(20, 48, 'MENU_LIG');

  TRendererVoxels.r_voxellightmapaccuracy := TDelphiRoutines.ibetween(TRendererVoxels.r_voxellightmapaccuracy, 0, 2);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapvoxelaccuracy), 'Voxel illumination accuracy: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, strlightmapvoxelaccuracy[TRendererVoxels.r_voxellightmapaccuracy]);

  TRendererSoftLights.r_lightmapfadeoutfunc := TDelphiRoutines.ibetween(TRendererSoftLights.r_lightmapfadeoutfunc, 0, NUMLIGHTMAPFADEOUTFUNCS - 1);
  TMenuLocalRoutines.lightmapcolorintensityidx := (TRendererSoftLights.lightmapcolorintensity - 32) div 8;

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapfunc), 'Fadeout function: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, strlightmapfadefunc[TRendererSoftLights.r_lightmapfadeoutfunc]);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_colorintensity), 'Color intensity: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightmapcolorintensity * 100) div DEFLMCOLORSENSITIVITY) + '%');
  M_DrawThermo(
    TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * (Ord(ol_colorintensity) + 1), 21, TMenuLocalRoutines.lightmapcolorintensityidx, (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div 8 + 1);

  ppos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightwidthfactor), 'Distance from source: ');
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightwidthfactor * 100) div DEFLIGHTWIDTHFACTOR) + '%');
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
  M_DrawMenuPatch(20, 48, 'MENU_UNC');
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
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, flatfilteringstrings[TRendererHires.extremeflatfiltering]);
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
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, str_voxeloptimizemethod[TGlVoxelRoutines.vx_maxoptimizerpasscount]);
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
  TMenuRoutines.M_WriteWhiteText(ppos.x, ppos.y, TGlDefsState.gl_tex_filter_string);
end;

//==============================================================================
//
// _ChangeFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines._ChangeFogDensity(choice: integer; var density: integer);
begin
  density := TDelphiRoutines.GetIntegerInRange(density, TMenuLocalRoutines.fogdensities[0], TMenuLocalRoutines.fogdensities[NUMFOGDENSITIES - 1]);
  if choice = 0 then
    density := density - 25
  else
    density := density + 25;
  density := TDelphiRoutines.GetIntegerInRange(density, TMenuLocalRoutines.fogdensities[0], TMenuLocalRoutines.fogdensities[NUMFOGDENSITIES - 1]);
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
    dist := abs(density - TMenuLocalRoutines.fogdensities[i]);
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
// M_ChangeMessages
//
//      Toggle messages on/off
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeMessages(choice: integer);
begin
  TMenuRoutines.showMessages := 1 - TMenuRoutines.showMessages;

  if TMenuRoutines.showMessages = 0 then
    TGameSession.Players[TGameSession.ConsolePlayer]._message := TDoomTexts.MSGOFF
  else
    TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.MSGON);

  THudRoutines.message_dontfuckwithme := true;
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

  TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
  M_ClearMenus;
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
    M_StartMessage(TDoomTexts.NETEND + #13#10 + TDoomTexts.PRESSKEY, nil, false);
    exit;
  end;

  M_StartMessage(TDoomTexts.SENDGAME + #13#10 + TDoomTexts.PRESSYN, @M_EndGameResponse, true);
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
// M_FinishReadThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishReadThis(choice: integer);
begin
  if TMenuLocalRoutines.extrahelpscreens.Count > 0 then
  begin
    TMenuLocalRoutines.extrahelpscreens_idx := 0;
    TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDefExt);
  end
  else
    TMenuRoutines.M_SetupNextMenu(@TMenuData.MainDef);
end;

//==============================================================================
//
// M_FinishReadExtThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishReadExtThis(choice: integer);
begin
  inc(TMenuLocalRoutines.extrahelpscreens_idx);
  if TMenuLocalRoutines.extrahelpscreens_idx >= TMenuLocalRoutines.extrahelpscreens.Count then
  begin
    TMenuLocalRoutines.extrahelpscreens_idx := 0;
    TMenuRoutines.M_SetupNextMenu(@TMenuData.MainDef);
  end;
end;

//
// M_QuitDOOM
//
const
  quitsounds: array[0..7] of integer = (
    Ord(sfx_pldeth),
    Ord(sfx_dmpain),
    Ord(sfx_popain),
    Ord(sfx_slop),
    Ord(sfx_telept),
    Ord(sfx_posit1),
    Ord(sfx_posit3),
    Ord(sfx_sgtatk)
  );

  quitsounds2: array[0..7] of integer = (
    Ord(sfx_vilact),
    Ord(sfx_getpow),
    Ord(sfx_boscub),
    Ord(sfx_slop),
    Ord(sfx_skeswg),
    Ord(sfx_kntdth),
    Ord(sfx_bspact),
    Ord(sfx_sgtatk)
  );

//==============================================================================
//
// M_CmdQuit
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdQuit;
begin
  if not TGameSession.NetGame then
  begin
    if TGameStatState.gamemode = commercial then
      M_StartSound(nil, quitsounds2[TDelphiRoutines._SHR(TGameSession.GameTic, 2) and 7])
    else
      M_StartSound(nil, quitsounds[TDelphiRoutines._SHR(TGameSession.GameTic, 2) and 7]);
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

class function TMenuLocalRoutines.M_SelectEndMessage: string;
var
  sl: TDStringList;
begin
  sl := TDStringList.Create;

  if TGameStatState.gamemission = doom then
  begin
    sl.Add(TStringsState.endmsg[0]);
    sl.Add(TStringsState.endmsg[1]);
    sl.Add(TStringsState.endmsg[2]);
    sl.Add(TStringsState.endmsg[3]);
    sl.Add(TStringsState.endmsg[4]);
    sl.Add(TStringsState.endmsg[5]);
    sl.Add(TStringsState.endmsg[6]);
    sl.Add(TStringsState.endmsg[7]);
  end
  else
  begin
    sl.Add(TStringsState.endmsg[0]);
    sl.Add(TStringsState.endmsg[8]);
    sl.Add(TStringsState.endmsg[9]);
    sl.Add(TStringsState.endmsg[10]);
    sl.Add(TStringsState.endmsg[11]);
    sl.Add(TStringsState.endmsg[12]);
    sl.Add(TStringsState.endmsg[13]);
    sl.Add(TStringsState.endmsg[14]);
  end;

  if TStringsState.vulgarquitmessages then
  begin
    sl.Add(TStringsState.endmsg[15]);
    sl.Add(TStringsState.endmsg[16]);
    sl.Add(TStringsState.endmsg[17]);
    sl.Add(TStringsState.endmsg[18]);
    sl.Add(TStringsState.endmsg[19]);
    sl.Add(TStringsState.endmsg[20]);
    sl.Add(TStringsState.endmsg[21]);
  end;

  Result := sl[TGameSession.GameTic mod sl.Count];

  sl.Free;
end;

//==============================================================================
//
// M_QuitDOOM
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuitDOOM(choice: integer);
begin
  // We pick index 0 which is language sensitive,
  //  or one at random, between 1 and maximum number.
  if TGameStatState.language <> english then
    TDelphiRoutines.sprintf(TMenuLocalRoutines.endstring, '%s'#13#10#13#10 + TDoomTexts.DOSY, [TStringsState.endmsg[0]])
  else
    TDelphiRoutines.sprintf(TMenuLocalRoutines.endstring,'%s'#13#10#13#10 + TDoomTexts.DOSY, [M_SelectEndMessage]);

  M_StartMessage(TMenuLocalRoutines.endstring, @M_QuitResponse, true);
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
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILLOWEST);
    DL_LOW:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILLOW);
    DL_MEDIUM:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILMED);
    DL_NORMAL:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILNORM);
    DL_HIRES:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILHI);
    DL_ULTRARES:
      TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(TDoomTexts.DETAILULTRA);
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
  TMenuLocalRoutines.itemOn := 0;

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
class procedure TMenuLocalRoutines.M_SizeDisplay(choice: integer);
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

  // A game with its own text input in a menu (Radix: the name of the pilot)
  if TMenuRoutines.menuactive and Assigned(TMenuLocalRoutines.menuext.responder) then
    if TMenuLocalRoutines.menuext.responder(ch) then
    begin
      result := true;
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
          TMenuLocalRoutines.M_BindingInfo(TMenuLocalRoutines.bindkeySlot).pkey^ := TMenuLocalRoutines.saveOldkey;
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
    if TMenuLocalRoutines.messageNeedsInput and not ((ch = Ord(' ')) or (ch = Ord('n')) or (ch = Ord('y')) or (ch = KEY_ESCAPE)) then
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

    TMenuRoutines.menuactive := false;
    TMenuLocalRoutines.M_SwtchxSound;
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
          TMenuLocalRoutines.M_SizeDisplay(0);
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
          TMenuLocalRoutines.M_SizeDisplay(1);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          result := true;
          exit;
        end;
      KEY_F1:      // Help key
        begin
          M_StartControlPanel;
          if TGameStatState.gamemode = retail then
            TMenuRoutines.currentMenu := @TMenuData.ReadDef2
          else
            TMenuRoutines.currentMenu := @TMenuData.ReadDef1;

          TMenuLocalRoutines.itemOn := 0;
          TMenuLocalRoutines.M_SwtchnSound;
          result := true;
          exit;
        end;
      KEY_F2:  // Save
        begin
          M_StartControlPanel;
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_SaveGame(0);
          result := true;
          exit;
        end;
      KEY_F3:  // Load
        begin
          M_StartControlPanel;
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_LoadGame(0);
          result := true;
          exit;
        end;
      KEY_F4:   // Sound Volume
        begin
          M_StartControlPanel;
          TMenuRoutines.currentMenu := @TMenuData.SoundVolDef;
          TMenuLocalRoutines.itemOn := Ord(sfx_vol);
          TMenuLocalRoutines.M_SwtchnSound;
          result := true;
          exit;
        end;
      KEY_F5:   // Detail toggle
        begin
          TMenuLocalRoutines.M_ChangeDetail(0);
          TMenuLocalRoutines.M_SwtchnSound;
          result := true;
          exit;
        end;
      KEY_F6:   // Quicksave
        begin
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_QuickSave;
          result := true;
          exit;
        end;
      KEY_F7:   // End game
        begin
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_EndGame(0);
          result := true;
          exit;
        end;
      KEY_F8:   // Toggle messages
        begin
          TMenuLocalRoutines.M_ChangeMessages(0);
          TMenuLocalRoutines.M_SwtchnSound;
          result := true;
          exit;
        end;
      KEY_F9:   // Quickload
        begin
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_QuickLoad;
          result := true;
          exit;
        end;
      KEY_F10:  // Quit DOOM
        begin
          TMenuLocalRoutines.M_SwtchnSound;
          TMenuLocalRoutines.M_QuitDOOM(0);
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
      TMenuLocalRoutines.M_SwtchnSound;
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
        TMenuLocalRoutines.itemOn := -1;
        repeat
          inc(TMenuLocalRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
        until TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_PAGEDOWN:
      begin
        TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.numitems;
        repeat
          dec(TMenuLocalRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
        until TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_DOWNARROW:
      begin
        repeat
          if TMenuLocalRoutines.itemOn + 1 > TMenuRoutines.currentMenu.numitems - 1 then
            TMenuLocalRoutines.itemOn := 0
          else
            inc(TMenuLocalRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
        until TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_UPARROW:
      begin
        repeat
          if TMenuLocalRoutines.itemOn = 0 then
            TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.numitems - 1
          else
            dec(TMenuLocalRoutines.itemOn);
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
        until TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status <> -1;
        result := true;
        exit;
      end;
    KEY_LEFTARROW:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status = 2) then
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(0);
        end
        else if (TMenuRoutines.currentMenu.leftMenu <> nil) and not (ev._type in [ev_mouse, ev_joystick]) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.leftMenu;
          TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_SwtchnSound;
        end;
        result := true;
        exit;
      end;
    KEY_RIGHTARROW:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status = 2) then
        begin
          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(1);
        end
        else if (TMenuRoutines.currentMenu.rightMenu <> nil) and not (ev._type in [ev_mouse, ev_joystick]) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.rightMenu;
          TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_SwtchnSound;
        end;
        result := true;
        exit;
      end;
    KEY_ENTER:
      begin
        if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine) and
          (TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status <> 0) then
        begin
          TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
          if TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status = 2 then
          begin
            TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(1); // right arrow
            TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_stnmov));
          end
          else
          begin
            TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(TMenuLocalRoutines.itemOn);
            TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pistol));
          end;
        end;
        result := true;
        exit;
      end;
    KEY_ESCAPE:
      begin
        TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
        TMenuLocalRoutines.M_ClearMenus;
        TMenuLocalRoutines.M_SwtchxSound;
        result := true;
        exit;
      end;
    KEY_BACKSPACE:
      begin
        TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
        // JVAL 20200122 - Extended help screens
        if (TMenuRoutines.currentMenu = @TMenuData.ReadDefExt) and (TMenuLocalRoutines.extrahelpscreens_idx > 0) then
        begin
          dec(TMenuLocalRoutines.extrahelpscreens_idx);
          TMenuLocalRoutines.M_SwtchnSound;
        end
        else if TMenuRoutines.currentMenu.prevMenu <> nil then
        begin
          TMenuRoutines.currentMenu := TMenuRoutines.currentMenu.prevMenu;
          TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
          TMenuLocalRoutines.M_SwtchnSound;
        end;
        result := true;
        exit;
      end;
  else
    begin
      for i := TMenuLocalRoutines.itemOn + 1 to TMenuRoutines.currentMenu.numitems - 1 do
        if TMenuRoutines.currentMenu.menuitems[i].alphaKey = Chr(ch) then
        begin
          TMenuLocalRoutines.itemOn := i;

          // JVAL: 20211126 - Handle runonselect flag
          // This is for simple dialogs, or any other use in the future
          if TMenuRoutines.currentMenu.runonselect then
            if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine) and
              (TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status = 1) then
            begin
              TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
              TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(TMenuLocalRoutines.itemOn);
            end;

          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
          result := true;
          exit;
        end;
      for i := 0 to TMenuLocalRoutines.itemOn do
        if TMenuRoutines.currentMenu.menuitems[i].alphaKey = Chr(ch) then
        begin
          TMenuLocalRoutines.itemOn := i;

          // JVAL: 20211126 - Handle runonselect flag
          // This is for simple dialogs, or any other use in the future
          if TMenuRoutines.currentMenu.runonselect then
            if Assigned(TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine) and
              (TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].status = 1) then
            begin
              TMenuRoutines.currentMenu.lastOn := TMenuLocalRoutines.itemOn;
              TMenuRoutines.currentMenu.menuitems[TMenuLocalRoutines.itemOn].routine(TMenuLocalRoutines.itemOn);
            end;

          TMenuLocalRoutines.M_StartSound(nil, Ord(sfx_pstop));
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
  TMenuRoutines.currentMenu := @TMenuData.MainDef;// JDC
  TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn; // JDC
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
  rstr: string;
  rlen: integer;
  lump: integer;
begin
  // Horiz. & Vertically center string and print it.
  if TMenuLocalRoutines.messageToPrint <> 0 then
  begin

    mheight := M_StringHeight(TMenuLocalRoutines.messageString);
    y := (200 - mheight) div 2;
    mheight := y + mheight + 20;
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
      if str[1] = '!' then // Draw text with Yes/No
      begin
        delete(str, 1, 1);
        if TMenuRoutines.currentMenu.menuitems[i].pBoolVal <> nil then
        begin
          ppos := M_WriteText(x, y, str + ': ');
          M_WriteWhiteText(ppos.x, ppos.y, TMiscState.yesnoStrings[TMenuRoutines.currentMenu.menuitems[i].pBoolVal^]);
        end
        else
          M_WriteText(x, y, str);
      end
      else if Assigned(TMenuLocalRoutines.menuext.item) and TMenuLocalRoutines.menuext.item(TMenuRoutines.currentMenu, i, x, y, i = TMenuLocalRoutines.itemOn) then
        // drawn (or hidden) by the game
      else
      begin
        lump := TWadRoutines.W_CheckNumForName(TMenuRoutines.currentMenu.menuitems[i].name);
        if lump >= 0 then
          TVideoRoutines.V_DrawPatch(x, y, SCN_TMP, lump, false)
        else
          M_WriteWhiteText(x, y, TMenuRoutines.currentMenu.menuitems[i].alttext);
      end;
    end;
    y := y + TMenuRoutines.currentMenu.itemheight;
  end;

  if TMenuRoutines.currentMenu.leftMenu <> nil then
    M_WriteWhiteText(5, 158, '<<');

  if TMenuRoutines.currentMenu.rightMenu <> nil then
  begin
    rstr := '>>';
    rlen := M_StringWidth(rstr);
    M_WriteWhiteText(315 - rlen, 158, rstr);
  end;

  if Assigned(TMenuLocalRoutines.menuext.cursor) and TMenuLocalRoutines.menuext.cursor(TMenuRoutines.currentMenu, TMenuLocalRoutines.itemOn) then
    // drawn (or hidden) by the game
  else if TMenuRoutines.currentMenu.itemheight > LINEHEIGHT2 then
    // DRAW SKULL
    TVideoRoutines.V_DrawPatch(x + SKULLXOFF, TMenuRoutines.currentMenu.y + SKULLYOFF + TMenuLocalRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, SCN_TMP,
      TMenuLocalRoutines.skullName[TMenuLocalRoutines.whichSkull], false)
  else
    M_WriteWhiteText(x + ARROWXOFF, TMenuRoutines.currentMenu.y + TMenuLocalRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, '-');

  TMenuLocalRoutines.M_FinishUpdate(200, true);
end;

//==============================================================================
//
// M_Ticker
//
//==============================================================================
class procedure TMenuRoutines.M_Ticker;
begin
  dec(TMenuLocalRoutines.skullAnimCounter);
  if TMenuLocalRoutines.skullAnimCounter <= 0 then
  begin
    TMenuLocalRoutines.whichSkull := TMenuLocalRoutines.whichSkull xor 1;
    TMenuLocalRoutines.skullAnimCounter := 8;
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
  M_CmdSetupNextMenu(@TMenuData.MainDef);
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
// M_Init
//
//==============================================================================
class procedure TMenuRoutines.M_Init;
var
  i: integer;
  lump: integer;
  menus: menuset_t;
begin
  TMenuRoutines.currentMenu := @TMenuData.MainDef;
  TMenuRoutines.menuactive := false;
  TMenuLocalRoutines.itemOn := TMenuRoutines.currentMenu.lastOn;
  TMenuLocalRoutines.whichSkull := 0;
  TMenuLocalRoutines.skullAnimCounter := 10;
  TMenuLocalRoutines.m_screensize := TRendererMain.screenblocks - 4;
  TMenuLocalRoutines.messageToPrint := 0;
  TMenuLocalRoutines.messageString := '';
  TMenuLocalRoutines.messageLastMenuActive := TMenuRoutines.menuactive;
  TMenuLocalRoutines.quickSaveSlot := -1;

  // Here we could catch other version dependencies,
  //  like HELP1/2, and four episodes.

  case TGameStatState.gamemode of
    commercial:
      begin
        // This is used because DOOM 2 had only one HELP
        //  page. I use CREDIT as second page now, but
        //  kept this hack for educational purposes.
        TMenuData.MainMenu[Ord(mm_readthis)] := TMenuData.MainMenu[Ord(mm_quitdoom)];
        dec(TMenuData.MainDef.numitems);
        TMenuData.MainDef.y := TMenuData.MainDef.y + 8;
        TMenuData.NewDef.prevMenu := @TMenuData.MainDef;
        TMenuData.ReadDef1.drawproc := TMenuLocalRoutines.M_DrawReadThis1;
        TMenuData.ReadDef1.x := 330;
        TMenuData.ReadDef1.y := 165;
        TMenuData.ReadMenu1[0].routine := @TMenuLocalRoutines.M_FinishReadThis;
      end;
    shareware:
      begin
        TMenuData.ReadDef2.x := 280;
        TMenuData.ReadDef2.y := 185; // x,y of menu
        // We need to remove the fourth episode.
        // Episode 2 and 3 are handled,
        // branching to an ad screen.
        dec(TMenuData.EpiDef.numitems);
      end;
    registered:
      begin
        // We need to remove the fourth episode.
        dec(TMenuData.EpiDef.numitems);
      end;
  end;

  // JVAL 20200122 - Extended help screens
  TMenuLocalRoutines.extrahelpscreens := TDNumberList.Create;
  for i := 1 + TMenuLocalRoutines.menuext.helppages to 99 do
  begin
    lump := TWadRoutines.W_CheckNumForName('HELP' + TDelphiRoutines.IntToStrZfill(2, i));
    if lump >= 0 then
      TMenuLocalRoutines.extrahelpscreens.Add(lump);
  end;
  TMenuLocalRoutines.extrahelpscreens_idx := 0;

  TConsoleCommandRoutines.C_AddCmd('keyboardmode', @TMenuLocalRoutines.M_CmdKeyboardMode);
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

  // The keys of the game are one more page of the key bindings
  if TMenuLocalRoutines.menuext.numbindings > 0 then
  begin
    TMenuData.KeyBindingsDef5.numitems := TMenuLocalRoutines.menuext.numbindings;
    TMenuData.KeyBindingsDef4.rightMenu := @TMenuData.KeyBindingsDef5;
    TMenuData.KeyBindingsDef1.leftMenu := @TMenuData.KeyBindingsDef5;
  end;

  if Assigned(TMenuLocalRoutines.menuext.init) then
  begin
    menus.main := @TMenuData.MainDef;
    menus.episode := @TMenuData.EpiDef;
    menus.newgame := @TMenuData.NewDef;
    menus.options := @TMenuData.OptionsDef;
    menus.load := @TMenuData.LoadDef;
    menus.save := @TMenuData.SaveDef;
    TMenuLocalRoutines.menuext.init(menus);
  end;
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
  TMenuLocalRoutines.threadmenushader := TDThread.Create(@TMenuLocalRoutines.M_Thr_ShadeScreen);

////////////////////////////////////////////////////////////////////////////////
//gammamsg
  TMenuLocalRoutines.gammamsg[0] := TDoomTexts.GAMMALVL0;
  TMenuLocalRoutines.gammamsg[1] := TDoomTexts.GAMMALVL1;
  TMenuLocalRoutines.gammamsg[2] := TDoomTexts.GAMMALVL2;
  TMenuLocalRoutines.gammamsg[3] := TDoomTexts.GAMMALVL3;
  TMenuLocalRoutines.gammamsg[4] := TDoomTexts.GAMMALVL4;

////////////////////////////////////////////////////////////////////////////////
//skullName
  TMenuLocalRoutines.skullName[0] := 'M_SKULL1';
  TMenuLocalRoutines.skullName[1] := 'M_SKULL2';

////////////////////////////////////////////////////////////////////////////////
// MainMenu
  pmi := @TMenuData.MainMenu[0];
  pmi.status := 1;
  pmi.name := 'M_NGAME';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_NewGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'n';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_OPTION';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Options;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'o';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_LOADG';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_LoadGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_SAVEG';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SaveGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  // Another hickup with Special edition.
  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_RDTHIS';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ReadThis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_QUITG';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_QuitDOOM;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'q';

////////////////////////////////////////////////////////////////////////////////
//MainDef
  TMenuData.MainDef.numitems := Ord(main_end);
  TMenuData.MainDef.prevMenu := nil;
  TMenuData.MainDef.menuitems := Pmenuitem_tArray(@TMenuData.MainMenu);
  TMenuData.MainDef.drawproc := @TMenuLocalRoutines.M_DrawMainMenu;  // draw routine
  TMenuData.MainDef.x := 97;
  TMenuData.MainDef.y := 64;
  TMenuData.MainDef.lastOn := 0;
  TMenuData.MainDef.itemheight := LINEHEIGHT;
  TMenuData.MainDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//EpisodeMenu
  pmi := @TMenuData.EpisodeMenu[0];
  pmi.status := 1;
  pmi.name := 'M_EPI1';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'k';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_EPI2';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_EPI3';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'i';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_EPI4';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

  inc(pmi);
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_Episode;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//EpiDef
  TMenuData.EpiDef.numitems := Ord(ep_end); // # of menu items
  TMenuData.EpiDef.prevMenu := @TMenuData.MainDef; // previous menu
  TMenuData.EpiDef.menuitems := Pmenuitem_tArray(@TMenuData.EpisodeMenu);  // menu items
  TMenuData.EpiDef.drawproc := @TMenuLocalRoutines.M_DrawEpisode;  // draw routine
  TMenuData.EpiDef.x := 48;
  TMenuData.EpiDef.y := 63; // x,y of menu
  TMenuData.EpiDef.lastOn := Ord(ep1); // last item user was on in menu
  TMenuData.EpiDef.itemheight := LINEHEIGHT;
  TMenuData.EpiDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//NewGameMenu
  pmi := @TMenuData.NewGameMenu[0];
  pmi.status := 1;
  pmi.name := 'M_JKILL';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'i';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_ROUGH';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'h';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_HURT';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'h';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_ULTRA';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'u';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_NMARE';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'n';

////////////////////////////////////////////////////////////////////////////////
//NewDef
  TMenuData.NewDef.numitems := Ord(newg_end); // # of menu items
  TMenuData.NewDef.prevMenu := @TMenuData.EpiDef; // previous menu
  TMenuData.NewDef.menuitems := Pmenuitem_tArray(@TMenuData.NewGameMenu);  // menu items
  TMenuData.NewDef.drawproc := @TMenuLocalRoutines.M_DrawNewGame;  // draw routine
  TMenuData.NewDef.x := 48;
  TMenuData.NewDef.y := 63; // x,y of menu
  TMenuData.NewDef.lastOn := TMainRoutines.defaultskill; // last item user was on in menu
  TMenuData.NewDef.itemheight := LINEHEIGHT;
  TMenuData.NewDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsMenu
  pmi := @TMenuData.OptionsMenu[0];
  pmi.status := 1;
  pmi.name := 'MENU_GEN';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsGeneral;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_DIS';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplay;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_SOU';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsSound;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_COM';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsCompatibility;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_CON';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsConrols;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'r';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_SYS';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsSystem;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'y';

////////////////////////////////////////////////////////////////////////////////
//OptionsDef
  TMenuData.OptionsDef.numitems := Ord(opt_end); // # of menu items
  TMenuData.OptionsDef.prevMenu := @TMenuData.MainDef; // previous menu
  TMenuData.OptionsDef.menuitems := Pmenuitem_tArray(@TMenuData.OptionsMenu);  // menu items
  TMenuData.OptionsDef.drawproc := @TMenuLocalRoutines.M_DrawOptions;  // draw routine
  TMenuData.OptionsDef.x := 97;
  TMenuData.OptionsDef.y := 64; // x,y of menu
  TMenuData.OptionsDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsDef.itemheight := LINEHEIGHT;
  TMenuData.OptionsDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsGeneralMenu
  pmi := @TMenuData.OptionsGeneralMenu[0];
  pmi.status := 1;
  pmi.name := 'M_ENDGAM';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_EndGame;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'e';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'M_MESSG';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeMessages;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'm';

  inc(pmi);
  pmi.status := 2;
  pmi.name := 'M_SCRNSZ';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_SizeDisplay;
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
  pmi.name := 'M_MSENS';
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
  TMenuData.OptionsGeneralDef.x := 80;
  TMenuData.OptionsGeneralDef.y := 48; // x,y of menu
  TMenuData.OptionsGeneralDef.lastOn := 0; // last item user was on in menu
  TMenuData.OptionsGeneralDef.itemheight := LINEHEIGHT;
  TMenuData.OptionsGeneralDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//OptionsDisplayMenu
  pmi := @TMenuData.OptionsDisplayMenu[0];
  pmi.status := 1;
{$IFDEF OPENGL}
  pmi.name := 'MENU_OPE';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGL;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'o';
{$ELSE}
  pmi.name := 'MENU_DET';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayDetail;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';
{$ENDIF}

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_MAP';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAutomap;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_APP';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAppearance;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'a';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_ADV';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAdvanced;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'v';

  inc(pmi);
  pmi.status := 1;
  pmi.name := 'MENU_32B';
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
  TMenuData.OptionsDisplayDef.x := 50;
  TMenuData.OptionsDisplayDef.y := 64; // x,y of menu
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
  pmi.name := '!Allow low details';
  pmi.cmd := 'allowlowdetails';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.allowlowdetails;
  pmi.alphaKey := 'l';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Allow high details';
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
  pmi.status := 1;
  pmi.name := '!Display statistics';
  pmi.cmd := 'amdrawstats';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @THudRoutines.amdrawstats;
  pmi.alphaKey := 's';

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
  pmi.name := '!Display ENDOOM screen';
  pmi.cmd := 'displayendscreen';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameDefState.displayendscreen;
  pmi.alphaKey := 'e';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Display demo playback progress';
  pmi.cmd := 'showdemoplaybackprogress';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.showdemoplaybackprogress;
  pmi.alphaKey := 'p';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Show obituaries';
  pmi.cmd := 'show_obituaries';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TObituaryRoutines.show_obituaries;
  pmi.alphaKey := 'o';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Colored blood for vanilla monsters';
  pmi.cmd := 'p_confcoloredblood';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TMapRoutines.p_confcoloredblood;
  pmi.alphaKey := 'c';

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

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Transparent sprites';
  pmi.cmd := 'usetransparentsprites';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererHires.usetransparentsprites;
  pmi.alphaKey := 's';

{$IFNDEF OPENGL}
  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Diher 8 bit transparency';
  pmi.cmd := 'diher8bittransparency';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererMain.diher8bittransparency;
  pmi.alphaKey := 'd';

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
  pmi.name := '!Hide duplicated barrels';
  pmi.cmd := 'hidedoublicatedbarrels';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TSetupBaseRoutines.hidedoublicatedbarrels;
  pmi.alphaKey := 'b';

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
  pmi.name := '!Precise R_ScaleFromGlobalAngle';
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

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Statusbar resize';
  pmi.cmd := 'statusbarstretch';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TVideoRoutines.statusbarstretch;
  pmi.alphaKey := 's';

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
  pmi.name := '!Glow light effects';
  pmi.cmd := 'uselightboost';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererLights.uselightboost;
  pmi.alphaKey := 'g';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Glow light in invulnerability';
  pmi.cmd := 'uselightboostgodmode';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererLights.uselightboostgodmode;
  pmi.alphaKey := 'i';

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
  pmi.name := '!Use classic fuzz effect in 32 bit';
  pmi.cmd := 'use32bitfuzzeffect';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TRendererMain.use32bitfuzzeffect;
  pmi.alphaKey := 'f';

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
  TMenuData.ReadDef1.prevMenu := @TMenuData.MainDef; // previous menu
  TMenuData.ReadDef1.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenu1);  // menu items
  TMenuData.ReadDef1.drawproc := @TMenuLocalRoutines.M_DrawReadThis1;  // draw routine
  TMenuData.ReadDef1.x := 330;
  TMenuData.ReadDef1.y := 165; // x,y of menu
  TMenuData.ReadDef1.lastOn := 0; // last item user was on in menu
  TMenuData.ReadDef1.itemheight := LINEHEIGHT;
  TMenuData.ReadDef1.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
//ReadMenu2
  pmi := @TMenuData.ReadMenu2[0];
  pmi.status := 1;
  pmi.name := '';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_FinishReadThis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := #0;

////////////////////////////////////////////////////////////////////////////////
//ReadDef2
  TMenuData.ReadDef2.numitems := Ord(read2_end); // # of menu items
  TMenuData.ReadDef2.prevMenu := @TMenuData.ReadDef1; // previous menu
  TMenuData.ReadDef2.menuitems := Pmenuitem_tArray(@TMenuData.ReadMenu2);  // menu items
  TMenuData.ReadDef2.drawproc := @TMenuLocalRoutines.M_DrawReadThis2;  // draw routine
  TMenuData.ReadDef2.x := 330;
  TMenuData.ReadDef2.y := 165; // x,y of menu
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
  TMenuData.SoundDef.y := 68; // x,y of menu
  TMenuData.SoundDef.lastOn := 0; // last item user was on in menu
  TMenuData.SoundDef.itemheight := LINEHEIGHT2;
  TMenuData.SoundDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//SoundVolMenu
  pmi := @TMenuData.SoundVolMenu[0];
  pmi.status := 2;
  pmi.name := 'M_SFXVOL';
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
  pmi.name := 'M_MUSVOL';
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
  pmi.name := '!Allow player breath';
  pmi.cmd := 'allowplayerbreath';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TPlayerExtrasRoutines.allowplayerbreath;
  pmi.alphaKey := 'b';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Keep cheats when reborn';
  pmi.cmd := 'keepcheatsinplayerreborn';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.keepcheatsinplayerreborn;
  pmi.alphaKey := 'c';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Boss death ends Doom1 level';
  pmi.cmd := 'majorbossdeathendsdoom1level';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TGameSession.majorbossdeathendsdoom1level;
  pmi.alphaKey := 'd';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Spawn random monsters';
  pmi.cmd := 'spawnrandommonsters';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TMobjOptionsData.spawnrandommonsters;
  pmi.alphaKey := 's';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Splashes on special terrains';
  pmi.cmd := 'allowterrainsplashes';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TEngineMapBlockRoutines.allowterrainsplashes;
  pmi.alphaKey := 't';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Monsters fight after player death';
  pmi.cmd := 'continueafterplayerdeath';
  pmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  pmi.pBoolVal := @TDoomMonsterActions.continueafterplayerdeath;
  pmi.alphaKey := 'f';

  inc(pmi);
  pmi.status := 1;
  pmi.name := '!Dogs (Marine Best Friend)';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_ChangeDogs;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'd';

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
  TMenuData.CompatibilityDef.y := 68; // x,y of menu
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
  pmi.name := '!Y mouse axis';
  pmi.cmd := '';
  pmi.routine := @TMenuLocalRoutines.M_YMouseAxis;
  pmi.pBoolVal := nil;
  pmi.alphaKey := 'y';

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
  pmi.routine := @TMenuLocalRoutines.M_SwitchKeyboardMode;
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
  TMenuData.ControlsDef.y := 68; // x,y of menu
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
  TMenuData.SystemDef.y := 68; // x,y of menu
  TMenuData.SystemDef.lastOn := 0; // last item user was on in menu
  TMenuData.SystemDef.itemheight := LINEHEIGHT2;
  TMenuData.SystemDef.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu1
  pmi := @TMenuData.KeyBindingsMenu1[0];
  for i := 0 to Ord(kb_lookup) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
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
  TMenuData.KeyBindingsDef1.leftMenu := @TMenuData.KeyBindingsDef4; // left menu
  TMenuData.KeyBindingsDef1.rightMenu := @TMenuData.KeyBindingsDef2; // right menu
  TMenuData.KeyBindingsDef1.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu1);  // menu items
  TMenuData.KeyBindingsDef1.drawproc := @TMenuLocalRoutines.M_DrawBindings1;  // draw routine
  TMenuData.KeyBindingsDef1.x := 32;
  TMenuData.KeyBindingsDef1.y := 34; // x,y of menu
  TMenuData.KeyBindingsDef1.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef1.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef1.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu2
  pmi := @TMenuData.KeyBindingsMenu2[0];
  for i := 0 to Ord(kb_weapon0) - Ord(kb_lookup) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect2;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef2
  TMenuData.KeyBindingsDef2.numitems := Ord(kb_weapon0) - Ord(kb_lookup); // # of menu items
  TMenuData.KeyBindingsDef2.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef2.leftMenu := @TMenuData.KeyBindingsDef1; // left menu
  TMenuData.KeyBindingsDef2.rightMenu := @TMenuData.KeyBindingsDef3; // right menu
  TMenuData.KeyBindingsDef2.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu2);  // menu items
  TMenuData.KeyBindingsDef2.drawproc := @TMenuLocalRoutines.M_DrawBindings2;  // draw routine
  TMenuData.KeyBindingsDef2.x := 32;
  TMenuData.KeyBindingsDef2.y := 34; // x,y of menu
  TMenuData.KeyBindingsDef2.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef2.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef2.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu3
  pmi := @TMenuData.KeyBindingsMenu3[0];
  for i := 0 to Ord(kb_am_gobigkey) - Ord(kb_weapon0) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect3;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef3
  TMenuData.KeyBindingsDef3.numitems := Ord(kb_am_gobigkey) - Ord(kb_weapon0); // # of menu items
  TMenuData.KeyBindingsDef3.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef3.leftMenu := @TMenuData.KeyBindingsDef2; // left menu
  TMenuData.KeyBindingsDef3.rightMenu := @TMenuData.KeyBindingsDef4; // right menu
  TMenuData.KeyBindingsDef3.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu3);  // menu items
  TMenuData.KeyBindingsDef3.drawproc := @TMenuLocalRoutines.M_DrawBindings3;  // draw routine
  TMenuData.KeyBindingsDef3.x := 32;
  TMenuData.KeyBindingsDef3.y := 34; // x,y of menu
  TMenuData.KeyBindingsDef3.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef3.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef3.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu4
  pmi := @TMenuData.KeyBindingsMenu4[0];
  for i := 0 to Ord(kb_end) - Ord(kb_am_gobigkey) - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect4;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef4
  TMenuData.KeyBindingsDef4.numitems := Ord(kb_end) - Ord(kb_am_gobigkey); // # of menu items
  TMenuData.KeyBindingsDef4.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef4.leftMenu := @TMenuData.KeyBindingsDef3; // left menu
  TMenuData.KeyBindingsDef4.rightMenu := @TMenuData.KeyBindingsDef1; // right menu
  TMenuData.KeyBindingsDef4.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu4);  // menu items
  TMenuData.KeyBindingsDef4.drawproc := @TMenuLocalRoutines.M_DrawBindings4;  // draw routine
  TMenuData.KeyBindingsDef4.x := 32;
  TMenuData.KeyBindingsDef4.y := 34; // x,y of menu
  TMenuData.KeyBindingsDef4.lastOn := 0; // last item user was on in menu
  TMenuData.KeyBindingsDef4.itemheight := LINEHEIGHT2;
  TMenuData.KeyBindingsDef4.texturebk := true;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsMenu5 (the keys of the game: M_Init links the page only when there are some)
  pmi := @TMenuData.KeyBindingsMenu5[0];
  for i := 0 to MAXMENUEXTRABINDINGS - 1 do
  begin
    pmi.status := 1;
    pmi.name := '';
    pmi.cmd := '';
    pmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect5;
    pmi.pBoolVal := nil;
    pmi.alphaKey := Chr(Ord('1') + i);
    inc(pmi);
  end;

////////////////////////////////////////////////////////////////////////////////
//KeyBindingsDef5
  TMenuData.KeyBindingsDef5.numitems := 0; // # of menu items
  TMenuData.KeyBindingsDef5.prevMenu := @TMenuData.ControlsDef; // previous menu
  TMenuData.KeyBindingsDef5.leftMenu := @TMenuData.KeyBindingsDef4; // left menu
  TMenuData.KeyBindingsDef5.rightMenu := @TMenuData.KeyBindingsDef1; // right menu
  TMenuData.KeyBindingsDef5.menuitems := Pmenuitem_tArray(@TMenuData.KeyBindingsMenu5);  // menu items
  TMenuData.KeyBindingsDef5.drawproc := @TMenuLocalRoutines.M_DrawBindings5;  // draw routine
  TMenuData.KeyBindingsDef5.x := 32;
  TMenuData.KeyBindingsDef5.y := 34; // x,y of menu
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
  TMenuData.LoadDef.prevMenu := @TMenuData.MainDef; // previous menu
  TMenuData.LoadDef.menuitems := Pmenuitem_tArray(@TMenuData.LoadMenu);  // menu items
  TMenuData.LoadDef.drawproc := @TMenuLocalRoutines.M_DrawLoad;  // draw routine
  TMenuData.LoadDef.x := 35;
  TMenuData.LoadDef.y := 34; // x,y of menu
  TMenuData.LoadDef.lastOn := 0; // last item user was on in menu
  TMenuData.LoadDef.itemheight := LINEHEIGHT;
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
  TMenuData.SaveDef.prevMenu := @TMenuData.MainDef; // previous menu
  TMenuData.SaveDef.menuitems := Pmenuitem_tArray(@TMenuData.SaveMenu);  // menu items
  TMenuData.SaveDef.drawproc := TMenuLocalRoutines.M_DrawSave;  // draw routine
  TMenuData.SaveDef.x := 35;
  TMenuData.SaveDef.y := 34; // x,y of menu
  TMenuData.SaveDef.lastOn := 0; // last item user was on in menu
  TMenuData.SaveDef.itemheight := LINEHEIGHT;
  TMenuData.SaveDef.texturebk := false;

////////////////////////////////////////////////////////////////////////////////
  TMenuLocalRoutines.joywait := 0;
  TMenuLocalRoutines.mousewait := 0;
  TMenuLocalRoutines.mmousex := 0;
  TMenuLocalRoutines.mmousey := 0;
  TMenuLocalRoutines.mlastx := 0;
  TMenuLocalRoutines.mlasty := 0;

end;

end.
