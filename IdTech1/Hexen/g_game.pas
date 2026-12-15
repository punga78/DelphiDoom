//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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

unit g_game;

{$I Doom32.inc}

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
  d_player,
  d_ticcmd;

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
procedure G_DeferedInitNew(ASkill: skill_t; AMap: integer);

//==============================================================================
//
// G_CmdNewGame
//
//==============================================================================
procedure G_CmdNewGame(const AParm1, AParm2: string);

{ Can be called by the startup code or TMenuRoutines.M_Responder, }
{ calls P_SetupLevel or W_EnterWorld. }

//==============================================================================
//
// G_LoadGame
//
//==============================================================================
procedure G_LoadGame(ASlot: integer);

//==============================================================================
//
// G_DoLoadGame
//
//==============================================================================
procedure G_DoLoadGame;

{ Called by TMenuRoutines.M_Responder. }

//==============================================================================
//
// G_CmdSaveGame
//
//==============================================================================
procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string);

//==============================================================================
//
// G_Ticker
//
//==============================================================================
procedure G_Ticker;

//==============================================================================
//
// G_ScreenShot
//
//==============================================================================
procedure G_ScreenShot;

const
  NUMKEYS = 256;

type
  /// <summary>
  ///   The state of the game in progress that outlives a level (issue #245). Plain class vars with
  ///   a fixed address, like the globals they replace: no property (the address is taken), no
  ///   method (it would be a call at every read); the class lives here, in the unit that writes
  ///   the most, because a variable of another unit costs a load more (see PIANO_TUTTO_A_CLASSI 11.16)
  /// </summary>
  TGameSession = class sealed
  public
    class var
      sendpause: boolean;        // send a pause event next tic
      KEY_WEAPONS: array[0..Ord(NUMWEAPONS) - 1] of PInteger;
      PlayerClass: array[0..MAXPLAYERS - 1] of pclass_t;
      displayplayer: integer; // view being displayed
      viewactive: boolean;
      statcopy: pointer;  // for statistics driver
      LeaveMap: integer;
      LeavePosition: integer;
      starttime: integer;        // for comparative timing purposes
      gamekeydown: array[0..NUMKEYS - 1] of boolean;
      mousebuttons: PBooleanArray;
      joybuttons: PBooleanArray;
  public
    /// <summary>The game was started by the player (ok to save / end game); false while a demo plays</summary>
    class var UserGame: boolean;
    /// <summary>Monsters respawn (nightmare skill or -respawn)</summary>
    class var RespawnMonsters: boolean;
    /// <summary>A demo is being recorded</summary>
    class var DemoRecording: boolean;
    /// <summary>Quit after playing a demo from the command line</summary>
    class var SingleDemo: boolean;
    /// <summary>If true, load all the graphics at the start of a level</summary>
    class var Precache: boolean;
    /// <summary>Parameters for the world map and the intermission</summary>
    class var WmInfo: wbstartstruct_t;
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
// Fly move
  key_flyup: integer;
  key_flydown: integer;
  key_flycenter: integer;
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

  key_invleft,
  key_invright,
  key_useartifact: integer;

// JVAL 20191207 Key bindings for weapon change
  key_weapon0: integer = Ord('1');
  key_weapon1: integer = Ord('2');
  key_weapon2: integer = Ord('3');
  key_weapon3: integer = Ord('4');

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

//==============================================================================
//
// G_Completed
//
//==============================================================================
procedure G_Completed(AMap, APosition: integer);

var
  forwardmove: array[0..Ord(NUMCLASSES) - 1, 0..1] of integer = (
    ($1D, $3C),
    ($19, $32),
    ($16, $2E),
    ($18, $31)
  );

  sidemove: array[0..Ord(NUMCLASSES) - 1, 0..1] of integer = (
    ($1B, $3B),
    ($18, $28),
    ($15, $25),
    ($17, $27)
  );

  angleturn: array[0..2] of integer = (640, 1280, 320);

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
function G_PlayingEngineVersion: byte;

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

const
  SAVEGAMESIZE = $80000; // Originally $2C000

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
// G_ConfigureLevel
//
// The loading of the levels, given by the composition root: G_DoLoadLevel calls it.
// Without it the game stops with I_Error.
//
//==============================================================================
procedure G_ConfigureLevel(const ALoader: ILevelLoader);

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
    /// <summary>The input poller given by the composition root; I_Error when it is missing</summary>
    class function G_InputPoller: IInputPoller; static;
    /// <summary>Clears the hub state before a new game</summary>
    class procedure G_StartNewInit; static;
    /// <summary>Starts a new game on the first map with the given skill</summary>
    class procedure G_StartNewGame(ASkill: skill_t); static;
    /// <summary>Starts the new game requested for the next tic</summary>
    class procedure G_DoNewGame; static;
    /// <summary>Starts the new game requested with its map</summary>
    class procedure G_DoInitNew; static;
    /// <summary>The fastest forward move of the player in one tic</summary>
    class function MAXPLMOVE(APclass: integer): fixed_t; static;
    /// <summary>The level loader given by the composition root; I_Error when it is missing</summary>
    class function G_LevelLoader: ILevelLoader; static;
    /// <summary>Loads the level in progress and starts it</summary>
    class procedure G_DoLoadLevel; static;
    /// <summary>Takes from a player what does not survive the change of map in a hub</summary>
    class procedure G_PlayerExitMap(APlayerNumber: integer); static;
    /// <summary>Brings a dead player back: reloads the level or spawns him again in a net game</summary>
    class procedure G_DoReborn(APlayerNum: integer); static;
    /// <summary>Moves the game to the map of a teleport</summary>
    class procedure G_DoTeleportNewMap; static;
    /// <summary>Ends the level and starts the intermission or what follows it</summary>
    class procedure G_DoCompleted; static;
    /// <summary>Loads the level that follows the intermission</summary>
    class procedure G_DoWorldDone; static;
    /// <summary>Reborn in a single player game: loads the reborn slot</summary>
    class procedure G_DoSingleReborn; static;
    /// <summary>Saves the game requested for the next tic</summary>
    class procedure G_DoSaveGame; static;
  public
    // no caller, as the historic routine: public because a private one gives the hint H2219
    /// <summary>Takes from a player what does not survive the end of a level</summary>
    class procedure G_PlayerFinishLevel(APlayer: Pplayer_t); static;
    /// <summary>Spawns a player at a random deathmatch start</summary>
    class procedure G_DeathMatchSpawnPlayer(APlayerNum: integer); static;
    /// <summary>Initialises a new game with the given skill and map and loads the level</summary>
    class procedure G_InitNew(ASkill: skill_t; AEpisode: integer; AMap: integer); static;
    /// <summary>Requests a new game for the next tic</summary>
    class procedure G_DeferedInitNew(ASkill: skill_t; AMap: integer); static;
    /// <summary>Requests a new game for the next tic, with a map number that is not translated</summary>
    class procedure G_DeferedInitNewUntranslated(ASkill: skill_t; AMap: integer); static;
    /// <summary>Console command that starts a new game</summary>
    class procedure G_CmdNewGame(const AParm1, AParm2: string); static;
    /// <summary>Requests the load of a saved game for the next tic</summary>
    class procedure G_LoadGame(ASlot: integer); static;
    /// <summary>Loads the saved game requested</summary>
    class procedure G_DoLoadGame; static;
    /// <summary>Requests a save of the game for the next tic</summary>
    class procedure G_SaveGame(ASlot: integer; const ADescription: string); static;
    /// <summary>Saves the game at once</summary>
    class procedure G_SaveGameNow(ASlot: integer; const ADescription: string); static;
    /// <summary>Console command that saves the game</summary>
    class procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string); static;
    /// <summary>One tic of the game: pending actions, commands of the players and tickers</summary>
    class procedure G_Ticker; static;
    /// <summary>Handles an input event, true when the event is consumed</summary>
    class function G_Responder(AEvent: Pevent_t): boolean; static;
    /// <summary>Requests a screenshot</summary>
    class procedure G_ScreenShot; static;
    /// <summary>Assigns the keys of one of the predefined keyboard layouts</summary>
    class procedure G_SetKeyboardMode(const AMode: integer); static;
    /// <summary>Resets a player that is reborn, keeping frags and counts</summary>
    class procedure G_PlayerReborn(APlayer: integer); static;
    /// <summary>Builds the command of the tic from keyboard, mouse and joystick</summary>
    class procedure G_BuildTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>Requests the end of the map towards the given map and position</summary>
    class procedure G_Completed(AMap, APosition: integer); static;
    /// <summary>True when the level must run in compatibility mode</summary>
    class function G_NeedsCompatibilityMode: boolean; static;
    /// <summary>The engine version whose behaviour is being played</summary>
    class function G_PlayingEngineVersion: byte; static;
    /// <summary>Gives the input poller (composition root)</summary>
    class procedure G_ConfigureInput(const APoller: IInputPoller); static;
    /// <summary>Gives the network (composition root)</summary>
    class procedure G_ConfigureNetGame(const ANetGame: IEngineNetGame); static;
    /// <summary>Gives the screenshots (composition root)</summary>
    class procedure G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot); static;
    /// <summary>Gives the loading of the levels (composition root)</summary>
    class procedure G_ConfigureLevel(const ALoader: ILevelLoader); static;
  end;

