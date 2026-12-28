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

unit m_menu;

{$I Doom32.inc}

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
    // in place of the help page 1 or 2 of Doom (HELP1, HELP2, HELP, CREDIT): true = drawn
    helppage: function(const page: integer): boolean;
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
    class function M_Responder(AEv: Pevent_t): boolean; static;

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
    class procedure M_SetKeyboardMode(const AMode: integer); static;

    //==============================================================================
    //
    // M_SetupNextMenu
    //
    //==============================================================================
    /// <summary>Makes the given menu current and moves the cursor to its last selected item.</summary>
    class procedure M_SetupNextMenu(AMenudef: Pmenu_t); static;

    //==============================================================================
    //
    // M_WriteText
    //
    //==============================================================================
    /// <summary>
    ///   Draws a string with the menu font at the given position, handling line breaks, and returns the position where
    ///   the next text would be written.
    /// </summary>
    class function M_WriteText(AX, AY: integer; const AStr: string): menupos_t; static;

    //==============================================================================
    //
    // M_StringWidth
    //
    //==============================================================================
    /// <summary>
    ///   Returns the width in pixels of a string drawn with the menu font (the widest line when it contains line
    ///   breaks).
    /// </summary>
    class function M_StringWidth(const AStr: string): integer; static;

    //==============================================================================
    //
    // M_StringHeight
    //
    //==============================================================================
    /// <summary>
    ///   Returns the height in pixels of a string drawn with the menu font, counting one more line for every line
    ///   break.
    /// </summary>
    class function M_StringHeight(const AStr: string): integer; static;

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
    class procedure M_AddEpisode(const AMap: string; const AGfx: string; const ATxt: string; const AAlpha: char); static;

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
    class function M_WriteWhiteText(AX, AY: integer; const AStr: string): menupos_t; static;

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
    class procedure M_ConfigureExtension(const AExtension: menuextension_t); static;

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
    class function M_ExtPatch(const AX, AY: integer; const AName: string): boolean; static;
    class procedure M_DrawMenuPatch(const AX, AY: integer; const AName: string); static;
    class procedure M_DrawThermo(AX, AY, AThermWidth, AThermDot: integer; ANumdots: integer = -1); static;
    class procedure M_StartMessage(const AStr: string; ARoutine: PmessageRoutine; const AInput: boolean); static;
    class procedure M_ClearMenus; static;
    class function M_KeyToString(const AK: integer): string; static;
    class function M_NumBindings: integer; static;
    class function M_BindingInfo(const ASlot: integer): Pbindinginfo_t; static;
    class function M_SetKeyBinding(const ASlot: integer; AKey: integer): boolean; static;
    class procedure M_DrawBindings(const AM: menu_t; const AStart, AStop: integer); static;
    class procedure M_DrawBindings1; static;
    class procedure M_DrawBindings2; static;
    class procedure M_DrawBindings3; static;
    class procedure M_DrawBindings4; static;
    class procedure M_KeyBindingSelect1(AChoice: integer); static;
    class procedure M_KeyBindingSelect2(AChoice: integer); static;
    class procedure M_KeyBindingSelect3(AChoice: integer); static;
    class procedure M_KeyBindingSelect4(AChoice: integer); static;
    class procedure M_DrawBindings5; static;
    class procedure M_KeyBindingSelect5(AChoice: integer); static;
    class procedure M_ReadSaveStrings; static;
    class procedure M_DrawSaveLoadBorder(AX, AY: integer); static;
    class function ss_patch: integer; static;
    class procedure M_DrawSaveLoadScreenShot(const AScreenshot: Pmenuscreenbuffer_t; const AMnpos: integer); static;
    class function M_ExtLoadSave(const ASaving: boolean): boolean; static;
    class procedure M_DrawLoad; static;
    class procedure M_LoadSelect(AChoice: integer); static;
    class procedure M_LoadGame(AChoice: integer); static;
    class procedure M_DrawSave; static;
    class procedure M_DoSave(ASlot: integer); static;
    class procedure M_SaveSelect(AChoice: integer); static;
    class procedure M_SaveGame(AChoice: integer); static;
    class procedure M_StartSound(AOrigin: pointer; ASfx_id: integer); static;
    class procedure M_SwtchnSound; static;
    class procedure M_SwtchxSound; static;
    class procedure M_QuickSaveResponse(ACh: integer); static;
    class procedure M_QuickSave; static;
    class procedure M_QuickLoadResponse(ACh: integer); static;
    class procedure M_QuickLoad; static;
    class procedure M_DrawReadThis1; static;
    class procedure M_DrawReadThis2; static;
    class procedure M_DrawReadThisExt; static;
    class procedure M_DrawSoundVol; static;
    class procedure M_ChangeDogs(AChoice: integer); static;
    class procedure M_DrawCompatibility; static;
    class function M_GetKeyboardMode: integer; static;
    class procedure M_KeyboardModeArrows(AChoice: integer); static;
    class procedure M_KeyboardModeWASD(AChoice: integer); static;
    class procedure M_KeyboardModeESDF(AChoice: integer); static;
    class procedure M_SwitchKeyboardMode(AChoice: integer); static;
    class procedure M_CmdKeyboardMode(const AParm1, AParm2: string); static;
    class procedure M_DrawControls; static;
    class procedure M_DrawSound; static;
    class procedure M_DrawSystem; static;
    class procedure M_OptionsSound(AChoice: integer); static;
    class procedure M_SoundVolume(AChoice: integer); static;
    class procedure M_OptionsConrols(AChoice: integer); static;
    class procedure M_OptionsSensitivity(AChoice: integer); static;
    class procedure M_YMouseAxis(AChoice: integer); static;
    class procedure M_OptionsAutorun(AChoice: integer); static;
    class procedure M_OptionsCompatibility(AChoice: integer); static;
    class procedure M_OptionsSystem(AChoice: integer); static;
    class procedure M_OptionsGeneral(AChoice: integer); static;
    class procedure M_OptionsDisplay(AChoice: integer); static;
    class procedure M_OptionsDisplayDetail(AChoice: integer); static;
    class procedure M_SetVideoMode(AChoice: integer); static;
    class procedure M_OptionsDisplayAutomap(AChoice: integer); static;
    class procedure M_OptionsDisplayAppearance(AChoice: integer); static;
    class procedure M_OptionAspectRatio(AChoice: integer); static;
    class procedure M_OptionCameraShift(AChoice: integer); static;
{$IFNDEF OPENGL}
    class procedure M_OptionsDisplayLightmap(AChoice: integer); static;
{$ENDIF}
    class procedure M_OptionsDisplayUncappedFrameRate(AChoice: integer); static;
    class procedure M_ChangeCameraXY(AChoice: integer); static;
    class procedure M_ChangeCameraZ(AChoice: integer); static;
    class procedure M_SwitchForcedAspectRatio(AChoice: integer); static;
    class function _nearest_aspect_index: integer; static;
    class procedure M_OptionsDisplayAdvanced(AChoice: integer); static;
    class procedure M_OptionsDisplay32bit(AChoice: integer); static;
{$IFDEF OPENGL}
    class procedure M_OptionsDisplayOpenGL(AChoice: integer); static;
    class procedure M_OptionsDisplayOpenGLModels(AChoice: integer); static;
    class procedure M_OptionsDisplayOpenGLVoxels(AChoice: integer); static;
    class procedure M_OptionsDisplayOpenGLFilter(AChoice: integer); static;
    class procedure M_OptionsDisplayOpenGLFog(AChoice: integer); static;
{$ENDIF}
    class procedure M_SfxVol(AChoice: integer); static;
    class procedure M_MusicVol(AChoice: integer); static;
    class procedure M_DrawMainMenu; static;
    class procedure M_DrawNewGame; static;
    class procedure M_NewGame(AChoice: integer); static;
    class procedure M_DrawEpisode; static;
    class procedure M_VerifyNightmare(ACh: integer); static;
    class procedure M_ChooseSkill(AChoice: integer); static;
    class procedure M_Episode(AChoice: integer); static;
    class procedure M_DrawOptions; static;
    class procedure M_DrawGeneralOptions; static;
    class procedure M_DrawSensitivity; static;
    class procedure M_DrawDisplayOptions; static;
    class procedure M_DrawDisplayDetailOptions; static;
    class procedure M_ChangeFullScreen(AChoice: integer); static;
    class procedure M_DrawDisplaySetVideoMode; static;
    class procedure M_SwitchShadeMode(AChoice: integer); static;
    class procedure M_DrawDisplayAppearanceOptions; static;
    class procedure M_AutomapTraceSize(AChoice: integer); static;
    class procedure M_DrawDisplayAutomapOptions; static;
    class procedure M_DrawOptionsDisplayAdvanced; static;
    class procedure M_DrawOptionsDisplayAspectRatio; static;
    class procedure M_DrawOptionsDisplayCamera; static;
{$IFNDEF OPENGL}
    class procedure M_ChangeLightmapColorIntensity(AChoice: integer); static;
    class procedure M_ChangeLightmapFadeoutFunc(AChoice: integer); static;
    class procedure M_ChangeLightmapLightWidthFactor(AChoice: integer); static;
    class procedure M_ChangeLightmapVoxelAccuracy(AChoice: integer); static;
    class procedure M_LightmapDefaults(AChoice: integer); static;
    class procedure M_DrawOptionsLightmap; static;
{$ENDIF}
    class procedure M_DrawOptionsUncappedFrameRate; static;
    class procedure M_DrawOptionsDisplay32bit; static;
{$IFDEF OPENGL}
    class procedure M_DrawOptionsDisplayOpenGL; static;
    class procedure M_DrawOptionsDisplayOpenGLModels; static;
    class procedure M_ChangeVoxelOptimization(AChoice: integer); static;
    class procedure M_DrawOptionsDisplayOpenGLVoxels; static;
    class procedure M_ChangeTextureFiltering(AChoice: integer); static;
    class procedure M_DrawOptionsDisplayOpenGLFilter; static;
    class procedure _ChangeFogDensity(AChoice: integer; var ADensity: integer); static;
    class procedure M_ChangeFogDensity(AChoice: integer); static;
    class procedure M_ChangeWhiteFogDensity(AChoice: integer); static;
    class function _fog_thermo_index(const ADensity: integer): integer; static;
    class procedure M_DrawOptionsDisplayOpenGLFog; static;
{$ENDIF}
    class procedure M_Options(AChoice: integer); static;
    class procedure M_ChangeMessages(AChoice: integer); static;
    class procedure M_EndGameResponse(ACh: integer); static;
    class procedure M_CmdEndGame; static;
    class procedure M_EndGame(AChoice: integer); static;
    class procedure M_ReadThis(AChoice: integer); static;
    class procedure M_ReadThis2(AChoice: integer); static;
    class procedure M_FinishReadThis(AChoice: integer); static;
    class procedure M_FinishReadExtThis(AChoice: integer); static;
    class procedure M_CmdQuit; static;
    class procedure M_QuitResponse(ACh: integer); static;
    class function M_SelectEndMessage: string; static;
    class procedure M_QuitDOOM(AChoice: integer); static;
    class procedure M_ChangeSensitivity(AChoice: integer); static;
    class procedure M_ChangeSensitivityX(AChoice: integer); static;
    class procedure M_ChangeSensitivityY(AChoice: integer); static;
    class procedure M_KeyBindings(AChoice: integer); static;
    class procedure M_ScreenShotCmd(AChoice: integer); static;
    class procedure M_ChangeDetail(AChoice: integer); static;
    class procedure M_ChangeScreenSize(AChoice: integer); static;
    class procedure M_ApplyScreenSize(AChoice: integer); static;
    class procedure M_ChangeFlatFiltering(AChoice: integer); static;
    class procedure M_BoolCmd(AChoice: integer); static;
    class procedure M_BoolCmdSetSize(AChoice: integer); static;
    class procedure M_SizeDisplay(AChoice: integer); static;
    class function M_Thr_ShadeScreen(AP: pointer): integer; stdcall; static;
    class procedure M_MenuShader; static;
    class procedure M_FinishUpdate(const AHeight: integer; const AWide: boolean); static;
    class procedure M_DrawFlatBackground(const ASflat: string); static;
    class procedure M_CmdSetupNextMenu(AMenudef: Pmenu_t); static;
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
  if not Assigned(TMenuLocalRoutines.m_screenshot_ref) then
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
  if not Assigned(TMenuLocalRoutines.menu_displaymodes) then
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
class procedure TMenuRoutines.M_ConfigureExtension(const AExtension: menuextension_t);
begin
  TMenuLocalRoutines.menuext := AExtension;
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
class function TMenuLocalRoutines.M_ExtPatch(const AX, AY: integer; const AName: string): boolean;
begin
  result := Assigned(TMenuLocalRoutines.menuext.patch) and TMenuLocalRoutines.menuext.patch(AX, AY, AName);
