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
// DESCRIPTION (d_main.h):
//  System specific interface stuff.
//
// DESCRIPTION (d_main.c):
//  DOOM main program (D_DoomMain) and game loop (D_DoomLoop),
//  plus functions to determine game mode (shareware, registered),
//  parse command line parameters, configure game parameters (turbo),
//  and call the startup functions.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit d_main;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Level.Intf,
  d_event,
  doomdef,
  DelphiDoom.IdTech.Intf,
  DelphiDoom.Iwad.Intf,
  DelphiDoom.Engine.Renderer.Startup.Intf,
  DelphiDoom.Engine.Renderer.ViewBlank.Intf,
  DelphiDoom.Engine.Renderer.PageLogo.Intf,
  DelphiDoom.Engine.Renderer.Display.Intf,
  DelphiDoom.Engine.Console.Intf,
  DelphiDoom.Engine.Net.Intf,
  DelphiDoom.Engine.Configuration.Intf,
  DelphiDoom.Engine.Screenshot.Intf,
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptGameDefines.Intf,
  DelphiDoom.Engine.ActorDef.Intf,
  DelphiDoom.Scanner.AutoLoad.Intf,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.ResponseFileExpander.Intf,
  DelphiDoom.Video.Intf,
  DelphiDoom.Engine.MapInfo.Intf,
  DelphiDoom.Engine.Endoom.Intf;

const
{$IFNDEF FPC}
  AppTitle = 'Delphi Doom';
{$ELSE}
  AppTitle = 'Free Pascal Doom';
{$ENDIF}

// wipegamestate can be set to -1 to force a wipe on the next draw
type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMainRoutines = class sealed
  public
    class var
      wipedisplay: boolean;
      devparm: boolean;             // started game with -devparm
      hackshareware: boolean;       // started game with -hackshareware (undocumented)
      debugmode: boolean;   // JVAL: Debug mode, extended checks, setable only with -debugmode
      singletics: boolean;          // debug flag to cancel adaptiveness
      autostart: boolean;
      startskill: skill_t;
      startepisode: integer;
      startmap: integer;
      advancedemo: boolean;
  public
    //==============================================================================
    //
    // D_ProcessEvents
    //
    //==============================================================================
    /// <summary>
    ///   Drains the event queue: each event goes first to the console, then to the menu, and finally to the game
    ///   responder; in commercial mode nothing is processed without the MAP01 lump and it stops as soon as the game is
    ///   finished.
    /// </summary>
    class procedure D_ProcessEvents; static;

    //==============================================================================
    //
    // D_DoAdvanceDemo
    //
    //==============================================================================
    /// <summary>
    ///   Advances the attract-mode sequence (title page, demos, credit and order pages) to its next step, resetting the
    ///   game state so the demo starts clean.
    /// </summary>
    class procedure D_DoAdvanceDemo; static;

    //==============================================================================
    //
    // D_AddFile
    //
    //==============================================================================
    /// <summary>Adds a WAD or PAK file, and the file of its GL nodes when the renderer reads them</summary>
    class procedure D_AddFile(const AFileName: string); static;

    //==============================================================================
    //
    // D_DoomMain()
    // Not a globally visible function, just included for source reference,
    // calls all startup code, parses command line options.
    // If not overrided by user input, calls N_AdvanceDemo.
    //
    //==============================================================================
    /// <summary>
    ///   Program entry of the engine: parses the command line, locates and loads the IWAD and the extra files,
    ///   initialises every subsystem and finally starts the main loop.
    /// </summary>
    class procedure D_DoomMain; static;

    //==============================================================================
    // D_PostEvent
    //
    // Called by IO functions when input is detected.
    //
    //==============================================================================
    /// <summary>
    ///   Appends an input event to the circular event queue (called by the input code); the queue is drained by
    ///   D_ProcessEvents.
    /// </summary>
    class procedure D_PostEvent(AEv: Pevent_t); static;

    //==============================================================================
    // D_PageTicker
    //
    // BASE LEVEL
    //
    //==============================================================================
    /// <summary>Ticks the title or credit page countdown and advances the demo sequence when it expires.</summary>
    class procedure D_PageTicker; static;

    //==============================================================================
    //
    // D_PageDrawer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the current title or credit page full screen (plus the full HD logo in the software renderer when
    ///   enabled).
    /// </summary>
    class procedure D_PageDrawer; static;

    //==============================================================================
    //
    // D_AdvanceDemo
    //
    //==============================================================================
    /// <summary>
    ///   Requests the next step of the attract-mode demo loop; the step itself runs in D_DoAdvanceDemo at the next tic
    ///   (ignored on the ENDOOM screen).
    /// </summary>
    class procedure D_AdvanceDemo; static;

    //==============================================================================
    //
    // D_StartTitle
    //
    //==============================================================================
    /// <summary>Resets the game action and restarts the attract-mode sequence from the title page.</summary>
    class procedure D_StartTitle; static;

    //==============================================================================
    //
    // D_Display
    //
    //==============================================================================
    /// <summary>
    ///   Draws one frame: the screen of the current game state (level view, intermission, finale or demo page), the
    ///   status bar, HUD, menu, console and pause banner.
    /// </summary>
    class procedure D_Display; static;

    //==============================================================================
    //
    // D_Configure
    // Gives the unit the engine this port runs on. The composition root calls it
    //
    //==============================================================================
    /// <summary>
    ///   Gives the module the description of the running engine (version information); called by the composition root.
    /// </summary>
    class procedure D_Configure(const AEngine: IIdTechEngine); static;

    //==============================================================================
    //
    // D_EngineVersion
    // The version number of the engine (207 for 2.07)
    //
    //==============================================================================
    /// <summary>
    ///   Returns the engine version number, from the injected engine description when present, otherwise the
    ///   compile-time VERSION.
    /// </summary>
    class function D_EngineVersion: integer; static;

    //==============================================================================
    //
    // D_Version
    //
    //==============================================================================
    /// <summary>
    ///   Builds the version string shown at startup and by the version command (application title and version,
    ///   formatted major.minor).
    /// </summary>
    class function D_Version: string; static;

    //==============================================================================
    //
    // D_VersionBuilt
    //
    //==============================================================================
    /// <summary>Builds the string with the build date of the executable.</summary>
    class function D_VersionBuilt: string; static;

    //==============================================================================
    //
    // D_ShutDown
    //
    //==============================================================================
    /// <summary>
    ///   Shuts the engine down in order (menus, console and the other subsystems), printing a line for each step.
    /// </summary>
    class procedure D_ShutDown; static;

    //==============================================================================
    //
    // D_FileInDoomPath
    //
    //==============================================================================
    /// <summary>
    ///   Resolves a file name against the IWAD search path using the injected locator; stops with an error when the
    ///   locator was not configured.
    /// </summary>
    class function D_FileInDoomPath(const AFn: string): string; static;

    //==============================================================================
    //
    // D_ConfigureIwad
    //
    //==============================================================================
    /// <summary>
    ///   Injects the IWAD locator and identifier used to find and recognise the game data files; called by the
    ///   composition root.
    /// </summary>
    class procedure D_ConfigureIwad(const ALocator: IIwadLocator; const AIdentifier: IIwadIdentifier); static;

    //==============================================================================
    //
    // D_ConfigureRendererStartup
    // Gives what the start of the game asks of the renderer of the program (ComposeEngine)
    //
    //==============================================================================
    /// <summary>Gives what the start of the game asks of the renderer of the program</summary>
    class procedure D_ConfigureRendererStartup(const AStartup: IEngineRendererStartup); static;

    /// <summary>Gives the blanking of the view of the renderer of the program (ComposeEngine)</summary>
    class procedure D_ConfigureRendererViewBlank(const AViewBlank: IEngineRendererViewBlank); static;

    /// <summary>Gives what the renderer of the program draws over the pages of the demos (ComposeEngine)</summary>
    class procedure D_ConfigureRendererPageLogo(const APageLogo: IEngineRendererPageLogo); static;

    /// <summary>Gives what D_Display asks of the renderer of the program (ComposeEngine)</summary>
    class procedure D_ConfigureRendererDisplay(const ADisplay: IEngineRendererDisplay); static;

    //==============================================================================
    //
    // D_ConfigureGameDefines
    //
    // The defines of the game (D_FillGameDefines adds them), that the script
    // preprocessor reads: given by the composition root; without it the start of the
    // game stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the provider of the game defines used by the script compiler; called by the composition root.
    /// </summary>
    class procedure D_ConfigureGameDefines(const ADefines: IScriptGameDefines); static;

    //==============================================================================
    //
    // D_ConfigureActorDef
    //
    // The reader of the ACTORDEF, DECORATE and SNDINFO lumps, given by the
    // composition root; without it the start of the game stops with I_Error.
    //
    //==============================================================================
    /// <summary>Injects the reader of the ACTORDEF lumps; called by the composition root.</summary>
    class procedure D_ConfigureActorDef(const ALumps: IEngineActorDefLumps); static;

    //==============================================================================
    //
    // D_ConfigureAutoLoad
    //
    // The reader of the AUTOLOAD lumps, given by the composition root; without it the
    // start of the game stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the reader of the AUTOLOAD lists of files to load at startup; called by the composition root.
    /// </summary>
    class procedure D_ConfigureAutoLoad(const AReader: IAutoLoadReader); static;

    //==============================================================================
    //
    // D_ConfigureStartup
    //
    // The expander of the response files (@name) and the resolver of the screen size from the
    // command line, given by the composition root; without them the start of the game stops
    // with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the response file expander and the screen size resolver used by D_DoomMain at startup; called by the
    ///   composition root.
    /// </summary>
    class procedure D_ConfigureStartup(const AResponseFiles: IResponseFileExpander;
      const AScreenSize: IScreenSizeResolver); static;

    //==============================================================================
    //
    // D_ConfigureMapInfo
    //
    // The UMAPINFO records, given by the composition root; without it the start of the
    // game stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the records of the map information (MAPINFO and UMAPINFO) read by the engine; called by the
    ///   composition root.
    /// </summary>
    class procedure D_ConfigureMapInfo(const ARecords: IEngineMapInfoRecords); static;

    //==============================================================================
    //
    // D_ConfigureConsole
    //
    // The console, given by the composition root: D_DoomMain starts it, the loop gives it
    // the keys and draws it, D_ShutDown frees it.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the console used for output, key handling and shutdown; called by the composition root.
    /// </summary>
    class procedure D_ConfigureConsole(const AConsole: IEngineConsole); static;

    //==============================================================================
    //
    // D_ConfigureNetGame
    //
    // The loop of the game around the network, given by the composition root.
    //
    //==============================================================================
    /// <summary>Injects the network game service; called by the composition root.</summary>
    class procedure D_ConfigureNetGame(const ANetGame: IEngineNetGame); static;

    //==============================================================================
    //
    // D_ConfigureDefaults
    //
    // The defaults of the configuration file, given by the composition root.
    //
    //==============================================================================
    /// <summary>
    ///   Injects the service that loads and saves the engine default settings (the ini file); called by the composition
    ///   root.
    /// </summary>
    class procedure D_ConfigureDefaults(const ADefaults: IEngineDefaults); static;

    //==============================================================================
    //
    // D_ConfigureScreenshot
    //
    // The screenshots (-shot), given by the composition root.
    //
    //==============================================================================
    /// <summary>Injects the screenshot writer; called by the composition root.</summary>
    class procedure D_ConfigureScreenshot(const AScreenshot: IEngineScreenshot); static;

    //==============================================================================
    //
    // D_ConfigureEndoom
    //
    // The end screen, given by the composition root: D_Display draws it, D_ShutDown frees it.
    //
    //==============================================================================
    /// <summary>Injects the service that shows the ENDOOM screen at exit; called by the composition root.</summary>
    class procedure D_ConfigureEndoom(const AScreen: IEngineEndoomScreen); static;

    //==============================================================================
    //
    // D_ConfigureLevel
    //
    // The loading of the levels, given by the composition root: D_DoomMain starts it and frees it.
    // Without it the game stops with I_Error.
    //
    //==============================================================================
    /// <summary>Injects the level loader used when a map is started; called by the composition root.</summary>
    class procedure D_ConfigureLevel(const ALoader: ILevelLoader); static;
  public
    class var
      basedefault: string;          // default file
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      wipegamestate: integer = -1;   // JVAL was gamestate_t = GS_DEMOSCREEN;
      defaultskill: integer = 2;
      autoloadgwafiles: boolean = true;
      searchdoomwaddir: boolean = true;
      searchdoomwadpath: boolean = true;
      searchsteampaths: boolean = true;
      additionalwadpaths: string = '';
      wads_autoload: string = '';
      paks_autoload: string = '';
      showmessageboxonmodified: boolean = false;
      showfullhdlogo: boolean = false; // read by the software renderer only
  end;

implementation

