{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - shared types                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Types;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The program cannot start with what it was given (a folder that is not there ...)</summary>
  EQ3ProgramException = class(Exception);

const
  /// <summary>The program ran to its end (the frames were done or "quit" was executed)</summary>
  Q3_EXIT_OK = 0;
  /// <summary>A module raised Com_Error (the game or the botlib gave up)</summary>
  Q3_EXIT_COM_ERROR = 1;
  /// <summary>A module made a system call the host does not serve</summary>
  Q3_EXIT_UNSERVED_TRAP = 2;
  /// <summary>Anything else that stopped the program (no map, no game files, a fault of the machine)</summary>
  Q3_EXIT_FAILURE = 3;
  /// <summary>The command line was not understood</summary>
  Q3_EXIT_USAGE = 4;

  /// <summary>TQ3ProgramOptions.Frames when the program runs until "quit"</summary>
  Q3_FRAMES_UNLIMITED = -1;

  /// <summary>The size of the picture of the renderer, which is also the client area of the window</summary>
  Q3_SCREEN_WIDTH = 640;
  Q3_SCREEN_HEIGHT = 480;

type
  /// <summary>What the command line asked for</summary>
  TQ3ProgramOptions = record
    /// <summary>The "+" commands, each a complete line (set, map, addbot ...), in the order they were given</summary>
    Commands: TArray<AnsiString>;
    /// <summary>The number of frames of the main loop to run; Q3_FRAMES_UNLIMITED: until "quit"</summary>
    Frames: Integer;
    /// <summary>No client in the process: only the server (and its bots) runs</summary>
    NoClient: Boolean;
    /// <summary>-cgame: the client of the process runs cgame.qvm (renderer that records, no sound)</summary>
    Cgame: Boolean;
    /// <summary>-glwindow: cgame is drawn with OpenGL in a window (never without this option)</summary>
    GlWindow: Boolean;
    /// <summary>-listen: the server is reached over UDP too (never without this option)</summary>
    Listen: Boolean;
    /// <summary>-help: print the usage and stop</summary>
    Help: Boolean;
  end;

  /// <summary>What a user command needs to know of the client at its frame</summary>
  TQ3CommandContext = record
    /// <summary>cl.serverTime of the command</summary>
    ServerTime: Integer;
    /// <summary>The milliseconds of the frame</summary>
    Milliseconds: Integer;
    /// <summary>cl.cgameUserCmdValue: the weapon cgame has selected</summary>
    Weapon: Integer;
    /// <summary>cl.cgameSensitivity</summary>
    Sensitivity: Single;
    /// <summary>Counts the gamestates: a new one clears the view angles</summary>
    Gamestate: Integer;
    /// <summary>ps.delta_angles[PITCH] of the last snapshot (IN_CenterView)</summary>
    DeltaPitch: Integer;
  end;

implementation

end.
