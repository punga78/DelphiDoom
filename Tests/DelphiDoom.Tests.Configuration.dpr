{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the configuration library (DUnitX)                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Configuration;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Configuration.Types in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Types.pas',
  DelphiDoom.Configuration.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Intf.pas',
  DelphiDoom.Configuration.ConfigurationDocument.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationDocument.Intf.pas',
  DelphiDoom.Configuration.ConfigurationItem.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationItem.Intf.pas',
  DelphiDoom.Configuration.ConfigurationResetSink.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationResetSink.Intf.pas',
  DelphiDoom.Configuration.ConfigurationTable.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationTable.Intf.pas',
  DelphiDoom.Configuration.ConfigurationTableStore.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationTableStore.Intf.pas',
  DelphiDoom.Configuration.ConfigurationValueAccess.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationValueAccess.Intf.pas',
  DelphiDoom.Configuration.ConfigurationWriter.Intf in '..\Framework\Base\Configuration\DelphiDoom.Configuration.ConfigurationWriter.Intf.pas',
  DelphiDoom.Configuration.Values in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Values.pas',
  DelphiDoom.Configuration.Document in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Document.pas',
  DelphiDoom.Configuration.Writer in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Writer.pas',
  DelphiDoom.Configuration.Format in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Format.pas',
  DelphiDoom.Configuration.Item in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Item.pas',
  DelphiDoom.Configuration.Table in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Table.pas',
  DelphiDoom.Configuration.TableStore in '..\Framework\Base\Configuration\DelphiDoom.Configuration.TableStore.pas',
  DelphiDoom.Configuration.Factory in '..\Framework\Base\Configuration\DelphiDoom.Configuration.Factory.pas',
  DelphiDoom.Engine.Configuration.Defs.Types in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Defs.Types.pas',
  DelphiDoom.Engine.Configuration.Locations.Types in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Types.pas',
  DelphiDoom.Engine.Configuration.Locations.Intf in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.Intf.pas',
  DelphiDoom.Engine.Configuration.Global in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Global.pas',
  DelphiDoom.Engine.Configuration.Rows in '..\IdTech1\Base\DelphiDoom.Engine.Configuration.Rows.pas',
  DelphiDoom.Tests.Configuration.Values in 'Source\DelphiDoom.Tests.Configuration.Values.pas',
  DelphiDoom.Tests.Configuration.Format in 'Source\DelphiDoom.Tests.Configuration.Format.pas',
  DelphiDoom.Tests.Configuration.Fakes in 'Source\DelphiDoom.Tests.Configuration.Fakes.pas',
  DelphiDoom.Tests.Configuration.Legacy in 'Source\DelphiDoom.Tests.Configuration.Legacy.pas',
  DelphiDoom.Tests.Configuration.Table in 'Source\DelphiDoom.Tests.Configuration.Table.pas',
  DelphiDoom.Tests.Configuration.Parity in 'Source\DelphiDoom.Tests.Configuration.Parity.pas',
  DelphiDoom.Tests.Configuration.EngineRows in 'Source\DelphiDoom.Tests.Configuration.EngineRows.pas';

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