uses
  DelphiDoom.Engine.Startup.TurboScale,
  DelphiDoom.Engine.Startup.DemoFileName,
  DelphiDoom.Engine.Startup.ZoneSize,
  DelphiDoom.Engine.Parity.Hooks,
  d_delphi,
  DelphiDoom.Text.FileWriter,
  DelphiDoom.CommandLine.FileList,
  DelphiDoom.Wad.Pak.GameDirectories,
  deh_base,
  deh_main,
  doomstat,
  dstrings,
  d_englsh,
  d_player,
  d_net,
  d_notifications,
  c_con,
  c_cmds,
  d_check,
  f_wipe,
  f_finale,
  m_argv,
  m_base,
  m_misc,
  m_menu,
  mt_utils,
  info,
  info_common,
  info_export,
  info_rnd,
  i_system,
  i_io,
  i_startup,
  DelphiDoom.Iwad.Types,
  r_defs,
  g_game,
  hu_stuff,
  wi_stuff,
  st_stuff,
  am_map,
  p_setup,
  p_mobj_h,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules,
  p_acs,
  p_umapinfo,
  ps_main,
  psi_overlay,
  r_draw,
  r_main,
  r_hires,
  r_intrpl,
  r_data,
  r_camera,
  r_lights,
{$IFDEF RADIX}
  radix_version,
  radix_codepointers,
{$ENDIF}
  sounddata,
  s_sound,
  s_pk3sounds,
  sc_states,
  sv_doom,
  v_data,
  v_video,
  w_wad,
  w_pak,
  z_zone;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TMainLocalRoutines = class sealed
  public
    class var
      viewactivestate: boolean;
      menuactivestate: boolean;
      viewfullscreen: boolean;
      inhelpscreensstate: boolean;
      borderdrawcount: integer;
      nodrawers: boolean; // for comparative timing purposes
      noblit: boolean;    // for comparative timing purposes
      norender: boolean;  // for comparative timing purposes
      autoscreenshot: boolean;
      shotnumber: integer;
{$IFDEF DEBUG}
      internalerrors: integer;
{$ENDIF}
      demosequence: integer;
      pagetic: integer;
      wadfiles: TDStringList;
      // given by the composition root (D_ConfigureGameDefines)
      main_gamedefines: IScriptGameDefines;
      // given by the composition root (D_ConfigureActorDef)
      main_actordef: IEngineActorDefLumps;
      // given by the composition root (D_ConfigureAutoLoad)
      main_autoload: IAutoLoadReader;
      // given by the composition root (D_ConfigureStartup)
      main_responsefiles: IResponseFileExpander;
      main_screensize: IScreenSizeResolver;
      // given by the composition root (D_ConfigureMapInfo)
      main_mapinfo: IEngineMapInfoRecords;
      // given by the composition root (D_ConfigureConsole, D_ConfigureNetGame,
      // D_ConfigureDefaults, D_ConfigureScreenshot)
      main_console: IEngineConsole;
      main_netgame: IEngineNetGame;
      main_defaults: IEngineDefaults;
      main_screenshot: IEngineScreenshot;
      // given by the composition root (D_ConfigureEndoom)
      main_endoom: IEngineEndoomScreen;
      pagename: string;
      // given by the composition root (D_ConfigureRendererStartup)
      renderer_startup: IEngineRendererStartup;
      // given by the composition root (D_ConfigureRendererViewBlank)
      renderer_view_blank: IEngineRendererViewBlank;
      // given by the composition root (D_ConfigureRendererPageLogo)
      renderer_page_logo: IEngineRendererPageLogo;
      // given by the composition root (D_ConfigureRendererDisplay)
      renderer_display: IEngineRendererDisplay;
      // given by the composition root (D_ConfigureIwad)
      iwad_locator: IIwadLocator;
      iwad_identifier: IIwadIdentifier;
      doomcwad: string; // Custom main WAD
      // The engine this port runs on, given by the composition root (D_Configure)
      idtech_engine: IIdTechEngine;
      // given by the composition root (D_ConfigureLevel)
      main_levelloader: ILevelLoader;
  public
    // Typed constants made writable by the {$J+} of Doom32.inc (issue #279): initialized data as the old
    // variables, with no code at the start
    const
      map01_lump: integer = -2;
      lastshotnumber: integer = -1;
      diskbusyend: integer = -1;
  public
    class function D_GameDefines: IScriptGameDefines; static;
    class function D_ActorDef: IEngineActorDefLumps; static;
    class function D_AutoLoad: IAutoLoadReader; static;
    class function D_ResponseFiles: IResponseFileExpander; static;
    class function D_ScreenSize: IScreenSizeResolver; static;
    class function D_MapInfo: IEngineMapInfoRecords; static;
    class function D_Console: IEngineConsole; static;
    class function D_NetGame: IEngineNetGame; static;
    class function D_Defaults: IEngineDefaults; static;
    class function D_Screenshot: IEngineScreenshot; static;
    class function D_EndoomScreen: IEngineEndoomScreen; static;
    class procedure D_FinishUpdate; static;
    class procedure D_RenderPlayerView(APlayer: Pplayer_t); static;
    class procedure D_DrawViewFirst; static;
    class procedure D_RunWipe; static;
    class procedure D_DoomLoop; static;
    class function D_RendererStartup: IEngineRendererStartup; static;
    class procedure D_WadsAutoLoad(const AFnames: string); static;
    class procedure D_PaksAutoload(const AFnames: string); static;
    class procedure D_AddSystemWAD; static;
    class procedure IdentifyVersion; static;
    class procedure FindResponseFile; static;
    class function D_RendererViewBlank: IEngineRendererViewBlank; static;
    class function D_RendererPageLogo: IEngineRendererPageLogo; static;
    class function D_RendererDisplay: IEngineRendererDisplay; static;
    class procedure D_CmdVersion; static;
    class procedure D_CmdAddPakFile(const AParm: string); static;
    class procedure D_StartThinkers; static;
    class procedure D_StopThinkers; static;
    class procedure D_AddWADFiles(const AParm: string); static;
    class procedure D_AddPAKFiles(const AParm: string); static;
    class procedure D_AddDEHFiles(const AParm: string); static;
    class procedure D_IdentifyGameDirectories; static;
    class procedure D_CheckCommonParams; static;
    class procedure D_CheckInteterminedMode; static;
    class procedure D_FillGameDefines; static;
    class procedure M_FindDefaultFile; static;
    class function D_LevelLoader: ILevelLoader; static;
  end;

//==============================================================================
//
// D_ConfigureGameDefines
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureGameDefines(const ADefines: IScriptGameDefines);
begin
  TMainLocalRoutines.main_gamedefines := ADefines;
end;

//==============================================================================
//
// D_GameDefines
//
//==============================================================================
class function TMainLocalRoutines.D_GameDefines: IScriptGameDefines;
begin
  if not Assigned(TMainLocalRoutines.main_gamedefines) then
    I_Error('D_ConfigureGameDefines() was not called: the defines of the game are missing');
  result := TMainLocalRoutines.main_gamedefines;
end;

//==============================================================================
//
// D_ConfigureActorDef
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureActorDef(const ALumps: IEngineActorDefLumps);
begin
  TMainLocalRoutines.main_actordef := ALumps;
end;

//==============================================================================
//
// D_ActorDef
//
//==============================================================================
class function TMainLocalRoutines.D_ActorDef: IEngineActorDefLumps;
begin
  if not Assigned(TMainLocalRoutines.main_actordef) then
    I_Error('D_ConfigureActorDef() was not called: the ACTORDEF lumps cannot be read');
  result := TMainLocalRoutines.main_actordef;
end;
//==============================================================================
//
// D_ConfigureAutoLoad
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureAutoLoad(const AReader: IAutoLoadReader);
begin
  TMainLocalRoutines.main_autoload := AReader;
end;

//==============================================================================
//
// D_AutoLoad
//
//==============================================================================
class function TMainLocalRoutines.D_AutoLoad: IAutoLoadReader;
begin
  if not Assigned(TMainLocalRoutines.main_autoload) then
    I_Error('D_ConfigureAutoLoad() was not called: the AUTOLOAD lumps cannot be read');
  result := TMainLocalRoutines.main_autoload;
end;

//==============================================================================
//
// D_ConfigureStartup
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureStartup(const AResponseFiles: IResponseFileExpander;
  const AScreenSize: IScreenSizeResolver);
begin
  TMainLocalRoutines.main_responsefiles := AResponseFiles;
  TMainLocalRoutines.main_screensize := AScreenSize;
end;

//==============================================================================
//
// D_ConfigureMapInfo
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureMapInfo(const ARecords: IEngineMapInfoRecords);
begin
  TMainLocalRoutines.main_mapinfo := ARecords;
end;

//==============================================================================
//
// D_ResponseFiles
//
//==============================================================================
class function TMainLocalRoutines.D_ResponseFiles: IResponseFileExpander;
begin
  if not Assigned(TMainLocalRoutines.main_responsefiles) then
    I_Error('D_ConfigureStartup() was not called: the response files cannot be read');
  result := TMainLocalRoutines.main_responsefiles;
end;

//==============================================================================
//
// D_ScreenSize
//
//==============================================================================
class function TMainLocalRoutines.D_ScreenSize: IScreenSizeResolver;
begin
  if not Assigned(TMainLocalRoutines.main_screensize) then
    I_Error('D_ConfigureStartup() was not called: the screen size cannot be read');
  result := TMainLocalRoutines.main_screensize;
end;

//==============================================================================
//
// D_MapInfo
//
//==============================================================================
class function TMainLocalRoutines.D_MapInfo: IEngineMapInfoRecords;
begin
  if not Assigned(TMainLocalRoutines.main_mapinfo) then
    I_Error('D_ConfigureMapInfo() was not called: UMAPINFO cannot be read');
  result := TMainLocalRoutines.main_mapinfo;
end;

//==============================================================================
//
// D_ConfigureConsole
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureConsole(const AConsole: IEngineConsole);
begin
  TMainLocalRoutines.main_console := AConsole;
end;

//==============================================================================
//
// D_Console
//
//==============================================================================
class function TMainLocalRoutines.D_Console: IEngineConsole;
begin
  if not Assigned(TMainLocalRoutines.main_console) then
    I_Error('D_ConfigureConsole() was not called: the console is missing');
  result := TMainLocalRoutines.main_console;
end;

//==============================================================================
//
// D_ConfigureNetGame
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  TMainLocalRoutines.main_netgame := ANetGame;
end;

//==============================================================================
//
// D_NetGame
//
//==============================================================================
class function TMainLocalRoutines.D_NetGame: IEngineNetGame;
begin
  if not Assigned(TMainLocalRoutines.main_netgame) then
    I_Error('D_ConfigureNetGame() was not called: the network is missing');
  result := TMainLocalRoutines.main_netgame;
end;

//==============================================================================
//
// D_ConfigureDefaults
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureDefaults(const ADefaults: IEngineDefaults);
begin
  TMainLocalRoutines.main_defaults := ADefaults;
end;

//==============================================================================
//
// D_Defaults
//
//==============================================================================
class function TMainLocalRoutines.D_Defaults: IEngineDefaults;
begin
  if not Assigned(TMainLocalRoutines.main_defaults) then
    I_Error('D_ConfigureDefaults() was not called: the defaults are missing');
  result := TMainLocalRoutines.main_defaults;
end;

//==============================================================================
//
// D_ConfigureScreenshot
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);
begin
  TMainLocalRoutines.main_screenshot := AScreenshot;
end;

//==============================================================================
//
// D_Screenshot
//
//==============================================================================
class function TMainLocalRoutines.D_Screenshot: IEngineScreenshot;
begin
  if not Assigned(TMainLocalRoutines.main_screenshot) then
    I_Error('D_ConfigureScreenshot() was not called: the screenshots are missing');
  result := TMainLocalRoutines.main_screenshot;
end;

//==============================================================================
//
// D_ConfigureEndoom
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
begin
  TMainLocalRoutines.main_endoom := AScreen;
end;

//==============================================================================
//
// D_EndoomScreen
//
//==============================================================================
class function TMainLocalRoutines.D_EndoomScreen: IEngineEndoomScreen;
begin
  if not Assigned(TMainLocalRoutines.main_endoom) then
    I_Error('D_ConfigureEndoom() was not called: the end screen is missing');
  result := TMainLocalRoutines.main_endoom;
end;

const
  BGCOLOR = 7;
  FGCOLOR = 8;

//==============================================================================
//
// D_DoomLoop()
// Not a globally visible function,
//  just included for source reference,
//  called by D_DoomMain, never exits.
// Manages timing and IO,
//  calls all ?_Responder, ?_Ticker, and ?_Drawer,
//  calls I_GetTime, I_StartFrame, and I_StartTic
//
// D_PostEvent
// Called by the I/O functions when input is detected
//
//==============================================================================
class procedure TMainRoutines.D_PostEvent(AEv: Pevent_t);
begin
  TEventQueueState.events[TEventQueueState.eventhead] := AEv^;
  inc(TEventQueueState.eventhead);
  TEventQueueState.eventhead := TEventQueueState.eventhead and (MAXEVENTS - 1);
end;

//==============================================================================
//
// D_ProcessEvents
// Send all the events of the given timestamp down the responder chain
//
//==============================================================================
class procedure TMainRoutines.D_ProcessEvents;
var
  LEv: Pevent_t;
begin
// IF STORE DEMO, DO NOT ACCEPT INPUT
  if TGameStatState.gamemode = commercial then
  begin
  // JVAL: Optimize checking for MAP01 lump
    if TMainLocalRoutines.map01_lump = -2 then
      TMainLocalRoutines.map01_lump := TWadRoutines.W_CheckNumForName('MAP01');
    if TMainLocalRoutines.map01_lump = -1 then
      exit;
  end;

  if TSystemRoutines.I_GameFinished then
    exit;

  while TEventQueueState.eventtail <> TEventQueueState.eventhead do
  begin
    LEv := @TEventQueueState.events[TEventQueueState.eventtail];
    if TMainLocalRoutines.D_Console.Respond(LEv) then
      // console ate the event
    else if TMenuRoutines.M_Responder(LEv) then
      // menu ate the event
    else
      TGameRoutines.G_Responder(LEv);
    if TSystemRoutines.I_GameFinished then
    begin
      TEventQueueState.eventtail := TEventQueueState.eventhead;
      exit;
    end;
    inc(TEventQueueState.eventtail);
    TEventQueueState.eventtail := TEventQueueState.eventtail and (MAXEVENTS - 1);
  end;
end;

//
// D_Display
//  draw current display, possibly wiping it from the previous
//

//==============================================================================
//
// D_FinishUpdate
//
//==============================================================================
class procedure TMainLocalRoutines.D_FinishUpdate;
begin
  TEngineParityCalls.Parity_AfterFrame; // the parity tools (nothing when they are off)
  if not noblit then
    TMainLocalRoutines.D_RendererDisplay.FinishUpdate; // page flip or blit buffer
  if autoscreenshot then
  begin
    shotnumber := TSystemRoutines.I_GetTime;
    if shotnumber <> TMainLocalRoutines.lastshotnumber then
    begin
      D_Screenshot.Take(TDelphiRoutines.IntToStrZfill(8, shotnumber), true);
      inc(shotnumber);
    end;
  end;
end;

//==============================================================================
//
// D_RenderPlayerView
//
//==============================================================================
class procedure TMainLocalRoutines.D_RenderPlayerView(APlayer: Pplayer_t);
begin
  if norender then
  begin
    TRendererDraw.R_PlayerViewBlanc(TRendererData.aprox_black);
    exit;
  end;

  D_RendererViewBlank.BeforePlayerView;

  if Assigned(APlayer) then
    TRendererMain.R_RenderPlayerView(APlayer);
end;