end;

//==============================================================================
//
// M_DrawMenuPatch
//
// A patch of a menu (a title, a state), or what the extension draws in its place
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawMenuPatch(const AX, AY: integer; const AName: string);
begin
  if not M_ExtPatch(AX, AY, AName) then
    TVideoRoutines.V_DrawPatch(AX, AY, SCN_TMP, AName, false);
end;

//==============================================================================
// M_DrawThermo
//
//      Menu Functions
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawThermo(AX, AY, AThermWidth, AThermDot: integer; ANumdots: integer = -1);
var
  LXx: integer;
  LI: integer;
  LTmpdot: integer;
begin
  if Assigned(TMenuLocalRoutines.menuext.thermo) then
    if TMenuLocalRoutines.menuext.thermo(AX, AY, AThermWidth, AThermDot, ANumdots) then
      exit;

  LXx := AX;
  TVideoRoutines.V_DrawPatch(LXx, AY, SCN_TMP, 'M_THERML', false);
  LXx := LXx + 8;
  for LI := 0 to AThermWidth - 1 do
  begin
    TVideoRoutines.V_DrawPatch(LXx, AY, SCN_TMP, 'M_THERMM', false);
    LXx := LXx + 8;
  end;
  TVideoRoutines.V_DrawPatch(LXx, AY, SCN_TMP, 'M_THERMR', false);

  if ANumdots < 0 then
    ANumdots := AThermWidth;

  LTmpdot := AThermDot;
  if LTmpdot < 0 then
    LTmpdot := 0
  else if LTmpdot >= ANumdots then
    LTmpdot := ANumdots - 1;
  TVideoRoutines.V_DrawPatch((AX + 8) + (LTmpdot * 8 * AThermWidth) div ANumdots, AY, SCN_TMP,
    'M_THERMO', false);
end;

//==============================================================================
//
// M_StartMessage
//
//==============================================================================
class procedure TMenuLocalRoutines.M_StartMessage(const AStr: string; ARoutine: PmessageRoutine; const AInput: boolean);
begin
  TMenuLocalRoutines.messageLastMenuActive := TMenuRoutines.menuactive;
  TMenuLocalRoutines.messageToPrint := 1;
  TMenuLocalRoutines.messageString := AStr;
  if Assigned(ARoutine) then
    @TMenuLocalRoutines.messageRoutine := @ARoutine
  else
    TMenuLocalRoutines.messageRoutine := nil;
  TMenuLocalRoutines.messageNeedsInput := AInput;
  TScreenshotMenuState.mn_makescreenshot := true;
  TMenuRoutines.menuactive := true;
end;

//==============================================================================
// M_StringWidth
//
// Find string width from hu_font chars
//
//==============================================================================
class function TMenuRoutines.M_StringWidth(const AStr: string): integer;
var
  LI: integer;
  LC: integer;
begin
  result := 0;
  for LI := 1 to Length(AStr) do
  begin
    LC := Ord(TDelphiRoutines.toupper(AStr[LI])) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
      result := result + 4
    else
      result := result + THudRoutines.hu_font[LC].width;
  end;
end;

//==============================================================================
// M_StringHeight
//
// Find string height from hu_font chars
//
//==============================================================================
class function TMenuRoutines.M_StringHeight(const AStr: string): integer;
var
  LI: integer;
  LHeight: integer;
begin
  LHeight := THudRoutines.hu_font[0].height;

  result := LHeight;
  for LI := 1 to Length(AStr) do
    if AStr[LI] = #13 then
      result := result + LHeight;
end;

//==============================================================================
// M_WriteText
//
// Write a string using the hu_font
//
//==============================================================================
class function TMenuRoutines.M_WriteText(AX, AY: integer; const AStr: string): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(TDelphiRoutines.toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := THudRoutines.hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, THudRoutines.hu_font[LC], false);
    LCx := LCx + LW;
  end;

  result.x := LCx;
  result.y := LCy;
end;

//==============================================================================
//
// M_WriteWhiteText
//
//==============================================================================
class function TMenuRoutines.M_WriteWhiteText(AX, AY: integer; const AStr: string): menupos_t;
var
  LW: integer;
  LCh: integer;
  LC: integer;
  LCx: integer;
  LCy: integer;
  LLen: integer;
  LOldtranslation: PByteArray;
begin
  LLen := Length(AStr);
  if LLen = 0 then
  begin
    result.x := AX;
    result.y := AY;
    exit;
  end;

  LCh := 1;
  LCx := AX;
  LCy := AY;

  LOldtranslation := TVideoRoutines.v_translation;
  TVideoRoutines.v_translation := TWadRoutines.W_CacheLumpName('TRN_MENU', PU_STATIC);
  while true do
  begin
    if LCh > LLen then
      break;

    LC := Ord(AStr[LCh]);
    inc(LCh);

    if LC = 0 then
      break;

    if LC = 10 then
    begin
      LCx := AX;
      continue;
    end;

    if LC = 13 then
    begin
      LCy := LCy + 12;
      continue;
    end;

    LC := Ord(TDelphiRoutines.toupper(Chr(LC))) - Ord(HU_FONTSTART);
    if (LC < 0) or (LC >= HU_FONTSIZE) then
    begin
      LCx := LCx + 4;
      continue;
    end;

    LW := THudRoutines.hu_font[LC].width;
    if (LCx + LW) > 320 then
      break;
    TVideoRoutines.V_DrawPatch(LCx, LCy, SCN_TMP, THudRoutines.hu_font[LC], false);
    LCx := LCx + LW;
  end;
  TZoneRoutines.Z_ChangeTag(TVideoRoutines.v_translation, PU_CACHE);
  TVideoRoutines.v_translation := LOldtranslation;

  result.x := LCx;
  result.y := LCy;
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
class procedure TMenuRoutines.M_SetupNextMenu(AMenudef: Pmenu_t);
begin
  TMenuRoutines.currentMenu := AMenudef;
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
    // the names of the keys of the menu, which the game changes (issue #277): writable typed constant ({$J+}
    // of Doom32.inc), the same data as the old one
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
  end;

//==============================================================================
//
// M_KeyToString
//
//==============================================================================
class function TMenuLocalRoutines.M_KeyToString(const AK: integer): string;
begin
  result := TInputKeyNames.NameOf(AK);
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
class function TMenuLocalRoutines.M_BindingInfo(const ASlot: integer): Pbindinginfo_t;
begin
  if ASlot < Ord(kb_end) then
    result := @TMenuData.KeyBindingsInfo[ASlot]
  else
    result := @TMenuLocalRoutines.menuext.bindings[ASlot - Ord(kb_end)];
end;

//==============================================================================
//
// M_SetKeyBinding
//
//==============================================================================
class function TMenuLocalRoutines.M_SetKeyBinding(const ASlot: integer; AKey: integer): boolean;
var
  LI: integer;
  LOldk: integer;
