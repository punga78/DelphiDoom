{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - types of game_run                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GameRun.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>What IMcpProcessRunner starts: every value has been checked by the caller</summary>
  TMcpProcessRequest = record
    /// <summary>Full path of the executable</summary>
    Executable: string;
    /// <summary>The arguments, one by one (the runner quotes them)</summary>
    Arguments: TArray<string>;
    /// <summary>The current folder of the program</summary>
    WorkingFolder: string;
    /// <summary>Variables NAME=VALUE that replace or add to those of the server</summary>
    Environment: TArray<string>;
    /// <summary>File that receives the standard output of the program (created or replaced)</summary>
    StandardOutputFile: string;
    /// <summary>File that receives the standard error of the program (created or replaced)</summary>
    StandardErrorFile: string;
    /// <summary>Milliseconds after which the program is ended</summary>
    TimeoutMilliseconds: Cardinal;
  end;

  /// <summary>How a program started by IMcpProcessRunner ended</summary>
  TMcpProcessResult = record
    /// <summary>The exit code of the program (meaningless when TimedOut)</summary>
    ExitCode: Cardinal;
    /// <summary>True when the program was still running at the timeout and was ended</summary>
    TimedOut: Boolean;
    /// <summary>Milliseconds from the start to the end</summary>
    ElapsedMilliseconds: Cardinal;
  end;

  /// <summary>A frame turned into a PNG file by IMcpFrameConverter</summary>
  TMcpFrameImage = record
    /// <summary>The bytes of the PNG (RGBA, every pixel opaque)</summary>
    Png: TBytes;
    /// <summary>Width in pixels</summary>
    Width: Integer;
    /// <summary>Height in pixels</summary>
    Height: Integer;
  end;

  /// <summary>What a run of the game is asked to do; every value has been checked</summary>
  TMcpGameRunSettings = record
    /// <summary>The folder of the data of the run (-data): logs, configuration, frame, state</summary>
    DataFolder: string;
    /// <summary>The configuration file of the run (-config)</summary>
    ConfigFile: string;
    /// <summary>Full path of the IWAD (-iwad)</summary>
    Iwad: string;
    /// <summary>Full paths of the PWADs (-file), in order</summary>
    Files: TArray<string>;
    /// <summary>The map: ExMy or MAPxx</summary>
    Map: string;
    /// <summary>Skill from 1 to 5 (-skill)</summary>
    Skill: Integer;
    /// <summary>Seed of the pilot (-autodemo seed tics)</summary>
    Seed: Integer;
    /// <summary>Tics the pilot plays before the program ends (-autodemo seed tics)</summary>
    Tics: Integer;
    /// <summary>
    ///   The tic of the frame that is written (-framedump tic file); less than Tics for the automatic
    ///   pilot; -1 (with a script or a demo) asks for none
    /// </summary>
    FrameTic: Integer;
    /// <summary>The script of -autoscript (in place of -autodemo), empty for none</summary>
    ScriptFile: string;
    /// <summary>The checked text written in ScriptFile before the game starts</summary>
    ScriptText: string;
    /// <summary>The demo written with -record, empty for none</summary>
    RecordFile: string;
    /// <summary>The demo played with -playdemo (no -warp, no pilot), empty for none</summary>
    PlayFile: string;
    /// <summary>The state of another run the one of this run is compared with, empty for none</summary>
    ExpectedState: string;
    /// <summary>The BMP file of the frame (-framedump)</summary>
    FrameFile: string;
    /// <summary>The file of the state of each tic (-statehash)</summary>
    StateFile: string;
    /// <summary>-devparm (needed for a PWAD with the shareware IWAD)</summary>
    DeveloperMode: Boolean;
  end;

  /// <summary>What the log of the errors of the game says</summary>
  TMcpGameLog = record
    /// <summary>The lines of I_Error (one ends the game)</summary>
    Errors: TArray<string>;
    /// <summary>The lines of I_Warning, without those about missing files</summary>
    Warnings: TArray<string>;
    /// <summary>The files W_AddFile did not find: the game goes on without them</summary>
    MissingFiles: TArray<string>;
  end;

  /// <summary>The last line of the state written by -statehash</summary>
  TMcpGameState = record
    /// <summary>False when the file has no line of a tic</summary>
    Found: Boolean;
    /// <summary>Lines of tics in the file</summary>
    TicCount: Integer;
    /// <summary>The tic of the last line</summary>
    Tic: Integer;
    /// <summary>Position of the first player, map units</summary>
    X: Integer;
    /// <summary>Position of the first player, map units</summary>
    Y: Integer;
    /// <summary>Health of the first player</summary>
    Health: Integer;
    /// <summary>Tics of the level (leveltime)</summary>
    LevelTime: Integer;
    /// <summary>The hash of the whole state at the last tic</summary>
    Hash: string;
  end;

  /// <summary>What the pilot of -autoscript says it did</summary>
  TMcpPilotReport = record
    /// <summary>True when every step of the script was done</summary>
    Completed: Boolean;
    /// <summary>The tic the script ended at, -1 when the report does not say</summary>
    EndTic: Integer;
    /// <summary>The lines of the report</summary>
    Lines: TArray<string>;
  end;

implementation

end.