//==============================================================================
//
// D_DrawViewFirst
// The view of the renderer that draws it before the screens and the HUD (OpenGL)
//
//==============================================================================
class procedure TMainLocalRoutines.D_DrawViewFirst;
begin
  if TGameSession.GameState <> GS_LEVEL then
    exit;

  if (TAutomapRoutines.amstate <> am_only) and (TGameSession.GameTic <> 0) then
  begin
    TRendererDraw.R_FillBackScreen; // draw the pattern into the back screen
    D_RenderPlayerView(@TGameSession.Players[TGameSession.displayplayer]);
  end;
  if TAutomapRoutines.amstate = am_overlay then
    TAutomapRoutines.AM_Drawer;
end;

//==============================================================================
//
// D_RunWipe
// The wipe from the screen saved by wipe_StartScreen to the one just drawn
//
//==============================================================================
class procedure TMainLocalRoutines.D_RunWipe;
var
  LNowtime: integer;
  LTics: integer;
  LWipestart: integer;
  LDone: boolean;
  LOldvideomode: videomode_t;
begin
  TWipeRoutines.wipe_EndScreen;

  TMainRoutines.wipedisplay := true;
  LWipestart := TSystemRoutines.I_GetTime - 1;

  LOldvideomode := TRendererHires.videomode;
  TRendererHires.videomode := vm32bit;
  repeat
    repeat
      LNowtime := TSystemRoutines.I_GetTime;
      LTics := LNowtime - LWipestart;
    until LTics <> 0;
    LWipestart := LNowtime;
    LDone := TWipeRoutines.wipe_Ticker(LTics);
    TMenuRoutines.M_Drawer;         // Menu is drawn even on top of wipes
    D_Console.Draw;         // Console draw on top of wipes and menus
    D_FinishUpdate;   // page flip or blit buffer
    THudRoutines.HU_DoFPSStuff;
  until LDone;
  TRendererHires.videomode := LOldvideomode;
  TMainRoutines.wipedisplay := false;
end;

//==============================================================================
//
// D_Display
//
//==============================================================================
class procedure TMainRoutines.D_Display;
var
  LY: integer;
  LRedrawsbar: boolean;
  LRedrawbkscn: boolean;
  LPalette: PByteArray;
  LDrawhu: boolean;
  LNowtime: integer;
  LWipe: boolean;
  LViewFirst: boolean;    // OpenGL: the view goes under the screens and the HUD
  LWipesInUpdate: boolean; // OpenGL: the wipe is in StartFrame and FinishUpdate
begin
  LViewFirst := TMainLocalRoutines.D_RendererDisplay.DrawsViewFirst;
  LWipesInUpdate := TMainLocalRoutines.D_RendererDisplay.WipesInUpdate;

  TMainLocalRoutines.D_RendererDisplay.StartFrame;
  if LViewFirst then
    TMainLocalRoutines.D_DrawViewFirst;

  if TGameSession.GameState = GS_ENDOOM then
  begin
    TMainLocalRoutines.D_EndoomScreen.Draw;
    TMainLocalRoutines.D_FinishUpdate; // page flip or blit buffer
    exit;
  end;

  if not LViewFirst then
    THudRoutines.HU_DoFPSStuff; // otherwise StartFrame did it

  if TMainLocalRoutines.nodrawers then // for comparative timing / profiling
  begin
    if LViewFirst then
      TMainLocalRoutines.D_FinishUpdate; // the view is already drawn
    exit;
  end;

  LRedrawsbar := false;
  LRedrawbkscn := false;
  LDrawhu := false;

  // change the view size if needed
  if TRendererMain.setsizeneeded then
  begin
    TRendererMain.R_ExecuteSetViewSize;
    TGameSession.OldGameState := -1; // force background redraw
    TMainLocalRoutines.borderdrawcount := 3;
  end;
  TMainLocalRoutines.D_RendererDisplay.BeforeFrame;

  // save the current screen if about to wipe
  LWipe := not LWipesInUpdate and (Ord(TGameSession.GameState) <> TMainRoutines.wipegamestate);
  if LWipe then
    TWipeRoutines.wipe_StartScreen;

  if (TGameSession.GameState = GS_LEVEL) and (TGameSession.GameTic <> 0) then
    THudRoutines.HU_Erase;

  // do buffered drawing
  case TGameSession.GameState of
    GS_LEVEL:
      begin
        if TGameSession.GameTic <> 0 then
        begin
          if TAutomapRoutines.amstate = am_only then
            TAutomapRoutines.AM_Drawer;
          if LWipe or ((TRendererDraw.viewheight <> TGameDefState.SCREENHEIGHT) and TMainLocalRoutines.viewfullscreen) then
            LRedrawsbar := true;
          if TMainLocalRoutines.inhelpscreensstate and not TMenuRoutines.inhelpscreens then
            LRedrawsbar := true; // just put away the help screen
          TMainLocalRoutines.viewfullscreen := TRendererDraw.viewheight = TGameDefState.SCREENHEIGHT;
          if TMainLocalRoutines.viewfullscreen then
            TStatusBarRoutines.ST_Drawer(stdo_no, LRedrawsbar)
          else
            TStatusBarRoutines.ST_Drawer(stdo_full, LRedrawsbar);
        end;
      end;
    GS_INTERMISSION:
      TIntermissionRoutines.WI_Drawer;
    GS_FINALE:
      TFinaleRoutines.F_Drawer;
    GS_DEMOSCREEN:
      D_PageDrawer;
  end;

  // draw the view directly
  if TGameSession.GameState = GS_LEVEL then
  begin
    if not LViewFirst and (TAutomapRoutines.amstate <> am_only) and (TGameSession.GameTic <> 0) then
    begin
      TMainLocalRoutines.D_RenderPlayerView(@TGameSession.Players[TGameSession.displayplayer]);
      if TAutomapRoutines.amstate = am_overlay then
        TAutomapRoutines.AM_Drawer;
    end;
    if TGameSession.GameTic <> 0 then
      LDrawhu := true;
  end
  else if Ord(TGameSession.GameState) <> TGameSession.OldGameState then
  begin
  // clean up border stuff
    LPalette := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    TVideoRoutines.V_SetDisplayPalette(LPalette);
    TVideoRoutines.V_SetPalette(LPalette);
    TZoneRoutines.Z_ChangeTag(LPalette, PU_CACHE);
  end;

  // see if the border needs to be initially drawn
  if TGameSession.GameState = GS_LEVEL then
  begin
    if not LViewFirst and (TRendererDefsState.needsbackscreen or (TGameSession.OldGameState <> Ord(GS_LEVEL))) then
    begin
      TMainLocalRoutines.viewactivestate := false; // view was not active
      TRendererDraw.R_FillBackScreen;         // draw the pattern into the back screen
    end;
  // see if the border needs to be updated to the screen
    if TAutomapRoutines.amstate <> am_only then
    begin
      if TRendererDraw.scaledviewwidth <> TGameDefState.SCREENWIDTH then
      begin
        if TMenuRoutines.menuactive or TMainLocalRoutines.menuactivestate or not TMainLocalRoutines.viewactivestate or TMainLocalRoutines.D_Console.IsActive then
          TMainLocalRoutines.borderdrawcount := 3;
        if TMainLocalRoutines.borderdrawcount > 0 then
        begin
          TRendererDraw.R_DrawViewBorder; // erase old menu stuff
          LRedrawbkscn := true;
          dec(TMainLocalRoutines.borderdrawcount);
        end;
      end
      else if TRendererMain.R_FullStOn and (TGameSession.GameTic <> 0) then
        TStatusBarRoutines.ST_Drawer(stdo_small, LRedrawsbar);
    end;
    // the display of a game without the status bar of Doom goes over view, automap and border
    if TGameSession.GameTic <> 0 then
      TStatusBarRoutines.ST_OverlayDrawer;
  end;

  TMainLocalRoutines.menuactivestate := TMenuRoutines.menuactive;
  TMainLocalRoutines.viewactivestate := TGameSession.viewactive;
  TMainLocalRoutines.inhelpscreensstate := TMenuRoutines.inhelpscreens;
  TGameSession.OldGameState := Ord(TGameSession.GameState);
  if not LWipesInUpdate then
    TMainRoutines.wipegamestate := Ord(TGameSession.GameState);

  // draw pause pic
  if TGameSession.Paused then
  begin
    if TAutomapRoutines.amstate = am_only then
      LY := 4
    else
      LY := (TRendererDraw.viewwindowy * 200) div TGameDefState.SCREENHEIGHT + 4;
    TVideoRoutines.V_DrawPatch((320 - 68) div 2, LY, SCN_FG,
      'M_PAUSE', true);
  end;

  if LDrawhu then
    THudRoutines.HU_Drawer;

  LNowtime := TSystemRoutines.I_GetTime;

  if TSystemRoutines.isdiskbusy then
  begin
    TMainLocalRoutines.diskbusyend := LNowtime + 4; // Display busy disk for a little...
    TSystemRoutines.isdiskbusy := false;
  end;

  if TMainLocalRoutines.diskbusyend > LNowtime then
  begin
    // JVAL: Overlay Drawer before menus
    TScriptOverlayImports.OVR_Drawer;

    // Menus go directly to the screen
    TMenuRoutines.M_Drawer; // Menu is drawn even on top of everything

    // Console goes directly to the screen
    TMainLocalRoutines.D_Console.Draw;   // Console is drawn even on top of menus

    // Draw disk busy patch
    TRendererDraw.R_DrawDiskBusy; // Draw disk busy on top of console
  end
  else if (TMainLocalRoutines.diskbusyend <= LNowtime) and (TMainLocalRoutines.diskbusyend <> -1) then
  begin
    if not LRedrawbkscn then
    begin
      TRendererDraw.R_DrawViewBorder;
      if LDrawhu then
        THudRoutines.HU_Drawer;
    end;

    // JVAL: Overlay Drawer before menus
    TScriptOverlayImports.OVR_Drawer;

    TMenuRoutines.M_Drawer;
    TMainLocalRoutines.D_Console.Draw;
    TMainLocalRoutines.diskbusyend := -1;
  end
  else
  begin
    TMainLocalRoutines.D_RendererDisplay.HideDiskBusy;
    // JVAL: Overlay Drawer before menus
    TScriptOverlayImports.OVR_Drawer;

    TMenuRoutines.M_Drawer;
    TMainLocalRoutines.D_Console.Draw;
  end;

  TMainLocalRoutines.D_NetGame.Update; // send out any new accumulation

  if LWipe then
    TMainLocalRoutines.D_RunWipe // wipe update
  else
    TMainLocalRoutines.D_FinishUpdate; // page flip or blit buffer, normal update
end;

//
//  D_DoomLoop
//

//==============================================================================
//
// D_DoomLoop
//
//==============================================================================
class procedure TMainLocalRoutines.D_DoomLoop;
var
{$IFNDEF DEBUG}
  LIscritical: boolean;
{$ELSE}
  LErroraddress: string;
{$ENDIF}
begin
  if TGameSession.DemoRecording then
    TGameRoutines.G_BeginRecording;

  while true do
  begin
{$IFDEF DEBUG}
    try
{$ENDIF}
    // frame syncronous IO operations
    TSystemRoutines.I_StartFrame;

{$IFNDEF DEBUG}
    LIscritical := not TSystemRoutines.usemultithread and not TMainRoutines.devparm and TSystemRoutines.criticalcpupriority;
    if LIscritical then
      TSystemRoutines.I_SetCriticalCPUPriority;
{$ENDIF}

    // process one or more tics
    if TMainRoutines.singletics then
      D_NetGame.RunSingleTic // will run only one tick
    else
      D_NetGame.RunMultipleTics; // will run at least one tick

{$IFNDEF DEBUG}
    if LIscritical then
      TSystemRoutines.I_SetNormalCPUPriority;
{$ENDIF}

    TSoundRoutines.S_UpdateSounds(TGameSession.Players[TGameSession.ConsolePlayer].mo);// move positional sounds

    D_RunNotifications;

{$IFDEF DEBUG}
    except
      inc(internalerrors);
      // the class and the address (decimal, to look up in the .map) tell where it happened
      Str(NativeUInt(ExceptAddr), LErroraddress);
      TTextFileWriter.Fprintf(TIoRoutines.debugfile, 'Internal Error No %d (%s at %s)'#13#10,
        [internalerrors, string(ExceptObject.ClassName), LErroraddress]);
    end;
{$ENDIF}
  end;
end;

//
//  DEMO LOOP
//
//==============================================================================
//
// D_PageTicker
// Handles timing for warped projection
//
//==============================================================================
class procedure TMainRoutines.D_PageTicker;
begin
  dec(TMainLocalRoutines.pagetic);
  if TMainLocalRoutines.pagetic < 0 then
    D_AdvanceDemo;
end;

//
// D_PageDrawer
//

//==============================================================================
//
// D_PageDrawer
//
//==============================================================================
class procedure TMainRoutines.D_PageDrawer;
begin
  TVideoRoutines.V_PageDrawer(TMainLocalRoutines.pagename);
  TMainLocalRoutines.D_RendererPageLogo.DrawOverPage(TMainLocalRoutines.demosequence);
end;

//==============================================================================
//
// D_AdvanceDemo
// Called after each demo or intro demosequence finishes
//
//==============================================================================
class procedure TMainRoutines.D_AdvanceDemo;
begin
  if TGameSession.GameState <> GS_ENDOOM then
    advancedemo := true;
end;