begin
  if (ASlot < 0) or (ASlot >= M_NumBindings) then
  begin
    result := false;
    exit;
  end;

  if AKey = 16 then
    AKey := KEY_RSHIFT
  else if AKey = 17 then
    AKey := KEY_RCTRL
  else if AKey = 18 then
    AKey := KEY_RALT;

  result := AKey in [32..125,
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

  LOldk := M_BindingInfo(ASlot).pkey^;
  for LI := 0 to M_NumBindings - 1 do
    if LI <> ASlot then
     if M_BindingInfo(LI).pkey^ = AKey then
       M_BindingInfo(LI).pkey^ := LOldk;
  M_BindingInfo(ASlot).pkey^ := AKey;
end;

//==============================================================================
//
// M_DrawBindings
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawBindings(const AM: menu_t; const AStart, AStop: integer);
var
  LI: integer;
  LLen: integer;
  LS, LS2: string;
  LDrawkey: boolean;
begin
  M_DrawMenuPatch(81, 15, 'MENU_KEY');
  for LI := 0 to AStop - AStart - 1 do
  begin
    LS := string(M_BindingInfo(AStart + LI).text);
    if Assigned(TMenuLocalRoutines.menuext.bindingtext) then
    begin
      LS2 := TMenuLocalRoutines.menuext.bindingtext(LS);
      if LS2 <> '' then
        LS := LS2;
    end;
    LS := LS + ': ';
    LLen := TMenuRoutines.M_StringWidth(LS);
    TMenuRoutines.M_WriteText(AM.x, AM.y + AM.itemheight * LI, LS);
    LDrawkey := true;
    if TMenuLocalRoutines.bindkeyEnter then
      if LI = TMenuLocalRoutines.bindkeySlot - AStart then
        if (TGameSession.GameTic div 18) mod 2 <> 0 then
          LDrawkey := false;
    if LDrawkey then
      TMenuRoutines.M_WriteWhiteText(AM.x + LLen, AM.y + AM.itemheight * LI, M_KeyToString(M_BindingInfo(AStart + LI).pkey^));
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
        TMenuData.KeyBindingsInfo[Ord(kb_weapon0)].text := 'Kick/Hoig Reznator';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon1)].text := 'Pistol';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon2)].text := 'Tazer/Cryogun';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon3)].text := 'Uzi';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon4)].text := 'Photon ''zooka';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon5)].text := 'Stick';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon6)].text := 'Nuker';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon7)].text := 'Hoig Reznator';
      end;
    cg_chex, cg_chex2:
      begin
        TMenuData.KeyBindingsInfo[Ord(kb_weapon0)].text := 'Bootspoon/Super Bootspork';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon1)].text := 'Mini-zorcher';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon2)].text := 'Large zorcher';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon3)].text := 'Rapid zorcher';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon4)].text := 'Zorch propulsor';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon5)].text := 'Phasing zorcher';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon6)].text := 'LAZ Device';
        TMenuData.KeyBindingsInfo[Ord(kb_weapon7)].text := 'Super Bootspork';
      end;
  else
    TMenuData.KeyBindingsInfo[Ord(kb_weapon0)].text := 'Fists/Chainsaw';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon1)].text := 'Pistol';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon2)].text := 'Shotgun';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon3)].text := 'Chaingun';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon4)].text := 'Rocket launcher';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon5)].text := 'Plasma gun';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon6)].text := 'BFG 9000';
    TMenuData.KeyBindingsInfo[Ord(kb_weapon7)].text := 'Chainsaw';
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
class procedure TMenuLocalRoutines.M_KeyBindingSelect1(AChoice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := AChoice;

  TMenuLocalRoutines.saveOldkey := TMenuData.KeyBindingsInfo[AChoice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect2(AChoice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_lookup) + AChoice;

  TMenuLocalRoutines.saveOldkey := TMenuData.KeyBindingsInfo[Ord(kb_lookup) + AChoice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect3
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect3(AChoice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_weapon0) + AChoice;

  TMenuLocalRoutines.saveOldkey := TMenuData.KeyBindingsInfo[Ord(kb_weapon0) + AChoice].pkey^;
end;

//==============================================================================
//
// M_KeyBindingSelect4
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyBindingSelect4(AChoice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_am_gobigkey) + AChoice;

  TMenuLocalRoutines.saveOldkey := TMenuData.KeyBindingsInfo[Ord(kb_am_gobigkey) + AChoice].pkey^;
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
class procedure TMenuLocalRoutines.M_KeyBindingSelect5(AChoice: integer);
begin
  TMenuLocalRoutines.bindkeyEnter := true;

  TMenuLocalRoutines.bindkeySlot := Ord(kb_end) + AChoice;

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
  LHandle: file;
  LI: integer;
  LName: string;
  LAdesc: AnsiString;
  LNumread: integer;
begin
  for LI := 0 to Ord(load_end) - 1 do
  begin
    TTextFormatter.Sprintf(LName, TArgvRoutines.M_SaveFileName(TWadCheckRoutines.D_GetSavePath + TStringsState.SAVEGAMENAME) + '%d.dsg', [LI]);

    if not TDelphiRoutines.fopen(LHandle, LName, fOpenReadOnly) then
    begin
      TMenuLocalRoutines.savegamestrings[LI] := '';
      TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[LI], SizeOf(menuscreenbuffer_t));
      TMenuData.LoadMenu[LI].status := 0;
      continue;
    end;
    // The description is stored as 8 bit text
    SetLength(LAdesc, SAVESTRINGSIZE);
    BlockRead(LHandle, (@LAdesc[1])^, SAVESTRINGSIZE);
    TMenuLocalRoutines.savegamestrings[LI] := string(LAdesc);
    seek(LHandle, SAVESTRINGSIZE + SAVEVERSIONSIZE);
    BlockRead(LHandle, TMenuLocalRoutines.savegameshots[LI], SizeOf(menuscreenbuffer_t), LNumread);
    if LNumread <> SizeOf(menuscreenbuffer_t) then
      TDelphiRoutines.ZeroMemory(@TMenuLocalRoutines.savegameshots[LI], SizeOf(menuscreenbuffer_t));
    close(LHandle);
    TMenuData.LoadMenu[LI].status := 1;
  end;
end;

//==============================================================================
// M_DrawSaveLoadBorder
//
// Draw border for the savegame description
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawSaveLoadBorder(AX, AY: integer);
var
  LI: integer;
begin
  if Assigned(TMenuLocalRoutines.menuext.saveloadborder) then
    if TMenuLocalRoutines.menuext.saveloadborder(AX, AY) then
      exit;

  TVideoRoutines.V_DrawPatch(AX - 8, AY + 7, SCN_TMP, 'M_LSLEFT', false);

  for LI := 0 to 23 do
  begin
    TVideoRoutines.V_DrawPatch (AX, AY + 7, SCN_TMP, 'M_LSCNTR', false);
    AX := AX + 8;
  end;

  TVideoRoutines.V_DrawPatch(AX, AY + 7, SCN_TMP, 'M_LSRGHT', false);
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
class procedure TMenuLocalRoutines.M_DrawSaveLoadScreenShot(const AScreenshot: Pmenuscreenbuffer_t; const AMnpos: integer);
const
  SHOT_X = 320 - MN_SCREENSHOTWIDTH - 4;
  SHOT_Y = 34 - MN_SCREENSHOTHEIGHT div 2 - 4;
var
  LI, LX, LY, LSpos: integer;
  LB: byte;
  LPatchno: integer;
begin
  if not Assigned(AScreenshot) then
    exit;

  if not TImagingSaveThumbnailFormat.IsValid(AScreenshot^) then
  begin
    for LI := 0 to MN_SCREENSHOTSIZE - 1 do
      AScreenshot.data[LI] := TRendererData.aprox_black;
  end
  else
  begin
    for LI := 0 to MN_SCREENSHOTSIZE - 1 do
      if AScreenshot.data[LI] = 0 then
        AScreenshot.data[LI] := TRendererData.aprox_black;
  end;

  LPatchno := ss_patch;
  if LPatchno >= 0 then
    TVideoRoutines.V_DrawPatch(SHOT_X - 8, SHOT_Y + AMnpos * TMenuData.Loaddef.itemheight + TMenuData.Loaddef.itemheight div 2 - 3, SCN_TMP, LPatchno, false);

  // Draw screenshot starting at (SHOT_X,SHOT_Y) position
  for LY := 0 to MN_SCREENSHOTHEIGHT - 1 do
  begin
    LSpos := (LY + SHOT_Y + AMnpos * TMenuData.Loaddef.itemheight + TMenuData.Loaddef.itemheight div 2 - 1) * 320 + SHOT_X;
    for LX := 0 to MN_SCREENSHOTWIDTH - 1 do
    begin
      LB := AScreenshot.data[LY * MN_SCREENSHOTWIDTH + LX];
      if LB <> 0 then
        TVideoDataRoutines.screens[SCN_TMP][LSpos] := LB;
      inc(LSpos);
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
class function TMenuLocalRoutines.M_ExtLoadSave(const ASaving: boolean): boolean;
var
  LInfo: menuloadsave_t;
begin
  result := false;
  if not Assigned(TMenuLocalRoutines.menuext.loadsave) then
    exit;

  LInfo.saving := ASaving;
  LInfo.entering := ASaving and (TMenuLocalRoutines.saveStringEnter <> 0);
  LInfo.slot := TMenuLocalRoutines.saveSlot;
  LInfo.itemon := TMenuLocalRoutines.itemOn;
  LInfo.numslots := Ord(load_end);
  LInfo.descriptions := @TMenuLocalRoutines.savegamestrings;
  if ASaving then
    LInfo.screenshot := @TScreenshotMenuState.mn_screenshotbuffer
  else if (TMenuLocalRoutines.itemOn >= 0) and (TMenuLocalRoutines.itemOn < Ord(load_end)) then
    LInfo.screenshot := @TMenuLocalRoutines.savegameshots[TMenuLocalRoutines.itemOn]
  else
    LInfo.screenshot := nil;
  result := TMenuLocalRoutines.menuext.loadsave(LInfo);
end;

//==============================================================================
// M_DrawLoad
//
// M_LoadGame & Cie.
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawLoad;
var
  LI: integer;
begin
  if M_ExtLoadSave(false) then
    exit;

  M_DrawMenuPatch(72, TMenuData.LoadDef.y - 26, 'M_LOADG');
  for LI := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * LI);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * LI, TMenuLocalRoutines.savegamestrings[LI]);
    if TMenuLocalRoutines.itemon = LI then
      M_DrawSaveLoadScreenShot(@TMenuLocalRoutines.savegameshots[LI], LI);
  end;
end;

//==============================================================================
// M_LoadSelect
//
// User wants to load this game
//
//==============================================================================
class procedure TMenuLocalRoutines.M_LoadSelect(AChoice: integer);
var
  LName: string;
begin
  TTextFormatter.Sprintf(LName, TArgvRoutines.M_SaveFileName(TWadCheckRoutines.D_GetSavePath + TStringsState.SAVEGAMENAME) + '%d.dsg', [AChoice]);
  TGameRoutines.G_LoadGame(LName);
  M_ClearMenus;
end;

//==============================================================================
// M_LoadGame
//
// Selected from DOOM menu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_LoadGame(AChoice: integer);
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
  LI: integer;
begin
  if M_ExtLoadSave(true) then
    exit;

  M_DrawMenuPatch(72, TMenuData.LoadDef.y - 28, 'M_SAVEG');
  for LI := 0 to Ord(load_end) - 1 do
  begin
    M_DrawSaveLoadBorder(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * LI);
    TMenuRoutines.M_WriteText(TMenuData.LoadDef.x, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * LI, TMenuLocalRoutines.savegamestrings[LI]);
    if TMenuLocalRoutines.itemon = LI then
      M_DrawSaveLoadScreenShot(@TScreenshotMenuState.mn_screenshotbuffer, LI);
  end;

  if TMenuLocalRoutines.saveStringEnter <> 0 then
  begin
    LI := TMenuRoutines.M_StringWidth(TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot]);
    if (TGameSession.GameTic div 18) mod 2 = 0 then
      TMenuRoutines.M_WriteText(TMenuData.LoadDef.x + LI, TMenuData.LoadDef.y + TMenuData.LoadDef.itemheight * TMenuLocalRoutines.saveSlot, '_');
  end;
end;

//==============================================================================
// M_DoSave
//
// M_Responder calls this when user is finished
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DoSave(ASlot: integer);
begin
  TGameRoutines.G_SaveGame(ASlot, TMenuLocalRoutines.savegamestrings[ASlot]);
  M_ClearMenus;

  // PICK QUICKSAVE SLOT YET?
  if TMenuLocalRoutines.quickSaveSlot = -2 then
    TMenuLocalRoutines.quickSaveSlot := ASlot;
end;

//==============================================================================
// M_SaveSelect
//
// User wants to save. Start string input for M_Responder
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SaveSelect(AChoice: integer);
var
  LS: string;
  LI: integer;
  LC: char;
