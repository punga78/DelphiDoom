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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit g_game;

interface

uses
  DelphiDoom.Engine.Level.Intf,
  d_delphi,
  doomdef,
  m_fixed,
  d_event,
  DelphiDoom.Input.Intf,
  DelphiDoom.Engine.Net.Intf,
  DelphiDoom.Engine.Screenshot.Intf,
  DelphiDoom.Engine.Platform.Intf,
  DelphiDoom.Engine.Endoom.Intf,
  d_player,
  d_ticcmd,
  p_umapinfo;

//==============================================================================
// G_DeathMatchSpawnPlayer
//
// GAME
//
//==============================================================================
procedure G_DeathMatchSpawnPlayer(APlayerNum: integer);

//==============================================================================
//
// G_InitNew
//
//==============================================================================
procedure G_InitNew(ASkill: skill_t; AEpisode: integer; AMap: integer);

//==============================================================================
// G_DeferedInitNew
//
// Can be called by the startup code or M_Responder.
// A normal game starts at map 1,
// but a warp test can start elsewhere
//
//==============================================================================
procedure G_DeferedInitNew(ASkill: skill_t; AEpisode: integer; AMap: integer);

//==============================================================================
//
// G_CmdNewGame
//
//==============================================================================
procedure G_CmdNewGame(const AParm1, AParm2: string);

//==============================================================================
//
// G_CmdTestMap
//
//==============================================================================
procedure G_CmdTestMap;

//==============================================================================
//
// G_DeferedPlayDemo
//
//==============================================================================
function G_DeferedPlayDemo(const AName: string): boolean;

//==============================================================================
//
// G_CmdPlayDemo
//
//==============================================================================
procedure G_CmdPlayDemo(const AName: string);

{ Can be called by the startup code or TMenuRoutines.M_Responder, }
{ calls P_SetupLevel or W_EnterWorld. }

//==============================================================================
//
// G_LoadGame
//
//==============================================================================
procedure G_LoadGame(const AName: string);

//==============================================================================
//
// G_DoLoadGame
//
//==============================================================================
procedure G_DoLoadGame;

{ Called by TMenuRoutines.M_Responder. }

//==============================================================================
//
// G_SaveGame
//
//==============================================================================
procedure G_SaveGame(ASlot: integer; const ADescription: string);

//==============================================================================
//
// G_SaveGameNow
//
//==============================================================================
procedure G_SaveGameNow(ASlot: integer; const ADescription: string);

//==============================================================================
//
// G_CmdSaveGame
//
//==============================================================================
procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string);

{ Only called by startup code. }

//==============================================================================
//
// G_RecordDemo
//
//==============================================================================
procedure G_RecordDemo(const AName: string);

//==============================================================================
//
// G_BeginRecording
//
//==============================================================================
procedure G_BeginRecording;

//==============================================================================
//
// G_TimeDemo
//
//==============================================================================
procedure G_TimeDemo(const AName: string);

//==============================================================================
//
// G_CheckDemoStatus
//
//==============================================================================
function G_CheckDemoStatus: boolean;

//==============================================================================
//
// G_ExitLevel
//
//==============================================================================
procedure G_ExitLevel;

//==============================================================================
//
// G_SecretExitLevel
//
//==============================================================================
procedure G_SecretExitLevel;

//==============================================================================
//
// G_WorldDone
//
//==============================================================================
procedure G_WorldDone;

//==============================================================================
//
// G_Ticker
//
//==============================================================================
procedure G_Ticker;

//==============================================================================
//
// G_Responder
//
//==============================================================================
function G_Responder(AEvent: Pevent_t): boolean;

//==============================================================================
//
// G_ScreenShot
//
//==============================================================================
procedure G_ScreenShot;

//==============================================================================
//
// G_IsOldDemoPlaying
//
//==============================================================================
function G_IsOldDemoPlaying: boolean;

//==============================================================================
//
// G_Quit
//
//==============================================================================
procedure G_Quit;

//==============================================================================
// G_DemoProgress
//
// 19/9/2009 JVAL: For drawing demo progress
//
//==============================================================================
function G_DemoProgress: fixed_t;

type
  /// <summary>
  ///   The state of the game in progress that outlives a level (issue #245). Plain class vars with
  ///   a fixed address, like the globals they replace: no property (the address is taken), no
  ///   method (it would be a call at every read); the class lives here, in the unit that writes
  ///   the most, because a variable of another unit costs a load more (see PIANO_TUTTO_A_CLASSI 11.16)
  /// </summary>
  TGameSession = class sealed
  public
    /// <summary>The game was started by the player (ok to save / end game); false while a demo plays</summary>
    class var UserGame: boolean;
    /// <summary>Monsters respawn (nightmare skill or -respawn)</summary>
    class var RespawnMonsters: boolean;
    /// <summary>A demo is being recorded</summary>
    class var DemoRecording: boolean;
    /// <summary>The level ends through the secret exit</summary>
    class var SecretExit: boolean;
    /// <summary>Checkparm of -pistolstart: every level starts with the pistol</summary>
    class var PistolStart: boolean;
    /// <summary>Quit after playing a demo from the command line</summary>
    class var SingleDemo: boolean;
    /// <summary>If true, load all the graphics at the start of a level</summary>
    class var Precache: boolean;
    /// <summary>The tic a demo started at</summary>
    class var DemoStartTic: integer;
    /// <summary>The UMAPINFO entry of the level in progress</summary>
    class var GameMapInfo: Pmapentry_t;
    /// <summary>Parameters for the world map and the intermission</summary>
    class var WmInfo: wbstartstruct_t;
    /// <summary>The compatibility mode is forced by the command line</summary>
    class var ForceCompatibilityMode: boolean;
    /// <summary>Compatibility mode of the level in progress</summary>
    class var CompatibilityMode: boolean;
    /// <summary>The compatibility mode before a demo changed it</summary>
    class var OldCompatibilityMode: boolean;
    /// <summary>The player records</summary>
    class var Players: array[0..MAXPLAYERS - 1] of player_t;
    /// <summary>The player slots in use</summary>
    class var PlayerInGame: array[0..MAXPLAYERS - 1] of boolean;
    /// <summary>Level, intermission, finale or demo screen</summary>
    class var GameState: gamestate_t;
    /// <summary>The game state of the last frame drawn</summary>
    class var OldGameState: integer;
    /// <summary>The tic of the game in progress</summary>
    class var GameTic: integer;
    /// <summary>The action the game loop does at the start of the next tic</summary>
    class var GameAction: gameaction_t;
    /// <summary>The game is paused</summary>
    class var Paused: boolean;
    /// <summary>A demo is being played back</summary>
    class var DemoPlayback: boolean;
    /// <summary>The demo being played was recorded in a net game</summary>
    class var NetDemo: boolean;
    /// <summary>If true, exit with a report when the demo ends</summary>
    class var TimingDemo: boolean;
    /// <summary>The level of a demo is being set up, before the demo plays</summary>
    class var PreparingDemoPlayback: boolean;
    /// <summary>Checkparm of -nomonsters (or the demo header)</summary>
    class var NoMonsters: boolean;
    /// <summary>Checkparm of -fast (or the demo header)</summary>
    class var FastParm: boolean;
    /// <summary>Checkparm of -respawn (or the demo header)</summary>
    class var RespawnParm: boolean;
    /// <summary>Player taking events and displaying</summary>
    class var ConsolePlayer: integer;
    /// <summary>Only true if packets are broadcast</summary>
    class var NetGame: boolean;
    /// <summary>Only if started as net death</summary>
    class var DeathMatch: integer;
    /// <summary>Map of the level in progress</summary>
    class var GameMap: integer;
    /// <summary>Skill of the game in progress</summary>
    class var GameSkill: skill_t;
    /// <summary>Episode of the level in progress</summary>
    class var GameEpisode: integer;
    /// <summary>
    ///   The state a new game or the end of a demo starts from: no demo of a net game, no net game, no
    ///   deathmatch, one player, no -respawn, -fast or -nomonsters, the console player is the first
    /// </summary>
    class procedure ResetForNewGame; static;
  end;
var
  sendpause: boolean;        // send a pause event next tic

//
// controls (have defaults)
//
  key_right: integer;
  key_left: integer;

  key_up: integer;
  key_down: integer;

// JVAL Look Up and Down
  key_lookup: integer;
  key_lookdown: integer;
  key_lookcenter: integer;
// JVAL Look Left and Right
  key_lookright: integer;
  key_lookleft: integer;
  key_lookforward: integer;

  key_strafeleft: integer;
  key_straferight: integer;
  key_fire: integer;
  key_use: integer;
  key_strafe: integer;
  key_speed: integer;
// JVAL Jump
  key_jump: integer;
// JVAL: 20211101 - Crouch
  key_crouch: integer;

// JVAL 20191207 Key bindings for weapon change
  key_weapon0: integer = Ord('1');
  key_weapon1: integer = Ord('2');
  key_weapon2: integer = Ord('3');
  key_weapon3: integer = Ord('4');
  key_weapon4: integer = Ord('5');
  key_weapon5: integer = Ord('6');
  key_weapon6: integer = Ord('7');
  key_weapon7: integer = Ord('8');

  KEY_WEAPONS: array[0..Ord(NUMWEAPONS) - 1] of PInteger;

  usemouse: boolean;
  invertmouseturn: boolean;
  invertmouselook: boolean;
  mousebfire: integer;
  mousebstrafe: integer;
  mousebforward: integer;

  usejoystick: boolean;
  joybfire: integer;
  joybstrafe: integer;
  joybuse: integer;
  joybspeed: integer;
  joybjump: integer;
  joybcrouch: integer;  // JVAL: 20211101 - Crouch
  joyblleft: integer;
  joyblright: integer;

  showdemoplaybackprogress: boolean;

  displayplayer: integer; // view being displayed

  // https://www.doomworld.com/forum/topic/95719-a_tracer-and-gametic/?do=findComment&comment=1788516

  viewactive: boolean;

//==============================================================================
//
// G_SetKeyboardMode
//
//==============================================================================
procedure G_SetKeyboardMode(const AMode: integer);

//==============================================================================
//
// G_PlayerReborn
//
//==============================================================================
procedure G_PlayerReborn(APlayer: integer);

//==============================================================================
//
// G_BuildTiccmd
//
//==============================================================================
procedure G_BuildTiccmd(ACommand: Pticcmd_t);

var
  statcopy: pointer = nil;        // for statistics driver

var
  forwardmove: array[0..1] of shortint;
  sidemove: array[0..1] of shortint;
  angleturn: array[0..2] of smallint;

//==============================================================================
//
// G_NeedsCompatibilityMode
//
//==============================================================================
function G_NeedsCompatibilityMode: boolean;

//==============================================================================
//
// G_PlayingEngineVersion
//
//==============================================================================
function G_PlayingEngineVersion: integer;

//==============================================================================
//
// G_LookupMapinfo
//
//==============================================================================
function G_LookupMapinfo(const AEpisode, AMap: integer): Pmapentry_t;

//==============================================================================
//
// G_ValidateMapName
//
//==============================================================================
function G_ValidateMapName(const AMapName: string; const AEpisode, AMapNumber: PInteger): boolean;

type
//
// LOAD GAME MENU
//
  load_e = (
    load1,
    load2,
    load3,
    load4,
    load5,
    load6,
    load7,
    load8,
    load_end
  );

var
  autorunmode: integer = 2;
  keepcheatsinplayerreborn: boolean = false;
  allowplayerjumps: boolean = true;
  allowplayercrouch: boolean = true;
  majorbossdeathendsdoom1level: boolean = false;

var
// DOOM Par Times
  pars: array[1..3, 1..9] of integer;

// DOOM II Par Times
  cpars: array[0..31] of integer;

var
  p_initialbullets: integer = 50;
  allowvanillademos: boolean = true;
  vanilla_demo_off: boolean = false;

var
  dogs: integer;                // killough 7/19/98: Marine's best friend :)
  dog_jumping: integer;  // killough 10/98

const
  SAVEGAMESIZE = $1000000; // Originally $2C000
  SAVESTRINGSIZE = 24;
  SAVEVERSIONSIZE = 16;

const
  NUMKEYS = 256;

var
  gamekeydown: array[0..NUMKEYS - 1] of boolean;
  mousebuttons: PBooleanArray;
  joybuttons: PBooleanArray;

//==============================================================================
//
// G_ConfigureInput
//
// The poller of the input, given by the composition root: the caps lock is the speed
// with autorunmode = 2. Without it G_BuildTiccmd stops with I_Error.
//
//==============================================================================
procedure G_ConfigureInput(const APoller: IInputPoller);

//==============================================================================
//
// G_ConfigureEndoom
//
// The end screen, given by the composition root: G_Quit starts it and G_Responder gives
// it the keys. Without it they stop with I_Error.
//
//==============================================================================
procedure G_ConfigureEndoom(const AScreen: IEngineEndoomScreen);

//==============================================================================
//
// G_ConfigureNetGame
// The network, given by the composition root
//
//==============================================================================
procedure G_ConfigureNetGame(const ANetGame: IEngineNetGame);

//==============================================================================
//
// G_ConfigureScreenshot
// The screenshots, given by the composition root
//
//==============================================================================
procedure G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);

//==============================================================================
//
// G_ConfigureFiles
// The files, given by the composition root
//
//==============================================================================
procedure G_ConfigureFiles(const AFiles: IEngineFiles);

//==============================================================================
//
// G_ConfigureLevel
//
// The loading of the levels, given by the composition root: G_DoLoadLevel calls it.
// Without it the game stops with I_Error.
//
//==============================================================================
procedure G_ConfigureLevel(const ALoader: ILevelLoader);

type
  ticcmdextension_t = procedure(cmd: Pticcmd_t);

//==============================================================================
//
// G_ConfigureTiccmdExtension
//
// The keys that only one game has (Radix: afterburner, plasma bomb): G_BuildTiccmd
// calls the extension on the ticcmd it has built from the keyboard, the mouse and
// the joystick, before the special buttons. Nothing is called without it.
//
//==============================================================================
procedure G_ConfigureTiccmdExtension(const AExtension: ticcmdextension_t);

type
  savegameextension_t = procedure(const filename: string);

