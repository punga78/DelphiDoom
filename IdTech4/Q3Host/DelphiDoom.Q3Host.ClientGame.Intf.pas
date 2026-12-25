{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the contract of the cgame of a client  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_InitCGame, CL_CGameRendering, CL_ShutdownCGame (cl_cgame.c).             }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientGame.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Qvm.Intf;

type
  /// <summary>
  ///   The machine of cgame.qvm over the host of its system calls. The composition root says where the file is and
  ///   which limits the machine has; a test gives a machine of its own
  /// </summary>
  TQ3CgameLoader = reference to function(const AHost: IQvmHost): IQvmMachine;

  /// <summary>The cgame of a client: started on a gamestate, drawn on the snapshots</summary>
  IQ3ClientGame = interface
    ['{2C0B9A64-71D8-4E3F-9B57-A4E6D1F80C25}']
    /// <summary>
    ///   CL_InitCGame: the map of the gamestate is loaded and CG_INIT runs; a cgame that was running goes first.
    ///   AServerMessageNumber is the message of the server that brought the gamestate (or a later one)
    /// </summary>
    procedure Start(AServerMessageNumber: Integer);
    /// <summary>CL_CGameRendering: CG_DRAW_ACTIVE_FRAME at the time of the current snapshot; nothing without a cgame</summary>
    procedure Draw;
    /// <summary>CL_ShutdownCGame: CG_SHUTDOWN and the machine goes; nothing without a cgame</summary>
    procedure Stop;
    /// <summary>
    ///   CL_GameCommand: CG_CONSOLE_COMMAND on the line that is in the console arguments; True when cgame took it,
    ///   False without a cgame
    /// </summary>
    function ConsoleCommand: Boolean;
    /// <summary>
    ///   CG_CROSSHAIR_PLAYER: the client number of the player in the crosshair in the last second, -1 for none.
    ///   -1 without a cgame (the C would call a machine that is not there)
    /// </summary>
    function CrosshairPlayer: Integer;
    /// <summary>CG_LAST_ATTACKER: the client number of who hit the player last, -1 for none and without a cgame</summary>
    function LastAttacker: Integer;
    /// <summary>True between a Start that worked and the Stop that follows</summary>
    function IsRunning: Boolean;
  end;

  /// <summary>
  ///   The events a cgame takes when it raises KEYCATCH_CGAME (CL_KeyEvent, CL_MouseEvent). Nothing happens
  ///   without a cgame that is running
  /// </summary>
  IQ3ClientGameInput = interface // stile-ok: S05 l'altra faccia dello stesso cgame
    ['{8E4A1D67-3B92-4C55-A0F8-5D2C9E71B406}']
    /// <summary>CG_KEY_EVENT: a key number of keycodes.h</summary>
    procedure KeyEvent(AKey: Integer; ADown: Boolean);
    /// <summary>CG_MOUSE_EVENT: how far the mouse moved</summary>
    procedure MouseEvent(ADeltaX, ADeltaY: Integer);
    /// <summary>CG_EVENT_HANDLING with CGAME_EVENT_NONE: Esc takes the keys back from cgame</summary>
    procedure StopEventHandling;
  end;

implementation

end.