begin
  // we are going to be intercepting all chars
  TMenuLocalRoutines.saveStringEnter := 1;

  TMenuLocalRoutines.saveSlot := AChoice;
  TMenuLocalRoutines.saveOldString := TMenuLocalRoutines.savegamestrings[AChoice];
  // JVAL 21/4/2017
  if TMenuRoutines.keepsavegamename then
  begin
    LS := '';
    for LI := 1 to Length(TMenuLocalRoutines.savegamestrings[AChoice]) do
    begin
      LC := TMenuLocalRoutines.savegamestrings[AChoice][LI];
      if LC in [#0, #13, #10, ' '] then
        Break
      else
        LS := LS + LC;
    end;
    TMenuLocalRoutines.savegamestrings[AChoice] := LS;
  end
  else if TMenuLocalRoutines.savegamestrings[AChoice] <> '' then
    TMenuLocalRoutines.savegamestrings[AChoice] := '';
  TMenuLocalRoutines.saveCharIndex := Length(TMenuLocalRoutines.savegamestrings[AChoice]);
end;

//==============================================================================
// M_SaveGame
//
// Selected from DOOM menu
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SaveGame(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_StartSound(AOrigin: pointer; ASfx_id: integer);
begin
  if TGameSession.GameState = GS_ENDOOM then
    exit;
  TSoundRoutines.S_StartSound(AOrigin, ASfx_id);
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
class procedure TMenuLocalRoutines.M_QuickSaveResponse(ACh: integer);
begin
  if ACh = Ord('y') then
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
  LTempstring: string;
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

  TTextFormatter.Sprintf(LTempstring, TDoomTexts.QSPROMPT + #13#10 + TDoomTexts.PRESSYN, [TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
  M_StartMessage(LTempstring, @M_QuickSaveResponse, true);
end;

//==============================================================================
// M_QuickLoadResponse
//
// M_QuickLoad
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuickLoadResponse(ACh: integer);
begin
  if ACh = Ord('y') then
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
  LTempstring: string;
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

  TTextFormatter.Sprintf(LTempstring, TDoomTexts.QLPROMPT + #13#10 + TDoomTexts.PRESSYN, [TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.quickSaveSlot]]);
  M_StartMessage(LTempstring, @M_QuickLoadResponse, true);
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
  if Assigned(TMenuLocalRoutines.menuext.helppage) then
    if TMenuLocalRoutines.menuext.helppage(1) then
      exit;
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
  if Assigned(TMenuLocalRoutines.menuext.helppage) then
    if TMenuLocalRoutines.menuext.helppage(2) then
      exit;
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
class procedure TMenuLocalRoutines.M_ChangeDogs(AChoice: integer);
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
  LPpos: menupos_t;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_COM');

  TGameSession.dogs := TDelphiRoutines.GetIntegerInRange(TGameSession.dogs, 0, MAXPLAYERS - 1);
  LPpos := TMenuRoutines.M_WriteText(TMenuData.CompatibilityDef.x, TMenuData.CompatibilityDef.y + TMenuData.CompatibilityDef.itemheight * Ord(cmp_dogs), 'Dogs (Marine Best Friend): ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TDelphiRoutines.itoa(TGameSession.dogs));
end;

const
  mkeyboardmodes: array[0..3] of string = ('ARROWS', 'WASD', 'ESDF', 'CUSTOM');
  mmouseyoptions: array[boolean] of string = ('FREE LOOK', 'PLAYER MOVE');

//==============================================================================
//
// M_SetKeyboardMode
//
//==============================================================================
class procedure TMenuRoutines.M_SetKeyboardMode(const AMode: integer);
begin
  if AMode = 0 then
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
  else if AMode = 1 then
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
  else if AMode = 2 then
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
    TMenuLocalRoutines.menuext.keyboardmode(AMode);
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
class procedure TMenuLocalRoutines.M_KeyboardModeArrows(AChoice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(0);
end;

//==============================================================================
//
// M_KeyboardModeWASD
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardModeWASD(AChoice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(1);
end;

//==============================================================================
//
// M_KeyboardModeESDF
//
//==============================================================================
class procedure TMenuLocalRoutines.M_KeyboardModeESDF(AChoice: integer);
begin
  TMenuRoutines.M_SetKeyboardMode(2);
end;

//==============================================================================
//
// M_SwitchKeyboardMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchKeyboardMode(AChoice: integer);
var
  LOld: integer;
begin
  LOld := M_GetKeyboardMode;
  case LOld of
    0: M_KeyboardModeWASD(AChoice);
    1: M_KeyboardModeESDF(AChoice);
  else
    M_KeyboardModeArrows(AChoice);
  end;
end;

//==============================================================================
//
// M_CmdKeyboardMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_CmdKeyboardMode(const AParm1, AParm2: string);
var
  LWrongparms: boolean;
  LSparm1: string;
begin
  LWrongparms := false;

  if (AParm1 = '') or (AParm2 <> '') then
    LWrongparms := true;

  LSparm1 := TDelphiRoutines.strupper(AParm1);

  if (AParm1 <> '0') and (AParm1 <> '1') and (AParm1 <> '2') and
     (LSparm1 <> 'ARROWS') and (LSparm1 <> 'WASD') and (LSparm1 <> 'ESDF') then
    LWrongparms := true;

  if LWrongparms then
  begin
    TConsolePrinter.Printf('Specify the keyboard mode:'#13#10);
    TConsolePrinter.Printf('  0: Arrows'#13#10);
    TConsolePrinter.Printf('  1: WASD'#13#10);
    TConsolePrinter.Printf('  2: ESDF'#13#10);
    exit;
  end;

  if (AParm1 = '0') or (LSparm1 = 'ARROWS') then
    TMenuRoutines.M_SetKeyboardMode(0)
  else if (AParm1 = '1') or (LSparm1 = 'WASD') then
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
  LPpos: menupos_t;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_CON');

  LPpos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(cttl_mousemove), 'Y mouse axis: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, mmouseyoptions[TGameDefState.mousemove]);

  TGameSession.autorunmode := TDelphiRoutines.GetIntegerInRange(TGameSession.autorunmode, 0, 2);
  LPpos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_autorun), 'Always run: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, mautorunstrings[TGameSession.autorunmode]);

  LPpos := TMenuRoutines.M_WriteText(TMenuData.ControlsDef.x, TMenuData.ControlsDef.y + TMenuData.ControlsDef.itemheight * Ord(ctrl_keyboardmode), 'Keyboard preset: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, mkeyboardmodes[M_GetKeyboardMode]);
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
  LPpos: menupos_t;
begin
  M_DrawMenuPatch(108, 15, 'M_OPTTTL');
  M_DrawMenuPatch(20, 48, 'MENU_SYS');

  M_Screenshot.FixFormat;
  LPpos := TMenuRoutines.M_WriteText(TMenuData.SystemDef.x, TMenuData.SystemDef.y + TMenuData.SystemDef.itemheight * Ord(sys_screenshottype), 'Screenshot format: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TMiscState.screenshotformat);
end;

//==============================================================================
//
// M_OptionsSound
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSound(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SoundDef);
end;

//==============================================================================
//
// M_SoundVolume
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SoundVolume(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SoundVolDef);
end;

//==============================================================================
//
// M_OptionsConrols
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsConrols(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ControlsDef);
end;

//==============================================================================
//
// M_OptionsSensitivity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSensitivity(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SensitivityDef);
end;

//==============================================================================
//
// M_YMouseAxis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_YMouseAxis(AChoice: integer);
begin
  TGameDefState.mousemove := not TGameDefState.mousemove;
end;

//==============================================================================
//
// M_OptionsAutorun
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsAutorun(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_OptionsCompatibility(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.CompatibilityDef);
end;

//==============================================================================
//
// M_OptionsSystem
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsSystem(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.SystemDef);
end;

//==============================================================================
//
// M_OptionsGeneral
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsGeneral(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsGeneralDef);
end;

//==============================================================================
//
// M_OptionsDisplay
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplay(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayDef);
end;

//==============================================================================
//
// M_OptionsDisplayDetail
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayDetail(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayDetailDef);
end;

//==============================================================================
//
// M_SetVideoMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SetVideoMode(AChoice: integer);
var
  LIdx: integer;
begin
  LIdx := M_DisplayModes.NearestIndex(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);
  if LIdx >= 0 then
    TMenuLocalRoutines.mdisplaymode_idx := LIdx;
  TMenuData.OptionsDisplayVideoModeDef.lastOn := 0;
  TMenuLocalRoutines.itemOn := 0;
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayVideoModeDef);
end;

//==============================================================================
//
// M_OptionsDisplayAutomap
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAutomap(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAutomapDef);
end;

//==============================================================================
//
// M_OptionsDisplayAppearance
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAppearance(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAppearanceDef);
end;

//==============================================================================
//
// M_OptionAspectRatio
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionAspectRatio(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAspectRatioDef);
end;

//==============================================================================
//
// M_OptionCameraShift
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionCameraShift(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayCameraDef);
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// M_OptionsDisplayLightmap
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayLightmap(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsLightmapDef);
end;
{$ENDIF}

//==============================================================================
//
// M_OptionsDisplayUncappedFrameRate
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayUncappedFrameRate(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsUncappedFrameRateDef);
end;

//==============================================================================
//
// M_ChangeCameraXY
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeCameraXY(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ChangeCameraZ(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_SwitchForcedAspectRatio(AChoice: integer);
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
  LAsp: single;
  LI: integer;
  LDiff, LTest, LMx: single;
  LAr, LPar: string;
begin
  result := 0;

  LAsp := TRendererAspect.R_ForcedAspect;
  if LAsp < 1.0 then
    exit;

  LMx := 100000000.0;

  for LI := 1 to NUMSTRASPECTRATIOS - 1 do
  begin
    TDelphiRoutines.splitstring(straspectratios[LI], LAr, LPar, [':', '/']);
    if LPar = '' then
      LTest := TDelphiRoutines.atof(LAr)
    else
      LTest := TDelphiRoutines.atof(LAr) / TDelphiRoutines.atof(LPar);
    LDiff := TDelphiRoutines.fabs(LTest - LAsp);
    if LDiff = 0 then
    begin
      result := LI;
      exit;
    end;
    if LDiff < LMx then
    begin
      result := LI;
      LMx := LDiff;
    end;
  end;
end;

//==============================================================================
//
// M_OptionsDisplayAdvanced
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayAdvanced(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayAdvancedDef);
end;

//==============================================================================
//
// M_OptionsDisplay32bit
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplay32bit(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplay32bitDef);
end;

{$IFDEF OPENGL}

//==============================================================================
//
// M_OptionsDisplayOpenGL
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGL(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLModels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLModels(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLModelsDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLVoxels
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLVoxels(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLVoxelsDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLFilter
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLFilter(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLFilterDef);
end;

//==============================================================================
//
// M_OptionsDisplayOpenGLFog
//
//==============================================================================
class procedure TMenuLocalRoutines.M_OptionsDisplayOpenGLFog(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDisplayOpenGLFogDef);
end;
{$ENDIF}

//==============================================================================
//
// M_SfxVol
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SfxVol(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_MusicVol(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_NewGame(AChoice: integer);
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
class procedure TMenuRoutines.M_AddEpisode(const AMap: string; const AGfx: string; const ATxt: string; const AAlpha: char);
var
  LEpisd, LMapnum: integer;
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
  TGameRoutines.G_ValidateMapName(AMap, @LEpisd, @LMapnum);
  TMenuLocalRoutines.EpiMenuEpi[TMenuData.EpiDef.numitems] := LEpisd;
  TMenuLocalRoutines.EpiMenuMap[TMenuData.EpiDef.numitems] := LMapnum;
  if AGfx = '' then
    TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].name := '-'
  else
    TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].name := AGfx;
  TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].alttext := ShortString(ATxt);
  TMenuData.EpisodeMenu[TMenuData.EpiDef.numitems].alphaKey := AAlpha;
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
class procedure TMenuLocalRoutines.M_VerifyNightmare(ACh: integer);
begin
  if ACh <> Ord('y') then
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
class procedure TMenuLocalRoutines.M_ChooseSkill(AChoice: integer);
begin
  if AChoice = Ord(newg_nightmare) then
  begin
    M_StartMessage(TDoomTexts.SNIGHTMARE + #13#10 + TDoomTexts.PRESSYN, @M_VerifyNightmare, true);
    exit;
  end;

  TMainRoutines.defaultskill := AChoice;

  if not TMenuRoutines.EpiCustom then
    TGameRoutines.G_DeferedInitNew(skill_t(AChoice), TMenuLocalRoutines.epi + 1, 1)
  else
    TGameRoutines.G_DeferedInitNew(skill_t(AChoice), TMenuLocalRoutines.EpiMenuEpi[TMenuLocalRoutines.epi], TMenuLocalRoutines.EpiMenuMap[TMenuLocalRoutines.epi]);
  M_ClearMenus;
end;

//==============================================================================
//
// M_Episode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_Episode(AChoice: integer);
begin
  if not TMenuRoutines.EpiCustom then
  begin
    if (TGameStatState.gamemode = shareware) and (AChoice <> 0) then
    begin
      M_StartMessage(TDoomTexts.SWSTRING + #13#10 + TDoomTexts.PRESSKEY, nil, false);
      TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef1);
      exit;
    end;

    // Yet another hack...
    if (TGameStatState.gamemode = registered) and (AChoice > 2) then
    begin
      I_Warning('M_Episode(): 4th episode requires UltimateDOOM'#13#10);
      AChoice := 0;
    end;

    if TGameDefState.oldsharewareversion then
      TMenuData.NewDef.numitems := Ord(newg_nightmare); // No nightmare in old shareware shareware
  end;

  TMenuLocalRoutines.epi := AChoice;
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
  LLump: integer;
begin
  if M_ExtPatch(52, 15, 'M_DISOPT') then
    exit;

  LLump := TWadRoutines.W_CheckNumForName('M_DISOPT');
  if LLump >= 0 then
    TVideoRoutines.V_DrawPatch(52, 15, SCN_TMP, LLump, false)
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
  TTextFormatter.Sprintf(LText, '%s (%dx%dx%s)', [detailStrings[TRendererHires.detailLevel], TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT,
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
  TTextFormatter.Sprintf(LText, '(%dx%d)', [M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height]);
  TMenuRoutines.M_WriteWhiteText(LPosition.x, LPosition.y, LText);

  M_DrawThermo(
    TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * (Ord(odm_screensize) + 1), 30, TMenuLocalRoutines.mdisplaymode_idx, M_DisplayModes.Count);

  if (M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width = TGameDefState.SCREENWIDTH) and (M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height = TGameDefState.SCREENHEIGHT) then
    LText := 'No change'
  else
    TTextFormatter.Sprintf(LText, 'Set video mode to %dx%d...', [M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Width, M_DisplayModes.Modes[TMenuLocalRoutines.mdisplaymode_idx].Height]);
  TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayVideoModeDef.x, TMenuData.OptionsDisplayVideoModeDef.y + TMenuData.OptionsDisplayVideoModeDef.itemheight * Ord(odm_setvideomode), LText);
end;

//==============================================================================
//
// M_SwitchShadeMode
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SwitchShadeMode(AChoice: integer);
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayAppearanceDef.x, TMenuData.OptionsDisplayAppearanceDef.y + TMenuData.OptionsDisplayAppearanceDef.itemheight * Ord(od_shademenubackground), 'Menu background: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, menubackrounds[TMenuRoutines.shademenubackground mod 3]);
end;

//==============================================================================
//
// M_AutomapTraceSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_AutomapTraceSize(AChoice: integer);
begin
  case AChoice of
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;
  M_DrawMenuPatch(20, 48, 'MENU_ASP');

  TMenuLocalRoutines.aspectratioidx := _nearest_aspect_index;
  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayAspectRatioDef.x, TMenuData.OptionsDisplayAspectRatioDef.y + TMenuData.OptionsDisplayAspectRatioDef.itemheight * Ord(oda_forceaspectratio), 'Force Aspect Ratio: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, straspectratios[_nearest_aspect_index]);
end;

//==============================================================================
//
// M_DrawOptionsDisplayCamera
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawOptionsDisplayCamera;
var
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;
  M_DrawMenuPatch(20, 48, 'MENU_CAM');

  TRendererCameras.chasecamera_viewxy := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewxy, CHASECAMERA_XY_MIN, CHASECAMERA_XY_MAX);
  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraxy), 'Chase Camera XY position: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewxy));

  TRendererCameras.chasecamera_viewz := TDelphiRoutines.ibetween(TRendererCameras.chasecamera_viewz, CHASECAMERA_Z_MIN, CHASECAMERA_Z_MAX);
  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayCameraDef.x, TMenuData.OptionsDisplayCameraDef.y + TMenuData.OptionsDisplayCameraDef.itemheight * Ord(odc_chasecameraz), 'Chase Camera Z position: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TDelphiRoutines.itoa(TRendererCameras.chasecamera_viewz));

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
class procedure TMenuLocalRoutines.M_ChangeLightmapColorIntensity(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ChangeLightmapFadeoutFunc(AChoice: integer);
begin
  TRendererSoftLights.r_lightmapfadeoutfunc :=  (TRendererSoftLights.r_lightmapfadeoutfunc + 1) mod NUMLIGHTMAPFADEOUTFUNCS;
end;

//==============================================================================
//
// M_ChangeLightmapLightWidthFactor
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeLightmapLightWidthFactor(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ChangeLightmapVoxelAccuracy(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_LightmapDefaults(AChoice: integer);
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;
  M_DrawMenuPatch(20, 48, 'MENU_LIG');

  TRendererVoxels.r_voxellightmapaccuracy := TDelphiRoutines.ibetween(TRendererVoxels.r_voxellightmapaccuracy, 0, 2);

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapvoxelaccuracy), 'Voxel illumination accuracy: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, strlightmapvoxelaccuracy[TRendererVoxels.r_voxellightmapaccuracy]);

  TRendererSoftLights.r_lightmapfadeoutfunc := TDelphiRoutines.ibetween(TRendererSoftLights.r_lightmapfadeoutfunc, 0, NUMLIGHTMAPFADEOUTFUNCS - 1);
  TMenuLocalRoutines.lightmapcolorintensityidx := (TRendererSoftLights.lightmapcolorintensity - 32) div 8;

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightmapfunc), 'Fadeout function: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, strlightmapfadefunc[TRendererSoftLights.r_lightmapfadeoutfunc]);

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_colorintensity), 'Color intensity: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightmapcolorintensity * 100) div DEFLMCOLORSENSITIVITY) + '%');
  M_DrawThermo(
    TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * (Ord(ol_colorintensity) + 1), 21, TMenuLocalRoutines.lightmapcolorintensityidx, (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div 8 + 1);

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsLightmapDef.x, TMenuData.OptionsLightmapDef.y + TMenuData.OptionsLightmapDef.itemheight * Ord(ol_lightwidthfactor), 'Distance from source: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TDelphiRoutines.itoa((TRendererSoftLights.lightwidthfactor * 100) div DEFLIGHTWIDTHFACTOR) + '%');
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplay32bitDef.x, TMenuData.OptionsDisplay32bitDef.y + TMenuData.OptionsDisplay32bitDef.itemheight * Ord(od_flatfiltering),
    'Flat filtering: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, flatfilteringstrings[TRendererHires.extremeflatfiltering]);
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
class procedure TMenuLocalRoutines.M_ChangeVoxelOptimization(AChoice: integer);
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;

  TGlVoxelRoutines.vx_maxoptimizerpasscount := TDelphiRoutines.GetIntegerInRange(TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayOpenGLVoxelsDef.x, TMenuData.OptionsDisplayOpenGLVoxelsDef.y + TMenuData.OptionsDisplayOpenGLVoxelsDef.itemheight * Ord(od_glv_optimize), 'Voxel mesh optimization: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, str_voxeloptimizemethod[TGlVoxelRoutines.vx_maxoptimizerpasscount]);
end;

//==============================================================================
//
// M_ChangeTextureFiltering
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeTextureFiltering(AChoice: integer);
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
  LPpos: menupos_t;
begin
  M_DrawDisplayOptions;

  LPpos := TMenuRoutines.M_WriteText(TMenuData.OptionsDisplayOpenGLFilterDef.x, TMenuData.OptionsDisplayOpenGLFilterDef.y + TMenuData.OptionsDisplayOpenGLFilterDef.itemheight * Ord(od_glf_texture_filter), 'Filter: ');
  TMenuRoutines.M_WriteWhiteText(LPpos.x, LPpos.y, TGlDefsState.gl_tex_filter_string);
end;

//==============================================================================
//
// _ChangeFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines._ChangeFogDensity(AChoice: integer; var ADensity: integer);
begin
  ADensity := TDelphiRoutines.GetIntegerInRange(ADensity, TMenuLocalRoutines.fogdensities[0], TMenuLocalRoutines.fogdensities[NUMFOGDENSITIES - 1]);
  if AChoice = 0 then
    ADensity := ADensity - 25
  else
    ADensity := ADensity + 25;
  ADensity := TDelphiRoutines.GetIntegerInRange(ADensity, TMenuLocalRoutines.fogdensities[0], TMenuLocalRoutines.fogdensities[NUMFOGDENSITIES - 1]);
end;

//==============================================================================
//
// M_ChangeFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeFogDensity(AChoice: integer);
begin
  _ChangeFogDensity(AChoice, TGlDefsState.fog_density);
end;

//==============================================================================
//
// M_ChangeWhiteFogDensity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeWhiteFogDensity(AChoice: integer);
begin
  _ChangeFogDensity(AChoice, TGlDefsState.white_fog_density);
end;

//==============================================================================
//
// _fog_thermo_index
//
//==============================================================================
class function TMenuLocalRoutines._fog_thermo_index(const ADensity: integer): integer;
var
  LI: integer;
  LDist: integer;
  LMx: integer;
begin
  LMx := MAXINT;
  result := 0;
  for LI := 0 to NUMFOGDENSITIES - 1 do
  begin
    LDist := abs(ADensity - TMenuLocalRoutines.fogdensities[LI]);
    if LDist < LMx then
    begin
      result := LI;
      LMx := LDist;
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
class procedure TMenuLocalRoutines.M_Options(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.OptionsDef);
end;

//==============================================================================
// M_ChangeMessages
//
//      Toggle messages on/off
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeMessages(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_EndGameResponse(ACh: integer);
begin
  if ACh <> Ord('y') then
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
class procedure TMenuLocalRoutines.M_EndGame(AChoice: integer);
begin
  M_CmdEndGame;
end;

//==============================================================================
//
// M_ReadThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadThis(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef1);
end;

//==============================================================================
//
// M_ReadThis2
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ReadThis2(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.ReadDef2);
end;

//==============================================================================
//
// M_FinishReadThis
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishReadThis(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_FinishReadExtThis(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_QuitResponse(ACh: integer);
begin
  if ACh <> Ord('y') then
    exit;

  M_CmdQuit;
end;

class function TMenuLocalRoutines.M_SelectEndMessage: string;
var
  LSl: TDStringList;
begin
  LSl := TDStringList.Create;

  if TGameStatState.gamemission = doom then
  begin
    LSl.Add(TStringsState.endmsg[0]);
    LSl.Add(TStringsState.endmsg[1]);
    LSl.Add(TStringsState.endmsg[2]);
    LSl.Add(TStringsState.endmsg[3]);
    LSl.Add(TStringsState.endmsg[4]);
    LSl.Add(TStringsState.endmsg[5]);
    LSl.Add(TStringsState.endmsg[6]);
    LSl.Add(TStringsState.endmsg[7]);
  end
  else
  begin
    LSl.Add(TStringsState.endmsg[0]);
    LSl.Add(TStringsState.endmsg[8]);
    LSl.Add(TStringsState.endmsg[9]);
    LSl.Add(TStringsState.endmsg[10]);
    LSl.Add(TStringsState.endmsg[11]);
    LSl.Add(TStringsState.endmsg[12]);
    LSl.Add(TStringsState.endmsg[13]);
    LSl.Add(TStringsState.endmsg[14]);
  end;

  if TStringsState.vulgarquitmessages then
  begin
    LSl.Add(TStringsState.endmsg[15]);
    LSl.Add(TStringsState.endmsg[16]);
    LSl.Add(TStringsState.endmsg[17]);
    LSl.Add(TStringsState.endmsg[18]);
    LSl.Add(TStringsState.endmsg[19]);
    LSl.Add(TStringsState.endmsg[20]);
    LSl.Add(TStringsState.endmsg[21]);
  end;

  Result := LSl[TGameSession.GameTic mod LSl.Count];

  LSl.Free;
end;

//==============================================================================
//
// M_QuitDOOM
//
//==============================================================================
class procedure TMenuLocalRoutines.M_QuitDOOM(AChoice: integer);
begin
  // We pick index 0 which is language sensitive,
  //  or one at random, between 1 and maximum number.
  if TGameStatState.language <> english then
    TTextFormatter.Sprintf(TMenuLocalRoutines.endstring, '%s'#13#10#13#10 + TDoomTexts.DOSY, [TStringsState.endmsg[0]])
  else
    TTextFormatter.Sprintf(TMenuLocalRoutines.endstring,'%s'#13#10#13#10 + TDoomTexts.DOSY, [M_SelectEndMessage]);

  M_StartMessage(TMenuLocalRoutines.endstring, @M_QuitResponse, true);
end;

//==============================================================================
//
// M_ChangeSensitivity
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ChangeSensitivity(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ChangeSensitivityX(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ChangeSensitivityY(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_KeyBindings(AChoice: integer);
begin
  TMenuRoutines.M_SetupNextMenu(@TMenuData.KeyBindingsDef1);
end;

//==============================================================================
//
// M_ScreenShotCmd
//
//==============================================================================
class procedure TMenuLocalRoutines.M_ScreenShotCmd(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_ChangeDetail(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_ChangeScreenSize(AChoice: integer);
begin
  case AChoice of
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
class procedure TMenuLocalRoutines.M_ApplyScreenSize(AChoice: integer);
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
class procedure TMenuLocalRoutines.M_ChangeFlatFiltering(AChoice: integer);
begin
  TConsoleCommandRoutines.C_ExecuteCmd('extremeflatfiltering', TMiscState.yesnoStrings[not TRendererHires.extremeflatfiltering]);
end;

//==============================================================================
//
// M_BoolCmd
//
//==============================================================================
class procedure TMenuLocalRoutines.M_BoolCmd(AChoice: integer);
var
  LS: string;
begin
  LS := TMenuRoutines.currentMenu.menuitems[AChoice].cmd;
  if length(LS) = 0 then
    I_Error('M_BoolCmd(): Unknown option');
  TConsoleCommandRoutines.C_ExecuteCmd(LS, TMiscState.yesnoStrings[not TMenuRoutines.currentMenu.menuitems[AChoice].pBoolVal^]);
end;

//==============================================================================
//
// M_BoolCmdSetSize
//
//==============================================================================
class procedure TMenuLocalRoutines.M_BoolCmdSetSize(AChoice: integer);
begin
  M_BoolCmd(AChoice);
  TRendererMain.setsizeneeded := true;
end;

//==============================================================================
//
// M_SizeDisplay
//
//==============================================================================
class procedure TMenuLocalRoutines.M_SizeDisplay(AChoice: integer);
begin
  case AChoice of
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
class function TMenuRoutines.M_Responder(AEv: Pevent_t): boolean;
var
  LCh: integer;
  LI: integer;
  LPalette: PByteArray;
begin
  if TGameSession.GameState = GS_ENDOOM then
  begin
    result := false;
    exit;
  end;

  if (AEv.data1 = KEY_RALT) or (AEv.data1 = KEY_LALT) then
  begin
    TMenuLocalRoutines.m_altdown := AEv._type = ev_keydown;
    result := false;
    exit;
  end;

  LCh := -1;

  if (AEv._type = ev_joystick) and (TMenuLocalRoutines.joywait < TSystemRoutines.I_GetTime) then
  begin
    if AEv.data3 < 0 then
    begin
      LCh := KEY_UPARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end
    else if AEv.data3 > 0 then
    begin
      LCh := KEY_DOWNARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;

    if AEv.data2 < 0 then
    begin
      LCh := KEY_LEFTARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 2;
    end
    else if AEv.data2 > 0 then
    begin
      LCh := KEY_RIGHTARROW;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 2;
    end;

    if AEv.data1 and 1 <> 0 then
    begin
      LCh := KEY_ENTER;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;
    if AEv.data1 and 2 <> 0 then
    begin
      LCh := KEY_BACKSPACE;
      TMenuLocalRoutines.joywait := TSystemRoutines.I_GetTime + 5;
    end;
  end
  else if (AEv._type = ev_mouse) and (TMenuLocalRoutines.mousewait < TSystemRoutines.I_GetTime) then
  begin
    TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mmousey + AEv.data3;
    if TMenuLocalRoutines.mmousey < TMenuLocalRoutines.mlasty - 30 then
    begin
      LCh := KEY_DOWNARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlasty := TMenuLocalRoutines.mlasty - 30;
      TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mlasty;
    end
    else if TMenuLocalRoutines.mmousey > TMenuLocalRoutines.mlasty + 30 then
    begin
      LCh := KEY_UPARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlasty := TMenuLocalRoutines.mlasty + 30;
      TMenuLocalRoutines.mmousey := TMenuLocalRoutines.mlasty;
    end;

    TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mmousex + AEv.data2;
    if TMenuLocalRoutines.mmousex < TMenuLocalRoutines.mlastx - 30 then
    begin
      LCh := KEY_LEFTARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlastx := TMenuLocalRoutines.mlastx - 30;
      TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mlastx;
    end
    else if TMenuLocalRoutines.mmousex > TMenuLocalRoutines.mlastx + 30 then
    begin
      LCh := KEY_RIGHTARROW;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 5;
      TMenuLocalRoutines.mlastx := TMenuLocalRoutines.mlastx + 30;
      TMenuLocalRoutines.mmousex := TMenuLocalRoutines.mlastx;
    end;

    if AEv.data1 and 1 <> 0 then
    begin
      LCh := KEY_ENTER;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 15;
    end;

    if AEv.data1 and 2 <> 0 then
    begin
      LCh := KEY_BACKSPACE;
      TMenuLocalRoutines.mousewait := TSystemRoutines.I_GetTime + 15;
    end
  end
  else if AEv._type = ev_keydown then
    LCh := AEv.data1;

  if LCh = -1 then
  begin
    result := false;
    exit;
  end;

  // A game with its own text input in a menu (Radix: the name of the pilot)
  if TMenuRoutines.menuactive and Assigned(TMenuLocalRoutines.menuext.responder) then
    if TMenuLocalRoutines.menuext.responder(LCh) then
    begin
      result := true;
      exit;
    end;

  // Save Game string input
  if TMenuLocalRoutines.saveStringEnter <> 0 then
  begin
    case LCh of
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
        LCh := Ord(TDelphiRoutines.toupper(Chr(LCh)));
        if LCh <> 32 then
        if (LCh - Ord(HU_FONTSTART) < 0) or (LCh - Ord(HU_FONTSTART) >= HU_FONTSIZE) then
        else
        begin
          if (LCh >= 32) and (LCh <= 127) and
             (TMenuLocalRoutines.saveCharIndex < SAVESTRINGSIZE - 1) and
             (M_StringWidth(TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot]) < (SAVESTRINGSIZE - 2) * 8) then
          begin
            inc(TMenuLocalRoutines.saveCharIndex);
            TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] := TMenuLocalRoutines.savegamestrings[TMenuLocalRoutines.saveSlot] + Chr(LCh);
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
    case LCh of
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
      TMenuLocalRoutines.M_SetKeyBinding(TMenuLocalRoutines.bindkeySlot, LCh);
      TMenuLocalRoutines.bindkeyEnter := false;
    end;
    result := true;
    exit;
  end;

  // Take care of any messages that need input
  if TMenuLocalRoutines.messageToPrint <> 0 then
  begin
    if TMenuLocalRoutines.messageNeedsInput and not ((LCh = Ord(' ')) or (LCh = Ord('n')) or (LCh = Ord('y')) or (LCh = KEY_ESCAPE)) then
    begin
      result := false;
      exit;
    end;

    TMenuRoutines.menuactive := TMenuLocalRoutines.messageLastMenuActive;
    TMenuLocalRoutines.messageToPrint := 0;
    if Assigned(TMenuLocalRoutines.messageRoutine) then
      TMenuLocalRoutines.messageRoutine(LCh);

    result := true;

    if TSystemRoutines.I_GameFinished then
      exit;

    TMenuRoutines.menuactive := false;
    TMenuLocalRoutines.M_SwtchxSound;
    exit;
  end;

  // F-Keys
  if not TMenuRoutines.menuactive then
    case LCh of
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
          LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
          TVideoRoutines.V_SetDisplayPalette(LPalette);
          TVideoRoutines.V_SetPalette(LPalette);
          TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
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
    if LCh = KEY_ESCAPE then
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
  case LCh of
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
        else if (Assigned(TMenuRoutines.currentMenu.leftMenu)) and not (AEv._type in [ev_mouse, ev_joystick]) then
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
        else if (Assigned(TMenuRoutines.currentMenu.rightMenu)) and not (AEv._type in [ev_mouse, ev_joystick]) then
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
        else if Assigned(TMenuRoutines.currentMenu.prevMenu) then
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
      for LI := TMenuLocalRoutines.itemOn + 1 to TMenuRoutines.currentMenu.numitems - 1 do
        if TMenuRoutines.currentMenu.menuitems[LI].alphaKey = Chr(LCh) then
        begin
          TMenuLocalRoutines.itemOn := LI;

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
      for LI := 0 to TMenuLocalRoutines.itemOn do
        if TMenuRoutines.currentMenu.menuitems[LI].alphaKey = Chr(LCh) then
        begin
          TMenuLocalRoutines.itemOn := LI;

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
class function TMenuLocalRoutines.M_Thr_ShadeScreen(AP: pointer): integer; stdcall;
begin
  // AP is the menu strategy of the renderer, taken by M_MenuShader on the main thread: no
  // interface temporary here, on the worker thread
  IEngineRendererMenu(AP).ShadeScreenHalf(True);
  result := 0;
end;

//==============================================================================
//
// M_MenuShader
//
//==============================================================================
class procedure TMenuLocalRoutines.M_MenuShader;
var
  LRendererMenu: IEngineRendererMenu;
begin
  TMenuRoutines.shademenubackground := TMenuRoutines.shademenubackground mod 3;
  if not TMainRoutines.wipedisplay and ((TMenuRoutines.shademenubackground = 1) or ((TMenuRoutines.shademenubackground > 1) and not TMenuRoutines.currentMenu.texturebk)) then
  begin
    // the shade of the screen of the renderer (issue #252): V_ShadeScreen or V_ShadeBackground
    LRendererMenu := TMenuLocalRoutines.M_RendererMenu;
    if TSystemRoutines.usemultithread then
    begin
    // JVAL
      TMenuLocalRoutines.threadmenushader.Activate(Pointer(LRendererMenu));
      LRendererMenu.ShadeScreenHalf(False);
      // Wait for extra thread to terminate.
      TMenuLocalRoutines.threadmenushader.Wait;
    end
    else
      LRendererMenu.ShadeScreen;
  end;
end;

//==============================================================================
//
// M_FinishUpdate
//
//==============================================================================
class procedure TMenuLocalRoutines.M_FinishUpdate(const AHeight: integer; const AWide: boolean);
var
  LSrcx: integer;
  LSrcy: integer;
  LSrcw: integer;
  LSrch: integer;
  LDestx: integer;
  LDesty: integer;
  LDestw: integer;
  LDesth: integer;
  LPct, LL: integer;
  LW, LH: integer;
begin
  // JVAL
  // Menu is no longer drawn to primary surface,
  // Instead we use SCN_TMP and after the drawing we blit to primary surface
  if AWide and TRendererAspect.widescreensupport then
  begin
    while True do
    begin
      LSrcx := 0;
      LSrcy := 0;
      LSrcw := 320;
      LSrch := AHeight;

      LW := TVideoRoutines.V_GetScreenWidth(SCN_FG);
      LH := TVideoRoutines.V_GetScreenHeight(SCN_FG);

      LPct := round((1 - (4 / 3) / (LW / LH)) * 100);
      if (LPct <= 0) or (LPct >= 100) then
        Break;

      LL := ((LPct div 2) * 320) div 100;
      LDestx := LL * LW div 320;
      LDesty := 0;
      LDestw := LW - 2 * LDestx;
      LDesth := AHeight * LH div 200;
      if TMenuRoutines.inhelpscreens then
      begin
        TVideoRoutines.V_CopyRectTransparentEx(LSrcx, LSrcy, SCN_TMP, LSrcw, 200, LDestx, LDesty, SCN_FG, LDestw, LDesth);
        TMenuRoutines.inhelpscreens := false;
      end
      else
      begin
        M_MenuShader;
        TVideoRoutines.V_CopyRectTransparentEx(LSrcx, LSrcy, SCN_TMP, LSrcw, LSrch, LDestx, LDesty, SCN_FG, LDestw, LDesth);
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
    TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_TMP, 320, AHeight, 0, 0, SCN_FG, true);
  end;
end;

//==============================================================================
//
// M_DrawFlatBackground
//
//==============================================================================
class procedure TMenuLocalRoutines.M_DrawFlatBackground(const ASflat: string);
var
  LX, LY: integer;
  LSrc: PByteArray;
  LDest: integer;
  LIflat: integer;
begin
  LIflat := TRendererData.R_FlatNumForName(ASflat);
  if LIflat < 0 then
  begin
    LIflat := TRendererData.R_FlatNumForName(DEFMENUBACKGROUNDFLAT);
    if LIflat < 0 then
      exit;
  end;

  LSrc := TWadRoutines.W_CacheLumpNum(TRendererData.R_GetLumpForFlat(LIflat), PU_STATIC);
  LDest := 0;

  for LY := 0 to 200 - 1 do
  begin
    for LX := 0 to (320 div 64) - 1 do
    begin
      TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, LDest], @LSrc[TDelphiRoutines._SHL(LY and 63, 6)], 64);
      LDest := LDest + 64;
    end;

    if 320 and 63 <> 0 then
    begin
      TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[SCN_TMP, LDest], @LSrc[TDelphiRoutines._SHL(LY and 63, 6)], 320 and 63);
      LDest := LDest + (320 and 63);
    end;
  end;
  TZoneRoutines.Z_ChangeTag(LSrc, PU_CACHE);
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
  LI: integer;
  LMax: integer;
  LStr: string;
  LLen: integer;
  LX, LY: integer;
  LMheight: integer;
  LPpos: menupos_t;
  LRstr: string;
  LRlen: integer;
  LLump: integer;
begin
  // Horiz. & Vertically center string and print it.
  if TMenuLocalRoutines.messageToPrint <> 0 then
  begin

    LMheight := M_StringHeight(TMenuLocalRoutines.messageString);
    LY := (200 - LMheight) div 2;
    LMheight := LY + LMheight + 20;
    TWorkerRoutines.MT_ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * LMheight);
    LLen := Length(TMenuLocalRoutines.messageString);
    LStr := '';
    for LI := 1 to LLen do
    begin
      if TMenuLocalRoutines.messageString[LI] = #13 then
        LY := LY + THudRoutines.hu_font[0].height
      else if TMenuLocalRoutines.messageString[LI] = #10 then
      begin
        LX := (320 - M_StringWidth(LStr)) div 2;
        M_WriteText(LX, LY, LStr);
        LStr := '';
      end
      else
        LStr := LStr + TMenuLocalRoutines.messageString[LI];
    end;
    if LStr <> '' then
    begin
      LX := (320 - M_StringWidth(LStr)) div 2;
      LY := LY + THudRoutines.hu_font[0].height;
      M_WriteText(LX, LY, LStr);
    end;

    TMenuLocalRoutines.M_FinishUpdate(LMheight, true);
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
  LX := TMenuRoutines.currentMenu.x;
  LY := TMenuRoutines.currentMenu.y;
  LMax := TMenuRoutines.currentMenu.numitems;

  for LI := 0 to LMax - 1 do
  begin
    LStr := TMenuRoutines.currentMenu.menuitems[LI].name;
    if LStr <> '' then
    begin
      if LStr[1] = '!' then // Draw text with Yes/No
      begin
        delete(LStr, 1, 1);
        if Assigned(TMenuRoutines.currentMenu.menuitems[LI].pBoolVal) then
        begin
          LPpos := M_WriteText(LX, LY, LStr + ': ');
          M_WriteWhiteText(LPpos.x, LPpos.y, TMiscState.yesnoStrings[TMenuRoutines.currentMenu.menuitems[LI].pBoolVal^]);
        end
        else
          M_WriteText(LX, LY, LStr);
      end
      else if Assigned(TMenuLocalRoutines.menuext.item) and TMenuLocalRoutines.menuext.item(TMenuRoutines.currentMenu, LI, LX, LY, LI = TMenuLocalRoutines.itemOn) then
        // drawn (or hidden) by the game
      else
      begin
        LLump := TWadRoutines.W_CheckNumForName(TMenuRoutines.currentMenu.menuitems[LI].name);
        if LLump >= 0 then
          TVideoRoutines.V_DrawPatch(LX, LY, SCN_TMP, LLump, false)
        else
          M_WriteWhiteText(LX, LY, TMenuRoutines.currentMenu.menuitems[LI].alttext);
      end;
    end;
    LY := LY + TMenuRoutines.currentMenu.itemheight;
  end;

  if Assigned(TMenuRoutines.currentMenu.leftMenu) then
    M_WriteWhiteText(5, 158, '<<');

  if Assigned(TMenuRoutines.currentMenu.rightMenu) then
  begin
    LRstr := '>>';
    LRlen := M_StringWidth(LRstr);
    M_WriteWhiteText(315 - LRlen, 158, LRstr);
  end;

  if Assigned(TMenuLocalRoutines.menuext.cursor) and TMenuLocalRoutines.menuext.cursor(TMenuRoutines.currentMenu, TMenuLocalRoutines.itemOn) then
    // drawn (or hidden) by the game
  else if TMenuRoutines.currentMenu.itemheight > LINEHEIGHT2 then
    // DRAW SKULL
    TVideoRoutines.V_DrawPatch(LX + SKULLXOFF, TMenuRoutines.currentMenu.y + SKULLYOFF + TMenuLocalRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, SCN_TMP,
      TMenuLocalRoutines.skullName[TMenuLocalRoutines.whichSkull], false)
  else
    M_WriteWhiteText(LX + ARROWXOFF, TMenuRoutines.currentMenu.y + TMenuLocalRoutines.itemOn * TMenuRoutines.currentMenu.itemheight, '-');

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
class procedure TMenuLocalRoutines.M_CmdSetupNextMenu(AMenudef: Pmenu_t);
begin
  TMenuRoutines.menuactive := true;
  if (AMenudef = @TMenuData.LoadDef) or (AMenudef = @TMenuData.SaveDef) then
    M_ReadSaveStrings;
  TMenuRoutines.M_SetupNextMenu(AMenudef);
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
  LI: integer;
  LLump: integer;
  LMenus: menuset_t;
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
  for LI := 1 + TMenuLocalRoutines.menuext.helppages to 99 do
  begin
    LLump := TWadRoutines.W_CheckNumForName('HELP' + TDelphiRoutines.IntToStrZfill(2, LI));
    if LLump >= 0 then
      TMenuLocalRoutines.extrahelpscreens.Add(LLump);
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
    LMenus.main := @TMenuData.MainDef;
    LMenus.episode := @TMenuData.EpiDef;
    LMenus.newgame := @TMenuData.NewDef;
    LMenus.options := @TMenuData.OptionsDef;
    LMenus.load := @TMenuData.LoadDef;
    LMenus.save := @TMenuData.SaveDef;
    TMenuLocalRoutines.menuext.init(LMenus);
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
  LI: integer;
  LPmi: Pmenuitem_t;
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
  LPmi := @TMenuData.MainMenu[0];
  LPmi.status := 1;
  LPmi.name := 'M_NGAME';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_NewGame;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'n';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_OPTION';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Options;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'o';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_LOADG';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_LoadGame;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'l';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_SAVEG';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SaveGame;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  // Another hickup with Special edition.
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_RDTHIS';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ReadThis;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'r';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_QUITG';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_QuitDOOM;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'q';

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
  LPmi := @TMenuData.EpisodeMenu[0];
  LPmi.status := 1;
  LPmi.name := 'M_EPI1';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'k';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_EPI2';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_EPI3';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_EPI4';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_Episode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.NewGameMenu[0];
  LPmi.status := 1;
  LPmi.name := 'M_JKILL';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_ROUGH';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'h';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_HURT';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'h';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_ULTRA';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'u';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_NMARE';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChooseSkill;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'n';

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
  LPmi := @TMenuData.OptionsMenu[0];
  LPmi.status := 1;
  LPmi.name := 'MENU_GEN';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsGeneral;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'g';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_DIS';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplay;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_SOU';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsSound;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_COM';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsCompatibility;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_CON';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsConrols;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'r';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_SYS';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsSystem;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'y';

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
  LPmi := @TMenuData.OptionsGeneralMenu[0];
  LPmi.status := 1;
  LPmi.name := 'M_ENDGAM';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_EndGame;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'e';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'M_MESSG';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeMessages;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := 'M_SCRNSZ';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SizeDisplay;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := 'M_MSENS';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeSensitivity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.OptionsDisplayMenu[0];
  LPmi.status := 1;
{$IFDEF OPENGL}
  LPmi.name := 'MENU_OPE';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGL;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'o';
{$ELSE}
  LPmi.name := 'MENU_DET';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayDetail;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'd';
{$ENDIF}

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_MAP';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAutomap;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'a';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_APP';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAppearance;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'a';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_ADV';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayAdvanced;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'v';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := 'MENU_32B';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplay32bit;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := '3';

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
  LPmi := @TMenuData.OptionsDisplayDetailMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Set video mode...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SetVideoMode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeDetail;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Allow low details';
  LPmi.cmd := 'allowlowdetails';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.allowlowdetails;
  LPmi.alphaKey := 'l';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Allow high details';
  LPmi.cmd := 'allowhidetails';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.allowhidetails;
  LPmi.alphaKey := 'h';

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
  LPmi := @TMenuData.OptionsDisplayVideoModeMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Fullscreen';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeFullScreen;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeScreenSize;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ApplyScreenSize;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'a';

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
  LPmi := @TMenuData.OptionsDisplayAutomapMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Allow automap overlay';
  LPmi.cmd := 'allowautomapoverlay';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TAutomapRoutines.allowautomapoverlay;
  LPmi.alphaKey := 'o';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Allow automap rotation';
  LPmi.cmd := 'allowautomaprotate';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TAutomapRoutines.allowautomaprotate;
  LPmi.alphaKey := 'r';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Textured Automap';
  LPmi.cmd := 'texturedautomap';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TAutomapRoutines.texturedautomap;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Automap grid';
  LPmi.cmd := 'automapgrid';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TAutomapRoutines.automapgrid;
  LPmi.alphaKey := 'g';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Display statistics';
  LPmi.cmd := 'amdrawstats';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @THudRoutines.amdrawstats;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Player trace distance';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_AutomapTraceSize;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.OptionsDisplayAppearanceMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Display fps';
  LPmi.cmd := 'drawfps';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @THudRoutines.drawfps;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Display Crosshair';
  LPmi.cmd := 'drawcrosshair';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @THudRoutines.drawcrosshair;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Menu background';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SwitchShadeMode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'b';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Display disk busy icon';
  LPmi.cmd := 'displaydiskbusyicon';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererDraw.displaydiskbusyicon;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Display ENDOOM screen';
  LPmi.cmd := 'displayendscreen';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameDefState.displayendscreen;
  LPmi.alphaKey := 'e';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Display demo playback progress';
  LPmi.cmd := 'showdemoplaybackprogress';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.showdemoplaybackprogress;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Show obituaries';
  LPmi.cmd := 'show_obituaries';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TObituaryRoutines.show_obituaries;
  LPmi.alphaKey := 'o';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Colored blood for vanilla monsters';
  LPmi.cmd := 'p_confcoloredblood';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TMapRoutines.p_confcoloredblood;
  LPmi.alphaKey := 'c';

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
  LPmi := @TMenuData.OptionsDisplayAdvancedMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Aspect Ratio...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionAspectRatio;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'a';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Camera...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionCameraShift;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'c';

{$IFNDEF OPENGL}
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Lightmap...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayLightmap;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'l';
{$ENDIF}

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Uncapped framerate...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayUncappedFrameRate;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'u';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Transparent sprites';
  LPmi.cmd := 'usetransparentsprites';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.usetransparentsprites;
  LPmi.alphaKey := 's';

{$IFNDEF OPENGL}
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Diher 8 bit transparency';
  LPmi.cmd := 'diher8bittransparency';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererMain.diher8bittransparency;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!True 3d emulation';
  LPmi.cmd := 'usefake3d';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererFake3D.usefake3d;
  LPmi.alphaKey := 'f';
{$ENDIF}

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Auto fix memory stall';
  LPmi.cmd := 'fixstallhack';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
{$IFDEF OPENGL}
  LPmi.pBoolVal := @TGlMainRoutines.soft_fixstallhack;
{$ELSE}
  LPmi.pBoolVal := @TVideoOutputRoutines.fixstallhack;
{$ENDIF}
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Hide duplicated barrels';
  LPmi.cmd := 'hidedoublicatedbarrels';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSetupBaseRoutines.hidedoublicatedbarrels;
  LPmi.alphaKey := 'b';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Auto-adjust missing textures';
  LPmi.cmd := 'autoadjustmissingtextures';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TTextureAdjustRoutines.autoadjustmissingtextures;
  LPmi.alphaKey := 'a';

{$IFNDEF OPENGL}
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Optimized column rendering';
  LPmi.cmd := 'optimizedcolumnrendering';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.optimizedcolumnrendering;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Optimized things rendering';
  LPmi.cmd := 'optimizedthingsrendering';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererBatchColumnDrawers.optimizedthingsrendering;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Precise R_ScaleFromGlobalAngle';
  LPmi.cmd := 'precisescalefromglobalangle';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererScales.precisescalefromglobalangle;
  LPmi.alphaKey := 'p';

  // JVAL: Slopes
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Precise but slow slope drawing';
  LPmi.cmd := 'preciseslopedrawing';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererSlopes.preciseslopedrawing;
  LPmi.alphaKey := 's';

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
  LPmi := @TMenuData.OptionsDisplayAspectRatioMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Widescreen support';
  LPmi.cmd := 'widescreensupport';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmdSetSize;
  LPmi.pBoolVal := @TRendererAspect.widescreensupport;
  LPmi.alphaKey := 'w';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Player Sprites Stretch';
  LPmi.cmd := 'excludewidescreenplayersprites';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererAspect.excludewidescreenplayersprites;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Force Aspect Ratio';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SwitchForcedAspectRatio;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Intermission screens resize';
  LPmi.cmd := 'intermissionstretch';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TVideoRoutines.intermissionstretch;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Statusbar resize';
  LPmi.cmd := 'statusbarstretch';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TVideoRoutines.statusbarstretch;
  LPmi.alphaKey := 's';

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
  LPmi := @TMenuData.OptionsDisplayCameraMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Look Up/Down';
  LPmi.cmd := 'zaxisshift';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameDefState.zaxisshift;
  LPmi.alphaKey := 'z';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Chase camera';
  LPmi.cmd := 'chasecamera';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererCameras.chasecamera;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Chase Camera XY position';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeCameraXY;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'x';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Chase Camera Z position';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeCameraZ;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'z';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.OptionsLightmapMenu[0];

  LPmi.status := 1;
  LPmi.name := '!Light effects';
  LPmi.cmd := 'r_uselightmaps';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererSoftLights.r_uselightmaps;
  LPmi.alphaKey := 'l';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Lightmap on masked';
  LPmi.cmd := 'r_lightmaponmasked';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererSoftLights.r_lightmaponmasked;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Always cast light to its emitter';
  LPmi.cmd := 'r_lightmaponemitters';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererSoftLights.r_lightmaponemitters;
  LPmi.alphaKey := 'e';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Voxel illumination accuracy';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeLightmapVoxelAccuracy;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'v';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Fadeout function';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeLightmapFadeoutFunc;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Color intensity';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeLightmapColorIntensity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Distance from source';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeLightmapLightWidthFactor;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Reset to default...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_LightmapDefaults;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'r';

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
  LPmi := @TMenuData.OptionsUncappedFrameRateMenu[0];

  LPmi.status := 1;
  LPmi.name := '!Uncapped framerate';
  LPmi.cmd := 'interpolate';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererInterpolation.interpolate;
  LPmi.alphaKey := 'u';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Interpolate on capped';
  LPmi.cmd := 'interpolateoncapped';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererInterpolation.interpolateoncapped;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Precise timing';
  LPmi.cmd := 'interpolateprecise';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererInterpolation.interpolateprecise;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Reduce lag';
  LPmi.cmd := 'interpolatereducelag';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererInterpolation.interpolatereducelag;
  LPmi.alphaKey := 'r';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Interpolate polyobjs';
  LPmi.cmd := 'interpolatepolyobjs';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererInterpolation.interpolatepolyobjs;
  LPmi.alphaKey := 'o';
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
  LPmi := @TMenuData.OptionsDisplay32bitMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Glow light effects';
  LPmi.cmd := 'uselightboost';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererLights.uselightboost;
  LPmi.alphaKey := 'g';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Glow light in invulnerability';
  LPmi.cmd := 'uselightboostgodmode';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererLights.uselightboostgodmode;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use 32 bit colormaps';
  LPmi.cmd := 'forcecolormaps';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererMain.forcecolormaps;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!32 bit palette effect simulation';
  LPmi.cmd := '32bittexturepaletteeffects';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.dc_32bittexturepaletteeffects;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use classic fuzz effect in 32 bit';
  LPmi.cmd := 'use32bitfuzzeffect';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererMain.use32bitfuzzeffect;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use external textures';
  LPmi.cmd := 'useexternaltextures';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererHires.useexternaltextures;
  LPmi.alphaKey := 'x';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Search texture paths in PK3';
  LPmi.cmd := 'preferetexturesnamesingamedirectory';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TEngineTextureSettings.PreferGameDirectory;
  LPmi.alphaKey := 'p';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeFlatFiltering;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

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
  LPmi := @TMenuData.OptionsDisplayOpenGLMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Set video mode...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SetVideoMode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Models...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLModels;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Voxels...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLVoxels;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Texture filtering...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLFilter;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Fog...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsDisplayOpenGLFog;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'f';

{$IFDEF DEBUG}
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Draw Sky';
  LPmi.cmd := 'gl_drawsky';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_drawsky;
  LPmi.alphaKey := 's';
{$ENDIF}

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use stencil buffer for sky';
  LPmi.cmd := 'gl_stencilsky';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_stencilsky;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Render wireframe';
  LPmi.cmd := 'gl_renderwireframe';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_renderwireframe;
  LPmi.alphaKey := 'w';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use lightmaps';
  LPmi.cmd := 'gl_uselightmaps';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlLightmapRoutines.gl_uselightmaps;
  LPmi.alphaKey := 'l';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Draw shadows';
  LPmi.cmd := 'gl_drawshadows';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlShadowRoutines.gl_drawshadows;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Draw all linedefs';
  LPmi.cmd := 'gl_add_all_lines';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_add_all_lines;
  LPmi.alphaKey := 'l';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use GL_NODES if available';
  LPmi.cmd := 'useglnodesifavailable';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSetupBaseRoutines.useglnodesifavailable;
  LPmi.alphaKey := 'u';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Automatically load GWA files';
  LPmi.cmd := 'autoloadgwafiles';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TMainRoutines.autoloadgwafiles;
  LPmi.alphaKey := 'g';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Limit framerate to screen sync';
  LPmi.cmd := 'gl_screensync';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_screensync;
  LPmi.alphaKey := 'y';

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
  LPmi := @TMenuData.OptionsDisplayOpenGLModelsMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Draw models instead of sprites';
  LPmi.cmd := 'gl_drawmodels';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlModelRoutines.gl_drawmodels;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Smooth md2 model movement';
  LPmi.cmd := 'gl_smoothmodelmovement';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlModelRoutines.gl_smoothmodelmovement;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Precache model textures';
  LPmi.cmd := 'gl_precachemodeltextures';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlModelRoutines.gl_precachemodeltextures;
  LPmi.alphaKey := 'p';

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
  LPmi := @TMenuData.OptionsDisplayOpenGLVoxelsMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Draw voxels instead of sprites';
  LPmi.cmd := 'gl_drawvoxels';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlVoxelRoutines.gl_drawvoxels;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Voxel mesh optimization';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeVoxelOptimization;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'v';

{$IFDEF DEBUG}
  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Generate sprites from voxels';
  LPmi.cmd := 'r_generatespritesfromvoxels';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlVoxelRoutines.gl_generatespritesfromvoxels;
  LPmi.alphaKey := 'g';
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
  LPmi := @TMenuData.OptionsDisplayOpenGLFilterMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Filter';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeTextureFiltering;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Anisotropic texture filtering';
  LPmi.cmd := 'gl_texture_filter_anisotropic';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_texture_filter_anisotropic;
  LPmi.alphaKey := 'a';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Linear HUD filtering';
  LPmi.cmd := 'gl_linear_hud';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.gl_linear_hud;
  LPmi.alphaKey := 'l';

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
  LPmi := @TMenuData.OptionsDisplayOpenGLFogMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Normal fog';
  LPmi.cmd := 'use_fog';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.use_fog;
  LPmi.alphaKey := 'n';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Normal fog density';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeFogDensity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'n';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!White sector fog';
  LPmi.cmd := 'use_white_fog';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGlDefsState.use_white_fog;
  LPmi.alphaKey := 'w';

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!White fog density';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeWhiteFogDensity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'w';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.ReadMenu1[0];
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ReadThis2;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.ReadMenu2[0];
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_FinishReadThis;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.ReadMenuExt[0];
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_FinishReadExtThis;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.SoundMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Volume Control...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SoundVolume;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'v';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use external MP3 files';
  LPmi.cmd := 'usemp3';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSoundRoutines.usemp3;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Search MP3 paths in PK3';
  LPmi.cmd := 'preferemp3namesingamedirectory';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSoundRoutines.preferemp3namesingamedirectory;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use external WAV files';
  LPmi.cmd := 'useexternalwav';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSoundRoutines.useexternalwav;
  LPmi.alphaKey := 'w';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Search WAV paths in PK3';
  LPmi.cmd := 'preferewavnamesingamedirectory';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSoundRoutines.preferewavnamesingamedirectory;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Removed Actors finish sounds';
  LPmi.cmd := 'full_sounds';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSoundRoutines.full_sounds;
  LPmi.alphaKey := 'r';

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
  LPmi := @TMenuData.SoundVolMenu[0];
  LPmi.status := 2;
  LPmi.name := 'M_SFXVOL';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SfxVol;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := 'M_MUSVOL';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_MusicVol;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.CompatibilityMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Allow player jumps';
  LPmi.cmd := 'allowplayerjumps';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.allowplayerjumps;
  LPmi.alphaKey := 'j';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Allow player crouching';
  LPmi.cmd := 'allowplayercrouch';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.allowplayercrouch;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Allow player breath';
  LPmi.cmd := 'allowplayerbreath';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TPlayerExtrasRoutines.allowplayerbreath;
  LPmi.alphaKey := 'b';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Keep cheats when reborn';
  LPmi.cmd := 'keepcheatsinplayerreborn';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.keepcheatsinplayerreborn;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Boss death ends Doom1 level';
  LPmi.cmd := 'majorbossdeathendsdoom1level';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.majorbossdeathendsdoom1level;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Spawn random monsters';
  LPmi.cmd := 'spawnrandommonsters';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TMobjOptionsData.spawnrandommonsters;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Splashes on special terrains';
  LPmi.cmd := 'allowterrainsplashes';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TEngineMapBlockRoutines.allowterrainsplashes;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Monsters fight after player death';
  LPmi.cmd := 'continueafterplayerdeath';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TDoomMonsterActions.continueafterplayerdeath;
  LPmi.alphaKey := 'f';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Dogs (Marine Best Friend)';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeDogs;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'd';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Treat gldefs as lightdef';
  LPmi.cmd := 'gldefs_as_lightdef';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TRendererDynLights.gldefs_as_lightdef;
  LPmi.alphaKey := 'g';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Treat decorate as actordef';
  LPmi.cmd := 'decorate_as_actordef';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TStateNamesRoutines.decorate_as_actordef;
  LPmi.alphaKey := 'd';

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
  LPmi := @TMenuData.ControlsMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Use mouse';
  LPmi.cmd := 'use_mouse';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.usemouse;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Invert mouse up/down look';
  LPmi.cmd := 'invertmouselook';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.invertmouselook;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Invert mouse turn left/right';
  LPmi.cmd := 'invertmouseturn';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.invertmouseturn;
  LPmi.alphaKey := 'i';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Y mouse axis';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_YMouseAxis;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'y';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Mouse sensitivity...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsSensitivity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use joystick';
  LPmi.cmd := 'use_joystick';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TGameSession.usejoystick;
  LPmi.alphaKey := 'j';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Always run';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_OptionsAutorun;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'a';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_SwitchKeyboardMode;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'k';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Key bindings...';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_KeyBindings;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'b';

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
  LPmi := @TMenuData.SensitivityMenu[0];
  LPmi.status := 2;
  LPmi.name := '!Global sensitivity';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeSensitivity;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'x';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!X Axis sensitivity';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeSensitivityX;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'x';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := 2;
  LPmi.name := '!Y Axis sensitivity';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ChangeSensitivityY;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 'y';

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

  inc(LPmi);
  LPmi.status := -1;
  LPmi.name := '';
  LPmi.cmd := '';
  LPmi.routine := nil;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := #0;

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
  LPmi := @TMenuData.SystemMenu[0];
  LPmi.status := 1;
  LPmi.name := '!Safe mode';
  LPmi.cmd := 'safemode';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSystemRoutines.safemode;
  LPmi.alphaKey := 's';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Use mmx/AMD 3D-Now';
  LPmi.cmd := 'mmx';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSystemRoutines.usemmx;
  LPmi.alphaKey := 'm';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Time critical CPU priority';
  LPmi.cmd := 'criticalcpupriority';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSystemRoutines.criticalcpupriority;
  LPmi.alphaKey := 'c';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Multithreading functions';
  LPmi.cmd := 'usemultithread';
  LPmi.routine := @TMenuLocalRoutines.M_BoolCmd;
  LPmi.pBoolVal := @TSystemRoutines.usemultithread;
  LPmi.alphaKey := 't';

  inc(LPmi);
  LPmi.status := 1;
  LPmi.name := '!Screenshot format';
  LPmi.cmd := '';
  LPmi.routine := @TMenuLocalRoutines.M_ScreenShotCmd;
  LPmi.pBoolVal := nil;
  LPmi.alphaKey := 's';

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
  LPmi := @TMenuData.KeyBindingsMenu1[0];
  for LI := 0 to Ord(kb_lookup) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect1;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.KeyBindingsMenu2[0];
  for LI := 0 to Ord(kb_weapon0) - Ord(kb_lookup) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect2;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.KeyBindingsMenu3[0];
  for LI := 0 to Ord(kb_am_gobigkey) - Ord(kb_weapon0) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect3;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.KeyBindingsMenu4[0];
  for LI := 0 to Ord(kb_end) - Ord(kb_am_gobigkey) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect4;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.KeyBindingsMenu5[0];
  for LI := 0 to MAXMENUEXTRABINDINGS - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_KeyBindingSelect5;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.LoadMenu[0];
  for LI := 0 to Ord(load_end) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_LoadSelect;
    LPmi.pBoolVal := nil;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    inc(LPmi);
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
  LPmi := @TMenuData.SaveMenu[0];
  for LI := 0 to Ord(load_end) - 1 do
  begin
    LPmi.status := 1;
    LPmi.name := '';
    LPmi.cmd := '';
    LPmi.routine := @TMenuLocalRoutines.M_SaveSelect;
    LPmi.alphaKey := Chr(Ord('1') + LI);
    LPmi.pBoolVal := nil;
    inc(LPmi);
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