//==============================================================================
//
// G_ConfigureSaveGameExtension
//
// The state that a game keeps beside the one of the engine (Radix: the craft,
// the triggers and the actions of the level). The file of the saved game does
// not change: saveproc is called with its name when it has been written, and
// writes what it wants beside it; loadproc is called with the same name when
// the engine has read the file and rebuilt the level. Nothing is called
// without them.
//
//==============================================================================
procedure G_ConfigureSaveGameExtension(const ASaveProc, ALoadProc: savegameextension_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 TGameSession (stato) e TGameRoutines (routine) stanno nella unit storica: issue #266 non le sposta
  TGameRoutines = class sealed
  strict private
    /// <summary>The network given by the composition root; I_Error when it is missing</summary>
    class function G_NetGame: IEngineNetGame; static;
    /// <summary>The screenshots given by the composition root; I_Error when they are missing</summary>
    class function G_Screenshots: IEngineScreenshot; static;
    /// <summary>The files given by the composition root; I_Error when they are missing</summary>
    class function G_Files: IEngineFiles; static;
    /// <summary>The input poller given by the composition root; I_Error when it is missing</summary>
    class function G_InputPoller: IInputPoller; static;
    /// <summary>The end screen given by the composition root; I_Error when it is missing</summary>
    class function G_EndoomScreen: IEngineEndoomScreen; static;
    /// <summary>Ends the playback of a demo and restores the compatibility mode</summary>
    class procedure G_FinishedDemoPlayback; static;
    /// <summary>The fastest forward move of the player in one tic</summary>
    class function MAXPLMOVE: fixed_t; static;
    /// <summary>The level loader given by the composition root; I_Error when it is missing</summary>
    class function G_LevelLoader: ILevelLoader; static;
    /// <summary>Loads the level in progress and starts it</summary>
    class procedure G_DoLoadLevel; static;
    /// <summary>Takes from a player what does not survive the end of a level</summary>
    class procedure G_PlayerFinishLevel(APlayer: Pplayer_t); static;
    /// <summary>Brings a dead player back: reloads the level or spawns him again in a net game</summary>
    class procedure G_DoReborn(APlayerNum: integer); static;
    /// <summary>Ends the level and starts the intermission or what follows it</summary>
    class procedure G_DoCompleted; static;
    /// <summary>Loads the level that follows the intermission</summary>
    class procedure G_DoWorldDone; static;
    /// <summary>The file name of a saved game</summary>
    class function G_GetSaveName(const AName: string): string; static;
    /// <summary>Reads the version of a saved game and says whether it can be loaded</summary>
    class function G_ReadSaveVersion(const AHeader: System.PByte; const AFilelength: integer): boolean; static;
    /// <summary>Writes the saved game in the given file</summary>
    class procedure G_DoSaveGameInFile(AName: string); static; // stile-ok: S10 il nome viene riassegnato
    /// <summary>Saves the game requested for the next tic</summary>
    class procedure G_DoSaveGame; static;
    /// <summary>Starts the new game requested for the next tic</summary>
    class procedure G_DoNewGame; static;
    /// <summary>Removes from a compatible demo the tics after the death of the player</summary>
    class procedure G_SafeCompatibilityDemo; static;
    /// <summary>Reads the next command of the demo being played</summary>
    class procedure G_ReadDemoTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>Enlarges the buffer of the demo being recorded</summary>
    class procedure G_IncreaseDemoBuffer; static;
    /// <summary>Appends a command to the demo being recorded</summary>
    class procedure G_WriteDemoTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>Loads the demo from a file, false when there is no such file</summary>
    class function G_DoPlayExternalDemo(const AName: string): boolean; static;
    /// <summary>Starts the playback of the demo requested for the next tic</summary>
    class procedure G_DoPlayDemo; static;
  public
    /// <summary>Spawns a player at a random deathmatch start</summary>
    class procedure G_DeathMatchSpawnPlayer(APlayerNum: integer); static;
    /// <summary>Initialises a new game with the given skill and map and loads the level</summary>
    class procedure G_InitNew(ASkill: skill_t; AEpisode: integer; AMap: integer); static;
    /// <summary>Requests a new game for the next tic</summary>
    class procedure G_DeferedInitNew(ASkill: skill_t; AEpisode: integer; AMap: integer); static;
    /// <summary>Console command that starts a new game</summary>
    class procedure G_CmdNewGame(const AParm1, AParm2: string); static;
    /// <summary>Console command that restarts the current map for a test</summary>
    class procedure G_CmdTestMap; static;
    /// <summary>Requests the playback of a demo, false when it is not found</summary>
    class function G_DeferedPlayDemo(const AName: string): boolean; static;
    /// <summary>Console command that plays a demo</summary>
    class procedure G_CmdPlayDemo(const AName: string); static;
    /// <summary>Requests the load of a saved game for the next tic</summary>
    class procedure G_LoadGame(const AName: string); static;
    /// <summary>Loads the saved game requested</summary>
    class procedure G_DoLoadGame; static;
    /// <summary>Requests a save of the game for the next tic</summary>
    class procedure G_SaveGame(ASlot: integer; const ADescription: string); static;
    /// <summary>Saves the game at once</summary>
    class procedure G_SaveGameNow(ASlot: integer; const ADescription: string); static;
    /// <summary>Console command that saves the game</summary>
    class procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string); static;
    /// <summary>Prepares the recording of a demo</summary>
    class procedure G_RecordDemo(const AName: string); static;
    /// <summary>Writes the header of the demo and starts the recording</summary>
    class procedure G_BeginRecording; static;
    /// <summary>Plays a demo as fast as possible to time it</summary>
    class procedure G_TimeDemo(const AName: string); static;
    /// <summary>Closes a demo after a death or a level end; true when the demo loop goes on</summary>
    class function G_CheckDemoStatus: boolean; static;
    /// <summary>Requests the end of the level</summary>
    class procedure G_ExitLevel; static;
    /// <summary>Requests the end of the level through the secret exit</summary>
    class procedure G_SecretExitLevel; static;
    /// <summary>Leaves the intermission: requests the next level or starts the finale</summary>
    class procedure G_WorldDone; static;
    /// <summary>One tic of the game: pending actions, commands of the players and tickers</summary>
    class procedure G_Ticker; static;
    /// <summary>Handles an input event, true when the event is consumed</summary>
    class function G_Responder(AEvent: Pevent_t): boolean; static;
    /// <summary>Requests a screenshot</summary>
    class procedure G_ScreenShot; static;
    /// <summary>True while a demo of an old version is played</summary>
    class function G_IsOldDemoPlaying: boolean; static;
    /// <summary>Leaves the game, through the end screen when there is one</summary>
    class procedure G_Quit; static;
    /// <summary>How much of the demo has been played, as a fixed point fraction</summary>
    class function G_DemoProgress: fixed_t; static;
    /// <summary>Assigns the keys of one of the predefined keyboard layouts</summary>
    class procedure G_SetKeyboardMode(const AMode: integer); static;
    /// <summary>Resets a player that is reborn, keeping frags and counts</summary>
    class procedure G_PlayerReborn(APlayer: integer); static;
    /// <summary>Builds the command of the tic from keyboard, mouse and joystick</summary>
    class procedure G_BuildTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>True when the level must run in compatibility mode</summary>
    class function G_NeedsCompatibilityMode: boolean; static;
    /// <summary>The engine version whose behaviour is being played</summary>
    class function G_PlayingEngineVersion: integer; static;
    /// <summary>The UMAPINFO entry of a map, nil when it has none</summary>
    class function G_LookupMapinfo(const AEpisode, AMap: integer): Pmapentry_t; static;
    /// <summary>Parses a map name, false when it is not one</summary>
    class function G_ValidateMapName(const AMapName: string; const AEpisode, AMapNumber: PInteger): boolean; static;
    /// <summary>Gives the input poller (composition root)</summary>
    class procedure G_ConfigureInput(const APoller: IInputPoller); static;
    /// <summary>Gives the end screen (composition root)</summary>
    class procedure G_ConfigureEndoom(const AScreen: IEngineEndoomScreen); static;
    /// <summary>Gives the network (composition root)</summary>
    class procedure G_ConfigureNetGame(const ANetGame: IEngineNetGame); static;
    /// <summary>Gives the screenshots (composition root)</summary>
    class procedure G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot); static;
    /// <summary>Gives the files (composition root)</summary>
    class procedure G_ConfigureFiles(const AFiles: IEngineFiles); static;
    /// <summary>Gives the loading of the levels (composition root)</summary>
    class procedure G_ConfigureLevel(const ALoader: ILevelLoader); static;
    /// <summary>Gives the extension of a game with keys of its own</summary>
    class procedure G_ConfigureTiccmdExtension(const AExtension: ticcmdextension_t); static;
    /// <summary>Gives the save and load of the state a game keeps beside the engine one</summary>
    class procedure G_ConfigureSaveGameExtension(const ASaveProc, ALoadProc: savegameextension_t); static;
  end;


implementation

uses
  DelphiDoom.Demo.Types,
  DelphiDoom.Demo.Profiles,
  DelphiDoom.Demo.HeaderCodec,
  DelphiDoom.Demo.CommandCodec,
  DelphiDoom.Demo.DeathTrimmer,
  DelphiDoom.Input.EventScaling,
  DelphiDoom.Serializer.SaveGameName,
  DelphiDoom.MapInfo.LevelProgression,
  DelphiDoom.MapInfo.IntermissionPlanner,
  DelphiDoom.MapInfo.LevelExit,
  DelphiDoom.Thinkers.PlayerRespawn.Intf,
  DelphiDoom.Thinkers.PlayerRespawn,
  DelphiDoom.Thinkers.SpawnSpot,
  DelphiDoom.Engine.World.PlayerRespawnHost,
  DelphiDoom.Doom.PlayerReborn,
  DelphiDoom.MapInfo.MapName,
  DelphiDoom.MapInfo.NewGameLimits,
  DelphiDoom.MapInfo.SkillSpeed,
  DelphiDoom.Input.KeyboardLayout,
  c_cmds,
  d_check,
  z_zone,
  doomstat,
  doomdata,
  am_map,
  d_net,
  d_net_h,
  d_main,
  f_finale,
  info_h,
  info,
  i_system,
{$IFNDEF OPENGL}
  r_draw,
{$ENDIF}
  m_argv,
  m_misc,
  m_menu,
  m_rnd,
  p_setup,
  p_saveg,
  DelphiDoom.Serializer.SaveGameHeader,
  DelphiDoom.Serializer.SaveGameSessionBlock,
  DelphiDoom.Serializer.SaveGameVersions,
  p_tick,
  p_local,
  p_mobj_h,
  p_mobj,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_map,
  DelphiDoom.Engine.World.MapRules,
  p_acs,
  p_levelinfo,
  ps_main,
  wi_stuff,
  hu_stuff,
  st_stuff,
  w_wad,
  s_sound,
// Data.
  dstrings,
  d_englsh,
  sounddata,
  r_data,
// SKY handling - still the wrong place.
  r_sky,
  r_defs,
  r_main,
  r_intrpl,
  tables;

var
  // given by the composition root
  g_netgame_ref: IEngineNetGame = nil;
  g_screenshot_ref: IEngineScreenshot = nil;
  g_files_ref: IEngineFiles = nil;

procedure G_DeathMatchSpawnPlayer(APlayerNum: integer);
begin
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayerNum);
end;

procedure G_InitNew(ASkill: skill_t; AEpisode: integer; AMap: integer);
begin
  TGameRoutines.G_InitNew(ASkill, AEpisode, AMap);
end;

procedure G_DeferedInitNew(ASkill: skill_t; AEpisode: integer; AMap: integer);
begin
  TGameRoutines.G_DeferedInitNew(ASkill, AEpisode, AMap);
end;

procedure G_CmdNewGame(const AParm1, AParm2: string);
begin
  TGameRoutines.G_CmdNewGame(AParm1, AParm2);
end;

procedure G_CmdTestMap;
begin
  TGameRoutines.G_CmdTestMap;
end;

function G_DeferedPlayDemo(const AName: string): boolean;
begin
  Result := TGameRoutines.G_DeferedPlayDemo(AName);
end;

procedure G_CmdPlayDemo(const AName: string);
begin
  TGameRoutines.G_CmdPlayDemo(AName);
end;

procedure G_LoadGame(const AName: string);
begin
  TGameRoutines.G_LoadGame(AName);
end;

procedure G_DoLoadGame;
begin
  TGameRoutines.G_DoLoadGame;
end;

procedure G_SaveGame(ASlot: integer; const ADescription: string);
begin
  TGameRoutines.G_SaveGame(ASlot, ADescription);
end;

procedure G_SaveGameNow(ASlot: integer; const ADescription: string);
begin
  TGameRoutines.G_SaveGameNow(ASlot, ADescription);
end;

procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string);
begin
  TGameRoutines.G_CmdSaveGame(ASlotName, ADescription);
end;

procedure G_RecordDemo(const AName: string);
begin
  TGameRoutines.G_RecordDemo(AName);
end;

procedure G_BeginRecording;
begin
  TGameRoutines.G_BeginRecording;
end;

procedure G_TimeDemo(const AName: string);
begin
  TGameRoutines.G_TimeDemo(AName);
end;

function G_CheckDemoStatus: boolean;
begin
  Result := TGameRoutines.G_CheckDemoStatus;
end;

procedure G_ExitLevel;
begin
  TGameRoutines.G_ExitLevel;
end;

procedure G_SecretExitLevel;
begin
  TGameRoutines.G_SecretExitLevel;
end;

procedure G_WorldDone;
begin
  TGameRoutines.G_WorldDone;
end;

procedure G_Ticker;
begin
  TGameRoutines.G_Ticker;
end;

function G_Responder(AEvent: Pevent_t): boolean;
begin
  Result := TGameRoutines.G_Responder(AEvent);
end;

procedure G_ScreenShot;
begin
  TGameRoutines.G_ScreenShot;
end;

function G_IsOldDemoPlaying: boolean;
begin
  Result := TGameRoutines.G_IsOldDemoPlaying;
end;

procedure G_Quit;
begin
  TGameRoutines.G_Quit;
end;

function G_DemoProgress: fixed_t;
begin
  Result := TGameRoutines.G_DemoProgress;
end;

procedure G_SetKeyboardMode(const AMode: integer);
begin
  TGameRoutines.G_SetKeyboardMode(AMode);
end;

procedure G_PlayerReborn(APlayer: integer);
begin
  TGameRoutines.G_PlayerReborn(APlayer);
end;

procedure G_BuildTiccmd(ACommand: Pticcmd_t);
begin
  TGameRoutines.G_BuildTiccmd(ACommand);
end;

function G_NeedsCompatibilityMode: boolean;
begin
  Result := TGameRoutines.G_NeedsCompatibilityMode;
