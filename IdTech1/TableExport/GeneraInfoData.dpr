{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the generator of the unit with the data   }
{  of the information tables of a game (issue #272, slice 4)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program GeneraInfoData;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.IOUtils,
  DelphiDoom.TableExport.Types in 'DelphiDoom.TableExport.Types.pas',
  DelphiDoom.TableExport.Intf in 'DelphiDoom.TableExport.Intf.pas',
  DelphiDoom.TableExport.Profile in 'DelphiDoom.TableExport.Profile.pas',
  DelphiDoom.TableExport.Profiles in 'DelphiDoom.TableExport.Profiles.pas',
  DelphiDoom.TableExport.Text in 'DelphiDoom.TableExport.Text.pas',
  DelphiDoom.TableExport.DataFormat in 'DelphiDoom.TableExport.DataFormat.pas',
  DelphiDoom.TableExport.DataTables in 'DelphiDoom.TableExport.DataTables.pas',
  DelphiDoom.TableExport.DataReader in 'DelphiDoom.TableExport.DataReader.pas',
  DelphiDoom.TableExport.InfoDataProfile in 'DelphiDoom.TableExport.InfoDataProfile.pas',
  DelphiDoom.TableExport.InfoDataWriter in 'DelphiDoom.TableExport.InfoDataWriter.pas',
  DelphiDoom.TableExport.DataFiles.Intf in 'DelphiDoom.TableExport.DataFiles.Intf.pas',
  DelphiDoom.TableExport.DataTool.Intf in 'DelphiDoom.TableExport.DataTool.Intf.pas',
  DelphiDoom.TableExport.Factory in 'DelphiDoom.TableExport.Factory.pas';

const
  EXIT_OK = 0;
  EXIT_USAGE = 1;
  EXIT_ERROR = 2;
  SUsage =
    'GeneraInfoData <Doom|Heretic|Hexen|Strife> <file.ddtables> <unit.pas>'#13#10 +
    '  writes the unit DelphiDoom.<Game>.InfoData with the tables of the file, one record per line';

type
  /// <summary>The command of the tool: from a DDTABLES file to a Pascal unit</summary>
  TGeneraInfoDataProgram = class sealed
  public
    /// <summary>Runs the command of the command line and returns the exit code</summary>
    class function Run: Integer; static;
  end;

class function TGeneraInfoDataProgram.Run: Integer;
var
  LGame: TExportGame;
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LSounds: IExportSoundSource;
  LEnums: IExportEnumNames;
  LWriter: IExportInfoDataWriter;
  LText: string;
begin
  if (ParamCount <> 3) or (not TExportProfiles.TryFromName(ParamStr(1), LGame)) then
  begin
    Writeln(SUsage);
    Exit(EXIT_USAGE);
  end;
  LReader := TExportDataReader.Create;
  try
    LReader.Read(TFile.ReadAllText(ParamStr(2), TEncoding.UTF8), LThings, LStates, LSounds, LEnums);
  finally
    LReader.Free;
  end;
  // the sections NAMES of the file (issue #272, slice 7) give the checks of the enumerations of the game
  LWriter := TTableExportFactory.CreateInfoDataWriter(LGame, LThings, LStates, LSounds, LEnums);
  LText := LWriter.Write('DelphiDoom.' + TExportProfiles.ForGame(LGame).GameName + '.InfoData',
    ExtractFileName(ParamStr(2)));
  // UTF-8 without a byte order mark, as the other files of the tables
  TFile.WriteAllBytes(ParamStr(3), TEncoding.UTF8.GetBytes(LText));
  Writeln(Format('%s: %d sprites, %d states, %d things, %d sounds, %d songs',
    [ParamStr(3), LStates.SpriteCount, LStates.Count, LThings.Count, LSounds.SoundCount, LSounds.MusicCount]));
  Result := EXIT_OK;
end;

begin
  try
    ExitCode := TGeneraInfoDataProgram.Run;
  except
    on E: Exception do
    begin
      Writeln('GeneraInfoData: ', E.Message);
      ExitCode := EXIT_ERROR;
    end;
  end;
end.
