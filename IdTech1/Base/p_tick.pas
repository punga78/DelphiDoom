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
//    Archiving: SaveGame I/O.
//    Thinker, Ticker.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_tick;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Console.Intf,
  DelphiDoom.Engine.World,
  d_think;

//
// THINKERS
// All thinkers should be allocated by Z_Malloc
// so they can be operated on uniformly.
// The actual structures will vary in size,
// but the first element must be thinker_t.
//

type
  /// <summary>
  ///   The state of the tick (issue #245): the head of the thinker list and the tics of the level.
  ///   Class vars with a fixed address, like the globals they replace: no property and no method
  ///   (a call at every read); the class lives here, in the unit that writes them, so that the
  ///   routines of this unit keep reading them as before (see PIANO_TUTTO_A_CLASSI 11.22)
  /// </summary>
  TTickState = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      isgamesuspended: boolean = true;
      isgamefreezed: boolean = false;
    /// <summary>Both the head and tail of the thinker list</summary>
    class var ThinkerCap: thinker_t;
    /// <summary>The tics since the level started</summary>
    class var LevelTime: integer;
{$IFDEF HEXEN}
    /// <summary>The tics left of a timed game (-timer), issue #277: the former unit variable</summary>
    class var TimerGame: integer;
{$ENDIF}
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TTickRoutines = class sealed
  public
    //==============================================================================
    //
    // P_InitThinkers
    //
    //==============================================================================
    /// <summary>
    ///   Empties the thinker list of the world; called when a level is set up, before any thinker is added. Stops the
    ///   game with an error if the world was not configured.
    /// </summary>
    class procedure P_InitThinkers; static;
    //==============================================================================
    //
    // P_AddThinker
    //
    //==============================================================================
    /// <summary>
    ///   Appends thinker to the end of the thinker list of the world. The zone memory of the thinker must come from
    ///   Z_Malloc and its first field be thinker_t.
    /// </summary>
    class procedure P_AddThinker(AThinker: Pthinker_t); static;
    //==============================================================================
    //
    // P_RemoveThinker
    //
    //==============================================================================
    /// <summary>
    ///   Marks the thinker for removal in the thinker list; it is not freed immediately but when its turn in the list
    ///   comes up.
    /// </summary>
    class procedure P_RemoveThinker(AThinker: Pthinker_t); static;
    //==============================================================================
    //
    // P_Ticker
    //
    //==============================================================================
    /// <summary>
    ///   Runs one game tic of the level. Does nothing while paused, while the menu is open in a single player game,
    ///   or while the console is open outside demos. Otherwise it fires script events, thinks each player, runs all
    ///   thinkers, updates specials, animated surfaces and respawns, fires tick and timer script events, and
    ///   increments the level time.
    /// </summary>
    class procedure P_Ticker; static;
    //==============================================================================
    //
    // P_ThinkerIsRemoved
    //
    //==============================================================================
    /// <summary>
    ///   Returns True when thinker has been marked as removed from the list and is waiting to be freed.
    /// </summary>
    class function P_ThinkerIsRemoved(AThinker: Pthinker_t): boolean; static;
    //==============================================================================
    //
    // P_ConfigureTickerConsole
    // The console, given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Stores the console AConsole, given by the composition root, that P_Ticker asks whether it is active.
    /// </summary>
    class procedure P_ConfigureTickerConsole(const AConsole: IEngineConsole); static;
    //==============================================================================
    //
    // P_WorldTime
    // Where the time of the level is kept, for the world of the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Returns the pointers to the level time, the frozen flag, the suspended flag (and, in Hexen, the timer game)
    ///   kept in TTickState, so the world can read the time of the level.
    /// </summary>
    class function P_WorldTime: TEngineWorldTime; static;
    //==============================================================================
    //
    // P_ConfigureWorld
    // The world, given by the composition root; p_tick owns it from here on
    //
    //==============================================================================
    /// <summary>
    ///   Installs AWorld as the world of the level, freeing the previous one if it is a different object. From then
    ///   on p_tick owns it and frees it at finalization.
    /// </summary>
    class procedure P_ConfigureWorld(const AWorld: TEngineWorld); static;
    //==============================================================================
    //
    // P_World
    // The world of the level, for the classes and the rules of the games that keep
    // their state in it (I_Error if P_ConfigureWorld() was not called)
    //
    //==============================================================================
    /// <summary>
    ///   Returns the world of the level. Stops the game with an error if P_ConfigureWorld was never called.
    /// </summary>
    class function P_World: TEngineWorld; static;
    //==============================================================================
    //
    // P_ThinkerHead
    // The head of the list of the thinkers, as the world has it: the saved games
    // walk the list from here (thinkercap stays the memory behind it)
    //
    //==============================================================================
    /// <summary>
    ///   Returns the head of the thinker list of the world, from which the saved games walk the list.
    /// </summary>
    class function P_ThinkerHead: Pthinker_t; static;
  end;


