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
  DelphiDoom.GameHost.Audio.Intf, DelphiDoom.D3Host.Intf;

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

  /// <summary>The PCM output of the machine (the sound card), made only when the program is asked to play</summary>
  TD3SoundDeviceFactory = reference to function: IGameHostPcmOutput;

  /// <summary>Where the mixing of the sound goes besides the counters of the summary</summary>
  TD3SoundOptions = record
    /// <summary>-sound: the sound card (the run goes at the pace of the sound)</summary>
    Device: Boolean;
    /// <summary>-soundrecord: a WAV file of the mixing (empty: none)</summary>
    RecordPath: string;
  end;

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
    /// <summary>The sound card; nil in a program (or a test) that never plays</summary>
    SoundDevice: TD3SoundDeviceFactory;
    /// <summary>The devices of the mixing</summary>
    Sound: TD3SoundOptions;
    /// <summary>
    ///   Sys_GetEvent of the engine when no source of input is given to the engine (a script of events,
    ///   <c>-guievents</c>); nil: the program has no devices (no events)
    /// </summary>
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