implementation

uses
  DelphiDoom.Thinkers.PlayerRespawn.Intf,
  DelphiDoom.Thinkers.PlayerRespawn,
  DelphiDoom.Thinkers.SpawnSpot,
  DelphiDoom.Thinkers.CoopReborn,
  DelphiDoom.Engine.World.PlayerRespawnHost,
  DelphiDoom.Hexen.PlayerReborn,
  DelphiDoom.Engine.World.CoopRebornHost,
  DelphiDoom.MapInfo.NewGameLimits,
  DelphiDoom.MapInfo.SkillSpeed,
  DelphiDoom.Input.EventScaling,
  DelphiDoom.Input.KeyboardLayout,
  c_cmds,
  z_zone,
  doomdata,
  am_map,
  d_net,
  d_net_h,
  d_main,
  f_finale,
  info_h,
  info,
  i_system,
  m_misc,
  m_menu,
  m_rnd,
  g_demo,
  a_action,
  p_mapinfo,
  p_setup,
  p_tick,
  p_local,
  p_mobj_h,
  p_mobj,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_map,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  p_acs,
  p_levelinfo,
  ps_main,
  in_stuff,
  hu_stuff,
  sb_bar,
  w_wad,
  s_sound,
// Data.
  xn_strings,
  sounddata,
// SKY handling - still the wrong place.
  r_data,
  r_sky,
  r_defs,
  r_main,
  r_draw,
  r_intrpl,
  s_sndseq,
  sv_save,
  udmf_telept,
  tables;

var
  // given by the composition root
  g_netgame_ref: IEngineNetGame = nil;
  g_screenshot_ref: IEngineScreenshot = nil;

procedure G_DeathMatchSpawnPlayer(APlayerNum: integer);
begin
  TGameRoutines.G_DeathMatchSpawnPlayer(APlayerNum);
end;

procedure G_InitNew(ASkill: skill_t; AEpisode: integer; AMap: integer);
begin
  TGameRoutines.G_InitNew(ASkill, AEpisode, AMap);
end;

procedure G_DeferedInitNew(ASkill: skill_t; AMap: integer);
begin
  TGameRoutines.G_DeferedInitNew(ASkill, AMap);
end;

procedure G_CmdNewGame(const AParm1, AParm2: string);
begin
  TGameRoutines.G_CmdNewGame(AParm1, AParm2);
end;

procedure G_LoadGame(ASlot: integer);
begin
  TGameRoutines.G_LoadGame(ASlot);
end;

procedure G_DoLoadGame;
begin
  TGameRoutines.G_DoLoadGame;
end;

procedure G_CmdSaveGame(const ASlotName: string; const ADescription: string);
begin
  TGameRoutines.G_CmdSaveGame(ASlotName, ADescription);
end;

procedure G_Ticker;
begin
  TGameRoutines.G_Ticker;
end;

procedure G_ScreenShot;
begin
  TGameRoutines.G_ScreenShot;
end;

procedure G_Completed(AMap, APosition: integer);
begin
  TGameRoutines.G_Completed(AMap, APosition);
end;

function G_NeedsCompatibilityMode: boolean;
begin
  Result := TGameRoutines.G_NeedsCompatibilityMode;
end;

function G_PlayingEngineVersion: byte;
begin
  Result := TGameRoutines.G_PlayingEngineVersion;
end;

procedure G_ConfigureInput(const APoller: IInputPoller);
begin
  TGameRoutines.G_ConfigureInput(APoller);
end;

procedure G_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  TGameRoutines.G_ConfigureNetGame(ANetGame);
end;

procedure G_ConfigureScreenshot(const AScreenshot: IEngineScreenshot);
begin
  TGameRoutines.G_ConfigureScreenshot(AScreenshot);
end;

procedure G_ConfigureLevel(const ALoader: ILevelLoader);
begin
  TGameRoutines.G_ConfigureLevel(ALoader);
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

//
// G_StartNewInit
//

type
  /// <summary>Global state of the unit (issue #266, wave 9)</summary>
  TGameSessionData = class sealed
  public
    class var
      RebornPosition: integer;
      TempSkill: skill_t;
      TempEpisode: integer;
      TempMap: integer;
      sendsave: boolean;         // send a save event next tic
      sendcmdsave: boolean;      // send a save event next tic (console)
      levelstarttic: integer;    // gametic at level start
      turnheld: integer;
      lookheld: integer;  // JVAL Look UP and DOWN
      lookheld2: integer; // JVAL Look RIGHT and LEFT
      mousearray: array[0..2] of boolean;
      // mouse values are used once
      mousex: integer;
      mousey: integer;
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
      inventoryTics: integer;
      GameLoadSlot: integer;
  end;

