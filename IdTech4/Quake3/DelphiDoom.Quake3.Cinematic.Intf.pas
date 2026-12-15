{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contract of the cinematic of the       }
{  client                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Cinematic.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>
  ///   The cinematic that takes the screen of the client (cls.state CA_CINEMATIC, CL_handle of cl_cin.c): the
  ///   "cinematic" command starts it, the frame of the client runs and draws it, a key or "disconnect" stops it
  /// </summary>
  IQ3CinematicScreen = interface
    ['{8A3D51F7-C2E4-4B96-81A0-5F7E29D4C6B3}']
    /// <summary>cls.state == CA_CINEMATIC: the cinematic has the screen (also while held on its last frame)</summary>
    function IsPlaying: Boolean;
    /// <summary>SCR_RunCinematic: the frame for the time of now; at the end of the file the screen goes back</summary>
    procedure Run;
    /// <summary>SCR_DrawCinematic: the frame stretched on the screen (inside a frame of the renderer)</summary>
    procedure Draw;
    /// <summary>SCR_StopCinematic: the cinematic and its sound stop; "nextmap" runs as at the end of the file</summary>
    procedure Stop;
  end;

implementation

end.
