{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 without renderer: loads a map and runs its frames        }
{                                                                              }
{  Doom3 -headless [-frames N] [-sound] [-soundrecord <file.wav>]              }
{         +set fs_basepath <folder> +map <name>                                }
{  Doom3 -viewmap +set fs_basepath <folder> +map <name>                       }
{  Doom3 -record <file> [-frames N] [-from F] +set fs_basepath <folder> +map   }
{  Doom3 -glwindow [-frames N] [-events <file>] +set fs_basepath <folder>      }
{         +map <name>: without -events the keyboard and the mouse play         }
{                                                                              }
{  The program links units derived from the Doom 3 GPL source code, so it is   }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License.                                                               }
{                                                                              }
{******************************************************************************}
program Doom3;

{$APPTYPE CONSOLE}

{$R 'Doom3_Icon.res' 'Doom3_Icon.rc'}

uses
  System.SysUtils,
  DelphiDoom.Clock.Factory,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.GameHost.Audio.Intf,
  // the sound card is named here only (-sound)
  DelphiDoom.GameHost.Factory,
  DelphiDoom.Doom3.Types in 'DelphiDoom.Doom3.Types.pas',
  DelphiDoom.Doom3.Application in 'DelphiDoom.Doom3.Application.pas',
  DelphiDoom.Doom3.AICombatSummary in 'DelphiDoom.Doom3.AICombatSummary.pas',
  DelphiDoom.Doom3.View.CommandLine in 'DelphiDoom.Doom3.View.CommandLine.pas',
  DelphiDoom.Doom3.View.Screen.Intf in 'DelphiDoom.Doom3.View.Screen.Intf.pas',
  DelphiDoom.Doom3.View.Application in 'DelphiDoom.Doom3.View.Application.pas',
  DelphiDoom.Doom3.Render.CommandLine in 'DelphiDoom.Doom3.Render.CommandLine.pas',
  DelphiDoom.Doom3.RecordApplication in 'DelphiDoom.Doom3.RecordApplication.pas',
  DelphiDoom.D3Backend.GlContext.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.Doom3.GlWindowApplication in 'DelphiDoom.Doom3.GlWindowApplication.pas',
  DelphiDoom.D3Host.InputFeed.Intf,
  // the window, OpenGL, the keyboard and the mouse are named here only
  DelphiDoom.Input.Factory,
  DelphiDoom.D3Backend.GlDevice,
  DelphiDoom.Doom3.View.Gl.Screen in 'DelphiDoom.Doom3.View.Gl.Screen.pas',
  DelphiDoom.Doom3.GlWindowInput.Intf in 'DelphiDoom.Doom3.GlWindowInput.Intf.pas',
  DelphiDoom.Doom3.GlWindowInput in 'DelphiDoom.Doom3.GlWindowInput.pas',
  DelphiDoom.Doom3.Render.GlWindow in 'DelphiDoom.Doom3.Render.GlWindow.pas';

var
  LArguments: TArray<string>;
  LIndex: Integer;
  LEnvironment: TD3EngineEnvironment;

begin
{$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}
  SetLength(LArguments, ParamCount);
  for LIndex := 1 to ParamCount do
    LArguments[LIndex - 1] := ParamStr(LIndex);
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TClockFactory.CreateClock(nil);
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.SoundDevice :=
      function: IGameHostPcmOutput
      begin
        Result := TGameHostFactory.CreatePcmOutput;
      end;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        Write(AText);
      end;
    LEnvironment.BasePath := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
    // what the engine writes (config.spec) stays apart from the data of the game
    LEnvironment.SavePath := ExtractFilePath(ParamStr(0)) + 'doom3save';
    if TD3ViewCommandLine.IsRequested(LArguments) then
      ExitCode := TD3ViewApplication.Run(LArguments, LEnvironment,
        function(const ATitle: string; const AWidth, AHeight: Integer): ID3ViewScreen
        begin
          Result := TD3ViewGlScreen.Create(ATitle, AWidth, AHeight);
        end)
    else if TD3RenderCommandLine.RequestedMode(LArguments) = TD3RenderMode.GlWindow then
      ExitCode := TD3GlWindowApplication.Run(LArguments, LEnvironment,
        function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext
        begin
          Result := TD3RenderGlWindow.Create(ATitle, AWidth, AHeight);
        end,
        function: ID3GlDevice
        begin
          Result := TD3GlDevice.Create;
        end,
        function(const AContext: ID3GlContext): ID3InputFeed
        var
          LWindow: ID3GlWindowInput;
        begin
          Result := nil;
          if Supports(AContext, ID3GlWindowInput, LWindow) then
            Result := TD3GlWindowInput.Create(TInputFactory.CreateWindowsKeyboard, TInputFactory.CreateWindowsMouse,
              LWindow);
        end)
    else if TD3RenderCommandLine.RequestedMode(LArguments) = TD3RenderMode.Recording then
      ExitCode := TD3RecordApplication.Run(LArguments, LEnvironment)
    else
      ExitCode := TD3HeadlessApplication.Run(LArguments, LEnvironment);
  except
    on E: Exception do
    begin
      Writeln('Fatal: ', E.ClassName, ': ', E.Message);
      ExitCode := D3_EXIT_FAILURE;
    end;
  end;
end.