//==============================================================================
// D_DoAdvanceDemo
//
// This cycles through the demo sequences.
// FIXME - version dependend demo numbers?
//
//==============================================================================
class procedure TMainRoutines.D_DoAdvanceDemo;
begin
  TGameSession.Players[TGameSession.ConsolePlayer].playerstate := PST_LIVE;  // not reborn
  advancedemo := false;
  TGameSession.UserGame := false; // no save/end game here
  TGameSession.Paused := false;
  TGameSession.GameAction := ga_nothing;

  if TGameStatState.gamemode = retail then
    TMainLocalRoutines.demosequence := (TMainLocalRoutines.demosequence + 1) mod 7
  else
    TMainLocalRoutines.demosequence := (TMainLocalRoutines.demosequence + 1) mod 6;

  case TMainLocalRoutines.demosequence of
    0:
      begin
        if TGameStatState.gamemode = commercial then
          TMainLocalRoutines.pagetic := TICRATE * 11
        else
          TMainLocalRoutines.pagetic := (TICRATE * 170) div 35;
        TGameSession.GameState := GS_DEMOSCREEN;
        TMainLocalRoutines.pagename := TDelphiRoutines.decide(TGameStatState.customgame = cg_bfg2, TVideoDataRoutines.pg_DMENUPIC, TVideoDataRoutines.pg_TITLE);
        if TGameStatState.gamemode = commercial then
          TSoundRoutines.S_StartMusic(Ord(mus_dm2ttl))
        else
          TSoundRoutines.S_StartMusic(Ord(mus_intro));
      end;
    1:
      begin
        TGameRoutines.G_DeferedPlayDemo('1');
      end;
    2:
      begin
        TMainLocalRoutines.pagetic := (TICRATE * 200) div 35;
        TGameSession.GameState := GS_DEMOSCREEN;
        TMainLocalRoutines.pagename := TVideoDataRoutines.pg_CREDIT;
      end;
    3:
      begin
        TGameRoutines.G_DeferedPlayDemo('2');
      end;
    4:
      begin
        TGameSession.GameState := GS_DEMOSCREEN;
        if TGameStatState.gamemode = commercial then
        begin
          TMainLocalRoutines.pagetic := TICRATE * 11;
          TMainLocalRoutines.pagename := TDelphiRoutines.decide(TGameStatState.customgame = cg_bfg2, TVideoDataRoutines.pg_DMENUPIC, TVideoDataRoutines.pg_TITLE);
          TSoundRoutines.S_StartMusic(Ord(mus_dm2ttl));
        end
        else
        begin
          TMainLocalRoutines.pagetic := (TICRATE * 200) div 35;
          if TGameStatState.gamemode = retail then
            TMainLocalRoutines.pagename := TVideoDataRoutines.pg_CREDIT
          else
            TMainLocalRoutines.pagename := TVideoDataRoutines.pg_HELP2;
        end;
      end;
    5:
      begin
        TGameRoutines.G_DeferedPlayDemo('3');
      end;
    // THE DEFINITIVE DOOM Special Edition demo
    6:
      begin
        TGameRoutines.G_DeferedPlayDemo('4');
      end;
  end;
{$IFDEF RADIX}
  // Radix has one page, the title: it stands for the credits and the help page of Doom
  if TMainLocalRoutines.demosequence in [2, 4] then
    TMainLocalRoutines.pagename := TVideoDataRoutines.pg_TITLE;
{$ENDIF}
end;

//==============================================================================
//
// D_StartTitle
//
//==============================================================================
class procedure TMainRoutines.D_StartTitle;
begin
  TGameSession.GameAction := ga_nothing;
  TMainLocalRoutines.demosequence := -1;
  D_AdvanceDemo;
end;

//==============================================================================
//
// D_ConfigureRendererStartup
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureRendererStartup(const AStartup: IEngineRendererStartup);
begin
  TMainLocalRoutines.renderer_startup := AStartup;
end;

//==============================================================================
//
// D_RendererStartup
//
//==============================================================================
class function TMainLocalRoutines.D_RendererStartup: IEngineRendererStartup;
begin
  if not Assigned(TMainLocalRoutines.renderer_startup) then
    I_Error('D_RendererStartup(): the start of the renderer was not given (D_ConfigureRendererStartup)');
  Result := TMainLocalRoutines.renderer_startup;
end;

//==============================================================================
//
// D_ConfigureRendererViewBlank
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureRendererViewBlank(const AViewBlank: IEngineRendererViewBlank);
begin
  TMainLocalRoutines.renderer_view_blank := AViewBlank;
end;

//==============================================================================
//
// D_RendererViewBlank
//
//==============================================================================
class function TMainLocalRoutines.D_RendererViewBlank: IEngineRendererViewBlank;
begin
  if not Assigned(TMainLocalRoutines.renderer_view_blank) then
    I_Error('D_RendererViewBlank(): the blanking of the view was not given (D_ConfigureRendererViewBlank)');
  Result := TMainLocalRoutines.renderer_view_blank;
end;

//==============================================================================
//
// D_ConfigureRendererPageLogo
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureRendererPageLogo(const APageLogo: IEngineRendererPageLogo);
begin
  TMainLocalRoutines.renderer_page_logo := APageLogo;
end;

//==============================================================================
//
// D_RendererPageLogo
//
//==============================================================================
class function TMainLocalRoutines.D_RendererPageLogo: IEngineRendererPageLogo;
begin
  if not Assigned(TMainLocalRoutines.renderer_page_logo) then
    I_Error('D_RendererPageLogo(): the logo over the pages was not given (D_ConfigureRendererPageLogo)');
  Result := TMainLocalRoutines.renderer_page_logo;
end;

//==============================================================================
//
// D_ConfigureRendererDisplay
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureRendererDisplay(const ADisplay: IEngineRendererDisplay);
begin
  TMainLocalRoutines.renderer_display := ADisplay;
end;

//==============================================================================
//
// D_RendererDisplay
//
//==============================================================================
class function TMainLocalRoutines.D_RendererDisplay: IEngineRendererDisplay;
begin
  if not Assigned(TMainLocalRoutines.renderer_display) then
    I_Error('D_RendererDisplay(): the display of the renderer was not given (D_ConfigureRendererDisplay)');
  Result := TMainLocalRoutines.renderer_display;
end;
//==============================================================================
//
// D_AddFile
//
//==============================================================================
class procedure TMainRoutines.D_AddFile(const AFileName: string);
var
  LFileName: string;
  LGlNodesFile: string;
