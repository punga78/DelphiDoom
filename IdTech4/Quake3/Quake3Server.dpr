{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III Arena / OpenArena dedicated server, console program   }
{  (the client of the process speaks to the server on a wire in memory; UDP    }
{  only with -listen or "connect"; a window and the sound effects only with    }
{  -cgame -glwindow)                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program Quake3Server;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Clock.Intf,
  DelphiDoom.Clock.TimerResolutionLease.Intf,
  DelphiDoom.Clock.Factory,
  DelphiDoom.Platform.WindowsClipboard,
  DelphiDoom.GameHost.Audio.Intf,
  DelphiDoom.GameHost.Win.PcmOutput,
  DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.Clock.Intf,
  DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Application,
  DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Quake3.Screen.Gl,
  DelphiDoom.Net.Datagram.WinsockUdp,
  DelphiDoom.Net.Datagram6.WinsockUdp,
  DelphiDoom.Net.Http.Client,
  DelphiDoom.Quake3.Joystick.Windows;

var
  LArguments: TArray<string>;
  LIndex: Integer;
  LTimer: ITimerResolutionLease;
  LSoundOutput: IGameHostPcmOutput;
begin
{$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}
  SetLength(LArguments, ParamCount);
  for LIndex := 1 to ParamCount do
    LArguments[LIndex - 1] := ParamStr(LIndex);
  // the only place that can open the sound device; only "-glwindow" does, unless "+set s_initsound 0"
  LSoundOutput := TGameHostWinPcmOutput.Create;
  // a timer of 1 ms, so that the loop wakes up close to when a frame of the server is due
  LTimer := TClockFactory.AcquireTimerResolution(1);
  try
    ExitCode := TQ3Application.Run(LArguments, TQ3ClockAdapter.Create(TClockFactory.CreateClock(nil)),
      procedure(AText: string)
      begin
        Write(AText);
      end,
      // the only place that can open a window, and only "-glwindow" asks for it
      function(const AEvents: IGameHostEventSink): IQ3Screen
      begin
        Result := TQ3GlScreen.Create('DelphiDoom - Quake III', Q3_SCREEN_WIDTH, Q3_SCREEN_HEIGHT, AEvents);
      end,
      // Ctrl+V in the console of the window
      TWindowsClipboardText.Create, LSoundOutput,
      // the only place that can open a socket, and only "-listen" or "connect" ask for it
      TWinsockUdp.Create,
      // the only place that can fetch from the web, and only a server with sv_dlURL and "cl_allowDownload 1" ask for it
      TNetHttpClient.Create,
      // IPv6 as a second network: a failure to open its socket leaves the program on IPv4
      TWinsockUdp6.Create,
      // the only place that can read a joystick, and only "-glwindow" with "in_joystick 1" does
      TQ3WindowsJoystickSystem.Create);
  except
    on E: Exception do
    begin
      Writeln('Fatal: ', E.ClassName, ': ', E.Message);
      ExitCode := Q3_EXIT_FAILURE;
    end;
  end;
  LSoundOutput := nil;
  LTimer := nil;
end.
