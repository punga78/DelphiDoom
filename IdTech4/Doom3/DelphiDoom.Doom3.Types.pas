{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - shared types                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Types;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf,
  DelphiDoom.D3Host.Intf;

const
  /// <summary>The program ran what it was asked</summary>
  D3_EXIT_OK = 0;
  /// <summary>The map or the engine failed</summary>
  D3_EXIT_FAILURE = 1;
  /// <summary>The command line is wrong</summary>
  D3_EXIT_USAGE = 2;

type
  /// <summary>Where the program writes what the engine prints</summary>
  TD3OutputProc = reference to procedure(const AText: string);

  /// <summary>What the program gives to the engine: the machine it runs on</summary>
  TD3EngineEnvironment = record
    Clock: IClock;
    Disk: IGameDisk;
    DiskWriter: IGameDiskWriter;
    Output: TD3OutputProc;
    /// <summary>Default of <c>fs_basepath</c></summary>
    BasePath: string;
    /// <summary>Default of <c>fs_savepath</c></summary>
    SavePath: string;
    /// <summary>Sys_GetEvent of the engine; nil: the program has no devices (no events)</summary>
    Events: ID3EventSource;
  end;

  /// <summary>
  ///   <c>Sys_Quit</c> and <c>Sys_Error</c>: the engine does not return from them; the program leaves with the code
  ///   when the exception reaches it
  /// </summary>
  ED3ProgramExit = class(Exception)
  strict private
    FExitCode: Integer;
  public
    /// <summary>With the exit code of the program</summary>
    constructor Create(const AExitCode: Integer; const AMessage: string);
    /// <summary>The exit code of the program</summary>
    property ExitCode: Integer read FExitCode;
  end;

implementation

constructor ED3ProgramExit.Create(const AExitCode: Integer; const AMessage: string);
begin
  inherited Create(AMessage);
  FExitCode := AExitCode;
end;

end.