begin
  if AFileName <> '' then
  begin
    LFileName := D_FileInDoomPath(AFileName);
    if TMainLocalRoutines.wadfiles.IndexOf(LFileName) >= 0 then
      exit;
    try
      TMainLocalRoutines.wadfiles.Add(LFileName);
      TPakRoutines.PAK_AddFile(LFileName);
      TWadCheckRoutines.D_CheckCustomWad(LFileName);
      // the GL nodes (.GWA) of the file, before its GL_xxxx lumps (only the OpenGL renderer has them)
      LGlNodesFile := TMainLocalRoutines.D_RendererStartup.GlNodesFile(LFileName);
      if LGlNodesFile <> '' then
        TMainLocalRoutines.wadfiles.Add(LGlNodesFile);
    except
      TConsolePrinter.Printf('D_AddFile(): Can not add %s'#13#10, [AFileName]);
    end;
  end;
end;

//==============================================================================
//
// D_WadsAutoLoad
//
//==============================================================================
class procedure TMainLocalRoutines.D_WadsAutoLoad(const AFnames: string);
var
  LNames: TArray<string>;
  LI: integer;
begin
  LNames := TCommandLineFileList.Split(AFnames);
  for LI := 0 to Length(LNames) - 1 do
    TMainRoutines.D_AddFile(LNames[LI]);
end;

//==============================================================================
//
// D_PaksAutoload
//
//==============================================================================
class procedure TMainLocalRoutines.D_PaksAutoload(const AFnames: string);
var
  LNames: TArray<string>;
  LI: integer;
begin
  LNames := TCommandLineFileList.Split(AFnames);
  for LI := 0 to Length(LNames) - 1 do
    TPakRoutines.PAK_AddFile(LNames[LI]);
end;

//==============================================================================
//
// D_ConfigureIwad
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureIwad(const ALocator: IIwadLocator; const AIdentifier: IIwadIdentifier);
begin
  TMainLocalRoutines.iwad_locator := ALocator;
  TMainLocalRoutines.iwad_identifier := AIdentifier;
end;

//==============================================================================
//
// D_FileInDoomPath
//
//==============================================================================
class function TMainRoutines.D_FileInDoomPath(const AFn: string): string;
begin
  if not Assigned(TMainLocalRoutines.iwad_locator) then
    I_Error('D_FileInDoomPath(): the IWAD locator was not given (D_ConfigureIwad)');
  result := TMainLocalRoutines.iwad_locator.Locate(AFn);
end;

const
  SYSWAD = _GAME + '32.swd';

//==============================================================================
//
// D_AddSystemWAD
//
//==============================================================================
class procedure TMainLocalRoutines.D_AddSystemWAD;
var
  LDdsyswad: string;
begin
  LDdsyswad := TMainRoutines.D_FileInDoomPath(SYSWAD);
  if TDelphiRoutines.fexists(LDdsyswad) then
    TMainRoutines.D_AddFile(LDdsyswad)
  else
    I_Warning('D_AddSystemWAD(): System WAD %s not found.'#13#10, [SYSWAD]);
end;

//==============================================================================
//
// IdentifyVersion
// Checks availability of IWAD files by name,
// to determine whether registered/commercial features
// should be executed (notably loading PWAD's).
//
//==============================================================================
class procedure TMainLocalRoutines.IdentifyVersion;
var
  LCustomname: string;
  LIdent: TIwadIdentification;
  LP: integer;
begin
  if not Assigned(TMainLocalRoutines.iwad_identifier) then
    I_Error('IdentifyVersion(): the IWAD identifier was not given (D_ConfigureIwad)');

  // the file that the player chose
  LCustomname := '';
  LP := TArgvRoutines.M_CheckParm('-mainwad');
  if LP = 0 then
    LP := TArgvRoutines.M_CheckParm('-iwad');
  if (LP > 0) and (LP < TArgvRoutines.myargc - 1) then
    LCustomname := TArgvRoutines.myargv[LP + 1];
  TMainLocalRoutines.doomcwad := '';
  if TMainLocalRoutines.iwad_identifier.TryIdentifyCustom(LCustomname, LIdent) then
  begin
    TMainLocalRoutines.doomcwad := LIdent.CustomPath;
    TConsolePrinter.Printf(' External main wad in use: %s'#13#10, [TMainLocalRoutines.doomcwad]);
    TGameStatState.gamemode := indetermined;
    TMainRoutines.D_AddFile(TMainLocalRoutines.doomcwad);
    exit;
  end;
  if TArgvRoutines.M_CheckParm('-shdev') > 0 then
  begin
    TGameStatState.gamemode := shareware;
    TMainRoutines.devparm := true;
    TMainRoutines.D_AddFile(DEVDATA + 'doom1.wad');
    TMainRoutines.D_AddFile(DEVMAPS + 'data_se/texture1.lmp');
    TMainRoutines.D_AddFile(DEVMAPS + 'data_se/pnames.lmp');
    exit;
  end;

  if TArgvRoutines.M_CheckParm('-regdev') > 0 then
  begin
    TGameStatState.gamemode := registered;
    TMainRoutines.devparm := true;
    TMainRoutines.D_AddFile(DEVDATA + 'doom.wad');
    TMainRoutines.D_AddFile(DEVMAPS + 'data_se/texture1.lmp');
    TMainRoutines.D_AddFile(DEVMAPS + 'data_se/texture2.lmp');
    TMainRoutines.D_AddFile(DEVMAPS + 'data_se/pnames.lmp');
    exit;
  end;

  if TArgvRoutines.M_CheckParm('-comdev') > 0 then
  begin
    TGameStatState.gamemode := commercial;
    TMainRoutines.devparm := true;
    TMainRoutines.D_AddFile(DEVDATA + 'doom2.wad');

    TMainRoutines.D_AddFile(DEVMAPS + 'cdata/texture1.lmp');
    TMainRoutines.D_AddFile(DEVMAPS + 'cdata/pnames.lmp');
    exit;
  end;

  LIdent := TMainLocalRoutines.iwad_identifier.IdentifyKnown;
  if not LIdent.Found then
  begin
    TConsolePrinter.Printf('Game mode indeterminate.'#13#10);
    TGameStatState.gamemode := indetermined;
    exit;
  end;

  case LIdent.Mode of
    igmShareware: TGameStatState.gamemode := shareware;
    igmRegistered: TGameStatState.gamemode := registered;
    igmRetail: TGameStatState.gamemode := retail;
    igmCommercial: TGameStatState.gamemode := commercial;
    igmIndetermined: TGameStatState.gamemode := indetermined; // Will check if retail or register mode later
  end;
  case LIdent.Mission of
    imsDoom: TGameStatState.gamemission := doom;
    imsDoom2: TGameStatState.gamemission := doom2;
    imsPlutonia: TGameStatState.gamemission := pack_plutonia;
    imsTnt: TGameStatState.gamemission := pack_tnt;
  end;
  if LIdent.IsBfg2 then
    TGameStatState.customgame := cg_bfg2;
  if LIdent.IsFrench then
  begin
    // C'est ridicule!
    // Let's handle languages in config files, okay?
    TGameStatState.language := french;
    TConsolePrinter.Printf('French version'#13#10);
  end;
  TMainRoutines.D_AddFile(LIdent.Files[0]);
end;

//==============================================================================
// FindResponseFile
//
// Find a Response File
//
// JVAL: Changed to handle more than 1 response files
//
//==============================================================================
class procedure TMainLocalRoutines.FindResponseFile;
var
  LArguments: TArray<string>;
  LI: integer;
begin
  SetLength(LArguments, TArgvRoutines.myargc);
  for LI := 0 to TArgvRoutines.myargc - 1 do
    LArguments[LI] := TArgvRoutines.myargv[LI];
  LArguments := D_ResponseFiles.Expand(LArguments, MAXARGS);
  for LI := 0 to Length(LArguments) - 1 do
    TArgvRoutines.myargv[LI] := LArguments[LI];
  TArgvRoutines.myargc := Length(LArguments);
end;

//==============================================================================
//
// D_Configure
//
//==============================================================================
class procedure TMainRoutines.D_Configure(const AEngine: IIdTechEngine);
begin
  TMainLocalRoutines.idtech_engine := AEngine;
end;

//==============================================================================
//
// D_EngineVersion
//
//==============================================================================
class function TMainRoutines.D_EngineVersion: integer;
begin
  if Assigned(TMainLocalRoutines.idtech_engine) then
    result := TMainLocalRoutines.idtech_engine.Version.Number
  else
    result := VERSION;
end;

//==============================================================================
//
// D_Version
//
//==============================================================================
class function TMainRoutines.D_Version: string;
begin
  TTextFormatter.Sprintf(result, Apptitle + ' version %d.%.*d', [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
end;

//==============================================================================
//
// D_VersionBuilt
//
//==============================================================================
class function TMainRoutines.D_VersionBuilt: string;
begin
  TTextFormatter.Sprintf(result, ' built %s', [TSystemRoutines.I_VersionBuilt]);
end;

//==============================================================================
//
// D_CmdVersion
//
//==============================================================================
class procedure TMainLocalRoutines.D_CmdVersion;
begin
  TConsolePrinter.Printf('%s,%s'#13#10, [TMainRoutines.D_Version, TMainRoutines.D_VersionBuilt]);
end;

//==============================================================================
//
// D_CmdAddPakFile
//
//==============================================================================
class procedure TMainLocalRoutines.D_CmdAddPakFile(const AParm: string);
var
  LFiles: TDStringList;
  LI: integer;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Please specify the pak file or directory to load'#13#10);
    exit;
  end;

  // JVAL
  // If a shareware game do not allow external files
  if TGameStatState.gamemode = shareware then
  begin
    I_Warning('You cannot use external files with the shareware version. Register!'#13#10);
    exit;
  end;

  if (Pos('*', AParm) > 0) or (Pos('?', AParm) > 0) then // It's a mask
    LFiles := TDelphiRoutines.findfiles(AParm)
  else
  begin
    LFiles := TDStringList.Create;
    LFiles.Add(AParm)
  end;

  try

    for LI := 0 to LFiles.Count - 1 do
      if not TPakRoutines.PAK_AddFile(LFiles[LI]) then
        I_Warning('PAK_AddFile(): %s could not be added to PAK file system.'#13#10, [LFiles[LI]]);

  finally
    LFiles.Free;
  end;

end;

//==============================================================================
//
// D_StartThinkers
//
//==============================================================================
class procedure TMainLocalRoutines.D_StartThinkers;
begin
  TInfoRoutines.Info_Init(true);
  TConsolePrinter.Printf('Thinkers initialized'#13#10);
end;

//==============================================================================
//
// D_StopThinkers
//
//==============================================================================
class procedure TMainLocalRoutines.D_StopThinkers;
begin
  if TGameSession.DemoPlayback then
  begin
    I_Warning('Thinkers can not be disabled during demo playback.'#13#10);
    exit;
  end;

  if TGameSession.DemoRecording then
  begin
    I_Warning('Thinkers can not be disabled during demo recording.'#13#10);
    exit;
  end;

  TInfoRoutines.Info_Init(false);
  TConsolePrinter.Printf('Thinkers disabled'#13#10);
end;

//==============================================================================
//
// D_AddWADFiles
//
//==============================================================================
class procedure TMainLocalRoutines.D_AddWADFiles(const AParm: string);
var
  LP: integer;
begin
  LP := TArgvRoutines.M_CheckParm(AParm);
  if LP <> 0 then
  begin
  // the parms after p are wadfile/lump names,
  // until end of parms or another - preceded parm
    TGameStatState.modifiedgame := true; // homebrew levels
    inc(LP);
    while (LP < TArgvRoutines.myargc) and (TArgvRoutines.myargv[LP][1] <> '-') do
    begin
      TMainRoutines.D_AddFile(TMainRoutines.D_FileInDoomPath(TArgvRoutines.myargv[LP]));
      inc(LP);
    end;
  end;
end;

//==============================================================================
//
// D_AddPAKFiles
//
//==============================================================================
class procedure TMainLocalRoutines.D_AddPAKFiles(const AParm: string);
var
  LP: integer;
begin
  LP := TArgvRoutines.M_CheckParm(AParm);
  if LP <> 0 then
  begin
  // the parms after p are wadfile/lump names,
  // until end of parms or another - preceded parm
    TGameStatState.modifiedgame := true; // homebrew levels
    TGameStatState.externalpakspresent := true;
    inc(LP);
    while (LP < TArgvRoutines.myargc) and (TArgvRoutines.myargv[LP][1] <> '-') do
    begin
      TPakRoutines.PAK_AddFile(TArgvRoutines.myargv[LP]);
      inc(LP);
    end;
  end;
end;

//==============================================================================
//
// D_AddDEHFiles
//
//==============================================================================
class procedure TMainLocalRoutines.D_AddDEHFiles(const AParm: string);
var
  LP: integer;
begin
  LP := TArgvRoutines.M_CheckParm(AParm);
  if LP <> 0 then
  begin
  // the parms after p are wadfile/lump names,
  // until end of parms or another - preceded parm
    TGameStatState.modifiedgame := true; // homebrew levels
    TGameStatState.externaldehspresent := true;
    inc(LP);
    while (LP < TArgvRoutines.myargc) and (TArgvRoutines.myargv[LP][1] <> '-') do
    begin
      TDehBaseRoutines.DEH_ParseFile(TArgvRoutines.myargv[LP]);
      inc(LP);
    end;
  end;
end;

//==============================================================================
//
// D_IdentifyGameDirectories
//
//==============================================================================
class procedure TMainLocalRoutines.D_IdentifyGameDirectories;
var
  LGamedirectorystring: string;
  LWadnames: TArray<string>;
  LI: integer;
  LWad: string;
begin
  case TGameStatState.gamemission of
    doom2: LGamedirectorystring := 'DOOM2,DOOM.DOOM2,DOOM1,DOOM';
    pack_tnt: LGamedirectorystring := 'DOOM2-TNT,DOOM.DOOM2.TNT,TNT,DOOM2,DOOM1,DOOM';
    pack_plutonia: LGamedirectorystring := 'DOOM2-PLUT,DOOM.DOOM2.PLUTONIA,PLUTONIA,DOOM2,DOOM1,DOOM';
  else
    LGamedirectorystring := 'TEXTURES,DOOM1,DOOM';
  end;
  SetLength(LWadnames, wadfiles.Count);
  for LI := 0 to wadfiles.Count - 1 do
    LWadnames[LI] := TDelphiRoutines.strupper(TDelphiRoutines.fname(wadfiles[LI]));
  LGamedirectorystring := TPakGameDirectories.Compose(LGamedirectorystring, LWadnames);

  TGameDefState.gamedirectories := TPakRoutines.PAK_GetDirectoryListFromString(LGamedirectorystring);
  for LI := 0 to TGameDefState.gamedirectories.Count - 1 do
  begin
    LWad := TGameDefState.gamedirectories[LI];
    if LWad <> '' then
      if LWad[length(LWad)] = '\' then
        TConsolePrinter.Printf(' %s'#13#10, [LWad]);
  end;
end;

//==============================================================================
//
// D_CheckCommonParams
//
//==============================================================================
class procedure TMainLocalRoutines.D_CheckCommonParams;
var
  LP: integer;
begin
  TMainLocalRoutines.D_RendererStartup.ReadFullScreenParameters;

  LP := TArgvRoutines.M_CheckParm('-zaxisshift');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameDefState.zaxisshift := true;

  LP := TArgvRoutines.M_CheckParm('-nozaxisshift');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameDefState.zaxisshift := false;

  TMainLocalRoutines.D_RendererStartup.ReadRendererParameters;

  if TArgvRoutines.M_Checkparm('-ultrares') <> 0 then
    TRendererHires.detailLevel := DL_ULTRARES;

  if TArgvRoutines.M_Checkparm('-hires') <> 0 then
    TRendererHires.detailLevel := DL_HIRES;

  if TArgvRoutines.M_Checkparm('-normalres') <> 0 then
    TRendererHires.detailLevel := DL_NORMAL;

  if TArgvRoutines.M_Checkparm('-mediumres') <> 0 then
    TRendererHires.detailLevel := DL_MEDIUM;

  if TArgvRoutines.M_Checkparm('-lowres') <> 0 then
    TRendererHires.detailLevel := DL_LOW;

  if TArgvRoutines.M_Checkparm('-lowestres') <> 0 then
    TRendererHires.detailLevel := DL_LOWEST;

  if TArgvRoutines.M_Checkparm('-interpolate') <> 0 then
    TRendererInterpolation.interpolate := true;

  if TArgvRoutines.M_Checkparm('-nointerpolate') <> 0 then
    TRendererInterpolation.interpolate := false;

  LP := TArgvRoutines.M_CheckParm('-forcecompatibilitymode');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.ForceCompatibilityMode := true;

  LP := TArgvRoutines.M_CheckParm('-compatibilitymode');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.CompatibilityMode := true;

  LP := TArgvRoutines.M_CheckParm('-nocompatibilitymode');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.CompatibilityMode := false;

  LP := TArgvRoutines.M_CheckParm('-spawnmask');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
    TMobjRoutines.spawnmask := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);

  TGameSession.OldCompatibilityMode := TGameSession.CompatibilityMode;

  LP := TArgvRoutines.M_CheckParm('-spawnrandommonsters');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TMobjOptionsData.spawnrandommonsters := true;

  LP := TArgvRoutines.M_CheckParm('-nospawnrandommonsters');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TMobjOptionsData.spawnrandommonsters := false;

  LP := TArgvRoutines.M_CheckParm('-mouse');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.usemouse := true;

  LP := TArgvRoutines.M_CheckParm('-nomouse');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.usemouse := false;

  LP := TArgvRoutines.M_CheckParm('-invertmouselook');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.invertmouselook := true;

  LP := TArgvRoutines.M_CheckParm('-noinvertmouselook');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.invertmouselook := false;

  LP := TArgvRoutines.M_CheckParm('-invertmouseturn');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.invertmouseturn := true;

  LP := TArgvRoutines.M_CheckParm('-noinvertmouseturn');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.invertmouseturn := false;

  LP := TArgvRoutines.M_CheckParm('-nojoystick');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.usejoystick := false;

  LP := TArgvRoutines.M_CheckParm('-joystick');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) then
    TGameSession.usejoystick := true;

  D_ScreenSize.Resolve(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

  TMainLocalRoutines.D_RendererStartup.ApplyScreenSize(TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

  TMainRoutines.singletics := TArgvRoutines.M_CheckParm('-singletics') > 0;

  LP := TArgvRoutines.M_CheckParm('-autoscreenshot');
  autoscreenshot := LP > 0;

  nodrawers := TArgvRoutines.M_CheckParm('-nodraw') <> 0;
  noblit := TArgvRoutines.M_CheckParm('-noblit') <> 0;
  norender := TArgvRoutines.M_CheckParm('-norender') <> 0;
  TMainLocalRoutines.D_RendererViewBlank.ReadParameters;

  if TArgvRoutines.M_CheckParm('-usetransparentsprites') <> 0 then
    TRendererHires.usetransparentsprites := true;
  if TArgvRoutines.M_CheckParm('-dontusetransparentsprites') <> 0 then
    TRendererHires.usetransparentsprites := false;
  if TArgvRoutines.M_CheckParm('-uselightboost') <> 0 then
    TRendererLights.uselightboost := true;
  if TArgvRoutines.M_CheckParm('-dontuselightboost') <> 0 then
    TRendererLights.uselightboost := false;
  LP := TArgvRoutines.M_CheckParm('-lightboostfactor');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    LP := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1], -1);
    if (LP >= LFACTORMIN) and (LP <= LFACTORMAX) then
      TRendererLights.lightboostfactor := LP
    else
      I_Warning('Invalid lightboostfactor specified from command line %d. Specify a value in range (%d..%d)'#13#10, [LP, LFACTORMIN, LFACTORMAX]);
  end;
  if TArgvRoutines.M_CheckParm('-chasecamera') <> 0 then
    TRendererCameras.chasecamera := true;
  if TArgvRoutines.M_CheckParm('-nochasecamera') <> 0 then
    TRendererCameras.chasecamera := false;
end;

//==============================================================================
//
// D_CheckInteterminedMode
//
//==============================================================================
class procedure TMainLocalRoutines.D_CheckInteterminedMode;
begin
  if TGameStatState.customgame = cg_chex then
    TStartupConsoleRoutines.SUC_SetGameMode('Chex Quest')
  else if TGameStatState.customgame = cg_chex2 then
    TStartupConsoleRoutines.SUC_SetGameMode('Chex Quest 2')
  else if TGameStatState.customgame = cg_freedoom then
    TStartupConsoleRoutines.SUC_SetGameMode('FREEDOOM')
  else if TGameStatState.customgame = cg_bfg2 then
    TStartupConsoleRoutines.SUC_SetGameMode('DOOM2: BFG Edition')
  else if TGameStatState.customgame = cg_hacx then
    TStartupConsoleRoutines.SUC_SetGameMode('HACX');
{$IFDEF RADIX}
  // the lumps of Radix come from RADIX.DAT (IdTech1\Radix): RADIXINF says so. The edition (shareware
  // or registered) is told by the CRC of the file (radix_version); a file that the table does
  // not have is registered when it has the third episode, as Rad-X did
  if (TGameStatState.gamemode = indetermined) and (TWadRoutines.W_CheckNumForName('RADIXINF') <> -1) then
  begin
    TGameStatState.gamemission := doom;
    TGameStatState.gamemode := TRadixVersionRoutines.RX_GameMode;
    if TGameStatState.gamemode <> indetermined then
      TStartupConsoleRoutines.SUC_SetGameMode(TRadixVersionRoutines.RX_VersionString)
    else if TWadRoutines.W_CheckNumForName('e3m1') <> -1 then
    begin
      TGameStatState.gamemode := registered;
      TStartupConsoleRoutines.SUC_SetGameMode('Radix Registered');
    end
    else
    begin
      TGameStatState.gamemode := shareware;
      TStartupConsoleRoutines.SUC_SetGameMode('Radix Shareware');
    end;
    TConsolePrinter.Printf('%s'#13#10, [TRadixVersionRoutines.RX_VersionString]);
  end;
{$ENDIF}
{$IFDEF SPEED}
  // the lumps of Speed Haste come from SPEEDH.JCL (IdTech1\Speed): SPEEDINF says so. The edition
  // (shareware or registered) is told by the circuits: not done yet, the shareware rules are used
  if (TGameStatState.gamemode = indetermined) and (TWadRoutines.W_CheckNumForName('SPEEDINF') <> -1) then
  begin
    TGameStatState.gamemission := doom;
    TGameStatState.gamemode := shareware;
    TStartupConsoleRoutines.SUC_SetGameMode('Speed Haste');
  end;
{$ENDIF}
  if TGameStatState.gamemode = indetermined then
  begin
    if TWadRoutines.W_CheckNumForName('e4m1') <> -1 then
    begin
      TGameStatState.gamemission := doom;
      TGameStatState.gamemode := retail;
      TStartupConsoleRoutines.SUC_SetGameMode('Ultimate Doom');
    end
    else if TWadRoutines.W_CheckNumForName('e3m1') <> -1 then
    begin
      TGameStatState.gamemission := doom;
      TGameStatState.gamemode := registered;
      TStartupConsoleRoutines.SUC_SetGameMode('Registered Doom');
    end
    else if TWadRoutines.W_CheckNumForName('e1m1') <> -1 then
    begin
      TGameStatState.gamemission := doom;
      TGameStatState.gamemode := shareware;
      TStartupConsoleRoutines.SUC_SetGameMode('Shareware Doom');
    end
    else if TWadRoutines.W_CheckNumForName('map01') <> -1 then
    begin
      TGameStatState.gamemode := commercial;
      if Pos('TNT.WAD', TDelphiRoutines.strupper(TMainLocalRoutines.doomcwad)) > 0 then
      begin
        TGameStatState.gamemission := pack_tnt;
        TStartupConsoleRoutines.SUC_SetGameMode('TNT Evilution');
      end
      else if Pos('PLUTONIA.WAD', TDelphiRoutines.strupper(TMainLocalRoutines.doomcwad)) > 0 then
      begin
        TGameStatState.gamemission := pack_plutonia;
        TStartupConsoleRoutines.SUC_SetGameMode('The Plutonia Experiment');
      end
      else
      begin
        TGameStatState.gamemission := doom2;
        if TGameStatState.customgame = cg_freedoom then
          TStartupConsoleRoutines.SUC_SetGameMode('FREEDOOM')
        else
          TStartupConsoleRoutines.SUC_SetGameMode('DOOM2: Hell On Earth');
      end;
    end
    else
      I_Error('Game mode indetermined'#13#10);
  end
  else
  begin
    if TGameStatState.customgame = cg_chex then
      TStartupConsoleRoutines.SUC_SetGameMode('Chex Quest')
    else if TGameStatState.customgame = cg_chex2 then
       TStartupConsoleRoutines.SUC_SetGameMode('Chex Quest 2')
    else if TGameStatState.customgame = cg_freedoom then
       TStartupConsoleRoutines.SUC_SetGameMode('FREEDOOM')
    else if TGameStatState.customgame = cg_bfg2 then
       TStartupConsoleRoutines.SUC_SetGameMode('DOOM2: BFG Edition')
    else if TGameStatState.customgame = cg_hacx then
       TStartupConsoleRoutines.SUC_SetGameMode('HACX')
    else if (TGameStatState.gamemission = doom) and (TGameStatState.gamemode = retail) then
      TStartupConsoleRoutines.SUC_SetGameMode('Ultimate Doom')
    else if (TGameStatState.gamemission = doom) and (TGameStatState.gamemode = registered) then
      TStartupConsoleRoutines.SUC_SetGameMode('Registered Doom')
    else if (TGameStatState.gamemission = doom) and (TGameStatState.gamemode = shareware) then
      TStartupConsoleRoutines.SUC_SetGameMode('Shareware Doom')
    else if TGameStatState.gamemode = commercial then
    begin
      if TGameStatState.gamemission = pack_tnt then
        TStartupConsoleRoutines.SUC_SetGameMode('TNT Evilution')
      else if TGameStatState.gamemission = pack_plutonia then
        TStartupConsoleRoutines.SUC_SetGameMode('The Plutonia Experiment')
      else if TGameStatState.gamemission = doom2 then
        TStartupConsoleRoutines.SUC_SetGameMode('DOOM2: Hell On Earth');
    end;
  end;

  if TGameStatState.customgame = cg_hacx then
    D_Defaults.ForceBoolean('decorate_as_actordef', false);
end;

//==============================================================================
//
// D_FillGameDefines
//
//==============================================================================
class procedure TMainLocalRoutines.D_FillGameDefines;
begin
  D_GameDefines.Add('doom');

  case TGameStatState.gamemode of
    shareware:
      begin
        D_GameDefines.Add('shareware');
        D_GameDefines.Add('doom1');
      end;
    registered:
      begin
        D_GameDefines.Add('registered');
        D_GameDefines.Add('doom1');
      end;
    commercial:
      begin
        D_GameDefines.Add('commercial');
        D_GameDefines.Add('doom2');
      end;
    retail:
      begin
        D_GameDefines.Add('retail');
        D_GameDefines.Add('doom1');
      end;
  end;

  case TGameStatState.gamemission of
    doom2: D_GameDefines.Add('doom2');
    pack_tnt:
      begin
        D_GameDefines.Add('doom2');
        D_GameDefines.Add('tnt');
      end;
    pack_plutonia:
      begin
        D_GameDefines.Add('doom2');
        D_GameDefines.Add('plutonia');
      end;
  end;

  case TGameStatState.customgame of
    cg_chex: D_GameDefines.Add('chex');
    cg_chex2:
      begin
        D_GameDefines.Add('chex');
        D_GameDefines.Add('chex2');
      end;
    cg_hacx: D_GameDefines.Add('hacx');
    cg_freedoom: D_GameDefines.Add('freedoom');
    cg_bfg2:
      begin
        D_GameDefines.Add('bfg');
        D_GameDefines.Add('bfg2');
      end;
  end;

  TMainLocalRoutines.D_RendererStartup.AddScriptDefines(D_GameDefines);
end;

//==============================================================================
//
// M_FindDefaultFile
//
//==============================================================================
class procedure TMainLocalRoutines.M_FindDefaultFile;
begin
  TMainRoutines.basedefault :=
{$IFDEF FPC}'Doom32f.ini'
{$ELSE}'Doom32.ini'
{$ENDIF};
  if (TArgvRoutines.M_CheckParm('-shdev') > 0) or (TArgvRoutines.M_CheckParm('-regdev') > 0) or (TArgvRoutines.M_CheckParm('-comdev') > 0)then
    TMainRoutines.basedefault := DEVDATA +
{$IFDEF FPC}'Doom32f.ini'
{$ELSE}'Doom32.ini'
{$ENDIF};
  if TArgvRoutines.M_CheckParmCDROM then
  begin
    TConsolePrinter.Printf(TDoomTexts.D_CDROM);
    TMainRoutines.basedefault := CD_WORKDIR +
{$IFDEF FPC}'Doom32f.ini'
{$ELSE}'Doom32.ini'
{$ENDIF};
  end;
end;

//==============================================================================
//
// D_ConfigureLevel
//
//==============================================================================
class procedure TMainRoutines.D_ConfigureLevel(const ALoader: ILevelLoader);
begin
  TMainLocalRoutines.main_levelloader := ALoader;
end;

//==============================================================================
//
// D_LevelLoader
//
//==============================================================================
class function TMainLocalRoutines.D_LevelLoader: ILevelLoader;
begin
  if not Assigned(TMainLocalRoutines.main_levelloader) then
    I_Error('D_ConfigureLevel() was not called: the loading of the levels is missing');
  result := TMainLocalRoutines.main_levelloader;
end;

//==============================================================================
//
// D_DoomMain
//
//==============================================================================
class procedure TMainRoutines.D_DoomMain;
var
  LP: integer;
  LFilename: string;
  LScale: integer;
  L_time: integer;
  LStartloadingtime: Cardinal;
  LS_error: string;
  LI: integer;
  LJ: integer;
  LOldoutproc: TOutProc;
  LMb_min: integer; // minimum zone size
  LEpisodes: integer;
  LUext: string;
  LErr_shown: boolean;
  LKparm: string;
  LLump: integer;
begin
  LStartloadingtime := TSystemRoutines.I_GetTickCount;

  TStartupConsoleRoutines.SUC_Open;
  TDelphiRoutines.outproc := @TStartupConsoleRoutines.SUC_Outproc;
  TMainLocalRoutines.wadfiles := TDSTringList.Create;

  TConsolePrinter.Printf('Starting %s, %s'#13#10, [D_Version, D_VersionBuilt]);
  TMainLocalRoutines.D_RendererViewBlank.AddCommands;
  TConsoleCommandRoutines.C_AddCmd('ver, version', @TMainLocalRoutines.D_CmdVersion);
  TConsoleCommandRoutines.C_AddCmd('addpakfile, loadpakfile, addpak, loadpak', @TMainLocalRoutines.D_CmdAddPakFile);
  TConsoleCommandRoutines.C_AddCmd('startthinkers', @TMainLocalRoutines.D_StartThinkers);
  TConsoleCommandRoutines.C_AddCmd('stopthinkers', @TMainLocalRoutines.D_StopThinkers);

  TStartupConsoleRoutines.SUC_Progress(1);

  TConsolePrinter.Printf('M_InitArgv: Initializing command line parameters.'#13#10);
  TArgvRoutines.M_InitArgv;

  TStartupConsoleRoutines.SUC_Progress(2);

  TMainLocalRoutines.FindResponseFile;

  TConsolePrinter.Printf('I_InitializeIO: Initializing input/output streams.'#13#10);
  TIoRoutines.I_InitializeIO;

  TStartupConsoleRoutines.SUC_Progress(3);

  TConsolePrinter.Printf('M_LoadDefaults: Load system defaults.'#13#10);
  TMainLocalRoutines.M_FindDefaultFile;
  TMainLocalRoutines.D_Defaults.Load;              // load before initing other systems

  TMainLocalRoutines.D_AddSystemWAD; // Add system wad first

  TStartupConsoleRoutines.SUC_Progress(4);

  TMainLocalRoutines.IdentifyVersion;

  TStartupConsoleRoutines.SUC_Progress(5);

  TGameStatState.modifiedgame := false;

  TGameSession.NoMonsters := TArgvRoutines.M_CheckParm('-nomonsters') > 0;
  TGameSession.RespawnParm := TArgvRoutines.M_CheckParm('-respawn') > 0;
  TGameSession.FastParm := TArgvRoutines.M_CheckParm('-fast') > 0;
  devparm := TArgvRoutines.M_CheckParm('-devparm') > 0;
  hackshareware := TArgvRoutines.M_CheckParm('-hackshareware') > 0;
  debugmode := TArgvRoutines.M_CheckParm('-debugmode') > 0;
  TGameSession.PistolStart := TArgvRoutines.M_CheckParm('-pistolstart') > 0;

  TStartupConsoleRoutines.SUC_Progress(6);

  if TArgvRoutines.M_CheckParm('-altdeath') > 0 then
    TGameSession.DeathMatch := 2
  else if TArgvRoutines.M_CheckParm('-deathmatch') > 0 then
    TGameSession.DeathMatch := 1;

  case TGameStatState.gamemode of
    retail:
      begin
        TConsolePrinter.Printf(
           '                         ' +
           'The Ultimate DOOM Startup v%d.%.*d' +
           '                           '#13#10,
            [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
      end;
    shareware:
      begin
        TConsolePrinter.Printf(
           '                            ' +
           'DOOM Shareware Startup v%d.%.*d' +
           '                           '#13#10,
            [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
      end;
    registered:
      begin
        TConsolePrinter.Printf(
           '                            ' +
           'DOOM Registered Startup v%d.%.*d' +
           '                           '#13#10,
            [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
      end;
    commercial:
      begin
        TConsolePrinter.Printf(
           '                         ' +
           'DOOM 2: Hell on Earth v%d.%.*d' +
           '                           '#13#10,
            [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
      end;
  else
    TConsolePrinter.Printf(
           '                         ' +
           'Public DOOM - v%d.%.*d' +
           '                           '#13#10,
            [D_EngineVersion div 100, 2, D_EngineVersion mod 100]);
  end;

  if devparm then
    TConsolePrinter.Printf(TDoomTexts.D_DEVSTR);

  // turbo option
  LP := TArgvRoutines.M_CheckParm('-turbo');
  if LP <> 0 then
  begin
    if LP < TArgvRoutines.myargc - 1 then
      LScale := TStartupTurboScale.FromArgument(TArgvRoutines.myargv[LP + 1])
    else
      LScale := TStartupTurboScale.DefaultScale;
    TConsolePrinter.Printf(' turbo scale: %d'#13#10, [LScale]);
    // 22/3/2012
    TGameSession.forwardmove[0] := TGameSession.forwardmove[0] * LScale div 100;
    TGameSession.forwardmove[1] := TGameSession.forwardmove[1] * LScale div 100;
    TGameSession.sidemove[0] := TGameSession.sidemove[0] * LScale div 100;
    TGameSession.sidemove[1] := TGameSession.sidemove[1] * LScale div 100;
  end;

  TStartupConsoleRoutines.SUC_Progress(7);

  // add any files specified on the command line with -file wadfile
  // to the wad list
  //
  // convenience hack to allow -wart e m to add a wad file
  // prepend a tilde to the filename so wadfile will be reloadable
  LP := TArgvRoutines.M_CheckParm('-wart');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    TArgvRoutines.myargv[LP][5] := 'p';     // big hack, change to -warp

  // Map name handling.
    case TGameStatState.gamemode of
      shareware,
      retail,
      registered:
        begin
          if LP < TArgvRoutines.myargc - 2 then
          begin
            TTextFormatter.Sprintf(LFilename, '~' + DEVMAPS + 'E%sM%s.wad',
              [TArgvRoutines.myargv[LP + 1][1], TArgvRoutines.myargv[LP + 2][1]]);
            TConsolePrinter.Printf('Warping to Episode %s, Map %s.'#13#10,
              [TArgvRoutines.myargv[LP + 1], TArgvRoutines.myargv[LP + 2]]);
          end;
        end;
    else
      begin
        LP := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
        if LP < 10 then
          TTextFormatter.Sprintf(LFilename, '~' + DEVMAPS + 'cdata/map0%d.wad', [LP])
        else
          TTextFormatter.Sprintf (LFilename,'~' + DEVMAPS + 'cdata/map%d.wad', [LP]);
      end;
    end;

    D_AddFile(LFilename);
  end;

  TStartupConsoleRoutines.SUC_Progress(8);

  TMainLocalRoutines.D_AddWADFiles('-file');
  for LP := 1 to 9 do
    TMainLocalRoutines.D_AddWADFiles('-file' + TDelphiRoutines.itoa(LP));
  TMainLocalRoutines.D_AddWADFiles('-lfile');  // JVAL launcher specific

  TStartupConsoleRoutines.SUC_Progress(9);

  TConsolePrinter.Printf('PAK_InitFileSystem: Init PAK/ZIP/PK3/PK4 files.'#13#10);
  TPakRoutines.PAK_InitFileSystem;

  TStartupConsoleRoutines.SUC_Progress(10);

  TPakRoutines.PAK_LoadPendingPaks;

  TStartupConsoleRoutines.SUC_Progress(11);

  TMainLocalRoutines.D_AddPAKFiles('-pakfile');
  for LP := 1 to 9 do
    TMainLocalRoutines.D_AddPAKFiles('-pakfile' + TDelphiRoutines.itoa(LP));

  TStartupConsoleRoutines.SUC_Progress(15);

  TMainLocalRoutines.D_AddPAKFiles('-lpakfile'); // JVAL launcher specific

  TStartupConsoleRoutines.SUC_Progress(16);

  LP := TArgvRoutines.M_CheckParm('-playdemo');

  if LP = 0 then
    LP := TArgvRoutines.M_CheckParm('-timedemo');

  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    inc(LP);
    LFilename := TStartupDemoFileName.FromArgument(TArgvRoutines.myargv[LP]);
    D_AddFile(LFilename);
    TConsolePrinter.Printf('Playing demo %s.'#13#10, [LFilename]);
  end;

  // get skill / episode / map from parms
  startskill := skill_t(TDelphiRoutines.GetIntegerInRange(TMainRoutines.defaultskill, Ord(sk_baby), Ord(sk_nightmare)));
  startepisode := 1;
  startmap := 1;
  autostart := false;

  LP := TArgvRoutines.M_CheckParm('-skill');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    startskill := skill_t(Ord(TArgvRoutines.myargv[LP + 1][1]) - Ord('1'));
    autostart := true;
  end;

  LP := TArgvRoutines.M_CheckParm('-episode');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    startepisode := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
    startmap := 1;
    autostart := true;
  end;

  LP := TArgvRoutines.M_CheckParm('-timer');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) and (TGameSession.DeathMatch <> 0) then
  begin
    L_time := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
    TConsolePrinter.Printf('Levels will end after %d minute' + TDelphiRoutines.decide(L_time > 1, 's', '') + #13#10, [L_time]);
  end;

  LP := TArgvRoutines.M_CheckParm('-avg');
  if (LP <> 0) and (LP <= TArgvRoutines.myargc - 1) and (TGameSession.DeathMatch <> 0) then
    TConsolePrinter.Printf('Austin Virtual Gaming: Levels will end after 20 minutes'#13#10);

  TMainLocalRoutines.D_WadsAutoLoad(TMainRoutines.wads_autoload);
  TMainLocalRoutines.D_PaksAutoload(TMainRoutines.paks_autoload);

  TStartupConsoleRoutines.SUC_Progress(20);

  TMainLocalRoutines.D_CheckCommonParams;

// Try to guess minimum zone memory to allocate
  LMb_min := TStartupZoneSize.MinimumMegabytes(TStartupZoneSize.DefaultBaseMegabytes, TVideoRoutines.V_ScreensSize(SCN_FG));
  if TSystemRoutines.zonesize < LMb_min then
    TSystemRoutines.zonesize := LMb_min;

  TSystemRoutines.mb_used := TSystemRoutines.zonesize;

  LP := TArgvRoutines.M_CheckParm('-zone');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    TSystemRoutines.mb_used := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
    if TSystemRoutines.mb_used < LMb_min then
    begin
      TConsolePrinter.Printf('Zone memory allocation needs at least %d MB (%d).'#13#10, [LMb_min, TSystemRoutines.mb_used]);
      TSystemRoutines.mb_used := LMb_min;
    end;
    TSystemRoutines.zonesize := TSystemRoutines.mb_used;
  end;

  // init subsystems
  TConsolePrinter.Printf('Z_Init: Init zone memory allocation daemon, allocation %d MB.'#13#10, [TSystemRoutines.mb_used]);
  TZoneRoutines.Z_Init;

  TStartupConsoleRoutines.SUC_Progress(30);

  TConsolePrinter.Printf('I_InitInfo: Initialize information tables.'#13#10);
  TInfoRoutines.Info_Init(true);

  TStartupConsoleRoutines.SUC_Progress(31);

  TConsolePrinter.Printf('Info_InitStateOwners(): Initialize State Owners.'#13#10);
  TInfoCommonRoutines.Info_InitStateOwners;

  TStartupConsoleRoutines.SUC_Progress(32);

  for LP := 1 to TArgvRoutines.myargc do
  begin
    LUext := TDelphiRoutines.strupper(TDelphiRoutines.fext(TArgvRoutines.myargv[LP]));
    if (LUext = '.WAD') or (LUext = '.IWAD') or (LUext = '.OUT') then
      D_AddFile(TArgvRoutines.myargv[LP]);
    if (LUext = '.PK3') or
       (LUext = '.PK4') or
       (LUext = '.ZIP') or
       (LUext = '.PAK') then
    begin
      TGameStatState.modifiedgame := true;
      TGameStatState.externalpakspresent := true;
      TPakRoutines.PAK_AddFile(TArgvRoutines.myargv[LP]);
    end;
  end;

  TConsolePrinter.Printf('W_Init: Init WADfiles.'#13#10);
  if (TWadRoutines.W_InitMultipleFiles(TMainLocalRoutines.wadfiles) = 0) or (TWadRoutines.W_CheckNumForName('playpal') = -1) then
  begin
    if TDelphiRoutines.fexists(D_FileInDoomPath('CHEX.WAD')) then
      D_AddFile(D_FileInDoomPath('CHEX.WAD'))
    else if TDelphiRoutines.fexists(D_FileInDoomPath('HACX.WAD')) then
      D_AddFile(D_FileInDoomPath('HACX.WAD'))
    else if TDelphiRoutines.fexists(D_FileInDoomPath('FREEDOOM1.WAD')) then
      D_AddFile(D_FileInDoomPath('FREEDOOM1.WAD'))
    else if TDelphiRoutines.fexists(D_FileInDoomPath('FREEDOOM2.WAD')) then
      D_AddFile(D_FileInDoomPath('FREEDOOM2.WAD'))
    else if TDelphiRoutines.fexists(D_FileInDoomPath('FREEDM.WAD')) then
      D_AddFile(D_FileInDoomPath('FREEDM.WAD'))
    else if TDelphiRoutines.fexists(D_FileInDoomPath('FREEDOOM.WAD')) then
      D_AddFile(D_FileInDoomPath('FREEDOOM.WAD'));

    if (TWadRoutines.W_InitMultipleFiles(TMainLocalRoutines.wadfiles) = 0) or (TWadRoutines.W_CheckNumForName('playpal') = -1) then
    begin
      // JVAL
      //  If none wadfile has found as far,
      //  we search the current directory
      //  and we use the first WAD we find
      LFilename := TDelphiRoutines.findfile('*.wad');
      if LFilename <> '' then
      begin
        I_Warning('Loading unspecified wad file: %s'#13#10, [LFilename]);
        D_AddFile(LFilename);
      end
      else
      begin
        LFilename := TDelphiRoutines.findfile('*.iwad');
        if LFilename <> '' then
        begin
          I_Warning('Loading unspecified wad file: %s'#13#10, [LFilename]);
          D_AddFile(LFilename);
        end
      end;
      if TWadRoutines.W_InitMultipleFiles(TMainLocalRoutines.wadfiles) = 0 then
        I_Error('W_InitMultipleFiles(): no files found');
    end;
  end;

  TMainLocalRoutines.D_CheckInteterminedMode;

  TStartupConsoleRoutines.SUC_Progress(38);

  TConsolePrinter.Printf('SC_InitGameDefines: Determine global defines.'#13#10);
  TMainLocalRoutines.D_GameDefines.Clear;
  TMainLocalRoutines.D_FillGameDefines;

  TStartupConsoleRoutines.SUC_Progress(39);

  TConsolePrinter.Printf('W_AutoLoadPakFiles: Autoload required pak files.'#13#10);
  TMainLocalRoutines.D_AutoLoad.Load;

  TStartupConsoleRoutines.SUC_Progress(40);

  TConsolePrinter.Printf('SC_Init: Initializing script engine.'#13#10);
  TMainLocalRoutines.D_ActorDef.Initialize;

  TStartupConsoleRoutines.SUC_Progress(41);

  TConsolePrinter.Printf('S_InitDEHExtraSounds: Initializing dehacked sounds.'#13#10);
  TSoundRoutines.S_InitDEHExtraSounds;

  TConsolePrinter.Printf('DEH_Init: Initializing dehacked subsystem.'#13#10);
  TStateNamesRoutines.SC_DefaultStatedefLump;
  TDehMainRoutines.DEH_Init;
{$IFDEF RADIX}
  // the codepointers of Radix, before GAMEDEF and the ACTORDEF lumps name them
  TRadixCodePointersRoutines.RX_RegisterActions;
{$ENDIF}
  // -exporttables and -checktables (issue #272): the built in tables, before GAMEDEF and any patch
  TInfoExportRoutines.Info_RunDataOptions;

  if TArgvRoutines.M_CheckParm('-internalgamedef') = 0 then
  begin
    LLump := TWadRoutines.W_CheckNumForName('GAMEDEF');
    if LLump >= 0 then
    begin
      if TDelphiRoutines.strupper(TWadRoutines.W_LumpCRC32(LLump)) <> 'AA33FCB2' then
        TDehBaseRoutines.DEH_ParseLumpNum(LLump);
    end
    else
      I_Warning('DEH_ParseLumpName(): GAMEDEF lump not found, using defaults.'#13#10);
  end;

  if TGameStatState.customgame in [cg_chex, cg_chex2] then
    if not TDehBaseRoutines.DEH_ParseLumpName('CHEX.DEH') then
      I_Warning('DEH_ParseLumpName(): GAMEDEF lump for CHEX QUEST not found, using defaults.'#13#10);

  if TGameStatState.customgame = cg_hacx then
    if not TDehBaseRoutines.DEH_ParseLumpName('HACX.DEH') then
      I_Warning('DEH_ParseLumpName(): GAMEDEF lump for HACX not found, using defaults.'#13#10);

  TStartupConsoleRoutines.SUC_Progress(42);

  // JVAL: PascalScript
  TConsolePrinter.Printf('PS_Init: Initializing pascal script compiler.'#13#10);
  TScriptMainRoutines.PS_Init;

  TStartupConsoleRoutines.SUC_Progress(43);

  TConsolePrinter.Printf('SC_ParseSndInfoLumps: Parsing SNDINFO lumps.'#13#10);
  TMainLocalRoutines.D_ActorDef.ParseSoundInfoLumps;

  TStartupConsoleRoutines.SUC_Progress(44);

  LP := TArgvRoutines.M_CheckParm('-noactordef');
  if LP <= 0 then
  begin
    TConsolePrinter.Printf('SC_ParseActordefLumps: Parsing ACTORDEF lumps.'#13#10);
    TMainLocalRoutines.D_ActorDef.ParseActorDefLumps;
  end;

  TStartupConsoleRoutines.SUC_Progress(45);

  if TArgvRoutines.M_CheckParm('-nowaddehacked') = 0 then
    if not TDehBaseRoutines.DEH_ParseLumpNames('DEHACKED') then
      TConsolePrinter.Printf('DEH_ParseLumpName: DEHACKED lump(s) not found.'#13#10);

  // JVAL Adding dehached files
  TMainLocalRoutines.D_AddDEHFiles('-deh');
  TMainLocalRoutines.D_AddDEHFiles('-bex');

  // JVAL: 20210108 - Must be called after parsing ACTORDEF lumps
  TInfoRoutines.Info_ResolveActordefActors;

  TConsolePrinter.Printf('Info_CheckStates: Check states tables'#13#10);
  TInfoCommonRoutines.Info_CheckStates;

  TConsolePrinter.Printf('Info_CheckStatesArgs: Checking states arguments'#13#10);
  TInfoCommonRoutines.Info_CheckStatesArgs;

  TConsolePrinter.Printf('Info_SaveActions: Saving state actions'#13#10);
  TInfoCommonRoutines.Info_SaveActions;

  // -nothinkers removes the actions only now: the copy that startthinkers puts back must be the complete one
  if TArgvRoutines.M_CheckParm('-nothinkers') > 0 then
  begin
    I_Warning('Thinkers not initialized.'#13#10);
    TInfoRoutines.Info_Init(false);
  end;

  TStartupConsoleRoutines.SUC_Progress(50);

  for LI := 0 to NUM_STARTUPMESSAGES - 1 do
    if TStringsState.startmsg[LI] <> '' then
      TConsolePrinter.Printf('%s'#13#10, [TStringsState.startmsg[LI]]);

  TStartupConsoleRoutines.SUC_Progress(51);

  TConsolePrinter.Printf('P_ACSInit: Initializing ACS script.'#13#10);
  TAcsScriptRoutines.P_ACSInit;

  TStartupConsoleRoutines.SUC_Progress(52);

  TConsolePrinter.Printf('T_Init: Initializing texture manager.'#13#10);
  TVideoRoutines.V_InitDrawTextures;

  TStartupConsoleRoutines.SUC_Progress(55);

  TConsolePrinter.Printf('V_Init: allocate screens.'#13#10);
  TVideoRoutines.V_Init;

  TStartupConsoleRoutines.SUC_Progress(56);

  TConsolePrinter.Printf('AM_Init: initializing automap.'#13#10);
  TAutomapRoutines.AM_Init;

  TConsolePrinter.Printf('MObj_Init: initializing mobj commands.'#13#10);
  TMobjBaseRoutines.MObj_Init;

  TStartupConsoleRoutines.SUC_Progress(57);

  LP := TArgvRoutines.M_CheckParm('-autoexec');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
    TConsoleOptionState.autoexecfile := TArgvRoutines.myargv[LP + 1]
  else
    TConsoleOptionState.autoexecfile := DEFAUTOEXEC;

  TConsolePrinter.Printf('M_InitMenus: Initializing menus.'#13#10);
  TMenuRoutines.M_InitMenus;

  TStartupConsoleRoutines.SUC_Progress(58);

  // UMAPINFO must be parsed after intializing the menus
  TConsolePrinter.Printf('U_ParseMapInfo: Parsing UMAPINFO lumps.'#13#10);
  TMainLocalRoutines.D_MapInfo.Load(False, 'UMAPINFO');

  TStartupConsoleRoutines.SUC_Progress(59);

  TConsolePrinter.Printf('D_IdentifyGameDirectories: Identify game directories.'#13#10);
  TMainLocalRoutines.D_IdentifyGameDirectories;

  TStartupConsoleRoutines.SUC_Progress(60);

  LP := TArgvRoutines.M_CheckParm('-warp');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    if TGameStatState.gamemode = commercial then
    begin
      startmap := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
      autostart := true;
    end
    else
    begin
      if LP < TArgvRoutines.myargc - 2 then
      begin
        startepisode := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]);
        startmap := TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 2]);
        autostart := true;
      end;
    end;
  end;

  TStartupConsoleRoutines.SUC_Progress(61);

  // Check for -file in shareware
  // JVAL
  // Allow modified games if -devparm is specified, for debuging reasons
  if TGameStatState.modifiedgame and not devparm then
  begin
    LErr_shown := false;
    if TGameStatState.gamemode = shareware then
    begin
      if not hackshareware then
        I_DevError(#13#10 + 'D_DoomMain(): You cannot use external files with the shareware version. Register!');
      LErr_shown := true;
    end;
    // Check for fake IWAD with right name,
    // but w/o all the lumps of the registered version.
    if not LErr_shown and (TGameStatState.gamemode in [registered, retail]) then
    begin
      // These are the lumps that will be checked in IWAD,
      // if any one is not present, execution will be aborted.
      LS_error := #13#10 + 'D_DoomMain(): This is not the registered version.';
      LEpisodes := 3;
      if TGameStatState.gamemode = retail then
        inc(LEpisodes);
      for LI := 2 to LEpisodes do
        for LJ := 1 to 9 do
          if TWadRoutines.W_CheckNumForName('e' + TDelphiRoutines.itoa(LI) + 'm' + TDelphiRoutines.itoa(LJ)) < 0 then
          begin
            if not LErr_shown then
              I_DevError(LS_error);
            LErr_shown := true;
          end;
      if not LErr_shown then
      begin
        if TWadRoutines.W_CheckNumForName('dphoof') < 0 then
          I_DevError(LS_error)
        else if TWadRoutines.W_CheckNumForName('bfgga0') < 0 then
          I_DevError(LS_error)
        else if TWadRoutines.W_CheckNumForName('heada1') < 0 then
          I_DevError(LS_error)
        else if TWadRoutines.W_CheckNumForName('cybra1') < 0 then
          I_DevError(LS_error)
        else if TWadRoutines.W_CheckNumForName('spida1d1') < 0 then
          I_DevError(LS_error);
      end;
    end;

  // If additonal PWAD files are used, print modified banner
    TConsolePrinter.Printf(TDoomTexts.MSG_MODIFIEDGAME);
    if TMainRoutines.showmessageboxonmodified then
    begin
      LOldoutproc := TDelphiRoutines.outproc;
      TIoRoutines.I_IOSetWindowHandle(
{$IFDEF FPC}0
{$ELSE}TStartupConsoleRoutines.SUC_GetHandle
{$ENDIF});
      TDelphiRoutines.outproc := @TIoRoutines.I_IOMessageBox; // Print the message again to messagebox
      TConsolePrinter.Printf(TDoomTexts.MSG_MODIFIEDGAME);
      TDelphiRoutines.outproc := LOldoutproc;
    end;
  end;

  TStartupConsoleRoutines.SUC_Progress(65);

  case TGameStatState.gamemode of
    shareware,
    indetermined:
      TConsolePrinter.Printf(TDoomTexts.MSG_SHAREWARE);
    registered,
    retail,
    commercial:
      TConsolePrinter.Printf(TDoomTexts.MSG_COMMERCIAL);
  else
    begin
      TConsolePrinter.Printf(TDoomTexts.MSG_UNDETERMINED);
    end;
  end;

  TStartupConsoleRoutines.SUC_Progress(66);

  TConsolePrinter.Printf('Info_InitRandom: Initializing randomizers.'#13#10);
  TInfoRandomRoutines.Info_InitRandom;

  TStartupConsoleRoutines.SUC_Progress(67);

  TConsolePrinter.Printf('M_Init: Init miscellaneous info.'#13#10);
  TMenuRoutines.M_Init;

  TStartupConsoleRoutines.SUC_Progress(68);

  LP := TArgvRoutines.M_CheckParm('-mmx');
  if LP > 0 then
    TSystemRoutines.usemmx := true;

  LP := TArgvRoutines.M_CheckParm('-nommx');
  if LP > 0 then
    TSystemRoutines.usemmx := false;

  if TSystemRoutines.usemmx then
  begin
    TConsolePrinter.Printf('I_DetectCPU: Detecting CPU extensions.'#13#10);
    TSystemRoutines.I_DetectCPU;
  end;
  TConsolePrinter.Printf('MT_Init: Initializing multithreading utilities.'#13#10);
  TWorkerRoutines.MT_Init;

  TStartupConsoleRoutines.SUC_Progress(69);

  TConsolePrinter.Printf('W_InitPK3Sounds: Initializing sound files in pk3 filesystem'#13#10);
  TPk3SoundRoutines.W_InitPK3Sounds;

  TStartupConsoleRoutines.SUC_Progress(70);

  TConsolePrinter.Printf('R_Init: Init %s refresh daemon.'#13#10, [TDelphiRoutines.strupper(_GAME)]);
  TRendererMain.R_Init;

  TStartupConsoleRoutines.SUC_Progress(80);

  TConsolePrinter.Printf('P_Init: Init Playloop state.'#13#10);
  TMainLocalRoutines.D_LevelLoader.Initialize;

  TStartupConsoleRoutines.SUC_Progress(81);

  TConsolePrinter.Printf('D_CheckNetGame: Checking network game status.'#13#10);
  TMainLocalRoutines.D_NetGame.Start;

  TStartupConsoleRoutines.SUC_Progress(85);

  TConsolePrinter.Printf('S_Init: Setting up sound.'#13#10);
  TSoundRoutines.S_Init(TSoundRoutines.snd_SfxVolume, TSoundRoutines.snd_MusicVolume);

  TStartupConsoleRoutines.SUC_Progress(89);

  TConsolePrinter.Printf('SV_InitializeSerializers: Setting up serializers.'#13#10);
  TWorldSerializerRoutines.SV_InitializeSerializers;

  TStartupConsoleRoutines.SUC_Progress(90);

  TConsolePrinter.Printf('HU_Init: Setting up heads up display.'#13#10);
  THudRoutines.HU_Init;

  TStartupConsoleRoutines.SUC_Progress(91);

  TConsolePrinter.Printf('ST_Init: Init status bar.'#13#10);
  TStatusBarRoutines.ST_Init;

  TStartupConsoleRoutines.SUC_Progress(92);

  // check for a driver that wants intermission stats
  LP := TArgvRoutines.M_CheckParm('-statcopy');
  if (LP > 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
  // for statistics driver
    TGameSession.statcopy := pointer(TDelphiRoutines.atoi(TArgvRoutines.myargv[LP + 1]));
    TConsolePrinter.Printf('External statistics registered.'#13#10);
  end;

  // start the apropriate game based on parms
  LP := TArgvRoutines.M_CheckParm('-record');

  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    TGameRoutines.G_RecordDemo(TArgvRoutines.myargv[LP + 1]);
    autostart := true;
  end;

  TStartupConsoleRoutines.SUC_Progress(93);

  TMainLocalRoutines.D_RendererStartup.InitGraphics;

  TStartupConsoleRoutines.SUC_Progress(96);

  TConsolePrinter.Printf('I_Init: Setting up machine state.'#13#10);
  TSystemRoutines.I_Init;

  TStartupConsoleRoutines.SUC_Progress(97);

  TConsolePrinter.Printf('C_Init: Initializing console.'#13#10);
  TMainLocalRoutines.D_Console.Initialize;

  LP := TArgvRoutines.M_CheckParm('-keyboardmode');
  if (LP > 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    inc(LP);
    LKparm := TDelphiRoutines.strupper(TArgvRoutines.myargv[LP]);
    if (LKparm = '0') or (LKparm = 'ARROWS') then
      TMenuRoutines.M_SetKeyboardMode(0)
    else if (LKparm = '1') or (LKparm = 'WASD') then
      TMenuRoutines.M_SetKeyboardMode(1)
    else if (LKparm = '2') or (LKparm = 'ESDF') then
      TMenuRoutines.M_SetKeyboardMode(2);
  end;

  TStartupConsoleRoutines.SUC_Progress(98);

  // JVAL: PascalScript
  TConsolePrinter.Printf('PS_CompileAllScripts: Compiling all scripts.'#13#10);
  TScriptMainRoutines.PS_CompileAllScripts;

  TStartupConsoleRoutines.SUC_Progress(100);

  TStartupConsoleRoutines.SUC_Close;

  TConsolePrinter.Printf(StringOfChar('-', 21) + #13#10);
  TConsolePrinter.Printf('Load time: %2.3f secs'#13#10, [(TSystemRoutines.I_GetTickCount - LStartloadingtime) / 1000]);
  TConsolePrinter.Printf(StringOfChar('-', 21) + #13#10);

  LP := TArgvRoutines.M_CheckParm('-playdemo');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
  // JVAL
  /// if -nosingledemo param exists does not
  // quit after one demo
    TGameSession.SingleDemo := TArgvRoutines.M_CheckParm('-nosingledemo') = 0;
    TGameRoutines.G_DeferedPlayDemo(TArgvRoutines.myargv[LP + 1]);
    TMainLocalRoutines.D_DoomLoop;  // never returns
  end;

  LP := TArgvRoutines.M_CheckParm('-timedemo');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    TGameRoutines.G_TimeDemo(TArgvRoutines.myargv[LP + 1]);
    TMainLocalRoutines.D_DoomLoop;  // never returns
  end;

  LP := TArgvRoutines.M_CheckParm('-loadgame');
  if (LP <> 0) and (LP < TArgvRoutines.myargc - 1) then
  begin
    TTextFormatter.Sprintf(LFilename, TArgvRoutines.M_SaveFileName(TWadCheckRoutines.D_GetSavePath + TStringsState.SAVEGAMENAME) + '%s.dsg', [TArgvRoutines.myargv[LP + 1][1]]);
    TGameRoutines.G_LoadGame(LFilename);
  end;

  if TGameSession.GameAction <> ga_loadgame then
  begin
    if autostart or TGameSession.NetGame then
    begin
      TGameRoutines.G_InitNew(startskill, startepisode, startmap);
    end
    else
      D_StartTitle; // start up intro loop
  end;

  TMainLocalRoutines.D_DoomLoop;  // never returns
end;

//==============================================================================
//
// D_ShutDown
//
//==============================================================================
class procedure TMainRoutines.D_ShutDown;
var
  LIndex: integer;
begin
  TConsolePrinter.Printf('M_ShutDownMenus: Shut down menus.'#13#10);
  TMenuRoutines.M_ShutDownMenus;
  TConsolePrinter.Printf('C_ShutDown: Shut down console.'#13#10);
  if Assigned(TMainLocalRoutines.main_console) then
    TMainLocalRoutines.main_console.Shutdown;
  TConsolePrinter.Printf('P_ShutDown: Shut down Playloop state.'#13#10);
  TMainLocalRoutines.D_LevelLoader.ShutDown;
  TConsolePrinter.Printf('R_ShutDown: Shut down %s refresh daemon.', [TDelphiRoutines.strupper(_GAME)]);
  TRendererMain.R_ShutDown;
  TConsolePrinter.Printf('Info_ShutDownRandom: Shut down randomizers.'#13#10);
  TInfoRandomRoutines.Info_ShutDownRandom;
  TConsolePrinter.Printf('P_ACSShutDown: Shut down ACS script.'#13#10);
  TAcsScriptRoutines.P_ACSShutDown;
  TConsolePrinter.Printf('T_ShutDown: Shut down texture manager.'#13#10);
  TVideoRoutines.V_ShutDownDrawTextures;
  TConsolePrinter.Printf('SC_ShutDown: Shut down script engine.'#13#10);
  TMainLocalRoutines.D_ActorDef.ShutDown;
  TConsolePrinter.Printf('SC_ShutDownGameDefines: Shut down global defines.'#13#10);
  TMainLocalRoutines.D_GameDefines.Clear;
  // JVAL: PascalScript
  TConsolePrinter.Printf('PS_ShutDown: Shut down pascal script compiler.'#13#10);
  TScriptMainRoutines.PS_ShutDown;
  TConsolePrinter.Printf('DEH_ShutDown: Shut down dehacked subsystem.'#13#10);
  TDehMainRoutines.DEH_ShutDown;
  TConsolePrinter.Printf('Info_ShutDown: Shut down game definition.'#13#10);
  TInfoCommonRoutines.Info_ShutDown;
  TConsolePrinter.Printf('PAK_ShutDown: Shut down PAK/ZIP/PK3/PK4 file system.'#13#10);
  TPakRoutines.PAK_ShutDown;
  TConsolePrinter.Printf('E_ShutDown: Shut down ENDOOM screen.'#13#10);
  if Assigned(TMainLocalRoutines.main_endoom) then
    TMainLocalRoutines.main_endoom.Shutdown;
  TConsolePrinter.Printf('U_FreeMapInfo: Free UMAPINFO data.'#13#10);
  TMainLocalRoutines.D_MapInfo.Release;
  TConsolePrinter.Printf('Z_ShutDown: Shut down zone memory allocation daemon.'#13#10);
  TZoneRoutines.Z_ShutDown;
  TConsolePrinter.Printf('W_ShutDown: Shut down WAD file system.'#13#10);
  TWadRoutines.W_ShutDown;
  TConsolePrinter.Printf('V_ShutDown: Shut down screens.'#13#10);
  TVideoRoutines.V_ShutDown;
  TConsolePrinter.Printf('MT_ShutDown: Shut down multithreading utilities.'#13#10);
  TWorkerRoutines.MT_ShutDown;
  TConsolePrinter.Printf('AM_ShutDown: Shut down automap.'#13#10);
  TAutomapRoutines.AM_ShutDown;
  TConsolePrinter.Printf('MObj_ShutDown: Shut down mobjs.'#13#10);
  TMobjBaseRoutines.MObj_ShutDown;
  TConsolePrinter.Printf('SV_ShutDownSerializers: Shut down serializers.'#13#10);
  TWorldSerializerRoutines.SV_ShutDownSerializers;

  TGameDefState.gamedirectories.Free;

  if Assigned(TMainLocalRoutines.wadfiles) then
  begin
    for LIndex := 0 to TMainLocalRoutines.wadfiles.Count - 1 do
      if Assigned(TMainLocalRoutines.wadfiles.Objects[LIndex]) then
        TMainLocalRoutines.wadfiles.Objects[LIndex].Free;

    TMainLocalRoutines.wadfiles.Free;
  end;

end;

end.
