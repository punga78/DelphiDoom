{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the script host library (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.ScriptHost;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  ps_defs in '..\Framework\Scripting\PascalScript\ps_defs.pas',
  ps_keywords in '..\Framework\Scripting\PascalScript\ps_keywords.pas',
  ps_utils in '..\Framework\Scripting\PascalScript\ps_utils.pas',
  ps_compiler in '..\Framework\Scripting\PascalScript\ps_compiler.pas',
  uPSPreProcessor in '..\Framework\Scripting\PascalScript\uPSPreProcessor.pas',
  ps_runtime in '..\Framework\Scripting\PascalScript\ps_runtime.pas',
  DelphiDoom.MathCore.Types in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.Types.pas',
  DelphiDoom.MathCore.Intf in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.Intf.pas',
  DelphiDoom.MathCore.EntropySource.Intf in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.EntropySource.Intf.pas',
  DelphiDoom.MathCore.StringHashTable.Intf in '..\Framework\Matematica\GameMath\DelphiDoom.MathCore.StringHashTable.Intf.pas',
  DelphiDoom.Logging.Types in '..\Framework\Base\Logging\DelphiDoom.Logging.Types.pas',
  DelphiDoom.Logging.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.Intf.pas',
  DelphiDoom.Logging.LogSink.Intf in '..\Framework\Base\Logging\DelphiDoom.Logging.LogSink.Intf.pas',
  DelphiDoom.Logging.Log in '..\Framework\Base\Logging\DelphiDoom.Logging.Log.pas',
  DelphiDoom.Logging.Recorder in '..\Framework\Base\Logging\DelphiDoom.Logging.Recorder.pas',
  DelphiDoom.Logging.Factory in '..\Framework\Base\Logging\DelphiDoom.Logging.Factory.pas',
  DelphiDoom.ScriptHost.Types in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Types.pas',
  DelphiDoom.ScriptHost.Intf in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Intf.pas',
  DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf in '..\Framework\Scripting\ScriptHost\Functions\DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf.pas',
  DelphiDoom.ScriptHost.ScriptFunctionRegistry.Intf in '..\Framework\Scripting\ScriptHost\Functions\DelphiDoom.ScriptHost.ScriptFunctionRegistry.Intf.pas',
  DelphiDoom.ScriptHost.ScriptFunctionSection.Intf in '..\Framework\Scripting\ScriptHost\Functions\DelphiDoom.ScriptHost.ScriptFunctionSection.Intf.pas',
  DelphiDoom.ScriptHost.FunctionList in '..\Framework\Scripting\ScriptHost\Functions\DelphiDoom.ScriptHost.FunctionList.pas',
  DelphiDoom.ScriptHost.Registry in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Registry.pas',
  DelphiDoom.ScriptHost.CallbackGroup in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.CallbackGroup.pas',
  DelphiDoom.ScriptHost.Defines in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Defines.pas',
  DelphiDoom.ScriptHost.Source.Intf in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Source.Intf.pas',
  DelphiDoom.ScriptHost.Services.Intf in '..\Framework\Scripting\ScriptHost\Services\DelphiDoom.ScriptHost.Services.Intf.pas',
  DelphiDoom.ScriptHost.Services in '..\Framework\Scripting\ScriptHost\Services\DelphiDoom.ScriptHost.Services.pas',
  DelphiDoom.ScriptHost.Classes.Intf in '..\Framework\Scripting\ScriptHost\Classes\DelphiDoom.ScriptHost.Classes.Intf.pas',
  DelphiDoom.ScriptHost.Classes.Descriptor in '..\Framework\Scripting\ScriptHost\Classes\DelphiDoom.ScriptHost.Classes.Descriptor.pas',
  DelphiDoom.ScriptHost.Classes.Catalog in '..\Framework\Scripting\ScriptHost\Classes\DelphiDoom.ScriptHost.Classes.Catalog.pas',
  DelphiDoom.ScriptHost.Constants.Intf in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.Constants.Intf.pas',
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.ScriptConstantTable.Intf.pas',
  DelphiDoom.ScriptHost.Constants.Basic in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.Constants.Basic.pas',
  DelphiDoom.ScriptHost.Constants.Chain in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.Constants.Chain.pas',
  DelphiDoom.ScriptHost.Constants.Compiler in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.Constants.Compiler.pas',
  DelphiDoom.ScriptHost.Constants.Generalized in '..\Framework\Scripting\ScriptHost\Constants\DelphiDoom.ScriptHost.Constants.Generalized.pas',
  DelphiDoom.ScriptHost.System.Intf in '..\Framework\Scripting\ScriptHost\System\DelphiDoom.ScriptHost.System.Intf.pas',
  DelphiDoom.ScriptHost.ScriptSystemConsole.Intf in '..\Framework\Scripting\ScriptHost\System\DelphiDoom.ScriptHost.ScriptSystemConsole.Intf.pas',
  DelphiDoom.ScriptHost.ScriptSystemEnvironment.Intf in '..\Framework\Scripting\ScriptHost\System\DelphiDoom.ScriptHost.ScriptSystemEnvironment.Intf.pas',
  DelphiDoom.ScriptHost.ScriptSystemFunctions.Intf in '..\Framework\Scripting\ScriptHost\System\DelphiDoom.ScriptHost.ScriptSystemFunctions.Intf.pas',
  DelphiDoom.ScriptHost.System.Functions in '..\Framework\Scripting\ScriptHost\System\DelphiDoom.ScriptHost.System.Functions.pas',
  DelphiDoom.ScriptHost.Fixed.Functions in '..\Framework\Scripting\ScriptHost\Functions\DelphiDoom.ScriptHost.Fixed.Functions.pas',
  DelphiDoom.ScriptHost.Variables.Types in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.Variables.Types.pas',
  DelphiDoom.ScriptHost.Variables.Intf in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.Variables.Intf.pas',
  DelphiDoom.ScriptHost.ScriptVariablesFailure.Intf in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.ScriptVariablesFailure.Intf.pas',
  DelphiDoom.ScriptHost.ScriptVariablesFiles.Intf in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.ScriptVariablesFiles.Intf.pas',
  DelphiDoom.ScriptHost.Variables.HashTable in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.Variables.HashTable.pas',
  DelphiDoom.ScriptHost.Variables.HashList in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.Variables.HashList.pas',
  DelphiDoom.ScriptHost.Variables in '..\Framework\Scripting\ScriptHost\Variables\DelphiDoom.ScriptHost.Variables.pas',
  DelphiDoom.ScriptHost.Events.Table in '..\Framework\Scripting\ScriptHost\Events\DelphiDoom.ScriptHost.Events.Table.pas',
  DelphiDoom.ScriptHost.Events.Intf in '..\Framework\Scripting\ScriptHost\Events\DelphiDoom.ScriptHost.Events.Intf.pas',
  DelphiDoom.ScriptHost.Events in '..\Framework\Scripting\ScriptHost\Events\DelphiDoom.ScriptHost.Events.pas',
  DelphiDoom.ScriptHost.Serializer.Intf in '..\Framework\Scripting\ScriptHost\Serializer\DelphiDoom.ScriptHost.Serializer.Intf.pas',
  DelphiDoom.ScriptHost.Serializer in '..\Framework\Scripting\ScriptHost\Serializer\DelphiDoom.ScriptHost.Serializer.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Types in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Types.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Intf in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Intf.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Base in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Base.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Doors in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Doors.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Ceilings in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Ceilings.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Floors in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Floors.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Lights in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Lights.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Plats in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Plats.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Pillars in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Pillars.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Polyobjects in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Polyobjects.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Functions.Intf in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Functions.Intf.pas',
  DelphiDoom.ScriptHost.SectorSpecials.Functions in '..\Framework\Scripting\ScriptHost\SectorSpecials\DelphiDoom.ScriptHost.SectorSpecials.Functions.pas',
  DelphiDoom.ScriptHost.Dll.Intf in '..\Framework\Scripting\ScriptHost\Dll\DelphiDoom.ScriptHost.Dll.Intf.pas',
  DelphiDoom.ScriptHost.ScriptDllLibrary.Intf in '..\Framework\Scripting\ScriptHost\Dll\DelphiDoom.ScriptHost.ScriptDllLibrary.Intf.pas',
  DelphiDoom.ScriptHost.ScriptDllLoader.Intf in '..\Framework\Scripting\ScriptHost\Dll\DelphiDoom.ScriptHost.ScriptDllLoader.Intf.pas',
  DelphiDoom.ScriptHost.Dll.Loader in '..\Framework\Scripting\ScriptHost\Dll\DelphiDoom.ScriptHost.Dll.Loader.pas',
  DelphiDoom.ScriptHost.Dll.WindowsLibrary in '..\Framework\Scripting\ScriptHost\Dll\DelphiDoom.ScriptHost.Dll.WindowsLibrary.pas',
  DelphiDoom.ScriptHost.Game.Intf in '..\Framework\Scripting\ScriptHost\Game\DelphiDoom.ScriptHost.Game.Intf.pas',
  DelphiDoom.ScriptHost.Games in '..\Framework\Scripting\ScriptHost\Game\DelphiDoom.ScriptHost.Games.pas',
  DelphiDoom.ScriptHost.Game.Info in '..\Framework\Scripting\ScriptHost\Game\DelphiDoom.ScriptHost.Game.Info.pas',
  DelphiDoom.ScriptHost.Game.Textures in '..\Framework\Scripting\ScriptHost\Game\DelphiDoom.ScriptHost.Game.Textures.pas',
  DelphiDoom.ScriptHost.World.Intf in '..\Framework\Scripting\ScriptHost\World\DelphiDoom.ScriptHost.World.Intf.pas',
  DelphiDoom.ScriptHost.World.Vertices in '..\Framework\Scripting\ScriptHost\World\DelphiDoom.ScriptHost.World.Vertices.pas',
  DelphiDoom.ScriptHost.World.Sides in '..\Framework\Scripting\ScriptHost\World\DelphiDoom.ScriptHost.World.Sides.pas',
  DelphiDoom.ScriptHost.World.Lines in '..\Framework\Scripting\ScriptHost\World\DelphiDoom.ScriptHost.World.Lines.pas',
  DelphiDoom.ScriptHost.World.Sectors in '..\Framework\Scripting\ScriptHost\World\DelphiDoom.ScriptHost.World.Sectors.pas',
  DelphiDoom.ScriptHost.Overlay.Types in '..\Framework\Scripting\ScriptHost\Overlay\DelphiDoom.ScriptHost.Overlay.Types.pas',
  DelphiDoom.ScriptHost.Overlay.Intf in '..\Framework\Scripting\ScriptHost\Overlay\DelphiDoom.ScriptHost.Overlay.Intf.pas',
  DelphiDoom.ScriptHost.Overlay.NullCanvas in '..\Framework\Scripting\ScriptHost\Overlay\DelphiDoom.ScriptHost.Overlay.NullCanvas.pas',
  DelphiDoom.ScriptHost.Overlay.Drawer in '..\Framework\Scripting\ScriptHost\Overlay\DelphiDoom.ScriptHost.Overlay.Drawer.pas',
  DelphiDoom.ScriptHost.Overlay.Functions in '..\Framework\Scripting\ScriptHost\Overlay\DelphiDoom.ScriptHost.Overlay.Functions.pas',
  DelphiDoom.ScriptHost.MobjInfo.Intf in '..\Framework\Scripting\ScriptHost\MobjInfo\DelphiDoom.ScriptHost.MobjInfo.Intf.pas',
  DelphiDoom.ScriptHost.ScriptMobjInfoSource.Intf in '..\Framework\Scripting\ScriptHost\MobjInfo\DelphiDoom.ScriptHost.ScriptMobjInfoSource.Intf.pas',
  DelphiDoom.ScriptHost.MobjInfo.Table in '..\Framework\Scripting\ScriptHost\MobjInfo\DelphiDoom.ScriptHost.MobjInfo.Table.pas',
  DelphiDoom.ScriptHost.MobjInfo in '..\Framework\Scripting\ScriptHost\MobjInfo\DelphiDoom.ScriptHost.MobjInfo.pas',
  DelphiDoom.ScriptHost.Players.Intf in '..\Framework\Scripting\ScriptHost\Players\DelphiDoom.ScriptHost.Players.Intf.pas',
  DelphiDoom.ScriptHost.ScriptPlayerSource.Intf in '..\Framework\Scripting\ScriptHost\Players\DelphiDoom.ScriptHost.ScriptPlayerSource.Intf.pas',
  DelphiDoom.ScriptHost.Players in '..\Framework\Scripting\ScriptHost\Players\DelphiDoom.ScriptHost.Players.pas',
  DelphiDoom.ScriptHost.Actors.KeyList in '..\Framework\Scripting\ScriptHost\Actors\DelphiDoom.ScriptHost.Actors.KeyList.pas',
  DelphiDoom.ScriptHost.Actors.Intf in '..\Framework\Scripting\ScriptHost\Actors\DelphiDoom.ScriptHost.Actors.Intf.pas',
  DelphiDoom.ScriptHost.ScriptActorContext.Intf in '..\Framework\Scripting\ScriptHost\Actors\DelphiDoom.ScriptHost.ScriptActorContext.Intf.pas',
  DelphiDoom.ScriptHost.ScriptActorSource.Intf in '..\Framework\Scripting\ScriptHost\Actors\DelphiDoom.ScriptHost.ScriptActorSource.Intf.pas',
  DelphiDoom.ScriptHost.Actors in '..\Framework\Scripting\ScriptHost\Actors\DelphiDoom.ScriptHost.Actors.pas',
  DelphiDoom.ScriptHost.Keys.Table in '..\Framework\Scripting\ScriptHost\Keys\DelphiDoom.ScriptHost.Keys.Table.pas',
  DelphiDoom.ScriptHost.Keys in '..\Framework\Scripting\ScriptHost\Keys\DelphiDoom.ScriptHost.Keys.pas',
  DelphiDoom.ScriptHost.Factory in '..\Framework\Scripting\ScriptHost\DelphiDoom.ScriptHost.Factory.pas',
  DelphiDoom.Tests.ScriptHost.OldSectorSpecials in 'Source\DelphiDoom.Tests.ScriptHost.OldSectorSpecials.pas',
  DelphiDoom.Tests.ScriptHost.SectorSpecials in 'Source\DelphiDoom.Tests.ScriptHost.SectorSpecials.pas',
  DelphiDoom.Tests.ScriptHost.DllLoader in 'Source\DelphiDoom.Tests.ScriptHost.DllLoader.pas',
  DelphiDoom.Tests.ScriptHost.Fakes in 'Source\DelphiDoom.Tests.ScriptHost.Fakes.pas',
  DelphiDoom.Tests.ScriptHost.Defines in 'Source\DelphiDoom.Tests.ScriptHost.Defines.pas',
  DelphiDoom.Tests.ScriptHost.Services in 'Source\DelphiDoom.Tests.ScriptHost.Services.pas',
  DelphiDoom.Tests.ScriptHost.ConstantFakes in 'Source\DelphiDoom.Tests.ScriptHost.ConstantFakes.pas',
  DelphiDoom.Tests.ScriptHost.ConstantsBasic in 'Source\DelphiDoom.Tests.ScriptHost.ConstantsBasic.pas',
  DelphiDoom.Tests.ScriptHost.ConstantsGeneralized in 'Source\DelphiDoom.Tests.ScriptHost.ConstantsGeneralized.pas',
  DelphiDoom.Tests.ScriptHost.ConstantChain in 'Source\DelphiDoom.Tests.ScriptHost.ConstantChain.pas',
  DelphiDoom.Tests.ScriptHost.ConstantsCompiler in 'Source\DelphiDoom.Tests.ScriptHost.ConstantsCompiler.pas',
  DelphiDoom.Tests.ScriptHost.ClassCatalog in 'Source\DelphiDoom.Tests.ScriptHost.ClassCatalog.pas',
  DelphiDoom.Tests.ScriptHost.Interpreter in 'Source\DelphiDoom.Tests.ScriptHost.Interpreter.pas',
  DelphiDoom.Tests.ScriptHost.CompiledExtended in 'Source\DelphiDoom.Tests.ScriptHost.CompiledExtended.pas',
  DelphiDoom.Tests.ScriptHost.VariablesFakes in 'Source\DelphiDoom.Tests.ScriptHost.VariablesFakes.pas',
  DelphiDoom.Tests.ScriptHost.Variables in 'Source\DelphiDoom.Tests.ScriptHost.Variables.pas',
  DelphiDoom.Tests.ScriptHost.VariablesHash in 'Source\DelphiDoom.Tests.ScriptHost.VariablesHash.pas',
  DelphiDoom.Tests.ScriptHost.Events in 'Source\DelphiDoom.Tests.ScriptHost.Events.pas',
  DelphiDoom.Tests.ScriptHost.Serializer in 'Source\DelphiDoom.Tests.ScriptHost.Serializer.pas',
  DelphiDoom.Tests.ScriptHost.Registry in 'Source\DelphiDoom.Tests.ScriptHost.Registry.pas',
  DelphiDoom.Tests.ScriptHost.FunctionList in 'Source\DelphiDoom.Tests.ScriptHost.FunctionList.pas',
  DelphiDoom.Tests.ScriptHost.CallbackGroup in 'Source\DelphiDoom.Tests.ScriptHost.CallbackGroup.pas',
  DelphiDoom.Tests.ScriptHost.SystemFunctions in 'Source\DelphiDoom.Tests.ScriptHost.SystemFunctions.pas',
  DelphiDoom.Tests.ScriptHost.FixedFunctions in 'Source\DelphiDoom.Tests.ScriptHost.FixedFunctions.pas',
  DelphiDoom.Tests.ScriptHost.GameSections in 'Source\DelphiDoom.Tests.ScriptHost.GameSections.pas',
  DelphiDoom.Tests.ScriptHost.World in 'Source\DelphiDoom.Tests.ScriptHost.World.pas',
  DelphiDoom.Tests.ScriptHost.Sectors in 'Source\DelphiDoom.Tests.ScriptHost.Sectors.pas',
  DelphiDoom.Tests.ScriptHost.MobjInfo in 'Source\DelphiDoom.Tests.ScriptHost.MobjInfo.pas',
  DelphiDoom.Tests.ScriptHost.Players in 'Source\DelphiDoom.Tests.ScriptHost.Players.pas',
  DelphiDoom.Tests.ScriptHost.Actors in 'Source\DelphiDoom.Tests.ScriptHost.Actors.pas',
  DelphiDoom.Tests.ScriptHost.OverlayFakes in 'Source\DelphiDoom.Tests.ScriptHost.OverlayFakes.pas',
  DelphiDoom.Tests.ScriptHost.OverlayDrawer in 'Source\DelphiDoom.Tests.ScriptHost.OverlayDrawer.pas',
  DelphiDoom.Tests.ScriptHost.OverlayFunctions in 'Source\DelphiDoom.Tests.ScriptHost.OverlayFunctions.pas',
  DelphiDoom.Tests.ScriptHost.OverlayNullCanvas in 'Source\DelphiDoom.Tests.ScriptHost.OverlayNullCanvas.pas';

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