implementation

uses
  DelphiDoom.Engine.Parity.Hooks,
  DelphiDoom.Thinkers.List,
  doomdef,
  i_system,
  d_player,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  m_menu,
{$IFNDEF HEXEN}
  p_animdefs,
{$ENDIF}
  p_user,
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_mobj,
  p_mobj_h,
  p_mobjlist,
{$IF DEFINED(HERETIC)}
  p_ambient,
{$ELSEIF DEFINED(HEXEN)}
  p_mapinfo,
  p_anim,
{$ENDIF}
  ps_main,  // JVAL: Script Events
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TTickerData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root
      p_tickerconsole_ref: IEngineConsole = nil;
    class var
      p_world_ref: TEngineWorld;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TTickLocalRoutines = class sealed
  public
    class function P_TickerConsole: IEngineConsole; static;
  end;

//==============================================================================
//
// P_ConfigureTickerConsole
//
//==============================================================================
class procedure TTickRoutines.P_ConfigureTickerConsole(const AConsole: IEngineConsole);
begin
  TTickerData.p_tickerconsole_ref := AConsole;
end;

//==============================================================================
//
// P_TickerConsole
//
//==============================================================================
class function TTickLocalRoutines.P_TickerConsole: IEngineConsole;
begin
  if not Assigned(TTickerData.p_tickerconsole_ref) then
    I_Error('P_ConfigureTickerConsole() was not called: the console is missing');
  result := TTickerData.p_tickerconsole_ref;
end;

//==============================================================================
//
// P_WorldTime
//
//==============================================================================
class function TTickRoutines.P_WorldTime: TEngineWorldTime;
begin
  result.LevelTime := @TTickState.LevelTime;
  result.IsFrozen := @TTickState.isgamefreezed;
  result.IsSuspended := @TTickState.isgamesuspended;
{$IFDEF HEXEN}
  result.TimerGame := @TTickState.TimerGame;
{$ELSE}
  result.TimerGame := nil;
{$ENDIF}
end;

//==============================================================================
//
// P_ConfigureWorld
//
//==============================================================================
class procedure TTickRoutines.P_ConfigureWorld(const AWorld: TEngineWorld);
begin
  if TTickerData.p_world_ref <> AWorld then
    TTickerData.p_world_ref.Free;
  TTickerData.p_world_ref := AWorld;
end;

//==============================================================================
//
// P_World
//
//==============================================================================
class function TTickRoutines.P_World: TEngineWorld;
begin
  if not Assigned(TTickerData.p_world_ref) then
    I_Error('P_ConfigureWorld() was not called: the world is missing');
  result := TTickerData.p_world_ref;
end;

//==============================================================================
//
// P_ThinkerHead
//
//==============================================================================
class function TTickRoutines.P_ThinkerHead: Pthinker_t;
begin
  result := Pthinker_t(P_World.Thinkers.Head);
end;

//==============================================================================
//
// P_InitThinkers
//
//==============================================================================
class procedure TTickRoutines.P_InitThinkers;
begin
  P_World.Thinkers.Clear;
end;

//==============================================================================
//
// P_AddThinker
// Adds a new thinker at the end of the list.
// No check of the configuration here: P_InitThinkers runs (and checks) before
// the first thinker of a level can be added
//
//==============================================================================
class procedure TTickRoutines.P_AddThinker(AThinker: Pthinker_t);
begin
  TTickerData.p_world_ref.Thinkers.Add(PThinkerNode(AThinker));