//==============================================================================
//
// G_StartNewInit
//
//==============================================================================
class procedure TGameRoutines.G_StartNewInit;
begin
  THexenSaveRoutines.SV_InitBaseSlot;
  THexenSaveRoutines.SV_ClearRebornSlot;
  TAcsScriptRoutines.P_ACSInitNewGame;
  // Default the player start spot group to 0
  TGameSessionData.RebornPosition := 0;
end;

//
// G_StartNewGame
//

//==============================================================================
//
// G_StartNewGame
//
//==============================================================================
class procedure TGameRoutines.G_StartNewGame(ASkill: skill_t);
var
  LRealMap: integer;
begin
  G_StartNewInit;
  LRealMap := P_TranslateMap(1);
  if LRealMap = -1 then
    LRealMap := 1;
  TGameRoutines.G_InitNew(TGameSessionData.TempSkill, 1, LRealMap);
end;

//==============================================================================
//
// G_DoNewGame
//
//==============================================================================
class procedure TGameRoutines.G_DoNewGame;
begin
  G_FinishedDemoPlayback; // JVAL: remove???
  G_StartNewGame(TGameSessionData.TempSkill);
  TGameSession.GameAction := ga_nothing;
end;

//==============================================================================
//
// G_DoInitNew
//
//==============================================================================
class procedure TGameRoutines.G_DoInitNew;
begin
  THexenSaveRoutines.SV_InitBaseSlot;
  THexenSaveRoutines.SV_ClearRebornSlot;
  TGameRoutines.G_InitNew(TGameSessionData.TempSkill, TGameSessionData.TempEpisode, TGameSessionData.TempMap);
  TGameSession.GameAction := ga_nothing;
end;

//==============================================================================
//
// MAXPLMOVE
//
//==============================================================================
class function TGameRoutines.MAXPLMOVE(APclass: integer): fixed_t;
begin
  result := forwardmove[APclass, 1];
end;

var
  savedescription: string;

var
  usearti: boolean = true;

const
  SLOWTURNTICS = 6;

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
  LFlyheight: integer;
  LBase: Pticcmd_t;
  LImousex: integer;
  LImousey: integer;
  LPclass: integer;
  LCmd_jump, LCmd_crouch: byte;
