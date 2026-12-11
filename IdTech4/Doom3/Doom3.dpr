{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 without renderer: loads a map and runs its frames        }
{                                                                              }
{  Doom3 -headless [-frames N] +set fs_basepath <folder> +map <name>           }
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
  DelphiDoom.Doom3.Types in 'DelphiDoom.Doom3.Types.pas',
  DelphiDoom.Doom3.Application in 'DelphiDoom.Doom3.Application.pas';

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
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        Write(AText);
      end;
    LEnvironment.BasePath := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
    // what the engine writes (config.spec) stays apart from the data of the game
    LEnvironment.SavePath := ExtractFilePath(ParamStr(0)) + 'doom3save';
    ExitCode := TD3HeadlessApplication.Run(LArguments, LEnvironment);
  except
    on E: Exception do
    begin
      Writeln('Fatal: ', E.ClassName, ': ', E.Message);
      ExitCode := D3_EXIT_FAILURE;
    end;
  end;
end.
