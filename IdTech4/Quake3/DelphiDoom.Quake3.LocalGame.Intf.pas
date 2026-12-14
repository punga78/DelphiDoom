{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contract of the game of the process     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c.      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.LocalGame.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf;

type
  /// <summary>Where the client of the process is, for what is drawn on the screen</summary>
  TQ3Situation = (
    /// <summary>In a game, or with nothing of its own to draw: the client draws as its snapshots say</summary>
    Session,
    /// <summary>No server and no level asked for: the main menu is up (CA_DISCONNECTED)</summary>
    Disconnected,
    /// <summary>A level is being loaded or joined: the connection screen (CA_CHALLENGING to CA_PRIMED)</summary>
    Connecting);

  /// <summary>The variables of the server that the menus of the client read</summary>
  IQ3ServerCvarMirror = interface
    ['{9B0D6C27-4A8E-4F33-B1C5-7E2A90D4186F}']
    /// <summary>Copies what has changed on the server into the console of the client</summary>
    procedure Update;
  end;

  /// <summary>
  ///   The server of the process as the console of the client and the menus see it: "map" starts it, "disconnect"
  ///   ends the game and goes back to the main menu
  /// </summary>
  // stile-ok: S05 il contratto IQ3ServerCvarMirror, di una sola procedura, serve solo al gioco locale
  IQ3LocalGame = interface
    ['{4C1E9A75-83D2-4B16-9F0A-E6B52D7C3148}']
    /// <summary>Where the client is now</summary>
    function Situation: TQ3Situation;
    /// <summary>
    ///   Adds "map", "spmap", "addbot", "map_restart", "clientkick" and "disconnect" to the console of the client
    /// </summary>
    procedure Register(const ACommands: IQ3CommandRegistry);
    /// <summary>
    ///   A stage of the main loop: the "disconnect" that was asked for is done here, outside any module, and the
    ///   variables of the server go to the client
    /// </summary>
    procedure Frame;
  end;

implementation

end.
