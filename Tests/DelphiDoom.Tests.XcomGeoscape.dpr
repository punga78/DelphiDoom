{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom geoscape library (DUnitX)                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later: see           }
{  Games\Xcom\Formats\README.md)                                                  }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.XcomGeoscape;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Tests.XcomGeoscape.World in 'Source\DelphiDoom.Tests.XcomGeoscape.World.pas',
  DelphiDoom.Tests.XcomGeoscape.GameRules in 'Source\DelphiDoom.Tests.XcomGeoscape.GameRules.pas',
  DelphiDoom.Tests.XcomGeoscape.Host in 'Source\DelphiDoom.Tests.XcomGeoscape.Host.pas',
  DelphiDoom.Tests.XcomGeoscape.Funding in 'Source\DelphiDoom.Tests.XcomGeoscape.Funding.pas',
  DelphiDoom.Tests.XcomGeoscape.BaseViewParity in 'Source\DelphiDoom.Tests.XcomGeoscape.BaseViewParity.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeParity in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeParity.pas',
  DelphiDoom.Tests.XcomGeoscape.Globe in 'Source\DelphiDoom.Tests.XcomGeoscape.Globe.pas',
  DelphiDoom.Tests.XcomBasescape.Names in 'Source\DelphiDoom.Tests.XcomBasescape.Names.pas',
  DelphiDoom.Tests.XcomBasescape.SpaceText in 'Source\DelphiDoom.Tests.XcomBasescape.SpaceText.pas',
  DelphiDoom.Tests.XcomBasescape.TransferFilter in 'Source\DelphiDoom.Tests.XcomBasescape.TransferFilter.pas',
  DelphiDoom.Tests.XcomEngine.World in 'Source\DelphiDoom.Tests.XcomEngine.World.pas',
  DelphiDoom.Tests.XcomGeoscape.Popups in 'Source\DelphiDoom.Tests.XcomGeoscape.Popups.pas',
  DelphiDoom.Tests.XcomGeoscape.TransferStates in 'Source\DelphiDoom.Tests.XcomGeoscape.TransferStates.pas',
  DelphiDoom.Tests.XcomGeoscape.Events in 'Source\DelphiDoom.Tests.XcomGeoscape.Events.pas',
  DelphiDoom.Tests.XcomGeoscape.MonthlyReportState in 'Source\DelphiDoom.Tests.XcomGeoscape.MonthlyReportState.pas',
  DelphiDoom.Tests.XcomGeoscape.MissionLauncher in 'Source\DelphiDoom.Tests.XcomGeoscape.MissionLauncher.pas',
  DelphiDoom.Tests.XcomGeoscape.GraphScale in 'Source\DelphiDoom.Tests.XcomGeoscape.GraphScale.pas',
  DelphiDoom.Tests.XcomGeoscape.BaseDefense in 'Source\DelphiDoom.Tests.XcomGeoscape.BaseDefense.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeDetail in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeDetail.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeNightShade in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeNightShade.pas',
  DelphiDoom.Tests.XcomGeoscape.TintPixel in 'Source\DelphiDoom.Tests.XcomGeoscape.TintPixel.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeLight in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeLight.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeNoise in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeNoise.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeAtmosphere in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeAtmosphere.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeCityLights in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeCityLights.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeClouds in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeClouds.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeFinish in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeFinish.pas',
  DelphiDoom.Tests.XcomGeoscape.OptionsHost in 'Source\DelphiDoom.Tests.XcomGeoscape.OptionsHost.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeFinishLayers in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeFinishLayers.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeGlide in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeGlide.pas',
  DelphiDoom.Tests.XcomGeoscape.FlightSmoother in 'Source\DelphiDoom.Tests.XcomGeoscape.FlightSmoother.pas',
  DelphiDoom.Tests.XcomGeoscape.GlobeSmoothing in 'Source\DelphiDoom.Tests.XcomGeoscape.GlobeSmoothing.pas';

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

