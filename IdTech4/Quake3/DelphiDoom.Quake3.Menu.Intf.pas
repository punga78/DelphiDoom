{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contracts of the menus                  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_keys.c.      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Menu.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>Whether a menu of ui is up</summary>
  // stile-ok: S05 contratti del menu
  IQ3MenuState = interface
    ['{A3F81C6D-5B24-4E97-8A10-D6C92F47B5E3}']
    /// <summary>A menu takes the keys and the mouse (KEYCATCH_UI)</summary>
    function IsActive: Boolean;
  end;

  /// <summary>Where the main loop hands to ui what the window gave</summary>
  // stile-ok: S05 contratti del menu
  IQ3MenuPump = interface
    ['{D57B2E40-91C8-4A6F-B3E5-0C74A8F1D269}']
    /// <summary>
    ///   The motion of the mouse (only with a menu up; AMouse may be nil), then the events that were kept, in the
    ///   order they came. Called after the messages of the window, outside them: an error of the module goes to
    ///   the loop and not through the window procedure
    /// </summary>
    procedure Deliver(const AMouse: IQ3MouseLook);
  end;

  /// <summary>cgame as a receiver of the events of the window (KEYCATCH_CGAME)</summary>
  IQ3CgameCatcher = interface
    ['{1F7B3C90-6A24-4E8D-B5D1-904C2AE7F618}']
    /// <summary>True when a running cgame has KEYCATCH_CGAME and ui does not catch the keys</summary>
    function IsCatching: Boolean;
    /// <summary>CL_MouseEvent: reads the mouse and gives the motion to cgame</summary>
    procedure MoveMouse(const AMouse: IQ3MouseLook);
  end;

implementation

end.