begin
  LPclass := Ord(TGameSession.Players[TGameSession.ConsolePlayer]._class);

  LBase := TSystemRoutines.I_BaseTiccmd;    // empty, or external driver

  TDelphiRoutines.memcpy(ACommand, LBase, SizeOf(ACommand^));

  ACommand.consistency := TGameRoutines.G_NetGame.ExpectedConsistency;

  LStrafe := TGameSession.gamekeydown[key_strafe] or
            (usemouse and TGameSession.mousebuttons[mousebstrafe]) or
            (usejoystick and TGameSession.joybuttons[joybstrafe]);
  LSpeed := TDelphiRoutines.intval(TGameSession.gamekeydown[key_speed] or TGameSession.joybuttons[joybspeed]);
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
  LFlyheight := 0;

  // use two stage accelerative turning
  // on the keyboard and joystick
  if (TGameSessionData.joyxmove <> 0) or
     (TGameSession.gamekeydown[key_right]) or
     (TGameSession.gamekeydown[key_left]) then
    TGameSessionData.turnheld := TGameSessionData.turnheld + TNetLoopState.ticdup
  else
    TGameSessionData.turnheld := 0;

  if TGameSessionData.turnheld < SLOWTURNTICS then
    LTurnSpeed := 2             // slow turn
  else
    LTurnSpeed := LSpeed;

  if TGameSession.gamekeydown[key_lookdown] or TGameSession.gamekeydown[key_lookup] then
    TGameSessionData.lookheld := TGameSessionData.lookheld + TNetLoopState.ticdup
  else
    TGameSessionData.lookheld := 0;

  if TGameSessionData.lookheld < SLOWTURNTICS then
    LLookSpeed := 1
  else
    LLookSpeed := 2;

  if TGameSession.gamekeydown[key_lookleft] or TGameSession.gamekeydown[key_lookright] or
    (usejoystick and (TGameSession.joybuttons[joyblleft] or TGameSession.joybuttons[joyblright])) then
    TGameSessionData.lookheld2 := TGameSessionData.lookheld2 + TNetLoopState.ticdup
  else
    TGameSessionData.lookheld2 := 0;

  if TGameSessionData.lookheld2 < SLOWTURNTICS then
    LLspeed2 := 1
  else
    LLspeed2 := 2;

  // let movement keys cancel each other out
  if LStrafe then
  begin
    if TGameSession.gamekeydown[key_right] then
      LSide := LSide + sidemove[LPclass, LSpeed];
    if TGameSession.gamekeydown[key_left] then
      LSide := LSide - sidemove[LPclass, LSpeed];
    if TGameSessionData.joyxmove > 0 then
      LSide := LSide + sidemove[LPclass, LSpeed];
    if TGameSessionData.joyxmove < 0 then
      LSide := LSide - sidemove[LPclass, LSpeed];
  end
  else
  begin
    if TGameSession.gamekeydown[key_right] then
      ACommand.angleturn := ACommand.angleturn - angleturn[LTurnSpeed];
    if TGameSession.gamekeydown[key_left] then
      ACommand.angleturn := ACommand.angleturn + angleturn[LTurnSpeed];
    if TGameSessionData.joyxmove > 0 then
      ACommand.angleturn := ACommand.angleturn - angleturn[LTurnSpeed];
    if TGameSessionData.joyxmove < 0 then
      ACommand.angleturn := ACommand.angleturn + angleturn[LTurnSpeed];
  end;

  if TGameSession.gamekeydown[key_up] then
    L_forward := L_forward + forwardmove[LPclass, LSpeed];

  if TGameSession.gamekeydown[key_down] then
    L_forward := L_forward - forwardmove[LPclass, LSpeed];

  // JVAL Look up/down/center keys
  if zaxisshift then
  begin
    if TGameSession.gamekeydown[key_lookup] then
      LLook := LLookSpeed;

    if TGameSession.gamekeydown[key_lookdown] then
      LLook := -LLookSpeed;

    if TGameSession.gamekeydown[key_lookcenter] then
      LLook := TOCENTER;

    LLook16 := 256 * LLook; // JVAL Smooth Look Up/Down
  end;

  // JVAL Look right/left/forward keys
  if TGameSession.gamekeydown[key_lookleft] or (usejoystick and TGameSession.joybuttons[joyblleft]) then
    LLook2 := LLspeed2;

  if TGameSession.gamekeydown[key_lookright] or (usejoystick and TGameSession.joybuttons[joyblright]) then
    LLook2 := -LLspeed2;

  if TGameSession.gamekeydown[key_lookforward] then
    LLook2 := TOFORWARD;

  if TGameSessionData.joyymove < 0 then
    L_forward := L_forward + forwardmove[LPclass, LSpeed];

  if TGameSessionData.joyymove > 0 then
    L_forward := L_forward - forwardmove[LPclass, LSpeed];

  if TGameSession.gamekeydown[key_straferight] then
    LSide := LSide + sidemove[LPclass, LSpeed];

  if TGameSession.gamekeydown[key_strafeleft] then
    LSide := LSide - sidemove[LPclass, LSpeed];

  // buttons
  ACommand.chatchar := Ord(THudRoutines.HU_dequeueChatChar);

  if TGameSession.gamekeydown[key_fire] or
     (usemouse and TGameSession.mousebuttons[mousebfire]) or
     (usejoystick and TGameSession.joybuttons[joybfire]) then
    ACommand.buttons := ACommand.buttons or BT_ATTACK;

  if G_PlayingEngineVersion >= VERSION207 then
    if TGameSession.Players[TGameSession.ConsolePlayer].nextfire > TTickState.LevelTime then
      ACommand.buttons := ACommand.buttons and not BT_ATTACK;

  if TGameSession.gamekeydown[key_use] or (usejoystick and TGameSession.joybuttons[joybuse]) then
  begin
    ACommand.buttons := ACommand.buttons or BT_USE;
  // clear double clicks if hit use button
    TGameSessionData.dclicks := 0;
  end;

  // chainsaw overrides
  for LIndex := 0 to Ord(NUMWEAPONS) - 1 do
    if TGameSession.gamekeydown[TGameSession.KEY_WEAPONS[LIndex]^] then
    begin
      ACommand.buttons := ACommand.buttons or BT_CHANGE;
      ACommand.buttons := ACommand.buttons or TDelphiRoutines._SHL(LIndex, BT_WEAPONSHIFT);
      break;
    end;

  // mouse
  if (usemouse and TGameSession.mousebuttons[mousebforward]) then
    L_forward := L_forward + forwardmove[LPclass, LSpeed];

  // forward double click
  if usemouse and (TGameSession.mousebuttons[mousebforward] <> TGameSessionData.dclickstate) and (TGameSessionData.dclicktime > 1) then
  begin
    TGameSessionData.dclickstate := TGameSession.mousebuttons[mousebforward];
    if TGameSessionData.dclickstate then
      inc(TGameSessionData.dclicks);
    if TGameSessionData.dclicks = 2 then
    begin
      ACommand.buttons := ACommand.buttons or BT_USE;
      TGameSessionData.dclicks := 0;
    end
    else
      TGameSessionData.dclicktime := 0;
  end
  else
  begin
    TGameSessionData.dclicktime := TGameSessionData.dclicktime + TNetLoopState.ticdup;
    if TGameSessionData.dclicktime > 20 then
    begin
      TGameSessionData.dclicks := 0;
      TGameSessionData.dclickstate := false;
    end
  end;

  // strafe double click
  LBstrafe := (usemouse and TGameSession.mousebuttons[mousebstrafe]) or
             (usejoystick and TGameSession.joybuttons[joybstrafe]);
  if (LBstrafe <> TGameSessionData.dclickstate2) and (TGameSessionData.dclicktime2 > 1) then
  begin
    TGameSessionData.dclickstate2 := LBstrafe;
    if LBstrafe then
      inc(TGameSessionData.dclicks2);
    if TGameSessionData.dclicks2 = 2 then
    begin
      ACommand.buttons := ACommand.buttons or BT_USE;
      TGameSessionData.dclicks2 := 0;
    end
    else
      TGameSessionData.dclicktime2 := 0;
  end
  else
  begin
    TGameSessionData.dclicktime2 := TGameSessionData.dclicktime2 + TNetLoopState.ticdup;
    if TGameSessionData.dclicktime2 > 20 then
    begin
      TGameSessionData.dclicks2 := 0;
      TGameSessionData.dclickstate2 := false;
    end;
  end;

  // JVAL: invert mouse
  if invertmouseturn then
    LImousex := -TGameSessionData.mousex
  else
    LImousex := TGameSessionData.mousex;

  if LStrafe then
    LSide := LSide - LImousex * 2
  else
    ACommand.angleturn := ACommand.angleturn + LImousex * $8;

  if invertmouselook then
    LImousey := -TGameSessionData.mousey
  else
    LImousey := TGameSessionData.mousey;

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

  // JVAL: For smooth mouse movement
  TGameSessionData.mousex := TGameSessionData.mousex div 4;
  TGameSessionData.mousey := TGameSessionData.mousey div 4;

  if L_forward > TGameRoutines.MAXPLMOVE(LPclass) then
    L_forward := TGameRoutines.MAXPLMOVE(LPclass)
  else if L_forward < -TGameRoutines.MAXPLMOVE(LPclass) then
    L_forward := -TGameRoutines.MAXPLMOVE(LPclass);

  if LSide > TGameRoutines.MAXPLMOVE(LPclass) then
    LSide := TGameRoutines.MAXPLMOVE(LPclass)
  else if LSide < -TGameRoutines.MAXPLMOVE(LPclass) then
    LSide := -TGameRoutines.MAXPLMOVE(LPclass);

  // Adjust for a player with a speed artifact
  if (TGameSession.Players[TGameSession.ConsolePlayer].powers[Ord(pw_speed)] > 0) and
     (TGameSession.Players[TGameSession.ConsolePlayer].morphTics = 0) then
  begin
    L_forward := TDelphiRoutines._SHR1(3 * L_forward);
    LSide := TDelphiRoutines._SHR1(3 * LSide);
  end;

  ACommand.forwardmove := ACommand.forwardmove + L_forward;
  ACommand.sidemove := ACommand.sidemove + LSide;

  if TGameSession.Players[TGameSession.ConsolePlayer].playerstate = PST_LIVE then
  begin
    if zaxisshift then
    begin
      if LLook < 0 then
        LLook := LLook + 16;
      ACommand.lookfly := LLook;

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
    if allowplayerjumps and (TGameSession.gamekeydown[key_jump] or (usejoystick and TGameSession.joybuttons[joybjump])) then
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
      if allowplayercrouch and (TGameSession.gamekeydown[key_crouch] or (usejoystick and TGameSession.joybuttons[joybcrouch])) then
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

  // special buttons
  if TGameSession.sendpause then
  begin
    TGameSession.sendpause := false;
    ACommand.buttons := BT_SPECIAL or BTS_PAUSE;
  end;

  // Fly up/down/drop keys
  if TGameSession.gamekeydown[key_flyup] then
    LFlyheight := 5; // note that the actual flyheight will be twice this

  if TGameSession.gamekeydown[key_flydown] then
    LFlyheight := -5;

  if TGameSession.gamekeydown[key_flycenter] then
    LFlyheight := TOCENTER;

  if LFlyheight < 0 then
    LFlyheight := LFlyheight + 16;

  ACommand.lookfly := ACommand.lookfly or TDelphiRoutines._SHL(LFlyheight, 4);

  // Use artifact key
  ACommand.arti := 0;
  if TGameSession.gamekeydown[key_useartifact] then
  begin
    if TGameSession.gamekeydown[key_speed] and not TMainRoutines.noartiskip then
    begin
      if TGameSession.Players[TGameSession.ConsolePlayer].inventory[inv_ptr]._type <> Ord(arti_none) then
      begin
        TGameSession.gamekeydown[key_useartifact] := false;
        ACommand.arti := $ff; // skip artifact code
      end
    end
    else
    begin
      if TStatusBarRoutines.inventory then
      begin
        TGameSession.Players[TGameSession.ConsolePlayer].readyArtifact :=
          artitype_t(TGameSession.Players[TGameSession.ConsolePlayer].inventory[inv_ptr]._type);
        TStatusBarRoutines.inventory := false;
        ACommand.arti := 0;
        usearti := false;
      end
      else if usearti then
      begin
        ACommand.arti := TGameSession.Players[TGameSession.ConsolePlayer].inventory[inv_ptr]._type;
        usearti := false;
      end;
    end;
  end
  else if TGameSession.gamekeydown[KEY_BACKSPACE] then
  begin
    TGameSession.gamekeydown[KEY_BACKSPACE] := false;   // Use one of each artifact
    ACommand.arti := Ord(NUMARTIFACTS);
  end
  else if TGameSession.gamekeydown[Ord('0')] then
  begin
    TGameSession.gamekeydown[Ord('0')] := false;
    ACommand.arti := Ord(arti_poisonbag);
  end
  else if TGameSession.gamekeydown[Ord('9')] then
  begin
    TGameSession.gamekeydown[Ord('9')] := false;
    ACommand.arti := Ord(arti_blastradius);
  end
  else if TGameSession.gamekeydown[Ord('8')] then
  begin
    TGameSession.gamekeydown[Ord('8')] := false;
    ACommand.arti := Ord(arti_teleport);
  end
  else if TGameSession.gamekeydown[Ord('7')] then
  begin
    TGameSession.gamekeydown[Ord('7')] := false;
    ACommand.arti := Ord(arti_teleportother);
  end
  else if TGameSession.gamekeydown[Ord('6')] then
  begin
    TGameSession.gamekeydown[Ord('6')] := false;
    ACommand.arti := Ord(arti_egg);
  end
  else if TGameSession.gamekeydown[Ord('5')] and (TGameSession.Players[TGameSession.ConsolePlayer].powers[Ord(pw_invulnerability)] = 0) then
  begin
    TGameSession.gamekeydown[Ord('5')] := false;
    ACommand.arti := Ord(arti_invulnerability);
  end;

  if TGameSessionData.sendsave then
  begin
    TGameSessionData.sendsave := false;
    ACommand.buttons := BT_SPECIAL or BTS_SAVEGAME or TDelphiRoutines._SHL(TGameSessionData.savegameslot, BTS_SAVESHIFT);
  end;

  if TGameSessionData.sendcmdsave then
  begin
    TGameSessionData.sendcmdsave := false;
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
  TRendererSky.skyflatnum := R_FlatNumForName(SKYFLATNAME);

  TGameSessionData.levelstarttic := TGameSession.GameTic;        // for time calculation

  if wipegamestate = Ord(GS_LEVEL) then
    wipegamestate := -1;  // force a wipe

  TGameSession.GameState := GS_LEVEL;

  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LIndex] and (TGameSession.Players[LIndex].playerstate = PST_DEAD) then
      TGameSession.Players[LIndex].playerstate := PST_REBORN;
    TDelphiRoutines.ZeroMemory(@TGameSession.Players[LIndex].frags, SizeOf(TGameSession.Players[LIndex].frags));
  end;

  TSoundSequenceRoutines.S_StopAllSequences;
  TScriptMainRoutines.PS_NewMap;
  G_LevelLoader.SetupLevel(0, TGameSession.GameMap, 0, TGameSession.GameSkill);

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

  TGameSession.displayplayer := TGameSession.ConsolePlayer;    // view the guy you are playing
  TGameSession.starttime := I_GetTime;
  TGameSession.GameAction := ga_nothing;
  Z_CheckHeap;

  // clear cmd building stuff
  TDelphiRoutines.ZeroMemory(@TGameSession.gamekeydown, SizeOf(TGameSession.gamekeydown));
  TGameSessionData.joyxmove := 0;
  TGameSessionData.joyymove := 0;
  TGameSessionData.mousex := 0;
  TGameSessionData.mousey := 0;
  TGameSession.sendpause := false;
  TGameSessionData.sendsave := false;
  TGameSessionData.sendcmdsave := false;
  TGameSession.Paused := false;
  TDelphiRoutines.ZeroMemory(TGameSession.mousebuttons, SizeOf(TGameSession.mousebuttons));
  TDelphiRoutines.ZeroMemory(TGameSession.joybuttons, SizeOf(TGameSession.joybuttons));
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
  LPlr: Pplayer_t;