end;

function G_PlayingEngineVersion: integer;
begin
  Result := TGameRoutines.G_PlayingEngineVersion;
end;

function G_LookupMapinfo(const AEpisode, AMap: integer): Pmapentry_t;
begin
  Result := TGameRoutines.G_LookupMapinfo(AEpisode, AMap);
end;

function G_ValidateMapName(const AMapName: string; const AEpisode, AMapNumber: PInteger): boolean;
begin
  Result := TGameRoutines.G_ValidateMapName(AMapName, AEpisode, AMapNumber);
end;

procedure G_ConfigureInput(const APoller: IInputPoller);
begin
  TGameRoutines.G_ConfigureInput(APoller);
end;

procedure G_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
begin
  TGameRoutines.G_ConfigureEndoom(AScreen);
end;

procedure G_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  TGameRoutines.G_ConfigureNetGame(ANetGame);
end;

procedure G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);
begin
  TGameRoutines.G_ConfigureScreenshot(AScreenshot);
end;

procedure G_ConfigureFiles(const AFiles: IEngineFiles);
begin
  TGameRoutines.G_ConfigureFiles(AFiles);
end;

procedure G_ConfigureLevel(const ALoader: ILevelLoader);
begin
  TGameRoutines.G_ConfigureLevel(ALoader);
end;

procedure G_ConfigureTiccmdExtension(const AExtension: ticcmdextension_t);
begin
  TGameRoutines.G_ConfigureTiccmdExtension(AExtension);
end;

procedure G_ConfigureSaveGameExtension(const ASaveProc, ALoadProc: savegameextension_t);
begin
  TGameRoutines.G_ConfigureSaveGameExtension(ASaveProc, ALoadProc);
end;

//==============================================================================
//
// G_ConfigureNetGame
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  g_netgame_ref := ANetGame;
end;

//==============================================================================
//
// G_NetGame
//
//==============================================================================
class function TGameRoutines.G_NetGame: IEngineNetGame;
begin
  if not Assigned(g_netgame_ref) then
    I_Error('G_ConfigureNetGame() was not called: the network is missing');
  result := g_netgame_ref;
end;

//==============================================================================
//
// G_ConfigureScreenshot
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);
begin
  g_screenshot_ref := AScreenshot;
end;

//==============================================================================
//
// G_Screenshots
//
//==============================================================================
class function TGameRoutines.G_Screenshots: IEngineScreenshot;
begin
  if not Assigned(g_screenshot_ref) then
    I_Error('G_ConfigureScreenshot() was not called: the screenshots are missing');
  result := g_screenshot_ref;
end;

//==============================================================================
//
// G_ConfigureFiles
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureFiles(const AFiles: IEngineFiles);
begin
  g_files_ref := AFiles;
end;

//==============================================================================
//
// G_Files
//
//==============================================================================
class function TGameRoutines.G_Files: IEngineFiles;
begin
  if not Assigned(g_files_ref) then
    I_Error('G_ConfigureFiles() was not called: the files are missing');
  result := g_files_ref;
end;

var
  // given by the composition root (G_ConfigureInput)
  game_input: IInputPoller = nil;

//==============================================================================
//
// G_ConfigureInput
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureInput(const APoller: IInputPoller);
begin
  game_input := APoller;
end;

//==============================================================================
//
// G_InputPoller
//
//==============================================================================
class function TGameRoutines.G_InputPoller: IInputPoller;
begin
  if not Assigned(game_input) then
    I_Error('G_ConfigureInput() was not called: the input is missing');
  result := game_input;
end;

var
  // given by the composition root (G_ConfigureEndoom)
  game_endoom: IEngineEndoomScreen = nil;

//==============================================================================
//
// G_ConfigureEndoom
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureEndoom(const AScreen: IEngineEndoomScreen);
begin
  game_endoom := AScreen;
end;

//==============================================================================
//
// G_EndoomScreen
//
//==============================================================================
class function TGameRoutines.G_EndoomScreen: IEngineEndoomScreen;
begin
  if not Assigned(game_endoom) then
    I_Error('G_ConfigureEndoom() was not called: the end screen is missing');
  result := game_endoom;
end;

//==============================================================================
//
// G_ReadDemoTiccmd
//
//==============================================================================

//==============================================================================
//
// G_WriteDemoTiccmd
//
//==============================================================================

//==============================================================================
//
// G_DoReborn
//
//==============================================================================

//==============================================================================
//
// G_DoLoadLevel
//
//==============================================================================

//==============================================================================
//
// G_DoNewGame
//
//==============================================================================

//==============================================================================
//
// G_DoPlayDemo
//
//==============================================================================

//==============================================================================
//
// G_DoCompleted
//
//==============================================================================

//==============================================================================
//
// G_DoWorldDone
//
//==============================================================================

//==============================================================================
//
// G_DoSaveGame
//
//==============================================================================

//==============================================================================
//
// G_FinishedDemoPlayback
//
//==============================================================================
class procedure TGameRoutines.G_FinishedDemoPlayback;
begin
  TGameSession.DemoPlayback := false;
  // Restore old compatibility mode
  TGameSession.CompatibilityMode := TGameSession.OldCompatibilityMode;
end;

var
  sendsave: boolean;         // send a save event next tic
  sendcmdsave: boolean;      // send a save event next tic (console)

  starttime: integer;        // for comparative timing purposes

  demoname: string;
  demobuffer: PByteArray;
  demo_p: PByteArray;
  demoend: PByte;
  olddemo: boolean;


  savebuffer: PByteArray;

const
  TURBOTHRESHOLD = $32;

//==============================================================================
//
// MAXPLMOVE
//
//==============================================================================
class function TGameRoutines.MAXPLMOVE: fixed_t;
begin
  result := forwardmove[1];
end;

var
  turnheld: integer;

  lookheld: integer;  // JVAL Look UP and DOWN
  lookheld2: integer; // JVAL Look RIGHT and LEFT

  mousearray: array[0..2] of boolean;

// mouse values are used once
  mousex: integer = 0;
  mousey: integer = 0;

  dclicktime: integer;
  dclickstate: boolean;
  dclicks: integer;
  dclicktime2: integer;
  dclickstate2: boolean;
  dclicks2: integer;

// joystick values are repeated
  joyxmove: integer;
  joyymove: integer;
  joyarray: array[0..NUMJOYBUTTONS - 1] of boolean;

  savegameslot: integer;
  savedescription: string;

var
  // given by the composition root of a game with keys of its own (G_ConfigureTiccmdExtension)
  game_ticcmdextension: ticcmdextension_t = nil;

const
  SLOWTURNTICS = 6;

//==============================================================================
//
// G_ConfigureTiccmdExtension
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureTiccmdExtension(const AExtension: ticcmdextension_t);
begin
  game_ticcmdextension := AExtension;
end;

var
  // given by the composition root of a game with a state of its own (G_ConfigureSaveGameExtension)
  game_savegameextension: savegameextension_t = nil;
  game_loadgameextension: savegameextension_t = nil;

//==============================================================================
//
// G_ConfigureSaveGameExtension
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureSaveGameExtension(const ASaveProc, ALoadProc: savegameextension_t);
begin
  game_savegameextension := ASaveProc;
  game_loadgameextension := ALoadProc;
end;

//==============================================================================
//
// G_BuildTiccmd
// Builds a ticcmd from all of the available inputs
// or reads it from the demo buffer.
// If recording a demo, write it out
//
//==============================================================================
class procedure TGameRoutines.G_BuildTiccmd(ACommand: Pticcmd_t);
var
  LIndex: integer;
  LStrafe: boolean;
  LBstrafe: boolean;
  LSpeed: integer;
  LTurnSpeed: integer;
  LLookSpeed: integer;  // JVAL Look up and down
  LLspeed2: integer; // JVAL look left and right
  L_forward: integer;
  LSide: integer;
  LLook: integer;    // JVAL Look up and down
  LLook16: integer;  // JVAL Smooth Look Up/Down
  LLook2: integer;   // JVAL look left and right
  LBase: Pticcmd_t;
  LImousex: integer;
  LImousey: integer;
  LCmd_jump, LCmd_crouch: byte;
begin
  LBase := TSystemRoutines.I_BaseTiccmd;    // empty, or external driver

  TDelphiRoutines.memcpy(ACommand, LBase, SizeOf(ACommand^));

  ACommand.consistency := TGameRoutines.G_NetGame.ExpectedConsistency;

  LStrafe := gamekeydown[key_strafe] or
            (usemouse and mousebuttons[mousebstrafe]) or
            (usejoystick and joybuttons[joybstrafe]);
  LSpeed := TDelphiRoutines.intval(gamekeydown[key_speed] or joybuttons[joybspeed]);
  if autorunmode = 0 then
  else if autorunmode = 1 then
    LSpeed := 1 - LSpeed
  else if TGameRoutines.G_InputPoller.IsCapsLockOn then
    LSpeed := 1 - LSpeed;

  L_forward := 0;
  LSide := 0;
  LLook := 0;
  LLook16 := 0; // JVAL Smooth Look Up/Down
  LLook2 := 0;

  // use two stage accelerative turning
  // on the keyboard and joystick
  if (joyxmove <> 0) or
     (gamekeydown[key_right]) or
     (gamekeydown[key_left]) then
    turnheld := turnheld + ticdup
  else
    turnheld := 0;

  if turnheld < SLOWTURNTICS then
    LTurnSpeed := 2             // slow turn
  else
    LTurnSpeed := LSpeed;

  if gamekeydown[key_lookdown] or gamekeydown[key_lookup] then
    lookheld := lookheld + ticdup
  else
    lookheld := 0;

  if lookheld < SLOWTURNTICS then
    LLookSpeed := 1
  else
    LLookSpeed := 2;

  if gamekeydown[key_lookleft] or gamekeydown[key_lookright] or
    (usejoystick and (joybuttons[joyblleft] or joybuttons[joyblright])) then
    lookheld2 := lookheld2 + ticdup
  else
    lookheld2 := 0;

  if lookheld2 < SLOWTURNTICS then
    LLspeed2 := 1
  else
    LLspeed2 := 2;

  // let movement keys cancel each other out
  if LStrafe then
  begin
    if gamekeydown[key_right] then
      LSide := LSide + sidemove[LSpeed];
    if gamekeydown[key_left] then
      LSide := LSide - sidemove[LSpeed];
    if joyxmove > 0 then
      LSide := LSide + sidemove[LSpeed];
    if joyxmove < 0 then
      LSide := LSide - sidemove[LSpeed];
  end
  else
  begin
    if gamekeydown[key_right] then
      ACommand.angleturn := ACommand.angleturn - angleturn[LTurnSpeed];
    if gamekeydown[key_left] then
      ACommand.angleturn := ACommand.angleturn + angleturn[LTurnSpeed];
    if joyxmove > 0 then
      ACommand.angleturn := ACommand.angleturn - angleturn[LTurnSpeed];
    if joyxmove < 0 then
      ACommand.angleturn := ACommand.angleturn + angleturn[LTurnSpeed];
  end;

  if gamekeydown[key_up] then
    L_forward := L_forward + forwardmove[LSpeed];

  if gamekeydown[key_down] then
    L_forward := L_forward - forwardmove[LSpeed];

  // JVAL Look up/down/center keys
  if zaxisshift then
  begin
    if gamekeydown[key_lookup] then
      LLook := LLookSpeed;

    if gamekeydown[key_lookdown] then
      LLook := -LLookSpeed;

    if gamekeydown[key_lookcenter] then
      LLook := TOCENTER;

    LLook16 := 256 * LLook; // JVAL Smooth Look Up/Down
  end;

  // JVAL Look right/left/forward keys
  if gamekeydown[key_lookleft] or (usejoystick and joybuttons[joyblleft]) then
    LLook2 := LLspeed2;

  if gamekeydown[key_lookright] or (usejoystick and joybuttons[joyblright]) then
    LLook2 := -LLspeed2;

  if gamekeydown[key_lookforward] then
    LLook2 := TOFORWARD;

  if joyymove < 0 then
    L_forward := L_forward + forwardmove[LSpeed];

  if joyymove > 0 then
    L_forward := L_forward - forwardmove[LSpeed];

  if gamekeydown[key_straferight] then
    LSide := LSide + sidemove[LSpeed];

  if gamekeydown[key_strafeleft] then
    LSide := LSide - sidemove[LSpeed];

  // buttons
  ACommand.chatchar := Ord(THudRoutines.HU_dequeueChatChar);

  if gamekeydown[key_fire] or
     (usemouse and mousebuttons[mousebfire]) or
     (usejoystick and joybuttons[joybfire]) then
    ACommand.buttons := ACommand.buttons or BT_ATTACK;

  if G_PlayingEngineVersion >= VERSION207 then
    if TGameSession.Players[TGameSession.ConsolePlayer].nextfire > TTickState.LevelTime then
      ACommand.buttons := ACommand.buttons and not BT_ATTACK;

  if gamekeydown[key_use] or (usejoystick and joybuttons[joybuse]) then
  begin
    ACommand.buttons := ACommand.buttons or BT_USE;
  // clear double clicks if hit use button
    dclicks := 0;
  end;

  // chainsaw overrides
  for LIndex := 0 to Ord(NUMWEAPONS) - 2 do
    if gamekeydown[KEY_WEAPONS[LIndex]^] then
    begin
      ACommand.buttons := ACommand.buttons or BT_CHANGE;
      ACommand.buttons := ACommand.buttons or TDelphiRoutines._SHL(LIndex, BT_WEAPONSHIFT);
      break;
    end;

  // mouse
  if (usemouse and mousebuttons[mousebforward]) then
    L_forward := L_forward + forwardmove[LSpeed];

  // forward double click
  if usemouse and (mousebuttons[mousebforward] <> dclickstate) and (dclicktime > 1) then
  begin
    dclickstate := mousebuttons[mousebforward];
    if dclickstate then
      inc(dclicks);
    if dclicks = 2 then
    begin
      ACommand.buttons := ACommand.buttons or BT_USE;
      dclicks := 0;
    end
    else
      dclicktime := 0;
  end
  else
  begin
    dclicktime := dclicktime + ticdup;
    if dclicktime > 20 then
    begin
      dclicks := 0;
      dclickstate := false;
    end
  end;

  // strafe double click
  LBstrafe := (usemouse and mousebuttons[mousebstrafe]) or
             (usejoystick and joybuttons[joybstrafe]);
  if (LBstrafe <> dclickstate2) and (dclicktime2 > 1) then
  begin
    dclickstate2 := LBstrafe;
    if LBstrafe then
      inc(dclicks2);
    if dclicks2 = 2 then
    begin
      ACommand.buttons := ACommand.buttons or BT_USE;
      dclicks2 := 0;
    end
    else
      dclicktime2 := 0;
  end
  else
  begin
    dclicktime2 := dclicktime2 + ticdup;
    if dclicktime2 > 20 then
    begin
      dclicks2 := 0;
      dclickstate2 := false;
    end;
  end;

  // JVAL: invert mouse
  if invertmouseturn then
    LImousex := -mousex
  else
    LImousex := mousex;

  if LStrafe then
    LSide := LSide - LImousex * 2
  else
    ACommand.angleturn := ACommand.angleturn + LImousex * $8;

  if zaxisshift and not mousemove then
  begin
    if invertmouselook then
      LImousey := -mousey
    else
      LImousey := mousey;

    if usemouse then
    begin
      LLook := LLook + LImousey div 16;
      if LImousey < 0 then
      begin
        if LLook < -4 then
          LLook := -4;
      end
      else if LImousey > 0 then
      begin
        if LLook > 4 then
          LLook := 4;
      end;

      // JVAL Smooth Look Up/Down
      if G_PlayingEngineVersion < VERSION203 then
        LLook16 := 256 * LLook
      else
      begin
        LLook16 := LLook16 + LImousey * 16;
        if LImousey < 0 then
        begin
          if LLook16 < -4 * 256 then
            LLook16 := -4 * 256;
        end
        else if LImousey > 0 then
        begin
          if LLook16 > 4 * 256 then
            LLook16 := 4 * 256;
        end;
      end;
    end;
  end
  else if mousemove and usemouse then
  begin
    L_forward := L_forward + mousey;
  end;

  // JVAL: For smooth mouse movement
  mousex := mousex div 4;
  mousey := mousey div 4;

  if L_forward > TGameRoutines.MAXPLMOVE then
    L_forward := TGameRoutines.MAXPLMOVE
  else if L_forward < -TGameRoutines.MAXPLMOVE then
    L_forward := -TGameRoutines.MAXPLMOVE;

  if LSide > TGameRoutines.MAXPLMOVE then
    LSide := TGameRoutines.MAXPLMOVE
  else if LSide < -TGameRoutines.MAXPLMOVE then
    LSide := -TGameRoutines.MAXPLMOVE;

  ACommand.forwardmove := ACommand.forwardmove + L_forward;
  ACommand.sidemove := ACommand.sidemove + LSide;

  if TGameSession.Players[TGameSession.ConsolePlayer].playerstate = PST_LIVE then
  begin
    if zaxisshift then
    begin
      if LLook < 0 then
        LLook := LLook + 16;
      ACommand.lookupdown := LLook;

      // JVAL Smooth Look Up/Down
      if LLook16 < 0 then
        LLook16 := LLook16 + 16 * 256;
      ACommand.lookupdown16 := LLook16;
    end;
    if LLook2 < 0 then
      LLook2 := LLook2 + 16;
    ACommand.lookleftright:= LLook2;
    // JVAL
    // allowplayerjumps variable controls if we accept input for jumping
    if allowplayerjumps and (gamekeydown[key_jump] or (usejoystick and joybuttons[joybjump])) then
    begin
      if TGameSession.Players[TGameSession.ConsolePlayer].oldjump <> 0 then
        LCmd_jump := 1
      else
        LCmd_jump := 2
      end
    else
      LCmd_jump := 0;
    TGameSession.Players[TGameSession.ConsolePlayer].oldjump := LCmd_jump;
    // JVAL: 20211101 - Crouch
    // allowplayercrouch variable controls if we accept input for crouching
    if LCmd_jump = 0 then
    begin
      if allowplayercrouch and (gamekeydown[key_crouch] or (usejoystick and joybuttons[joybcrouch])) then
      begin
        if TGameSession.Players[TGameSession.ConsolePlayer].oldcrouch <> 0 then
          LCmd_crouch := 2
        else
          LCmd_crouch := 1
        end
      else
        LCmd_crouch := 0;
    end
    else
      LCmd_crouch := 0;
    TGameSession.Players[TGameSession.ConsolePlayer].oldcrouch := LCmd_crouch;

    ACommand.jump_crouch :=
      ((LCmd_jump shl CMD_JUMP_SHIFT) and CMD_JUMP_MASK) +
      ((LCmd_crouch shl CMD_CROUCH_SHIFT) and CMD_CROUCH_MASK);
  end;

  if Assigned(game_ticcmdextension) then
    game_ticcmdextension(ACommand);

  // special buttons
  if sendpause then
  begin
    sendpause := false;
    ACommand.buttons := BT_SPECIAL or BTS_PAUSE;
  end;

  if sendsave then
  begin
    sendsave := false;
    ACommand.buttons := BT_SPECIAL or BTS_SAVEGAME or TDelphiRoutines._SHL(savegameslot, BTS_SAVESHIFT);
  end;

  if sendcmdsave then
  begin
    sendcmdsave := false;
    ACommand.commands := CM_SAVEGAME;
  end;

