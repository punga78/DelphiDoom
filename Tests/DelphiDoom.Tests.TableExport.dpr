{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the TableExport library (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.TableExport;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.TableExport.Types in '..\IdTech1\TableExport\DelphiDoom.TableExport.Types.pas',
  DelphiDoom.TableExport.Intf in '..\IdTech1\TableExport\DelphiDoom.TableExport.Intf.pas',
  DelphiDoom.TableExport.Text in '..\IdTech1\TableExport\DelphiDoom.TableExport.Text.pas',
  DelphiDoom.TableExport.Profile in '..\IdTech1\TableExport\DelphiDoom.TableExport.Profile.pas',
  DelphiDoom.TableExport.Profiles in '..\IdTech1\TableExport\DelphiDoom.TableExport.Profiles.pas',
  DelphiDoom.TableExport.IndentedText in '..\IdTech1\TableExport\DelphiDoom.TableExport.IndentedText.pas',
  DelphiDoom.TableExport.StateChain in '..\IdTech1\TableExport\DelphiDoom.TableExport.StateChain.pas',
  DelphiDoom.TableExport.DehWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.DehWriter.pas',
  DelphiDoom.TableExport.CsvWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.CsvWriter.pas',
  DelphiDoom.TableExport.ActorDefWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.ActorDefWriter.pas',
  DelphiDoom.TableExport.WeaponDefWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.WeaponDefWriter.pas',
  DelphiDoom.TableExport.StateOwnersWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.StateOwnersWriter.pas',
  DelphiDoom.TableExport.PascalWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.PascalWriter.pas',
  DelphiDoom.TableExport.Factory in '..\IdTech1\TableExport\DelphiDoom.TableExport.Factory.pas',
  DelphiDoom.TableExport.DataFormat in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataFormat.pas',
  DelphiDoom.TableExport.DataTables in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataTables.pas',
  DelphiDoom.TableExport.DataWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataWriter.pas',
  DelphiDoom.TableExport.DataReader in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataReader.pas',
  DelphiDoom.TableExport.DataComparer in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataComparer.pas',
  DelphiDoom.TableExport.DataFiles.Intf in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataFiles.Intf.pas',
  DelphiDoom.TableExport.DataTool.Intf in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataTool.Intf.pas',
  DelphiDoom.TableExport.DataTool in '..\IdTech1\TableExport\DelphiDoom.TableExport.DataTool.pas',
  DelphiDoom.TableExport.InfoDataProfile in '..\IdTech1\TableExport\DelphiDoom.TableExport.InfoDataProfile.pas',
  DelphiDoom.TableExport.InfoDataProfiles in '..\IdTech1\TableExport\DelphiDoom.TableExport.InfoDataProfiles.pas',
  DelphiDoom.TableExport.InfoDataWriter in '..\IdTech1\TableExport\DelphiDoom.TableExport.InfoDataWriter.pas',
  DelphiDoom.Tests.TableExport.Fakes in 'Source\DelphiDoom.Tests.TableExport.Fakes.pas',
  DelphiDoom.Tests.TableExport.Text in 'Source\DelphiDoom.Tests.TableExport.Text.pas',
  DelphiDoom.Tests.TableExport.Profiles in 'Source\DelphiDoom.Tests.TableExport.Profiles.pas',
  DelphiDoom.Tests.TableExport.StateChain in 'Source\DelphiDoom.Tests.TableExport.StateChain.pas',
  DelphiDoom.Tests.TableExport.DehWriter in 'Source\DelphiDoom.Tests.TableExport.DehWriter.pas',
  DelphiDoom.Tests.TableExport.CsvWriter in 'Source\DelphiDoom.Tests.TableExport.CsvWriter.pas',
  DelphiDoom.Tests.TableExport.ActorDefWriter in 'Source\DelphiDoom.Tests.TableExport.ActorDefWriter.pas',
  DelphiDoom.Tests.TableExport.WeaponDefWriter in 'Source\DelphiDoom.Tests.TableExport.WeaponDefWriter.pas',
  DelphiDoom.Tests.TableExport.StateOwnersWriter in 'Source\DelphiDoom.Tests.TableExport.StateOwnersWriter.pas',
  DelphiDoom.Tests.TableExport.PascalWriter in 'Source\DelphiDoom.Tests.TableExport.PascalWriter.pas',
  DelphiDoom.Tests.TableExport.DataFormat in 'Source\DelphiDoom.Tests.TableExport.DataFormat.pas',
  DelphiDoom.Tests.TableExport.DataTables in 'Source\DelphiDoom.Tests.TableExport.DataTables.pas',
  DelphiDoom.Tests.TableExport.DataWriter in 'Source\DelphiDoom.Tests.TableExport.DataWriter.pas',
  DelphiDoom.Tests.TableExport.DataReader in 'Source\DelphiDoom.Tests.TableExport.DataReader.pas',
  DelphiDoom.Tests.TableExport.DataComparer in 'Source\DelphiDoom.Tests.TableExport.DataComparer.pas',
  DelphiDoom.Tests.TableExport.DataTool in 'Source\DelphiDoom.Tests.TableExport.DataTool.pas',
  DelphiDoom.Tests.TableExport.DataSounds in 'Source\DelphiDoom.Tests.TableExport.DataSounds.pas',
  DelphiDoom.Tests.TableExport.DataNames in 'Source\DelphiDoom.Tests.TableExport.DataNames.pas',
  DelphiDoom.Tests.TableExport.InfoDataWriter in 'Source\DelphiDoom.Tests.TableExport.InfoDataWriter.pas',
  DelphiDoom.Dehacked.GameData in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.GameData.pas',
  DelphiDoom.Dehacked.Data.Doom in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Data.Doom.pas',
  DelphiDoom.Dehacked.Data.Heretic in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Data.Heretic.pas',
  DelphiDoom.Dehacked.Data.Hexen in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Data.Hexen.pas',
  DelphiDoom.Dehacked.Data.Strife in '..\IdTech1\Dehacked\DelphiDoom.Dehacked.Data.Strife.pas',
  DelphiDoom.Tests.Shared.Files in 'Source\DelphiDoom.Tests.Shared.Files.pas',
  DelphiDoom.Tests.TableExport.FlagCoverage in 'Source\DelphiDoom.Tests.TableExport.FlagCoverage.pas',
  DelphiDoom.Tests.TableExport.FlagGuard in 'Source\DelphiDoom.Tests.TableExport.FlagGuard.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.FailsOnNoAsserts := False;

    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);
    NUnitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    Results := Runner.Execute;
    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

{$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
{$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