begin
  LPlr := @TGameSession.Players[TGameSession.ConsolePlayer];
//  if (ev._type = ev_keyup) and (ev.data1 = key_useartifact) then
  if (AEvent._type = ev_keydown) and (AEvent.data1 = key_useartifact) then
  begin // flag to denote that it's okay to use an artifact
    if not TStatusBarRoutines.inventory then
      LPlr.readyArtifact := artitype_t(LPlr.inventory[inv_ptr]._type);
    usearti := true;
    TGameSession.gamekeydown[key_useartifact] := true;
    result := true;
    exit;
  end;

  // allow spy mode changes even during the demo
  if (TGameSession.GameState = GS_LEVEL) and (AEvent._type = ev_keydown) and
     (AEvent.data1 = KEY_F12) and (TGameSession.SingleDemo or (TGameSession.DeathMatch = 0)) then
  begin
  // spy mode
    repeat
      inc(TGameSession.displayplayer);
      if TGameSession.displayplayer = MAXPLAYERS then
        TGameSession.displayplayer := 0;
    until not ((not TGameSession.PlayerInGame[TGameSession.displayplayer]) and (TGameSession.displayplayer <> TGameSession.ConsolePlayer));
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
    if TStatusBarRoutines.SB_Responder(AEvent) then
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
  TGameSessionData.mousex := TGameSessionData.mousex div 2;
  TGameSessionData.mousey := TGameSessionData.mousey div 2;

  case AEvent._type of
    ev_keydown:
      begin
        if AEvent.data1 = key_invleft then
        begin
          TGameSessionData.inventoryTics := 5 * TICRATE;
          if TStatusBarRoutines.inventory then
          begin
            dec(inv_ptr);
            if inv_ptr < 0 then
              inv_ptr := 0
            else
            begin
              dec(curpos);
              if curpos < 0 then
                curpos := 0;
            end;
            result := true;
            exit;
          end
          else
            TStatusBarRoutines.inventory := true;
        end;

        if AEvent.data1 = key_invright then
        begin
          TGameSessionData.inventoryTics := 5 * TICRATE;
          if TStatusBarRoutines.inventory then
          begin
            inc(inv_ptr);
            if inv_ptr >= LPlr.inventorySlotNum then
            begin
              dec(inv_ptr);
              if inv_ptr < 0 then
                inv_ptr := 0;
            end
            else
            begin
              inc(curpos);
              if curpos > 6 then
                curpos := 6;
            end;
            result := true;
            exit;
          end
          else
            TStatusBarRoutines.inventory := true;
        end;

        if AEvent.data1 = KEY_PAUSE then
        begin
          TGameSession.sendpause := true;
          result := true;
          exit;
        end;

        if AEvent.data1 < NUMKEYS then
          TGameSession.gamekeydown[AEvent.data1] := true;

        result := true; // eat key down events
        exit;
      end;

    ev_keyup:
      begin
        if AEvent.data1 < NUMKEYS then
          TGameSession.gamekeydown[AEvent.data1] := false;
        result := false; // always let key up events filter down
        exit;
      end;

    ev_mouse:
      begin
        if usemouse then
        begin
          TGameSession.mousebuttons[0] := AEvent.data1 and 1 <> 0;
          TGameSession.mousebuttons[1] := AEvent.data1 and 2 <> 0;
          TGameSession.mousebuttons[2] := AEvent.data1 and 4 <> 0;
          TGameSessionData.mousex := TGameSessionData.mousex + TInputEventScaling.MouseMotion(AEvent.data2, mouseSensitivity, mouseSensitivityX);
          TGameSessionData.mousey := TGameSessionData.mousey + TInputEventScaling.MouseMotion(AEvent.data3, mouseSensitivity, mouseSensitivityY);
        end
        else
        begin
          TGameSession.mousebuttons[0] := false;
          TGameSession.mousebuttons[1] := false;
          TGameSession.mousebuttons[2] := false;
          TGameSessionData.mousex := 0;
          TGameSessionData.mousey := 0;
        end;
        result := true;    // eat events
        exit;
      end;

    ev_joystick:
      begin
        if usejoystick then
        begin
          TInputEventScaling.JoystickButtons(AEvent.data1, @TGameSession.joybuttons[0], NUMJOYBUTTONS);
          TGameSessionData.joyxmove := AEvent.data2;
          TGameSessionData.joyymove := AEvent.data3;
        end
        else
        begin
          for LIndex := 0 to NUMJOYBUTTONS - 1 do
            TGameSession.joybuttons[LIndex] := false;
          TGameSessionData.joyxmove := 0;
          TGameSessionData.joyymove := 0;
        end;
        result := true;    // eat events
        exit;
      end;
  end;

  result := false;