end;

var
  // given by the composition root (G_ConfigureLevel)
  game_levelloader: ILevelLoader = nil;

//==============================================================================
//
// G_ConfigureLevel
//
//==============================================================================
class procedure TGameRoutines.G_ConfigureLevel(const ALoader: ILevelLoader);
begin
  game_levelloader := ALoader;
end;

//==============================================================================
//
// G_LevelLoader
//
//==============================================================================
class function TGameRoutines.G_LevelLoader: ILevelLoader;
begin
  if not Assigned(game_levelloader) then
    I_Error('G_ConfigureLevel() was not called: the loading of the levels is missing');
  result := game_levelloader;
end;

//==============================================================================
//
// G_DoLoadLevel
//
//==============================================================================
class procedure TGameRoutines.G_DoLoadLevel;
var
  LIndex: integer;
begin
  // Set the sky map.
  // First thing, we have a dummy sky texture name,
  //  a flat. The data is in the WAD only because
  //  we look for an actual index, instead of simply
  //  setting one.
  skyflatnum := R_FlatNumForName(SKYFLATNAME);

  if (Assigned(TGameSession.GameMapInfo)) and (TGameSession.GameMapInfo.skytexture <> '') then
  begin
    skytexture := R_TextureNumForName(string(TGameSession.GameMapInfo.skytexture));
    if skytexture < 0 then
      skytexture := R_TextureNumForName('SKY1');
  end
  else
  begin
    // DOOM determines the sky texture to be used
    // depending on the current episode, and the game version.
    if (gamemode = commercial) or
       (gamemission = pack_tnt) or
       (gamemission = pack_plutonia) then
    begin
      if TGameSession.GameMap < 12 then
        skytexture := R_CheckTextureNumForName('SKY1')
      else if TGameSession.GameMap < 21 then
        skytexture := R_CheckTextureNumForName('SKY2')
      else
        skytexture := R_CheckTextureNumForName('SKY3');
    end
    else
    begin
      if TGameSession.GameEpisode < 5 then
      begin
        skytexture := R_CheckTextureNumForName('SKY' + Chr(Ord('0') + TGameSession.GameEpisode));
        if skytexture < 0 then
          skytexture := R_TextureNumForName('SKY1');
      end
      else
        skytexture := R_TextureNumForName('SKY1');
    end;
  end;
  skytexture1 := skytexture;
  skytexture2 := -1;
  if (Assigned(TGameSession.GameMapInfo)) and (TGameSession.GameMapInfo.skytexture2 <> '') then
    skytexture2 := R_TextureNumForName(string(TGameSession.GameMapInfo.skytexture2));
  if skytexture2 < 0 then
    skytexture2 := skytexture;

  if wipegamestate = Ord(GS_LEVEL) then
    wipegamestate := -1;  // force a wipe

  TGameSession.GameState := GS_LEVEL;

  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LIndex] and (TGameSession.Players[LIndex].playerstate = PST_DEAD) then
      TGameSession.Players[LIndex].playerstate := PST_REBORN;
    TDelphiRoutines.ZeroMemory(@TGameSession.Players[LIndex].frags, SizeOf(TGameSession.Players[LIndex].frags));
  end;

  // automatic pistol start when advancing from one level to the next
  if TGameSession.PistolStart then
  begin
    if not TGameSession.DemoRecording and not TGameSession.DemoPlayback and not TGameSession.NetGame then
      TGameRoutines.G_PlayerReborn(0)
    else if (TGameSession.DemoPlayback or TGameSession.NetDemo) and not TGameSession.SingleDemo then
    begin
      // no-op - silently ignore pistolstart when playing demo from the
      // demo reel
    end
    else
    begin
      if not Assigned(demo_p) then
        TGameSession.DemoRecording := false;
      I_Error('The -pistolstart option is not supported for demos and'#13#10' network play.');
    end;
  end;

  PS_NewMap;
  G_LevelLoader.SetupLevel(TGameSession.GameEpisode, TGameSession.GameMap, 0, TGameSession.GameSkill);

  // JVAL: Prevent erroneous demos
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      if not Assigned(TGameSession.Players[LIndex].mo) then
      begin
        I_Warning('G_DoLoadLevel(): Null player actor, is player start missing?'#13#10);
        TGameSession.GameState := GS_DEMOSCREEN;
        TMainRoutines.D_StartTitle;
        exit;
      end;

  displayplayer := TGameSession.ConsolePlayer;    // view the guy you are playing
  starttime := I_GetTime;
  TGameSession.GameAction := ga_nothing;
  Z_CheckHeap;
  // JVAL: Extra debug check
  if debugmode then
    Z_CheckMemory;

  // clear cmd building stuff
  TDelphiRoutines.ZeroMemory(@gamekeydown, SizeOf(gamekeydown));
  joyxmove := 0;
  joyymove := 0;
  mousex := 0;
  mousey := 0;
  sendpause := false;
  sendsave := false;
  sendcmdsave := false;
  TGameSession.Paused := false;
  TDelphiRoutines.ZeroMemory(mousebuttons, SizeOf(mousebuttons));
  TDelphiRoutines.ZeroMemory(joybuttons, SizeOf(joybuttons));
end;

//==============================================================================
//
// G_Responder
// Get info needed to make ticcmd_ts for the players.
//
//==============================================================================
class function TGameRoutines.G_Responder(AEvent: Pevent_t): boolean;
var
  LIndex: integer;
begin
  if TGameSession.GameState = GS_ENDOOM then
  begin
    result := TGameRoutines.G_EndoomScreen.Respond(AEvent);
    exit;
  end;
  // allow spy mode changes even during the demo
  if (TGameSession.GameState = GS_LEVEL) and (AEvent._type = ev_keydown) and
     (AEvent.data1 = KEY_F12) and (TGameSession.SingleDemo or (TGameSession.DeathMatch = 0)) then
  begin
  // spy mode
    repeat
      inc(displayplayer);
      if displayplayer = MAXPLAYERS then
        displayplayer := 0;
    until not ((not TGameSession.PlayerInGame[displayplayer]) and (displayplayer <> TGameSession.ConsolePlayer));
    result := true;
    exit;
  end;

  // any other key pops up menu if in demos
  if (TGameSession.GameAction = ga_nothing) and not TGameSession.SingleDemo and
     (TGameSession.DemoPlayback or (TGameSession.GameState = GS_DEMOSCREEN)) then
  begin
    if (AEvent._type = ev_keydown) or
       ((AEvent._type = ev_mouse) and (AEvent.data1 <> 0)) or
       ((AEvent._type = ev_joystick) and (AEvent.data1 <> 0)) then
    begin
      TMenuRoutines.M_StartControlPanel;
      result := true;
      exit;
    end;
    result := false;
    exit;
  end;

  if TGameSession.GameState = GS_LEVEL then
  begin
    if THudRoutines.HU_Responder(AEvent) then
    begin
      result := true; // chat ate the event
      exit;
    end;
    if TStatusBarRoutines.ST_Responder(AEvent) then
    begin
      result := true; // status window ate it
      exit;
    end;
    if AM_Responder(AEvent) then
    begin
      result := true; // automap ate it
      exit;
    end;
  end;

  if TGameSession.GameState = GS_FINALE then
  begin
    if TFinaleRoutines.F_Responder(AEvent) then
    begin
      result := true; // finale ate the event
      exit;
    end;
  end;

  // For smooth mouse movement
  mousex := mousex div 2;
  mousey := mousey div 2;

  case AEvent._type of
    ev_keydown:
      begin
        if AEvent.data1 = KEY_PAUSE then
        begin
          sendpause := true;
          result := true;
          exit;
        end;

        if AEvent.data1 < NUMKEYS then
          gamekeydown[AEvent.data1] := true;

        result := true; // eat key down events
        exit;
      end;

    ev_keyup:
      begin
        if AEvent.data1 < NUMKEYS then
          gamekeydown[AEvent.data1] := false;
        result := false; // always let key up events filter down
        exit;
      end;

    ev_mouse:
      begin
        if usemouse then
        begin
          mousebuttons[0] := AEvent.data1 and 1 <> 0;
          mousebuttons[1] := AEvent.data1 and 2 <> 0;
          mousebuttons[2] := AEvent.data1 and 4 <> 0;
          mousex := mousex + TInputEventScaling.MouseMotion(AEvent.data2, mouseSensitivity, mouseSensitivityX);
          mousey := mousey + TInputEventScaling.MouseMotion(AEvent.data3, mouseSensitivity, mouseSensitivityY);
        end
        else
        begin
          mousebuttons[0] := false;
          mousebuttons[1] := false;
          mousebuttons[2] := false;
          mousex := 0;
          mousey := 0;
        end;
        result := true;    // eat events
        exit;
      end;

    ev_joystick:
      begin
        if usejoystick then
        begin
          TInputEventScaling.JoystickButtons(AEvent.data1, @joybuttons[0], NUMJOYBUTTONS);
          joyxmove := AEvent.data2;
          joyymove := AEvent.data3;
        end
        else
        begin
          for LIndex := 0 to NUMJOYBUTTONS - 1 do
            joybuttons[LIndex] := false;
          joyxmove := 0;
          joyymove := 0;
        end;
        result := true;    // eat events
        exit;
      end;
  end;

  result := false;
end;

//==============================================================================
//
// G_Ticker
// Make ticcmd_ts for the players.
//
//==============================================================================
class procedure TGameRoutines.G_Ticker;
var
  LIndex: integer;
  LBuf: integer;
  LCommand: Pticcmd_t;
  LMsg: string;
  LPl: Pplayer_t;
begin
  // do player reborns if needed
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] and (TGameSession.Players[LIndex].playerstate = PST_REBORN) then
      TGameRoutines.G_DoReborn(LIndex);

  // do things to change the game state
  while (TGameSession.GameAction <> ga_nothing) do
  begin
    case TGameSession.GameAction of
      ga_loadlevel:
        TGameRoutines.G_DoLoadLevel;
      ga_newgame:
        TGameRoutines.G_DoNewGame;
      ga_loadgame:
        G_DoLoadGame;
      ga_savegame:
        TGameRoutines.G_DoSaveGame;
      ga_playdemo:
        TGameRoutines.G_DoPlayDemo;
      ga_completed:
        TGameRoutines.G_DoCompleted;
      ga_victory:
        TFinaleRoutines.F_StartFinale;
      ga_worlddone:
        TGameRoutines.G_DoWorldDone;
      ga_screenshot:
        begin
          TGameRoutines.G_Screenshots.Take;
          TGameSession.GameAction := ga_nothing;
        end;
    end;
  end;

  // get commands, check consistency,
  // and build new consistency check
  LBuf := (TGameSession.GameTic div ticdup) mod BACKUPTICS;

  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LPl := @TGameSession.Players[LIndex];
      LCommand := @LPl.cmd;

      TGameRoutines.G_NetGame.GetCommand(LIndex, LBuf, LCommand);

      if TGameSession.DemoPlayback then
        TGameRoutines.G_ReadDemoTiccmd(LCommand);

      if TGameSession.DemoRecording then
        TGameRoutines.G_WriteDemoTiccmd(LCommand);

      // check for turbo cheats
      if (LCommand.forwardmove > TURBOTHRESHOLD) and
         ((TGameSession.GameTic and 31) = 0) and
         (((TDelphiRoutines._SHR(TGameSession.GameTic, 5)) and 3) = LIndex) then
      begin
        sprintf(LMsg, '%s is turbo!', [player_names[LIndex]]);
        TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(LMsg);
      end;

      if TGameSession.NetGame and not TGameSession.NetDemo and (TGameSession.GameTic mod ticdup = 0) then
      begin
        if Assigned(LPl.mo) then
          TGameRoutines.G_NetGame.VerifyConsistency(LIndex, LCommand.consistency, LPl.mo.x)
        else
          TGameRoutines.G_NetGame.VerifyConsistency(LIndex, LCommand.consistency, TEngineRandomRoutines.M_GetMenuRandomIndex);
      end;
    end;
  end;

  // check for special buttons
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LPl := @TGameSession.Players[LIndex];
      if LPl.cmd.commands and CM_SAVEGAME <> 0 then
      begin
        savegameslot := Ord(load_end);
        TGameSession.GameAction := ga_savegame;
      end;
      if LPl.cmd.buttons and BT_SPECIAL <> 0 then
      begin
        case LPl.cmd.buttons and BT_SPECIALMASK of
          BTS_PAUSE:
            begin
              TGameSession.Paused := not TGameSession.Paused;
              if TGameSession.Paused then
                TSoundRoutines.S_PauseSound
              else
                TSoundRoutines.S_ResumeSound;
            end;
          BTS_SAVEGAME:
            begin
              if savedescription = '' then
                savedescription := 'NET GAME';
              savegameslot :=
                TDelphiRoutines._SHR((LPl.cmd.buttons and BTS_SAVEMASK), BTS_SAVESHIFT);
              TGameSession.GameAction := ga_savegame;
            end;
        end;
      end;
    end;
  end;

  // do main actions
  case TGameSession.GameState of
    GS_LEVEL:
      begin
        TTickRoutines.P_Ticker;
        TStatusBarRoutines.ST_Ticker;
        TAutomapRoutines.AM_Ticker;
        THudRoutines.HU_Ticker;
      end;
    GS_INTERMISSION:
      begin
        TIntermissionRoutines.WI_Ticker;
      end;
    GS_FINALE:
      begin
        TFinaleRoutines.F_Ticker;
      end;
    GS_DEMOSCREEN:
      begin
        TMainRoutines.D_PageTicker;
      end;
  end;
end;

//==============================================================================
//
// PLAYER STRUCTURE FUNCTIONS
// also see P_SpawnPlayer in P_Things
//
// G_PlayerFinishLevel
// Can when a player completes a level.
//
//==============================================================================
class procedure TGameRoutines.G_PlayerFinishLevel(APlayer: Pplayer_t);
begin
  TDelphiRoutines.ZeroMemory(@APlayer.powers, SizeOf(APlayer.powers));
  TDelphiRoutines.ZeroMemory(@APlayer.cards, SizeOf(APlayer.cards));
  if Assigned(APlayer.mo) then
    APlayer.mo.flags := APlayer.mo.flags and not MF_SHADOW; // cancel invisibility
  APlayer.lookdir := 0;       // JVAL cancel lookdir Up/Down
  APlayer.lookdir16 := 0;     // JVAL Smooth Look Up/Down
  APlayer.centering := false;
  APlayer.lookdir2 := 0;      // JVAL cancel lookdir Left/Right
  APlayer.forwarding := false;
  APlayer.extralight := 0;    // cancel gun flashes
  APlayer.fixedcolormap := 0; // cancel ir gogles
  APlayer.damagecount := 0;   // no palette changes
  APlayer.bonuscount := 0;
end;

//==============================================================================
//
// G_SetKeyboardMode
//
//==============================================================================
class procedure TGameRoutines.G_SetKeyboardMode(const AMode: integer);
var
  LLayout: TKeyboardLayout;
begin
  if TKeyboardLayouts.TryGet(klDoom, AMode, LLayout) then
  begin
    key_right := LLayout.Right;
    key_left := LLayout.Left;
    key_up := LLayout.Up;
    key_down := LLayout.Down;
    key_strafeleft := LLayout.StrafeLeft;
    key_straferight := LLayout.StrafeRight;
    key_jump := LLayout.Jump;
    key_crouch := LLayout.Crouch;
    key_fire := LLayout.Fire;
    key_use := LLayout.Use;
    key_strafe := LLayout.Strafe;
    key_speed := LLayout.Speed;
    key_lookup := LLayout.LookUp;
    key_lookdown := LLayout.LookDown;
    key_lookcenter := LLayout.LookCenter;
    key_lookright := LLayout.LookRight;
    key_lookleft := LLayout.LookLeft;
    key_lookforward := LLayout.LookForward;
    key_weapon0 := LLayout.Weapons[0];
    key_weapon1 := LLayout.Weapons[1];
    key_weapon2 := LLayout.Weapons[2];
    key_weapon3 := LLayout.Weapons[3];
    key_weapon4 := LLayout.Weapons[4];
    key_weapon5 := LLayout.Weapons[5];
    key_weapon6 := LLayout.Weapons[6];
    key_weapon7 := LLayout.Weapons[7];
    AM_GOBIGKEY := LLayout.AutomapBig;
    AM_FOLLOWKEY := LLayout.AutomapFollow;
    AM_GRIDKEY := LLayout.AutomapGrid;
    AM_ROTATEKEY := LLayout.AutomapRotate;
    AM_TEXTUREDAUTOMAP := LLayout.AutomapTextured;
    AM_MARKKEY := LLayout.AutomapMark;
    AM_CLEARMARKKEY := LLayout.AutomapClearMarks;
  end;
end;

//==============================================================================
//
// G_PlayerReborn
// Called after a player dies
// almost everything is cleared and initialized
//
//==============================================================================
class procedure TGameRoutines.G_PlayerReborn(APlayer: integer);
var
  LReborn: TDoomPlayerReborn;
  LSettings: TDoomPlayerRebornSettings;
  LIndex: integer;
begin
  LSettings.KeepCheats := keepcheatsinplayerreborn and not TGameSession.PreparingDemoPlayback;
  LSettings.SpawnHealth := mobjinfo[Ord(MT_PLAYER)].spawnhealth;
  LSettings.InitialBullets := p_initialbullets;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    LSettings.MaxAmmo[LIndex] := maxammo[LIndex];

  LReborn := TDoomPlayerReborn.Create(LSettings);
  try
    LReborn.Reborn(@TGameSession.Players[APlayer]);
  finally
    LReborn.Free;
  end;
end;

//==============================================================================
//
// G_DeathMatchSpawnPlayer
// Spawns a player at one of the random death match spots
// called at level load and each death
//
//==============================================================================
class procedure TGameRoutines.G_DeathMatchSpawnPlayer(APlayerNum: integer);
var
  LRespawn: TPlayerRespawn;
begin
  LRespawn := TPlayerRespawn.Create(TPlayerRespawnHost.Create(@TGameSession.ConsolePlayer, @TGameSession.GameAction, @G_PlayingEngineVersion));
  try
    LRespawn.SpawnDeathMatch(APlayerNum);
  finally
    LRespawn.Free;
  end;
end;

//==============================================================================
//
// G_DoReborn
//
//==============================================================================
class procedure TGameRoutines.G_DoReborn(APlayerNum: integer);
var
  LRespawn: TPlayerRespawn;
begin
  LRespawn := TPlayerRespawn.Create(TPlayerRespawnHost.Create(@TGameSession.ConsolePlayer, @TGameSession.GameAction, @TGameRoutines.G_PlayingEngineVersion));
  try
    LRespawn.Respawn(APlayerNum, TGameSession.NetGame, TGameSession.DeathMatch, MAXPLAYERS);
  finally
    LRespawn.Free;
  end;
end;

//==============================================================================
//
// G_ScreenShot
//
//==============================================================================
class procedure TGameRoutines.G_ScreenShot;
begin
  TGameSession.GameAction := ga_screenshot;
end;

//==============================================================================
// G_ExitLevel
//
// G_DoCompleted
//
//==============================================================================
class procedure TGameRoutines.G_ExitLevel;
begin
  TGameSession.SecretExit := false;
  TGameSession.GameAction := ga_completed;
end;

//==============================================================================
// G_SecretExitLevel
//
// Here's for the german edition.
//
//==============================================================================
class procedure TGameRoutines.G_SecretExitLevel;
begin
  // IF NO WOLF3D LEVELS, NO SECRET EXIT!
  if (gamemode = commercial) and (TWadRoutines.W_CheckNumForName('map31') < 0) then
    TGameSession.SecretExit := false
  else
    TGameSession.SecretExit := true;
  TGameSession.GameAction := ga_completed;
end;

//==============================================================================
//
// G_DoCompleted
//
//==============================================================================
class procedure TGameRoutines.G_DoCompleted;
var
  LIndex: integer;
  LExitcustom: TLevelExitCustom;
  LRequest: TIntermissionRequest;
  LPlan: TIntermissionPlan;
begin
  TGameSession.GameAction := ga_nothing;

  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      G_PlayerFinishLevel(@TGameSession.Players[LIndex]); // take away cards and stuff

  if amstate <> am_inactive then
  begin
    amstate := am_inactive;
    AM_Stop;
  end;

  if customgame in [cg_chex, cg_chex2] then
    LExitcustom := lecChex
  else if customgame = cg_hacx then
    LExitcustom := lecHacx
  else
    LExitcustom := lecNone;
  LRequest.Game := legDoom;
  LRequest.IsCommercial := gamemode = commercial;
  LRequest.IsBfgSecondEdition := customgame = cg_bfg2;
  LRequest.Custom := LExitcustom;
  LRequest.SecretExit := TGameSession.SecretExit;
  LRequest.Episode := TGameSession.GameEpisode;
  LRequest.Map := TGameSession.GameMap;
  LRequest.ConsoleDidSecret := TGameSession.Players[TGameSession.ConsolePlayer].didsecret;
  LRequest.PreviousNext := TGameSession.WmInfo.next;
  LRequest.HasMapInfo := Assigned(TGameSession.GameMapInfo);
  LRequest.HasEndPicture := false;
  LRequest.NoIntermission := false;
  LRequest.NextSecret := '';
  LRequest.NextMap := '';
  LRequest.MapInfoPartime := 0;
  if Assigned(TGameSession.GameMapInfo) then
  begin
    LRequest.HasEndPicture := (TGameSession.GameMapInfo.endpic <> '') and (TGameSession.GameMapInfo.endpic <> '-');
    LRequest.NoIntermission := TGameSession.GameMapInfo.nointermission;
    LRequest.NextSecret := string(TGameSession.GameMapInfo.nextsecret);
    LRequest.NextMap := string(TGameSession.GameMapInfo.nextmap);
    LRequest.MapInfoPartime := TGameSession.GameMapInfo.partime;
  end;
  LRequest.Rules := TMapName.DoomRules;
  LPlan := TIntermissionPlanner.Plan(LRequest);

  if LPlan.SecretForAll then
    for LIndex := 0 to MAXPLAYERS - 1 do
      TGameSession.Players[LIndex].didsecret := true;
  if LPlan.EndsGame then
  begin
    TGameSession.GameAction := ga_victory;
    exit;
  end;

  TGameSession.WmInfo.didsecret := LPlan.DidSecret;
  TGameSession.WmInfo.epsd := LPlan.Epsd;
  TGameSession.WmInfo.nextep := LPlan.NextEp;
  TGameSession.WmInfo.last := LPlan.Last;
  TGameSession.WmInfo.next := LPlan.Next; // 0 biased, unlike gamemap

  TGameSession.WmInfo.lastmapinfo := TGameSession.GameMapInfo;
  TGameSession.WmInfo.nextmapinfo := nil;
  if LPlan.EndsWithoutIntermission then
  begin
    TGameSession.GameAction := ga_victory;
    exit;
  end;
  // episode change
  if LPlan.ResetPlayersDidSecret then
    for LIndex := 0 to MAXPLAYERS - 1 do
      TGameSession.Players[LIndex].didsecret := false;

  if LPlan.PartimeFromMapInfo then
    TGameSession.WmInfo.partime := LPlan.Partime
  else if gamemode = commercial then
    TGameSession.WmInfo.partime := TICRATE * cpars[TGameSession.GameMap - 1]
  else
    TGameSession.WmInfo.partime := TICRATE * pars[TGameSession.GameEpisode][TGameSession.GameMap];
  TGameSession.WmInfo.nextmapinfo := TGameRoutines.G_LookupMapinfo(TGameSession.WmInfo.nextep + 1, TGameSession.WmInfo.next + 1);

  TGameSession.WmInfo.maxkills := TTickRoutines.P_World.Totals.Kills;
  TGameSession.WmInfo.maxitems := TTickRoutines.P_World.Totals.Items;
  TGameSession.WmInfo.maxsecret := TTickRoutines.P_World.Totals.Secrets;
  TGameSession.WmInfo.maxfrags := 0;

  TGameSession.WmInfo.pnum := TGameSession.ConsolePlayer;

  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.WmInfo.plyr[LIndex]._in := TGameSession.PlayerInGame[LIndex];
    TGameSession.WmInfo.plyr[LIndex].skills := TGameSession.Players[LIndex].killcount;
    TGameSession.WmInfo.plyr[LIndex].sitems := TGameSession.Players[LIndex].itemcount;
    TGameSession.WmInfo.plyr[LIndex].ssecret := TGameSession.Players[LIndex].secretcount;
    TGameSession.WmInfo.plyr[LIndex].stime := TTickState.LevelTime;
    TDelphiRoutines.memcpy(@TGameSession.WmInfo.plyr[LIndex].frags, @TGameSession.Players[LIndex].frags, SizeOf(TGameSession.WmInfo.plyr[LIndex].frags));
  end;

  TGameSession.GameState := GS_INTERMISSION;
  viewactive := false;
  amstate := am_inactive;

  if Assigned(statcopy) then
    TDelphiRoutines.memcpy(statcopy, @TGameSession.WmInfo, SizeOf(TGameSession.WmInfo));

  TIntermissionRoutines.WI_Start(@TGameSession.WmInfo);
end;

//==============================================================================
//
// G_WorldDone
//
//==============================================================================
class procedure TGameRoutines.G_WorldDone;
begin
  TGameSession.GameAction := ga_worlddone;

  if TGameSession.SecretExit then
    TGameSession.Players[TGameSession.ConsolePlayer].didsecret := true;

  if Assigned(TGameSession.GameMapInfo) then
  begin
    if (TGameSession.GameMapInfo.intertextsecret[0] <> #0) and TGameSession.SecretExit then
    begin
      if TGameSession.GameMapInfo.intertextsecret[0] <> '-' then // '-' means that any default intermission was cleared.
        TFinaleRoutines.F_StartFinale;

      exit;
    end
    else if (TGameSession.GameMapInfo.intertext[0] <> #0) and not TGameSession.SecretExit then
    begin
      if TGameSession.GameMapInfo.intertext[0] <> '-' then // '-' means that any default intermission was cleared.
        TFinaleRoutines.F_StartFinale;

      exit;
    end
    else if (TGameSession.GameMapInfo.endpic <> '') and (TGameSession.GameMapInfo.endpic <> '-') then
    begin
      // game ends without a status screen.
      TGameSession.GameAction := ga_victory;
      exit;
    end;
    // if nothing applied, use the defaults.
  end;

  if (gamemode = commercial) and TLevelProgression.DoomCommercialFinale(TGameSession.SecretExit, TGameSession.GameMap) then
    TFinaleRoutines.F_StartFinale;
end;

//==============================================================================
//
// G_DoWorldDone
//
//==============================================================================
class procedure TGameRoutines.G_DoWorldDone;
begin
  TGameSession.GameState := GS_LEVEL;
  TGameSession.GameEpisode := TGameSession.WmInfo.nextep + 1;
  TGameSession.GameMap := TGameSession.WmInfo.next + 1;
  TGameSession.GameMapInfo := TGameRoutines.G_LookupMapinfo(TGameSession.GameEpisode, TGameSession.GameMap);
  G_DoLoadLevel;
  TGameSession.GameAction := ga_nothing;
  viewactive := true;
end;

//==============================================================================
//
// G_GetSaveName
//
//==============================================================================
class function TGameRoutines.G_GetSaveName(const AName: string): string;
begin
  result := TSaveGameName.Resolve(AName, Ord(load_end), D_GetSavePath + SAVEGAMENAME);
end;

//
// G_InitFromSavegame
// Can be called by the startup code or the menu task.
//
var
  savename: string;

//==============================================================================
//
// G_LoadGame
//
//==============================================================================
class procedure TGameRoutines.G_LoadGame(const AName: string);
begin
  savename := AName;
  TGameSession.GameAction := ga_loadgame;
end;

//==============================================================================
//
// G_ReadSaveVersion
// Checks the version of a saved game (the text after the description)
//
//==============================================================================
class function TGameRoutines.G_ReadSaveVersion(const AHeader: System.PByte; const AFilelength: integer): boolean;
var
  LVersions: TSaveGameVersions;
  LStatus: TSaveGameVersionStatus;
  LLoadedversion, LHack: integer;
  LVsaved: string;
begin
  LVersions := TSaveGameVersions.Create(VERSION);
  try
    // JVAL: check for compatible game versions here
    LVersions.AddCompatible('version 113', VERSION113);
    LVersions.AddCompatible('version 114', VERSION114);
    LVersions.AddCompatible('version 115', VERSION115);
    LVersions.AddCompatible('version 116', VERSION116);
    LVersions.AddCompatible('version 117', VERSION117);
    LVersions.AddCompatible('version 118', VERSION118);
    LVersions.AddCompatible('version 119', VERSION119);
    LVersions.AddCompatible('version 120', VERSION120);
    LVersions.AddCompatible('version 121', VERSION121);
    LVersions.AddCompatible('version 122', VERSION122);
    LVersions.AddCompatible('version 203', VERSION203);
    LVersions.AddCompatible('version 204', VERSION204);
    LVersions.AddCompatible('version 205', VERSION205);
    LVersions.AddCompatible('version 206', VERSION206);
    LStatus := LVersions.Resolve(AHeader, AFilelength, LLoadedversion, LHack, LVsaved);
  finally
    LVersions.Free;
  end;

  savegameversion := LLoadedversion;
  result := true;
  if LStatus = sgvTooShort then
  begin
    I_Warning('G_DoLoadGame(): Saved game is from an unsupported version.'#13#10);
    result := false;
  end
  else if LStatus = sgvUnsupported then
  begin
    I_Warning('G_DoLoadGame(): Saved game is from an unsupported version: %s!'#13#10, [LVsaved]);
    result := false;
  end;
end;

//==============================================================================
//
// G_DoLoadGame
//
//==============================================================================
class procedure TGameRoutines.G_DoLoadGame;
var
  LLen: integer;
  LSkill: Byte;
  LEpisode: Byte;
  LMap: Byte;
begin
  TGameSession.GameAction := ga_nothing;

  savename := TGameRoutines.G_GetSaveName(savename);
  if not fexists(savename) then
  begin
    I_Warning('Can not open %s'#13#10, [savename]);
    exit;
  end;

  LLen := TGameRoutines.G_Files.ReadFile(savename, pointer(savebuffer));
  save_p := PByteArray(NativeInt(savebuffer) + SAVESTRINGSIZE);

  savegameversion := VERSION; // Assume current version

  if not TGameRoutines.G_ReadSaveVersion(System.PByte(save_p), LLen) then
  begin
    Z_Free(savebuffer);
    exit; // bad version
  end;

  save_p := PByteArray(NativeInt(save_p) + SAVEVERSIONSIZE);

  P_UnArchiveScreenShot;

  TSaveGameSessionBlock.Read(System.PByte(save_p), True, LSkill, LEpisode, LMap, TGameSession.PlayerInGame);
  TGameSession.GameSkill := skill_t(LSkill);
  defaultskill := LSkill;
  TGameSession.GameEpisode := LEpisode;
  TGameSession.GameMap := LMap;
  save_p := PByteArray(NativeInt(save_p) + TSaveGameSessionBlock.BlockSize(MAXPLAYERS, True));

  TGameSession.GameMapInfo := G_LookupMapinfo(TGameSession.GameEpisode, TGameSession.GameMap);

  // load a base level
  G_InitNew(TGameSession.GameSkill, TGameSession.GameEpisode, TGameSession.GameMap);

  // get the times
  TTickRoutines.P_World.Time.LevelTime^ := TSaveGameHeader.ReadLevelTime(System.PByte(save_p));
  save_p := PByteArray(NativeInt(save_p) + 3);

  // dearchive all the modifications
  P_UnArchivePlayers;
  P_UnArchiveWorld;
  P_UnArchiveThinkers;
  P_UnArchiveSpecials;
  P_UnArchiveVariables;
  P_UnArchivePSMapScript;
  P_UnArchiveOverlay;

  if save_p[0] <> $1d then
    I_Error('G_DoLoadGame(): Bad savegame');

  // done
  Z_Free(savebuffer);

  if Assigned(game_loadgameextension) then
    game_loadgameextension(savename);

  if setsizeneeded then
    TRendererMain.R_ExecuteSetViewSize;

  TLevelInfoRoutines.P_LevelInfoChangeMusic;

  // draw the pattern into the back screen
{$IFNDEF OPENGL}
  TRendererDraw.R_FillBackScreen;
{$ENDIF}
end;

//==============================================================================
//
// G_SaveGame
// Called by the menu task.
// Description is a 24 byte text string
//
//==============================================================================
class procedure TGameRoutines.G_SaveGame(ASlot: integer; const ADescription: string);
begin
  savegameslot := ASlot;
  savedescription := ADescription;
  sendsave := true;
end;

//==============================================================================
//
// G_DoSaveGameInFile
//
//==============================================================================
// stile-ok: S10 il nome viene riassegnato nella routine
class procedure TGameRoutines.G_DoSaveGameInFile(AName: string);
var
  LDescription: string;
  LLen: integer;
  LMaxsize: integer;
begin
  AName := G_GetSaveName(AName);

  LDescription := savedescription;

  LMaxsize := SAVEGAMESIZE + PS_MapScriptSaveSize;
  repeat
    savebuffer := TZoneRoutines.Z_Malloc2(LMaxsize, PU_STATIC, nil);
    if not Assigned(savebuffer) then
      LMaxsize := LMaxsize * 3 div 4;
  until Assigned(savebuffer);

  save_p := savebuffer;

  // The description is stored as 8 bit text
  TSaveGameHeader.WriteDescription(System.PByte(save_p), SAVESTRINGSIZE, LDescription, 0);

  save_p := PByteArray(NativeInt(save_p) + SAVESTRINGSIZE);

  savegameversion := VERSION;
  // The version is stored as 8 bit text
  TSaveGameHeader.WriteVersion(System.PByte(save_p), VERSION, SAVEVERSIONSIZE);
  save_p := PByteArray(NativeInt(save_p) + SAVEVERSIONSIZE);
  P_ArchiveScreenShot;

  TSaveGameSessionBlock.Write(System.PByte(save_p), Ord(TGameSession.GameSkill), TGameSession.GameEpisode,
    TGameSession.GameMap, True, TGameSession.PlayerInGame);
  save_p := PByteArray(NativeInt(save_p) + TSaveGameSessionBlock.BlockSize(MAXPLAYERS, True));

  TSaveGameHeader.WriteLevelTime(System.PByte(save_p), TTickRoutines.P_World.Time.LevelTime^);
  save_p := PByteArray(NativeInt(save_p) + 3);

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.WriteFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchivePlayers;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchiveWorld;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchiveThinkers;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchiveSpecials;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchiveVariables;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchivePSMapScript;

  LLen := NativeInt(save_p) - NativeInt(savebuffer);
  G_Files.AppendFile(AName, savebuffer, LLen);
  save_p := savebuffer;

  P_ArchiveOverlay;

  save_p[0] := $1d; // consistency marker

  LLen := NativeInt(save_p) - NativeInt(savebuffer) + 1;
  if LLen > LMaxsize then
    I_Error('G_DoSaveGame(): Savegame buffer overrun');
  G_Files.AppendFile(AName, savebuffer, LLen);

  Z_Free(savebuffer);
  if Assigned(game_savegameextension) then
    game_savegameextension(AName);
  TGameSession.GameAction := ga_nothing;
  savedescription := '';

  TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(GGSAVED);

  // draw the pattern into the back screen
{$IFNDEF OPENGL}
  TRendererDraw.R_FillBackScreen;
{$ENDIF}
end;

//==============================================================================
//
// G_DoSaveGame
//
//==============================================================================
class procedure TGameRoutines.G_DoSaveGame;
var
  LName: string;
begin
  if savegameslot = Ord(load_end) then
    LName := savename
  else
  begin
    sprintf(LName, M_SaveFileName(D_GetSavePath + SAVEGAMENAME) + '%d.dsg', [savegameslot]);
  end;

  G_DoSaveGameInFile(LName);

end;

//==============================================================================
//
// G_SaveGameNow
//
// The save of the test options (-autosave): the game is saved at the start of the
// next tic, whatever the commands of the players are (a demo or the automatic pilot
// replace them, so the button of G_SaveGame would be lost).
//
//==============================================================================
class procedure TGameRoutines.G_SaveGameNow(ASlot: integer; const ADescription: string);
begin
  savegameslot := ASlot;
  savedescription := ADescription;
  TGameSession.GameAction := ga_savegame;
end;

//==============================================================================
//
// G_CmdSaveGame
//
//==============================================================================
class procedure TGameRoutines.G_CmdSaveGame(const ASlotName: string; const ADescription: string);
begin
  if not TGameSession.UserGame or (TGameSession.GameState <> GS_LEVEL) then
  begin
    printf('You can''t save if you aren''t playing!'#13#10);
    exit;
  end;

  if ASlotName <> '' then
  begin
    savename := ASlotName;
    if ADescription <> '' then
      savedescription := ADescription
    else
      savedescription := savename;
    sendcmdsave := true;
  end
  else
    printf('Usage: savegame [slot(integer)] [description(string)]');
end;

//
// G_InitNew
// Can be called by the startup code or the menu task,
// consoleplayer, displayplayer, playeringame[] should be set.
//
var
  d_skill: skill_t;
  d_episode: integer;
  d_map: integer;

//==============================================================================
//
// G_DeferedInitNew
//
//==============================================================================
class procedure TGameRoutines.G_DeferedInitNew(ASkill: skill_t; AEpisode, AMap: integer);
begin
  d_skill := ASkill;
  d_episode := AEpisode;
  d_map := AMap;
  TGameSession.GameAction := ga_newgame;
end;

//==============================================================================
//
// G_CmdNewGame
//
//==============================================================================
class procedure TGameRoutines.G_CmdNewGame(const AParm1, AParm2: string);
var
  LEpsd, LMap: integer;
begin
  if AParm1 = '' then
  begin
    printf('Please specify the level to play'#13#10);
    exit;
  end;

  TMapName.FromArguments(gamemode = commercial, AParm1, AParm2, LEpsd, LMap);

  if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
  begin
    TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(STSTR_CLEV);
    G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
    C_ExecuteCmd('closeconsole', '1');
  end
  else
    I_Warning('G_CmdNewGame(): Can not load map.'#13#10);
end;

//==============================================================================
//
// G_CmdTestMap
//
//==============================================================================
class procedure TGameRoutines.G_CmdTestMap;
var
  LEpsd, LMap: integer;
begin
  if gamemode = shareware then
  begin
    I_Warning('G_CmdTestMap(): Can not use this command with the shareware version.'#13#10);
    exit;
  end;

  if gamemode = commercial then
  begin
    LEpsd := 0;
    LMap := 99;
  end
  else
  begin
    LEpsd := 9;
    LMap := 9;
  end;

  if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LEpsd, LMap)) > -1 then
  begin
    TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(STSTR_CLEV);
    G_DeferedInitNew(TGameSession.GameSkill, LEpsd, LMap);
    C_ExecuteCmd('closeconsole', '1');
  end
  else
    I_Warning('G_CmdNewGame(): Can not load map.'#13#10);
end;

//==============================================================================
//
// G_DoNewGame
//
//==============================================================================
class procedure TGameRoutines.G_DoNewGame;
begin
  G_FinishedDemoPlayback; // JVAL: remove???
  TGameSession.ResetForNewGame;
  TGameRoutines.G_InitNew(d_skill, d_episode, d_map);
  TGameSession.GameAction := ga_nothing;
end;

//==============================================================================
//
// G_InitNew
//
//==============================================================================
class procedure TGameRoutines.G_InitNew(ASkill: skill_t; AEpisode, AMap: integer);
var
  LIndex: integer;
  LLevelinf: Plevelinfo_t;
  LMapMissing: boolean;
  LEdition: TNewGameEdition;
  LCustom: TNewGameCustom;
  LSpeedChange: TSkillSpeedChange;
begin
  if TGameSession.Paused then
  begin
    TGameSession.Paused := false;
    TSoundRoutines.S_ResumeSound;
  end;

  if ASkill > sk_nightmare then
    ASkill := sk_nightmare;

  // The episode is brought to 1 first, then the edition limits apply if the map is not in the WADs
  if AEpisode < 1 then
    LMapMissing := not EpiCustom and (TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(1, AMap)) < 0)
  else
    LMapMissing := not EpiCustom and (TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(AEpisode, AMap)) < 0);

  case gamemode of
    shareware: LEdition := ngeShareware;
    retail: LEdition := ngeRetail;
    commercial: LEdition := ngeCommercial;
  else
    LEdition := ngeRegistered;
  end;
  case customgame of
    cg_chex, cg_chex2: LCustom := ngcChex;
    cg_hacx: LCustom := ngcHacx;
  else
    LCustom := ngcNone;
  end;
  TNewGameLimits.Doom(LMapMissing, LEdition, LCustom, AEpisode, AMap);

  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(AEpisode, AMap));
  LLevelinf.musname := TWadRoutines.stringtochar8('');
  LLevelinf.skyflat := TWadRoutines.stringtochar8('');

  TRendererInterpolation.R_ResetInterpolationBuffer;

  TEngineRandomRoutines.M_ClearRandom;
  PS_NewWorld;
  P_ACSInitNewGame;

  TGameSession.RespawnMonsters := TSkillSpeed.RespawnMonsters(ASkill = sk_nightmare, TGameSession.RespawnParm);

  LSpeedChange := TSkillSpeed.Change(TGameSession.FastParm, ASkill = sk_nightmare, TGameSession.GameSkill = sk_nightmare);
  if LSpeedChange = sscFast then
  begin
    for LIndex := 0 to numstates - 1 do
      if states[LIndex].mbf21bits and STATEF_SKILL5FAST <> 0 then
      begin
        states[LIndex].tics := TDelphiRoutines._SHR(states[LIndex].tics, 1);
        if states[LIndex].tics < 1 then
          states[LIndex].tics := 1;
      end;
    for LIndex := 0 to nummobjtypes - 1 do
      if mobjinfo[LIndex].fastspeed <> 0 then
        mobjinfo[LIndex].speed := mobjinfo[LIndex].fastspeed;
  end
  else if LSpeedChange = sscNormal then
  begin
    for LIndex := 0 to numstates - 1 do
      if states[LIndex].mbf21bits and STATEF_SKILL5FAST <> 0 then
        states[LIndex].tics := TDelphiRoutines._SHL(states[LIndex].tics, 1);
    for LIndex := 0 to nummobjtypes - 1 do
      if mobjinfo[LIndex].normalspeed <> 0 then
        mobjinfo[LIndex].speed := mobjinfo[LIndex].normalspeed;
  end;

  // force players to be initialized upon first level load
  for LIndex := 0 to MAXPLAYERS - 1 do
    TGameSession.Players[LIndex].playerstate := PST_REBORN;

  TGameSession.UserGame := true;  // will be set false if a demo
  TGameSession.Paused := false;
  TGameRoutines.G_FinishedDemoPlayback;
  amstate := am_inactive;
  viewactive := true;
  TGameSession.GameEpisode := AEpisode;
  TGameSession.GameMap := AMap;
  TGameSession.GameSkill := ASkill;
  TGameSession.GameMapInfo := G_LookupMapinfo(TGameSession.GameEpisode, TGameSession.GameMap);

  viewactive := true;
  TGameSession.DemoStartTic := 0;

  TGameRoutines.G_DoLoadLevel;
end;

//
// DEMO PLAYBACK
//
var
  compatibility_done: boolean;

const
  DEMOMARKER = $80;

//==============================================================================
// G_SafeCompatibilityDemo
//
// Old game versions compatibility
//
//==============================================================================
class procedure TGameRoutines.G_SafeCompatibilityDemo;
begin
  if compatibility_done then
    exit;

  if TGameSession.Players[TGameSession.ConsolePlayer].playerstate = PST_DEAD then
  begin
    compatibility_done := true;
    TDemoDeathTrimmer.Trim(System.PByte(demo_p), System.PByte(demoend));
  end;
end;

var
  demoversion: byte;

//==============================================================================
//
// G_ReadDemoTiccmd
//
//==============================================================================
class procedure TGameRoutines.G_ReadDemoTiccmd(ACommand: Pticcmd_t);
var
  LPosition: System.PByte;
  LCommand: TDemoCommand;
begin
  if demo_p[0] = DEMOMARKER then
  begin
    // end of demo data stream
    TGameRoutines.G_CheckDemoStatus;
    exit;
  end;

  if olddemo then
    G_SafeCompatibilityDemo;

  LPosition := System.PByte(demo_p);
  TDemoCommandCodec.Read(LPosition, dlDoom, demoversion, olddemo, LCommand);
  demo_p := PByteArray(LPosition);

  ACommand.forwardmove := LCommand.ForwardMove;
  ACommand.sidemove := LCommand.SideMove;
  ACommand.angleturn := LCommand.AngleTurn;
  ACommand.buttons := LCommand.Buttons;
  ACommand.lookupdown := LCommand.LookUpDown;
  ACommand.lookupdown16 := LCommand.LookUpDown16; // JVAL Smooth Look Up/Down
  ACommand.lookleftright := LCommand.LookLeftRight;
  ACommand.jump_crouch := LCommand.JumpCrouch; // JVAL: 20211101 - Crouch
end;

//==============================================================================
// G_IncreaseDemoBuffer
//
// DEMO RECORDING
//
// Increase the size of the demo buffer to allow unlimited demos
//
//==============================================================================
class procedure TGameRoutines.G_IncreaseDemoBuffer;
var
  LCurrent_length: integer;
  LNew_demobuffer: PByteArray;
  LNew_demop: PByteArray;
  LNew_length: integer;
begin
  // Find the current size

  LCurrent_length := NativeInt(demoend) - NativeInt(demobuffer);

  // Generate a new buffer twice the size
  LNew_length := LCurrent_length + $80000;

  LNew_demobuffer := TZoneRoutines.Z_Malloc2(LNew_length, PU_STATIC, nil);
  if not Assigned(LNew_demobuffer) then
    TGameRoutines.G_CheckDemoStatus;

  LNew_demop := @LNew_demobuffer[NativeInt(demo_p) - NativeInt(demobuffer)];

  // Copy over the old data

  TDelphiRoutines.memcpy(LNew_demobuffer, demobuffer, LCurrent_length);

  // Free the old buffer and point the demo pointers at the new buffer.

  Z_Free(demobuffer);

  demobuffer := LNew_demobuffer;
  demo_p := LNew_demop;
  demoend := @demobuffer[LNew_length];
end;

//==============================================================================
//
// G_WriteDemoTiccmd
//
// DEMO RECORDING
//
//==============================================================================
class procedure TGameRoutines.G_WriteDemoTiccmd(ACommand: Pticcmd_t);
var
  LCommand: TDemoCommand;
begin
  if gamekeydown[Ord('q')] then // press q to end demo recording
    TGameRoutines.G_CheckDemoStatus;

  LCommand := Default(TDemoCommand);
  LCommand.ForwardMove := ACommand.forwardmove;
  LCommand.SideMove := ACommand.sidemove;
  LCommand.AngleTurn := ACommand.angleturn;
  LCommand.Buttons := ACommand.buttons;
  LCommand.LookUpDown := ACommand.lookupdown;
  LCommand.LookUpDown16 := ACommand.lookupdown16; // JVAL Smooth Look Up/Down
  LCommand.LookLeftRight := ACommand.lookleftright;
  LCommand.JumpCrouch := ACommand.jump_crouch;
  TDemoCommandCodec.Write(System.PByte(demo_p), dlDoom, LCommand);

  if NativeInt(demo_p) >= NativeInt(demoend) - 2 * SizeOf(ticcmd_t) then
    G_IncreaseDemoBuffer;

  G_ReadDemoTiccmd(ACommand);  // make SURE it is exactly the same
end;

//==============================================================================
//
// G_RecordDemo
//
//==============================================================================
class procedure TGameRoutines.G_RecordDemo(const AName: string);
var
  LIndex: integer;
  LMaxsize: integer;
begin
  TGameSession.UserGame := false;
  demoname := AName;
  if CharPos('.', demoname) = 0 then
    demoname := demoname + '.lmp';

  LIndex := M_CheckParm ('-maxdemo');
  if (LIndex <> 0) and (LIndex < myargc - 1) then
    LMaxsize := atoi(myargv[LIndex + 1]) * 1024
  else
    LMaxsize := $80000; // JVAL Originally was $20000

  repeat
    demobuffer := TZoneRoutines.Z_Malloc2(LMaxsize, PU_STATIC, nil);
    if not Assigned(demobuffer) then
      LMaxsize := LMaxsize * 3 div 4;
  until Assigned(demobuffer);

  demoend := @demobuffer[LMaxsize];

  TGameSession.DemoRecording := true;
  Info_Init(true); // JVAL: Start thinkers
end;

//==============================================================================
//
// G_BeginRecording
//
//==============================================================================
class procedure TGameRoutines.G_BeginRecording;
var
  LIndex: integer;
  LPosition: System.PByte;
  LHeader: TDemoHeader;
begin
  demo_p := demobuffer;
  demoversion := VERSION;

  LHeader := Default(TDemoHeader);
  LHeader.Version := VERSION;
  LHeader.Skill := Ord(TGameSession.GameSkill);
  LHeader.Episode := TGameSession.GameEpisode;
  LHeader.Map := TGameSession.GameMap;
  LHeader.Deathmatch := TGameSession.DeathMatch;
  LHeader.Respawn := TGameSession.RespawnParm;
  LHeader.Fast := TGameSession.FastParm;
  LHeader.NoMonsters := TGameSession.NoMonsters;
  LHeader.Compatibility := TGameSession.CompatibilityMode;
  LHeader.SpawnRandomMonsters := spawnrandommonsters;
  LHeader.Seed := TEngineRandomRoutines.M_GetSystemRandomSeed;
  // JVAL: Version 205 - Dogs
  LHeader.Dogs := dogs;
  LHeader.DogJumping := dog_jumping;
  LHeader.ConsolePlayer := TGameSession.ConsolePlayer;
  for LIndex := 0 to MAXPLAYERS - 1 do
    LHeader.PlayersInGame[LIndex] := TGameSession.PlayerInGame[LIndex];

  LPosition := System.PByte(demo_p);
  TDemoHeaderCodec.Write(LPosition, TDemoProfiles.Doom(MAXPLAYERS), LHeader);
  demo_p := PByteArray(LPosition);
end;

//
// G_PlayDemo
//
var
  defdemoname: string;
  externaldemo: boolean = false;

//==============================================================================
//
// G_DoPlayExternalDemo
//
//==============================================================================
class function TGameRoutines.G_DoPlayExternalDemo(const AName: string): boolean;
var
  LDmname: string;
begin
  LDmname := AName;
  if not fexists(LDmname) then
    if M_CheckParmCDROM then
      LDmname := CD_WORKDIR + LDmname;
  if fexists(LDmname) then
  begin
    externaldemo := true;
    defdemoname := LDmname;
    TGameSession.GameAction := ga_playdemo;
    printf('Playing demo %s'#13#10, [defdemoname]);
    result := true;
    exit;
  end;
  result := false;
end;

//==============================================================================
//
// G_DeferedPlayDemo
//
//==============================================================================
class function TGameRoutines.G_DeferedPlayDemo(const AName: string): boolean;
var
  LDmname: string;
  LDmname2: string;
  LDefdemoname8: char8_t;
  LIndex: integer;
  LPdot: integer;
begin
  LDmname := AName;
  for LIndex := 0 to 9 do
    if itoa(LIndex) = AName then
    begin
      sprintf(LDmname, 'demo%d', [LIndex]);
      break;
    end;

  LPdot := CharPos('.', LDmname);
  if ((Length(LDmname) <= 8) and (LPdot = 0)) or ((LPdot < 9) and (LPdot <> 0)) then
  begin
    TWadRoutines.ExtractFileBase8(LDmname, LDefdemoname8);
    defdemoname := TWadRoutines.char8tostring(LDefdemoname8);
    if TWadRoutines.W_CheckNumForName(defdemoname) >= 0 then
    begin
      externaldemo := false;
      TGameSession.GameAction := ga_playdemo;
      printf('Playing demo %s'#13#10, [defdemoname]);
      result := true;
      exit;
    end;
  end;

  // JVAL
  // Playdemo command also looks for a filename in current or CD_WORK directory
  LDmname2 := LDmname;
  if LPdot = 0 then
    LDmname := LDmname + '.lmp';
  if TGameRoutines.G_DoPlayExternalDemo(LDmname) then
  begin
    result := true;
    exit;
  end;

  if LPdot = 0 then
  begin
    LDmname := LDmname2 + '.dem';
    if TGameRoutines.G_DoPlayExternalDemo(LDmname) then
    begin
      result := true;
      exit;
    end;
  end;

  I_Warning('G_DeferedPlayDemo(): Can not find demo %s.'#13#10, [defdemoname]);
  result := false;
end;

//==============================================================================
//
// G_CmdPlayDemo
//
//==============================================================================
class procedure TGameRoutines.G_CmdPlayDemo(const AName: string);
begin
  if G_DeferedPlayDemo(AName) then
    C_ExecuteCmd('closeconsole', '1');
end;

var
  demotickstart: pointer = nil;

//==============================================================================
//
// G_DoPlayDemo
//
//==============================================================================
class procedure TGameRoutines.G_DoPlayDemo;
var
  LSkill: skill_t;
  LIndex, LEpisode, LMap: integer;
  LLump: integer;
  LLen: integer;
  LOldspawnrandommonsters: boolean;
  LOlddogs, LOlddog_jumping: integer;
  LProfile: TDemoHeaderProfile;
  LPosition: System.PByte;
  LHeader: TDemoHeader;
begin
  TGameSession.GameAction := ga_nothing;
  if externaldemo then
    LLen := G_Files.ReadFile(defdemoname, pointer(demobuffer))
  else
  begin
    LLump := TWadRoutines.W_GetNumForName(defdemoname);
    demobuffer := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    LLen := TWadRoutines.W_LumpLength(LLump);
  end;

  demo_p := demobuffer;
  demoend := @demo_p[LLen];

  if oldsharewareversion then
  begin
    I_Warning('G_DoPlayDemo(): Demo is from an unsupported game version = 0.99'#13#10);
    exit;
  end;

  LProfile := TDemoProfiles.Doom(MAXPLAYERS);
  LPosition := System.PByte(demo_p);
  if TDemoHeaderCodec.ReadVersion(LPosition, LProfile.Magic, demoversion) then
    demo_p := PByteArray(LPosition)
  else
  begin
    olddemo := (demoversion <= 110) and (demoversion >= 109);
    if olddemo then
    begin
      if allowvanillademos and not vanilla_demo_off then
        I_Warning('G_DoPlayDemo(): Playing demo from partial compatible version = %d.%d'#13#10,
          [demo_p[0] div 100, demo_p[0] mod 100])
      else
      begin
        if vanilla_demo_off then
          printf('  vanilla demo playback has been disabled'#13#10);
        exit;
      end;
    end
    else if demo_p[0] <> VERSION then
    begin
      I_Warning('G_DoPlayDemo(): Demo is from an unsupported game version = %d.%d'#13#10,
        [demo_p[0] div 100, demo_p[0] mod 100]);
      TGameSession.GameAction := ga_nothing;
      exit;
    end;
  end;

  LPosition := System.PByte(demo_p);
  TDemoHeaderCodec.Read(LPosition, LProfile, olddemo, LHeader);
  demo_p := PByteArray(LPosition);

  LSkill := skill_t(LHeader.Skill);
  LEpisode := LHeader.Episode;
  LMap := LHeader.Map;
  TGameSession.DeathMatch := LHeader.Deathmatch;
  TGameSession.RespawnParm := LHeader.Respawn;
  TGameSession.FastParm := LHeader.Fast;
  TGameSession.NoMonsters := LHeader.NoMonsters;

  TGameSession.OldCompatibilityMode := TGameSession.CompatibilityMode;
  if olddemo then
    TGameSession.CompatibilityMode := true // force old compatibility mode
  else
    TGameSession.CompatibilityMode := LHeader.Compatibility;

  TEngineRandomRoutines.M_SetSystemRandomSeed(0);
  LOldspawnrandommonsters := spawnrandommonsters;
  spawnrandommonsters := LHeader.SpawnRandomMonsters;
  if LHeader.HasSeed then
    TEngineRandomRoutines.M_SetSystemRandomSeed(LHeader.Seed);

  // JVAL: Version 205 - Dogs
  LOlddogs := dogs;
  LOlddog_jumping := dog_jumping;
  dogs := LHeader.Dogs;
  dog_jumping := LHeader.DogJumping;

  TGameSession.ConsolePlayer := LHeader.ConsolePlayer;

  for LIndex := 0 to MAXPLAYERS - 1 do
    TGameSession.PlayerInGame[LIndex] := LHeader.PlayersInGame[LIndex];

  if TGameSession.PlayerInGame[1] then
  begin
    TGameSession.NetGame := true;
    TGameSession.NetDemo := true;
  end;

  TGameSession.PreparingDemoPlayback := true;
  // don't spend a lot of time in loadlevel if not singledemo
  TGameSession.Precache := TGameSession.SingleDemo; // JVAL original code: precache := false
  TGameRoutines.G_InitNew(LSkill, LEpisode, LMap);
  TGameSession.PreparingDemoPlayback := false;
  spawnrandommonsters := LOldspawnrandommonsters;  // Back to default
  dogs := LOlddogs;
  dog_jumping := LOlddog_jumping;
  TGameSession.Precache := true;
  TGameSession.DemoStartTic := TGameSession.GameTic; // [crispy] fix revenant internal demo bug
  TGameSession.UserGame := false;
  TGameSession.DemoPlayback := true;
  demotickstart := demo_p;
  Info_Init(true); // JVAL: Start thinkers

  compatibility_done := false;
end;

//==============================================================================
// G_DemoProgress
//
// 19/9/2009 JVAL: For drawing demo progress
//
//==============================================================================
class function TGameRoutines.G_DemoProgress: fixed_t;
begin
  result := round((NativeInt(demo_p) - NativeInt(demotickstart)) / (NativeInt(demoend) - NativeInt(demotickstart)) * FRACUNIT);
  if result > FRACUNIT then
    result := FRACUNIT
  else if result < 0 then
    result := 0;
end;

//==============================================================================
//
// G_TimeDemo
//
//==============================================================================
class procedure TGameRoutines.G_TimeDemo(const AName: string);
begin
  TGameSession.TimingDemo := true;
  singletics := true;

  defdemoname := AName;
  TGameSession.GameAction := ga_playdemo;
end;

(*
===================
=
= G_CheckDemoStatus
=
= Called after a death or level completion to allow demos to be cleaned up
= Returns true if a new demo loop action will take place
===================
*)

//==============================================================================
//
// G_CheckDemoStatus
//
//==============================================================================
class function TGameRoutines.G_CheckDemoStatus: boolean;
var
  LRealtics: integer;
begin
  if TGameSession.TimingDemo then
  begin
    LRealtics := I_GetTime - starttime;
    // The result goes to the log and the program ends like after a single demo: with I_Error it was a
    // message box that waited for a click while the worker threads kept running (#147)
    if LRealtics > 0 then
      printf('G_CheckDemoStatus(): timed %d gametics in %d realtics'#13#10'(%3.2ffps)'#13#10,
        [TGameSession.GameTic, LRealtics, TGameSession.GameTic / LRealtics * TICRATE])
    else
      printf('G_CheckDemoStatus(): timed %d gametics in %d realtics'#13#10,
        [TGameSession.GameTic, LRealtics]);
    TGameSession.TimingDemo := false;
    TGameSession.SingleDemo := true;
  end;

  if TGameSession.DemoPlayback then
  begin
    if TGameSession.SingleDemo then
      I_Quit;

    Z_Free(demoBuffer);
    TGameRoutines.G_FinishedDemoPlayback;
    TGameSession.ResetForNewGame;
    TMainRoutines.D_AdvanceDemo;
    result := true;
    exit;
  end;

  if TGameSession.DemoRecording then
  begin
    demo_p[0] := DEMOMARKER;
    demo_p := @demo_p[1];

    TGameRoutines.G_Files.WriteFile(demoname, demobuffer, TDelphiRoutines.pDiff(demo_p, demobuffer, SizeOf(byte)));
    Z_Free(demobuffer);
    TGameSession.DemoRecording := false;
    I_Error('G_CheckDemoStatus(): Demo %s recorded', [demoname]);
  end;

  result := false;
end;

//==============================================================================
//
// G_IsOldDemoPlaying
//
//==============================================================================
class function TGameRoutines.G_IsOldDemoPlaying: boolean;
begin
  result := (TGameSession.PreparingDemoPlayback or TGameSession.DemoPlayback) and olddemo;
end;

//==============================================================================
//
// G_NeedsCompatibilityMode
//
//==============================================================================
class function TGameRoutines.G_NeedsCompatibilityMode: boolean;
begin
  result := TGameSession.CompatibilityMode or ((TGameSession.PreparingDemoPlayback or TGameSession.DemoPlayback) and olddemo) or TGameSession.ForceCompatibilityMode;
end;

//==============================================================================
//
// G_PlayingEngineVersion
//
//==============================================================================
class function TGameRoutines.G_PlayingEngineVersion: integer;
begin
  if TGameSession.DemoPlayback or TGameSession.PreparingDemoPlayback then
    result := demoversion
  else
    result := VERSION;
end;

//==============================================================================
//
// G_Quit
//
//==============================================================================
class procedure TGameRoutines.G_Quit;
begin
  if displayendscreen then
  begin
    TGameSession.GameState := GS_ENDOOM;
    TSoundRoutines.S_PauseSound; // Stop music in ENDOOM screen
    printf('E_Init: Initializing ENDOOM screen.'#13#10);
    TGameRoutines.G_EndoomScreen.Initialize;
  end
  else
    I_Quit;
end;

//==============================================================================
//
// G_LookupMapinfo
//
//==============================================================================
class function TGameRoutines.G_LookupMapinfo(const AEpisode, AMap: integer): Pmapentry_t;
var
  LLumpname: string;
  LIndex: integer;
begin
  if gamemode = commercial then
    LLumpname := TMapName.NumberedName(AMap)
  else
    LLumpname := TMapName.EpisodeName(AEpisode, AMap);

  for LIndex := 0 to u_mapinfo.mapcount - 1 do
    if LLumpname = u_mapinfo.maps[LIndex].mapname then
    begin
      result := @u_mapinfo.maps[LIndex];
      exit;
    end;

  for LIndex := 0 to default_mapinfo.mapcount - 1 do
    if LLumpname = default_mapinfo.maps[LIndex].mapname then
    begin
      result := @default_mapinfo.maps[LIndex];
      exit;
    end;

  result := nil;
end;

//==============================================================================
//
// G_ValidateMapName
//
//==============================================================================
class function TGameRoutines.G_ValidateMapName(const AMapName: string; const AEpisode, AMapNumber: PInteger): boolean;
var
  LEpi, LMapnum: integer;
begin
  result := TMapName.TryParse(AMapName, TMapName.DoomRules, LEpi, LMapnum);
  if result then
  begin
    if Assigned(AEpisode) then
      AEpisode^ := LEpi;
    if Assigned(AMapNumber) then
      AMapNumber^ := LMapnum;
  end;
end;

//==============================================================================
//
// TGameSession.ResetForNewGame
//
//==============================================================================
class procedure TGameSession.ResetForNewGame;
var
  LIndex: integer;
begin
  NetDemo := false;
  NetGame := false;
  DeathMatch := 0;
  for LIndex := 1 to MAXPLAYERS - 1 do
    TGameSession.PlayerInGame[LIndex] := false;
  RespawnParm := false;
  FastParm := false;
  NoMonsters := false;
  ConsolePlayer := 0;
end;

initialization

  TGameSession.OldGameState := -1;
  forwardmove[0] := $19;
  forwardmove[1] := $32;
  sidemove[0] := $18;
  sidemove[1] := $28;
  angleturn[0] := 640;
  angleturn[1] := 1280;
  angleturn[2] := 320;

  mousebuttons := PBooleanArray(@mousearray[0]);
  joybuttons := PBooleanArray(@joyarray[0]);

  TDelphiRoutines.ZeroMemory(@pars, SizeOf(pars));

  pars[1, 1] := 30;
  pars[1, 2] := 75;
  pars[1, 3] := 120;
  pars[1, 4] := 90;
  pars[1, 5] := 165;
  pars[1, 6] := 180;
  pars[1, 7] := 180;
  pars[1, 8] := 30;
  pars[1, 9] := 165;

  pars[2, 1] := 90;
  pars[2, 2] := 90;
  pars[2, 3] := 90;
  pars[2, 4] := 120;
  pars[2, 5] := 90;
  pars[2, 6] := 360;
  pars[2, 7] := 240;
  pars[2, 8] := 30;
  pars[2, 9] := 170;

  pars[3, 1] := 90;
  pars[3, 2] := 45;
  pars[3, 3] := 90;
  pars[3, 4] := 150;
  pars[3, 5] := 90;
  pars[3, 6] := 90;
  pars[3, 7] := 165;
  pars[3, 8] := 30;
  pars[3, 9] := 135;

  TDelphiRoutines.ZeroMemory(@cpars, SizeOf(cpars));

  cpars[0] := 30;
  cpars[1] := 90;
  cpars[2] := 120;
  cpars[3] := 120;
  cpars[4] := 90;
  cpars[5] := 150;
  cpars[6] := 120;
  cpars[7] := 120;
  cpars[8] := 270;
  cpars[9] := 90;
  cpars[10] := 210;
  cpars[11] := 150;
  cpars[12] := 150;
  cpars[13] := 150;
  cpars[14] := 210;
  cpars[15] := 150;
  cpars[16] := 420;
  cpars[17] := 150;
  cpars[18] := 210;
  cpars[19] := 150;
  cpars[20] := 240;
  cpars[21] := 150;
  cpars[22] := 180;
  cpars[23] := 150;
  cpars[24] := 150;
  cpars[25] := 300;
  cpars[26] := 330;
  cpars[27] := 420;
  cpars[28] := 300;
  cpars[29] := 180;
  cpars[30] := 120;
  cpars[31] := 30;

  TGameSession.Precache := true;

  KEY_WEAPONS[0] := @key_weapon0;
  KEY_WEAPONS[1] := @key_weapon1;
  KEY_WEAPONS[2] := @key_weapon2;
  KEY_WEAPONS[3] := @key_weapon3;
  KEY_WEAPONS[4] := @key_weapon4;
  KEY_WEAPONS[5] := @key_weapon5;
  KEY_WEAPONS[6] := @key_weapon6;
  KEY_WEAPONS[7] := @key_weapon7;

end.

