{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - what the executable does                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Application;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.Quake3.Clock.Intf, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Http.Intf, DelphiDoom.Quake3.Joystick.Intf;

type
  /// <summary>
  ///   Quake3Server.exe without the process around it: parse the command line, assemble the server, run it and
  ///   give the exit code. The clock and the writer come from outside so that a test runs it on a manual clock
  /// </summary>
  TQ3Application = class sealed
  public
    /// <summary>
    ///   Exit codes in DelphiDoom.Quake3.Types (Q3_EXIT_*). AScreenOpener serves "-glwindow": without it the
    ///   option fails. AClipboard serves the paste of its console: without it nothing is pasted. ASoundOutput
    ///   plays the sound effects of "-glwindow": without it nothing is heard. AUdp is the network of "-listen"
    ///   and "connect": without it no socket is ever opened. AHttp is the web the paks are fetched from when a server gives
    ///   sv_dlURL: without it they come only from the server. A "vid_restart" that changes fs_game ends the program and
    ///   starts it again with the "set" lines of the command line and the new fs_game (TQ3CommandLine.RestartCommands).
    ///   AJoystick is the joystick API of "-glwindow": without it no joystick is ever read
    /// </summary>
    class function Run(const AArguments: array of string; const AClock: IQ3Clock;
      const AWriter: TProc<string>; const AScreenOpener: TQ3ScreenOpener = nil;
      const AClipboard: IClipboardText = nil; const ASoundOutput: IGameHostPcmOutput = nil;
      const AUdp: INetUdp = nil; const AHttp: INetHttp = nil; const AUdp6: INetUdp6 = nil;
      const AJoystick: IQ3JoystickSystem = nil): Integer; static;
  end;

implementation

uses
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DedicatedServer;

{ TQ3Application }

class function TQ3Application.Run(const AArguments: array of string; const AClock: IQ3Clock;
  const AWriter: TProc<string>; const AScreenOpener: TQ3ScreenOpener; const AClipboard: IClipboardText;
  const ASoundOutput: IGameHostPcmOutput; const AUdp: INetUdp; const AHttp: INetHttp;
  const AUdp6: INetUdp6; const AJoystick: IQ3JoystickSystem): Integer;
var
  LOptions: TQ3ProgramOptions;
  LError, LLine: string;
  LServer: TQ3DedicatedServer;
  LRestart: Boolean;
  LGame: string;
begin
  if not TQ3CommandLine.Parse(AArguments, LOptions, LError) then
  begin
    AWriter(LError + #10#10);
    for LLine in TQ3CommandLine.Usage do
      AWriter(LLine + #10);
    Exit(Q3_EXIT_USAGE);
  end;
  if LOptions.Help then
  begin
    for LLine in TQ3CommandLine.Usage do
      AWriter(LLine + #10);
    Exit(Q3_EXIT_OK);
  end;
  repeat
    LRestart := False;
    try
      LServer := TQuake3Factory.CreateDedicatedServer(LOptions, AClock, AWriter, AScreenOpener, AClipboard,
        ASoundOutput, AUdp, AHttp, AUdp6, AJoystick);
    except
      on E: Exception do
      begin
        AWriter('Fatal: ' + E.Message + #10);
        Exit(Q3_EXIT_FAILURE);
      end;
    end;
    try
      Result := LServer.Run;
      LRestart := LServer.Parts.RestartRequested;
      LGame := LServer.Parts.RestartGame;
    finally
      LServer.Free;
    end;
    // vid_restart after a change of fs_game: everything that read the files starts again on the new folder
    if LRestart then
      LOptions.Commands := TQ3CommandLine.RestartCommands(LOptions.Commands, LGame);
  until not LRestart;
end;

end.
