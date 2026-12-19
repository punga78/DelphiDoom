{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the state of the game, from its globals                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.GameContext;

interface

uses
  DelphiDoom.GameState.Intf;

type
  /// <summary>The only class that reads these globals for the ones that receive an IGameContext</summary>
  TEngineGameContext = class(TInterfacedObject, IGameContext)
  public
    /// <summary>
    ///   Returns the developer mode flag (devparm) of d_main, set by the -devparm option.
    /// </summary>
    function IsDeveloperMode: Boolean;
    /// <summary>
    ///   Returns whether a network game is running, read from the game session global.
    /// </summary>
    function IsNetGame: Boolean;
    /// <summary>
    ///   Returns whether a demo is being recorded, read from the game session global.
    /// </summary>
    function IsDemoRecording: Boolean;
    /// <summary>
    ///   Returns whether a demo is being played back, read from the game session global.
    /// </summary>
    function IsDemoPlayback: Boolean;
    /// <summary>
    ///   Returns whether the game is paused, read from the game session global.
    /// </summary>
    function IsPaused: Boolean;
    /// <summary>
    ///   Returns the current game tic counter (gametic) of the game session.
    /// </summary>
    function GameTic: Integer;
    /// <summary>
    ///   Returns the current skill level as its ordinal value, read from the game session.
    /// </summary>
    function Skill: Integer;
    /// <summary>
    ///   Returns the current episode number. Strife has no episodes, so it always returns 1 there.
    /// </summary>
    function Episode: Integer;
    /// <summary>
    ///   Returns the current map number (gamemap) of the game session.
    /// </summary>
    function Map: Integer;
    /// <summary>
    ///   Returns the deathmatch setting of the game session (0 for cooperative or single player, higher values for
    ///   the deathmatch variants).
    /// </summary>
    function Deathmatch: Integer;
    /// <summary>
    ///   Returns the index of the player that is shown on this machine (consoleplayer).
    /// </summary>
    function ConsolePlayer: Integer;
    /// <summary>
    ///   Returns the engine constant MAXPLAYERS of doomdef, the size of the players array.
    /// </summary>
    function MaxPlayers: Integer;
  end;

implementation

uses
  doomdef,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  d_main;

{ TEngineGameContext }

function TEngineGameContext.IsDeveloperMode: Boolean;
begin
  Result := TMainRoutines.devparm;
end;

function TEngineGameContext.IsNetGame: Boolean;
begin
  Result := TGameSession.NetGame;
end;

function TEngineGameContext.IsDemoRecording: Boolean;
begin
  Result := TGameSession.DemoRecording;
end;

function TEngineGameContext.IsDemoPlayback: Boolean;
begin
  Result := TGameSession.DemoPlayback;
end;

function TEngineGameContext.IsPaused: Boolean;
begin
  Result := TGameSession.Paused;
end;

function TEngineGameContext.GameTic: Integer;
begin
  // qualified: inside the class "gametic" would be this very method
  Result := TGameSession.GameTic;
end;

function TEngineGameContext.Skill: Integer;
begin
  Result := Ord(TGameSession.GameSkill);
end;

function TEngineGameContext.Episode: Integer;
begin
{$IFDEF STRIFE}
  // Strife has no episodes (and no gameepisode)
  Result := 1;
{$ELSE}
  Result := TGameSession.GameEpisode;
{$ENDIF}
end;

function TEngineGameContext.Map: Integer;
begin
  Result := TGameSession.GameMap;
end;

function TEngineGameContext.Deathmatch: Integer;
begin
  // qualified: inside the class "deathmatch" would be this very method
  Result := TGameSession.DeathMatch;
end;

function TEngineGameContext.ConsolePlayer: Integer;
begin
  // qualified, as above
  Result := TGameSession.ConsolePlayer;
end;

function TEngineGameContext.MaxPlayers: Integer;
begin
  // qualified, as above
  Result := doomdef.MAXPLAYERS;
end;

end.