end;

//
// PLAYER STRUCTURE FUNCTIONS
// also see P_SpawnPlayer in P_Things
//

//==============================================================================
//
// G_PlayerExitMap
//
// Called when the player leaves a map.
//
//==============================================================================
class procedure TGameRoutines.G_PlayerExitMap(APlayerNumber: integer);
var
  LIndex: integer;
  LPlayer: Pplayer_t;
  LFlightPower: integer;
begin
  LPlayer := @TGameSession.Players[APlayerNumber];

  // Strip all current powers (retain flight)
  LFlightPower := LPlayer.powers[Ord(pw_flight)];
  TDelphiRoutines.memset(@LPlayer.powers, 0, SizeOf(LPlayer.powers));
  LPlayer.powers[Ord(pw_flight)] := LFlightPower;

  if TGameSession.DeathMatch <> 0 then
  begin
    LPlayer.powers[Ord(pw_flight)] := 0;
  end
  else
  begin
    if TMapInfoRoutines.P_GetMapCluster(TGameSession.GameMap) <> TMapInfoRoutines.P_GetMapCluster(TGameSession.LeaveMap) then
    begin // Entering new cluster
      // Strip all keys
      LPlayer.keys := 0;

      // Strip flight artifact
      for LIndex := 0 to p_maxartifacts - 1 do
      begin
        LPlayer.powers[Ord(pw_flight)] := 0;
        TUserRoutines.P_PlayerUseArtifact(LPlayer, arti_fly);
      end;
      LPlayer.powers[Ord(pw_flight)] := 0;
    end;
  end;

  if LPlayer.morphTics <> 0 then
  begin
    LPlayer.readyweapon := weapontype_t(LPlayer.mo.special1); // Restore weapon
    LPlayer.morphTics := 0;
  end;
  LPlayer.messageTics := 0;
  LPlayer.lookdir := 0;
  LPlayer.mo.flags := LPlayer.mo.flags and not MF_SHADOW; // Remove invisibility
  LPlayer.extralight := 0; // Remove weapon flashes
  LPlayer.fixedcolormap := 0; // Remove torch
  LPlayer.damagecount := 0; // No palette changes
  LPlayer.bonuscount := 0;
  LPlayer.poisoncount := 0;
  if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TRendererMain.viewangleoffset := 0;
  end;
end;

//==============================================================================
//
// G_PlayerFinishLevel
// Can when a player completes a level.
//
//==============================================================================
class procedure TGameRoutines.G_PlayerFinishLevel(APlayer: Pplayer_t);
begin
  TDelphiRoutines.ZeroMemory(@APlayer.powers, SizeOf(APlayer.powers));
  TDelphiRoutines.ZeroMemory(@APlayer.keys, SizeOf(APlayer.keys));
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
  if TKeyboardLayouts.TryGet(klHexen, AMode, LLayout) then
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
    key_flyup := LLayout.FlyUp;
    key_flydown := LLayout.FlyDown;
    key_flycenter := LLayout.FlyCenter;
    key_invleft := LLayout.InventoryLeft;
    key_invright := LLayout.InventoryRight;
    key_weapon0 := LLayout.Weapons[0];
    key_weapon1 := LLayout.Weapons[1];
    key_weapon2 := LLayout.Weapons[2];
    key_weapon3 := LLayout.Weapons[3];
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
  LReborn: THexenPlayerReborn;
  LSettings: THexenPlayerRebornSettings;
begin
  LSettings.KeepCheats := keepcheatsinplayerreborn and not TGameSession.PreparingDemoPlayback;
  LSettings.PlayerClass := TGameSession.PlayerClass[APlayer];
  LSettings.FighterHealth := mobjinfo[Ord(MT_PLAYER_FIGHTER)].spawnhealth;
  LSettings.ClericHealth := mobjinfo[Ord(MT_PLAYER_CLERIC)].spawnhealth;
  LSettings.MageHealth := mobjinfo[Ord(MT_PLAYER_MAGE)].spawnhealth;
  LSettings.MorphHealth := p_maxmorphhealth;
  LSettings.QuakeHappening := @THexenActionState.localQuakeHappening[APlayer];
  LSettings.IsConsolePlayer := APlayer = TGameSession.ConsolePlayer;
  LSettings.InventoryPointer := @inv_ptr;
  LSettings.InventoryCursor := @curpos;
  LSettings.ViewAngleOffset := @TRendererMain.viewangleoffset;

  LReborn := THexenPlayerReborn.Create(LSettings);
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
  LRespawn := TPlayerRespawn.Create(TPlayerRespawnHost.Create(@TGameSession.ConsolePlayer));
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
  LReborn: TCoopReborn;