end;

//==============================================================================
//
// P_RemoveThinker
// Deallocation is lazy -- it will not actually be freed
// until its thinking turn comes up.
//
// JVAL 20191203 - Fixed non working plats & ceilings thanks to slayermbm
//                 https://www.doomworld.com/forum/topic/98789-fpcdoom-1124117-updated-dec-2-2019/?do=findComment&comment=2050845
//
//==============================================================================
class procedure TTickRoutines.P_RemoveThinker(AThinker: Pthinker_t);
begin
  TTickerData.p_world_ref.Thinkers.Remove(PThinkerNode(AThinker));
end;

//==============================================================================
//
// P_ThinkerIsRemoved
//
//==============================================================================
class function TTickRoutines.P_ThinkerIsRemoved(AThinker: Pthinker_t): boolean;
begin
  Result := TThinkerList.IsRemoved(PThinkerNode(AThinker));
end;

//==============================================================================
//
// P_Ticker
//
//==============================================================================
class procedure TTickRoutines.P_Ticker;
var
  LI: integer;
begin
  TTickState.isgamesuspended := true;
  // run the tic
  if TGameSession.Paused then
    exit;

  // pause if in menu and at least one tic has been run
  if not TGameSession.NetGame and TMenuRoutines.menuactive and
     not TGameSession.DemoPlayback and (TGameSession.Players[TGameSession.ConsolePlayer].viewz <> 1) then
    exit;

  if not TGameSession.DemoPlayback and not TGameSession.DemoRecording and TTickLocalRoutines.P_TickerConsole.IsActive and not TGameSession.NetGame and (TTickState.LevelTime <> 0) then
    exit;

  TTickState.isgamesuspended := false;

  // JVAL: Script Events
  if TTickState.LevelTime = 0 then
  begin
    TScriptMainRoutines.PS_EventMapStart;
    for LI := 0 to MAXPLAYERS - 1 do
      if TGameSession.PlayerInGame[LI] then
        TScriptMainRoutines.PS_EventPlayerEnter(LI);
  end;

  for LI := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LI] then
      TPlayerThinkRoutines.P_PlayerThink(@TGameSession.Players[LI]);

{$IFDEF HEXEN}
  if TTickState.TimerGame <> 0 then
  begin
    dec(TTickState.TimerGame);
    if TTickState.TimerGame = 0 then
      TGameRoutines.G_Completed(TMapInfoRoutines.P_TranslateMap(TMapInfoRoutines.P_GetMapNextMap(TGameSession.GameMap)), 0);
  end;

{$ENDIF}
  if TGameSession.DemoPlayback or TGameSession.DemoRecording then
    TTickState.isgamefreezed := false;

  P_World.RunThinkers;
  if not TTickState.isgamefreezed then
  begin
    TSpecRoutines.P_UpdateSpecials;
    P_AnimateSurfaces;
{$IF DEFINED(HERETIC)}
    TMobjBaseRoutines.P_RespawnSpecials;
    TAmbientSoundRoutines.P_AmbientSound;
{$ELSEIF DEFINED(HEXEN)}
{$ELSE}
    TMobjBaseRoutines.P_RespawnSpecials;
{$ENDIF}

    // JVAL: Script Events
    TScriptMainRoutines.PS_EventTick(TTickState.LevelTime);

    if TTickState.LevelTime mod TICRATE = 0 then
    begin
      TScriptMainRoutines.PS_EventTimerEverySecond(TTickState.LevelTime div TICRATE);
      if TTickState.LevelTime mod (60 * TICRATE) = 0 then
        TScriptMainRoutines.PS_EventTimerEveryMinute(TTickState.LevelTime div (60 * TICRATE));
    end;
  end;

  // for par times
  inc(TTickState.LevelTime);

  // the parity tools (nothing when they are off)
  TEngineParityCalls.Parity_AfterTick;
end;

initialization

finalization
  TTickerData.p_world_ref.Free;
  TTickerData.p_world_ref := nil;

end.