begin
  if G_CheckDemoStatus then
    exit;

  LReborn := TCoopReborn.Create(TCoopRebornHost.Create(@TGameSessionData.RebornPosition, @TGameSession.ConsolePlayer));
  try
    LReborn.Respawn(APlayerNum, TGameSession.NetGame, TGameSession.DeathMatch, MAXPLAYERS);
  finally
    LReborn.Free;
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
//
// G_DoTeleportNewMap
//
//==============================================================================
class procedure TGameRoutines.G_DoTeleportNewMap;
begin
  THexenSaveRoutines.SV_MapTeleport(TGameSession.LeaveMap, TGameSession.LeavePosition);
  TGameSession.GameState := GS_LEVEL;
  TGameSession.GameAction := ga_nothing;
  TGameSessionData.RebornPosition := TGameSession.LeavePosition;
end;

//==============================================================================
//
// G_Completed
//
// Starts intermission routine, which is used only during hub exits,
// and DeathMatch games.
//
//==============================================================================
class procedure TGameRoutines.G_Completed(AMap, APosition: integer);
begin
  TGameSession.GameAction := ga_completed;
  TGameSession.LeaveMap := AMap;
  TGameSession.LeavePosition := APosition;
end;

//==============================================================================
//
// G_DoCompleted
//
//==============================================================================
class procedure TGameRoutines.G_DoCompleted;
var
  LIndex: integer;
begin
  TGameSession.GameAction := ga_nothing;
  if G_CheckDemoStatus then
    exit;

  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      G_PlayerExitMap(LIndex);

  if TAutomapRoutines.amstate <> am_inactive then
  begin
    TAutomapRoutines.amstate := am_inactive;
    AM_Stop;
  end;

  if (TGameSession.LeaveMap = -1) and (TGameSession.LeavePosition = -1) then
    TGameSession.GameAction := ga_victory
  else
  begin
    TGameSession.GameState := GS_INTERMISSION;
    TIntermissionRoutines.IN_Start;
  end;
end;

//==============================================================================
//
// G_DoWorldDone
//
//==============================================================================
class procedure TGameRoutines.G_DoWorldDone;
begin
  TGameSession.GameState := GS_LEVEL;
  G_DoLoadLevel;
  TGameSession.GameAction := ga_nothing;
  TGameSession.viewactive := true;
end;

//==============================================================================
//
// G_DoSingleReborn
//
// Called by G_Ticker based on gameaction.  Loads a game from the reborn
// save slot.
//
//==============================================================================
class procedure TGameRoutines.G_DoSingleReborn;
begin
  TGameSession.GameAction := ga_nothing;
  THexenSaveRoutines.SV_LoadGame(THexenSaveRoutines.SV_GetRebornSlot);
  TStatusBarRoutines.SB_SetClassData;
end;

//
// G_LoadGame
//
// Can be called by the startup code or the menu task.
//

//==============================================================================
//
// G_LoadGame
//
//==============================================================================
class procedure TGameRoutines.G_LoadGame(ASlot: integer);
begin
  TGameSessionData.GameLoadSlot := ASlot;
  TGameSession.GameAction := ga_loadgame;
end;

//==============================================================================
//
// G_DoLoadGame
//
// Called by G_Ticker based on gameaction.
//
//==============================================================================
class procedure TGameRoutines.G_DoLoadGame;
begin
  TGameSession.GameAction := ga_nothing;
  THexenSaveRoutines.SV_LoadGame(TGameSessionData.GameLoadSlot);
  if not TGameSession.NetGame then
  begin // Copy the base slot to the reborn slot
    THexenSaveRoutines.SV_UpdateRebornSlot;
  end;
  TStatusBarRoutines.SB_SetClassData;
  TLevelInfoRoutines.P_LevelInfoChangeMusic;
  TRendererDraw.borderneedsrefresh := true;
end;

//==============================================================================
//
// G_SaveGame
//
// Called by the menu task.  <description> is a 24 byte text string.
//
//==============================================================================
class procedure TGameRoutines.G_SaveGame(ASlot: integer; const ADescription: string);
begin
  TGameSessionData.savegameslot := ASlot;
  savedescription := ADescription;
  TGameSessionData.sendsave := true;
end;

//==============================================================================
//
// G_DoSaveGame
//
// Called by G_Ticker based on gameaction.
//
//==============================================================================
class procedure TGameRoutines.G_DoSaveGame;
begin
  THexenSaveRoutines.SV_SaveGame(TGameSessionData.savegameslot, savedescription);
  TGameSession.GameAction := ga_nothing;
  savedescription := '';
  TInterRoutines.P_SetMessage(@TGameSession.Players[TGameSession.ConsolePlayer], GGSAVED, true);
  TRendererDraw.borderneedsrefresh := true;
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
  TGameSessionData.savegameslot := ASlot;
  savedescription := ADescription;
  TGameSession.GameAction := ga_savegame;
end;

//==============================================================================
//
// G_CmdSaveGame
//
//==============================================================================
class procedure TGameRoutines.G_CmdSaveGame(const ASlotName: string; const ADescription: string);
var
  LSlot: integer;
begin
  if not TGameSession.UserGame or (TGameSession.GameState <> GS_LEVEL) then
  begin
    printf('You can''t save if you aren''t playing!'#13#10);
    exit;
  end;

  LSlot := atoi(ASlotName, -1);

  if (LSlot < 0) or (LSlot >= Ord(load_end)) then
  begin
    printf('Invalid savegame slot (%s)'#13#10, [ASlotName]);
    exit;
  end;

  G_SaveGame(LSlot, ADescription);
end;

//==============================================================================
// G_DeferedInitNew
//
// G_InitNew
// Can be called by the startup code or the menu task,
// consoleplayer, displayplayer, playeringame[] should be set.
//
//==============================================================================
class procedure TGameRoutines.G_DeferedInitNew(ASkill: skill_t; AMap: integer);
begin
  TGameSessionData.TempSkill := ASkill;
  TGameSessionData.TempEpisode := 1;
  TGameSessionData.TempMap := P_TranslateMap(AMap);
  TGameSession.GameAction := ga_initnew;
end;

//==============================================================================
//
// G_DeferedInitNewUntranslated
//
//==============================================================================
class procedure TGameRoutines.G_DeferedInitNewUntranslated(ASkill: skill_t; AMap: integer);
begin
  TGameSessionData.TempSkill := ASkill;
  TGameSessionData.TempEpisode := 1;
  TGameSessionData.TempMap := AMap;
  TGameSession.GameAction := ga_initnew;
end;

//==============================================================================
//
// G_CmdNewGame
//
//==============================================================================
class procedure TGameRoutines.G_CmdNewGame(const AParm1, AParm2: string);
var
  LMap: integer;
  LMapname: string;
begin
  if (AParm1 = '') or (AParm2 <> '') then
  begin
    printf('Please specify the level to play'#13#10);
    exit;
  end;

  LMap := atoi(AParm1, -1);
  if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LMap)) < 0 then
  begin
    LMapname := strupper(AParm1);

    if length(LMapname) = 5 then
      if (LMapname[1] = 'M') then
        if (LMapname[2] = 'A') then
          if (LMapname[3] = 'P') then
            LMap := atoi(LMapname[4] + LMapname[5], -1);
  end;

  if TWadRoutines.W_CheckNumForName(TSetupBaseRoutines.P_GetMapName(LMap)) > -1 then
  begin
    TGameSession.Players[TGameSession.ConsolePlayer]._message := ShortString(STSTR_CLEV);
    G_DeferedInitNewUntranslated(TGameSession.GameSkill, LMap);
    C_ExecuteCmd('closeconsole', '1');
  end
  else
    I_Warning('G_CmdNewGame(): Can not load map: %s.'#13#10, [AParm1]);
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
  LSpeedChange: TSkillSpeedChange;
begin
  if TGameSession.Paused then
  begin
    TGameSession.Paused := false;
    TSoundRoutines.S_ResumeSound;
  end;

  if ASkill < sk_baby then
    ASkill := sk_baby
  else if ASkill > sk_nightmare then
    ASkill := sk_nightmare;

  TNewGameLimits.Hexen(AMap);

  LLevelinf := TLevelInfoRoutines.P_GetLevelInfo(TSetupBaseRoutines.P_GetMapName(AMap));
  LLevelinf.musname := TWadRoutines.stringtochar8('');
  LLevelinf.skyflat := TWadRoutines.stringtochar8('');

  TRendererInterpolation.R_ResetInterpolationBuffer;

  TEngineRandomRoutines.M_ClearRandom;
  TScriptMainRoutines.PS_NewWorld;

  TGameSession.RespawnMonsters := TSkillSpeed.RespawnMonsters(ASkill = sk_nightmare, TGameSession.RespawnParm);

  // JVAL: 20210207 -> Support for fast speed mobj info field
  LSpeedChange := TSkillSpeed.Change(TGameSession.FastParm, ASkill = sk_nightmare, TGameSession.GameSkill = sk_nightmare);
  if LSpeedChange = sscFast then
  begin
    for LIndex := 0 to nummobjtypes - 1 do
      if mobjinfo[LIndex].fastspeed <> 0 then
        mobjinfo[LIndex].speed := mobjinfo[LIndex].fastspeed;
  end
  else if LSpeedChange = sscNormal then
  begin
    for LIndex := 0 to nummobjtypes - 1 do
      if mobjinfo[LIndex].normalspeed <> 0 then
        mobjinfo[LIndex].speed := mobjinfo[LIndex].normalspeed;
  end;

  // force players to be initialized upon first level load
  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    TGameSession.Players[LIndex].playerstate := PST_REBORN;
    TGameSession.Players[LIndex].worldTimer := 0;
  end;

  TGameSession.UserGame := true;  // will be set false if a demo
  TGameSession.Paused := false;
  G_FinishedDemoPlayback;
  TAutomapRoutines.amstate := am_inactive;
  TGameSession.viewactive := true;
  TGameSession.GameEpisode := AEpisode;
  TGameSession.GameMap := AMap;
  TGameSession.GameSkill := ASkill;

  TGameSession.viewactive := true;

  // Initialize the sky
  TRendererSky.R_InitSky(AMap);

  TGameRoutines.G_DoLoadLevel;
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
      ga_initnew:
        TGameRoutines.G_DoInitNew;
      ga_newgame:
        TGameRoutines.G_DoNewGame;
      ga_loadgame:
        begin
          TMenuRoutines.M_DrawLoadIcon;
          G_DoLoadGame;
        end;
      ga_savegame:
        begin
          TMenuRoutines.M_DrawSaveIcon;
          TGameRoutines.G_DoSaveGame;
        end;
      ga_singlereborn:
        TGameRoutines.G_DoSingleReborn;
      ga_playdemo:
        G_DoPlayDemo;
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
      ga_leavemap:
        begin
          TGameRoutines.G_DoTeleportNewMap;
        end;
    end;
  end;

  // get commands, check consistancy,
  // and build new consistancy check
  LBuf := (TGameSession.GameTic div TNetLoopState.ticdup) mod BACKUPTICS;

  for LIndex := 0 to MAXPLAYERS - 1 do
  begin
    if TGameSession.PlayerInGame[LIndex] then
    begin
      LPl := @TGameSession.Players[LIndex];
      LCommand := @LPl.cmd;

      TGameRoutines.G_NetGame.GetCommand(LIndex, LBuf, LCommand);

      if TGameSession.DemoPlayback then
        G_ReadDemoTiccmd(LCommand);
      if TGameSession.DemoRecording then
        G_WriteDemoTiccmd(LCommand);

      if TGameSession.NetGame and not TGameSession.NetDemo and ((TGameSession.GameTic mod TNetLoopState.ticdup) = 0) then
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
        TGameSessionData.savegameslot := Ord(load_end);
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
              TGameSessionData.savegameslot :=
                TDelphiRoutines._SHR((LPl.cmd.buttons and BTS_SAVEMASK), BTS_SAVESHIFT);
              TGameSession.GameAction := ga_savegame;
            end;
        end;
      end;

      // turn inventory off after a certain amount of time
      if TStatusBarRoutines.inventory then
      begin
        if TGameSessionData.inventoryTics = 0 then
        begin
          TGameSession.Players[TGameSession.ConsolePlayer].readyArtifact := artitype_t(TGameSession.Players[TGameSession.ConsolePlayer].inventory[inv_ptr]._type);
          TStatusBarRoutines.inventory := false;
          LPl.cmd.arti := 0;
        end;
        dec(TGameSessionData.inventoryTics);
      end;
    end;

  end;

  // do main actions
  case TGameSession.GameState of
    GS_LEVEL:
      begin
        TTickRoutines.P_Ticker;
        TStatusBarRoutines.SB_Ticker;
        TAutomapRoutines.AM_Ticker;
        THudRoutines.HU_Ticker;
      end;
    GS_INTERMISSION:
      begin
        TIntermissionRoutines.IN_Ticker;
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
// G_NeedsCompatibilityMode
//
//==============================================================================
class function TGameRoutines.G_NeedsCompatibilityMode: boolean;
begin
  result := TGameSession.CompatibilityMode;
end;

//==============================================================================
//
// G_PlayingEngineVersion
//
//==============================================================================
class function TGameRoutines.G_PlayingEngineVersion: byte;
begin
  if TGameSession.DemoPlayback then
    result := TGameDemoRoutines.demoversion
  else
    result := VERSION;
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

  TGameSession.Precache := true;
  TGameSession.OldGameState := -1;
  TGameSession.mousebuttons := PBooleanArray(@TGameSessionData.mousearray[0]);
  TGameSession.joybuttons := PBooleanArray(@TGameSessionData.joyarray[0]);

  TGameSession.KEY_WEAPONS[0] := @key_weapon0;
  TGameSession.KEY_WEAPONS[1] := @key_weapon1;
  TGameSession.KEY_WEAPONS[2] := @key_weapon2;
  TGameSession.KEY_WEAPONS[3] := @key_weapon3;

end.
