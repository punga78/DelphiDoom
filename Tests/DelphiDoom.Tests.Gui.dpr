{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Gui library (DUnitX)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Gui;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Scanner.IdCNumbers in '..\Framework\Base\Scanner\DelphiDoom.Scanner.IdCNumbers.pas',
  DelphiDoom.Scanner.IdParser.Types in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Types.pas',
  DelphiDoom.Scanner.IdParser.Intf in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Intf.pas',
  DelphiDoom.Scanner.IdParser.Define in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Define.pas',
  DelphiDoom.Scanner.IdParser.GlobalDefines in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.GlobalDefines.pas',
  DelphiDoom.Scanner.IdParser.Evaluator in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Evaluator.pas',
  DelphiDoom.Scanner.IdParser in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.pas',
  DelphiDoom.Gui.Types in '..\IdTech4\Gui\DelphiDoom.Gui.Types.pas',
  DelphiDoom.Gui.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Intf.pas',
  DelphiDoom.Gui.DeviceContext.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.DeviceContext.Intf.pas',
  DelphiDoom.Gui.StringPool in '..\IdTech4\Gui\DelphiDoom.Gui.StringPool.pas',
  DelphiDoom.Gui.PrecompilerSource in '..\IdTech4\Gui\DelphiDoom.Gui.PrecompilerSource.pas',
  DelphiDoom.Gui.PrecompilerLoader in '..\IdTech4\Gui\DelphiDoom.Gui.PrecompilerLoader.pas',
  DelphiDoom.Gui.IdLibLog in '..\IdTech4\Gui\DelphiDoom.Gui.IdLibLog.pas',
  DelphiDoom.Gui.ValueReader in '..\IdTech4\Gui\DelphiDoom.Gui.ValueReader.pas',
  DelphiDoom.Gui.Font.Types in '..\IdTech4\Gui\DelphiDoom.Gui.Font.Types.pas',
  DelphiDoom.Gui.Font in '..\IdTech4\Gui\DelphiDoom.Gui.Font.pas',
  DelphiDoom.Gui.FontReader in '..\IdTech4\Gui\DelphiDoom.Gui.FontReader.pas',
  DelphiDoom.Gui.FontRegistry in '..\IdTech4\Gui\DelphiDoom.Gui.FontRegistry.pas',
  DelphiDoom.Gui.Assets in '..\IdTech4\Gui\DelphiDoom.Gui.Assets.pas',
  DelphiDoom.Gui.Menu in '..\IdTech4\Gui\DelphiDoom.Gui.Menu.pas',
  DelphiDoom.Gui.ItemParser in '..\IdTech4\Gui\DelphiDoom.Gui.ItemParser.pas',
  DelphiDoom.Gui.MenuParser in '..\IdTech4\Gui\DelphiDoom.Gui.MenuParser.pas',
  DelphiDoom.Gui.MenuSet in '..\IdTech4\Gui\DelphiDoom.Gui.MenuSet.pas',
  DelphiDoom.Gui.AssetParser in '..\IdTech4\Gui\DelphiDoom.Gui.AssetParser.pas',
  DelphiDoom.Gui.MenuFileReader in '..\IdTech4\Gui\DelphiDoom.Gui.MenuFileReader.pas',
  DelphiDoom.Gui.ScriptCursor in '..\IdTech4\Gui\DelphiDoom.Gui.ScriptCursor.pas',
  DelphiDoom.Gui.ScriptRunner in '..\IdTech4\Gui\DelphiDoom.Gui.ScriptRunner.pas',
  DelphiDoom.Gui.Keys in '..\IdTech4\Gui\DelphiDoom.Gui.Keys.pas',
  DelphiDoom.Gui.Display.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Display.Intf.pas',
  DelphiDoom.Gui.Display.FloatMask in '..\IdTech4\Gui\DelphiDoom.Gui.Display.FloatMask.pas',
  DelphiDoom.Gui.Display.State in '..\IdTech4\Gui\DelphiDoom.Gui.Display.State.pas',
  DelphiDoom.Gui.Display.ListBox in '..\IdTech4\Gui\DelphiDoom.Gui.Display.ListBox.pas',
  DelphiDoom.Gui.Display.Slider in '..\IdTech4\Gui\DelphiDoom.Gui.Display.Slider.pas',
  DelphiDoom.Gui.Display.CvarItems in '..\IdTech4\Gui\DelphiDoom.Gui.Display.CvarItems.pas',
  DelphiDoom.Gui.Display.Stack in '..\IdTech4\Gui\DelphiDoom.Gui.Display.Stack.pas',
  DelphiDoom.Gui.Display.Pointer in '..\IdTech4\Gui\DelphiDoom.Gui.Display.Pointer.pas',
  DelphiDoom.Gui.Display.TextField in '..\IdTech4\Gui\DelphiDoom.Gui.Display.TextField.pas',
  DelphiDoom.Gui.Display.ItemKeys in '..\IdTech4\Gui\DelphiDoom.Gui.Display.ItemKeys.pas',
  DelphiDoom.Gui.Display.MenuKeys in '..\IdTech4\Gui\DelphiDoom.Gui.Display.MenuKeys.pas',
  DelphiDoom.Gui.Display in '..\IdTech4\Gui\DelphiDoom.Gui.Display.pas',
  DelphiDoom.Gui.Factory in '..\IdTech4\Gui\DelphiDoom.Gui.Factory.pas',
  DelphiDoom.Gui.Rectangle in '..\IdTech4\Gui\DelphiDoom.Gui.Rectangle.pas',
  DelphiDoom.Gui.UncountedObject in '..\IdTech4\Gui\DelphiDoom.Gui.UncountedObject.pas',
  DelphiDoom.Gui.Interpolator in '..\IdTech4\Gui\DelphiDoom.Gui.Interpolator.pas',
  DelphiDoom.Gui.Window.Types in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Types.pas',
  DelphiDoom.Gui.WinVar.Base in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Base.pas',
  DelphiDoom.Gui.WinVar.Bool in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Bool.pas',
  DelphiDoom.Gui.WinVar.Int in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Int.pas',
  DelphiDoom.Gui.WinVar.Float in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Float.pas',
  DelphiDoom.Gui.WinVar.Str in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Str.pas',
  DelphiDoom.Gui.WinVar.Background in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Background.pas',
  DelphiDoom.Gui.WinVar.Vec2 in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Vec2.pas',
  DelphiDoom.Gui.WinVar.Vec3 in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Vec3.pas',
  DelphiDoom.Gui.WinVar.Vec4 in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Vec4.pas',
  DelphiDoom.Gui.WinVar.Rectangle in '..\IdTech4\Gui\DelphiDoom.Gui.WinVar.Rectangle.pas',
  DelphiDoom.Gui.Regs.Types in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Types.pas',
  DelphiDoom.Gui.Regs.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Intf.pas',
  DelphiDoom.Gui.Regs.Register in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Register.pas',
  DelphiDoom.Gui.Regs.RegisterList in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.RegisterList.pas',
  DelphiDoom.Gui.Regs.Store in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Store.pas',
  DelphiDoom.Gui.Regs.Evaluator in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Evaluator.pas',
  DelphiDoom.Gui.Regs.Parser in '..\IdTech4\Gui\DelphiDoom.Gui.Regs.Parser.pas',
  DelphiDoom.Gui.Window.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Intf.pas',
  DelphiDoom.Gui.Script in '..\IdTech4\Gui\DelphiDoom.Gui.Script.pas',
  DelphiDoom.Gui.Script.Parser in '..\IdTech4\Gui\DelphiDoom.Gui.Script.Parser.pas',
  DelphiDoom.Gui.Window.TimeLineEvent in '..\IdTech4\Gui\DelphiDoom.Gui.Window.TimeLineEvent.pas',
  DelphiDoom.Gui.Window.NamedEvent in '..\IdTech4\Gui\DelphiDoom.Gui.Window.NamedEvent.pas',
  DelphiDoom.Gui.Window.Transition in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Transition.pas',
  DelphiDoom.Gui.Context in '..\IdTech4\Gui\DelphiDoom.Gui.Context.pas',
  DelphiDoom.Gui.Window in '..\IdTech4\Gui\DelphiDoom.Gui.Window.pas',
  DelphiDoom.Gui.Window.Choice in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Choice.pas',
  DelphiDoom.Gui.Window.Edit in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Edit.pas',
  DelphiDoom.Gui.Window.List in '..\IdTech4\Gui\DelphiDoom.Gui.Window.List.pas',
  DelphiDoom.Gui.Window.Slider in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Slider.pas',
  DelphiDoom.Gui.Window.Bind in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Bind.pas',
  DelphiDoom.Gui.Window.Render in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Render.pas',
  DelphiDoom.Gui.Window.Marker in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Marker.pas',
  DelphiDoom.Gui.Window.Field in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Field.pas',
  DelphiDoom.Gui.Window.Factory in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Factory.pas',
  DelphiDoom.Gui.UserInterface in '..\IdTech4\Gui\DelphiDoom.Gui.UserInterface.pas',
  DelphiDoom.Gui.Window.Hosts in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Hosts.pas',
  DelphiDoom.Gui.SaveStream in '..\IdTech4\Gui\DelphiDoom.Gui.SaveStream.pas',
  DelphiDoom.Gui.Manager in '..\IdTech4\Gui\DelphiDoom.Gui.Manager.pas',
  DelphiDoom.Gui.ListGui in '..\IdTech4\Gui\DelphiDoom.Gui.ListGui.pas',
  DelphiDoom.Gui.Window.Events in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Events.pas',
  DelphiDoom.Gui.Window.Keys in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Keys.pas',
  DelphiDoom.Gui.Window.Painter in '..\IdTech4\Gui\DelphiDoom.Gui.Window.Painter.pas',
  DelphiDoom.Gui.DrawContext in '..\IdTech4\Gui\DelphiDoom.Gui.DrawContext.pas',
  DelphiDoom.Gui.Font.DoomLoader in '..\IdTech4\Gui\DelphiDoom.Gui.Font.DoomLoader.pas',
  DelphiDoom.Gui.Font.DoomEx in '..\IdTech4\Gui\DelphiDoom.Gui.Font.DoomEx.pas',
  DelphiDoom.Gui.Font.Doom in '..\IdTech4\Gui\DelphiDoom.Gui.Font.Doom.pas',
  DelphiDoom.Gui.Cvars in '..\IdTech4\Gui\DelphiDoom.Gui.Cvars.pas',
  DelphiDoom.Gui.Cvars.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Cvars.Intf.pas',
  DelphiDoom.Gui.Material.Intf in '..\IdTech4\Gui\DelphiDoom.Gui.Material.Intf.pas',
  DelphiDoom.Tests.Gui.Fakes in 'Source\DelphiDoom.Tests.Gui.Fakes.pas',
  DelphiDoom.Tests.Gui.WindowFakes in 'Source\DelphiDoom.Tests.Gui.WindowFakes.pas',
  DelphiDoom.Tests.Gui.WindowDump in 'Source\DelphiDoom.Tests.Gui.WindowDump.pas',
  DelphiDoom.Tests.Gui.WinVars in 'Source\DelphiDoom.Tests.Gui.WinVars.pas',
  DelphiDoom.Tests.Gui.Expressions in 'Source\DelphiDoom.Tests.Gui.Expressions.pas',
  DelphiDoom.Tests.Gui.WindowScripts in 'Source\DelphiDoom.Tests.Gui.WindowScripts.pas',
  DelphiDoom.Tests.Gui.Windows in 'Source\DelphiDoom.Tests.Gui.Windows.pas',
  DelphiDoom.Tests.Gui.WindowParity in 'Source\DelphiDoom.Tests.Gui.WindowParity.pas',
  DelphiDoom.Tests.Gui.Registers in 'Source\DelphiDoom.Tests.Gui.Registers.pas',
  DelphiDoom.Tests.Gui.WindowExtras in 'Source\DelphiDoom.Tests.Gui.WindowExtras.pas',
  DelphiDoom.Tests.Gui.Scenario in 'Source\DelphiDoom.Tests.Gui.Scenario.pas',
  DelphiDoom.Tests.Gui.InputScenario in 'Source\DelphiDoom.Tests.Gui.InputScenario.pas',
  DelphiDoom.Tests.Gui.Display in 'Source\DelphiDoom.Tests.Gui.Display.pas',
  DelphiDoom.Tests.Gui.Parity in 'Source\DelphiDoom.Tests.Gui.Parity.pas',
  DelphiDoom.Tests.Gui.Reading in 'Source\DelphiDoom.Tests.Gui.Reading.pas',
  DelphiDoom.Tests.Gui.Scripts in 'Source\DelphiDoom.Tests.Gui.Scripts.pas',
  DelphiDoom.Tests.Gui.Fonts in 'Source\DelphiDoom.Tests.Gui.Fonts.pas',
  DelphiDoom.Tests.Gui.Model in 'Source\DelphiDoom.Tests.Gui.Model.pas',
  DelphiDoom.Tests.Gui.Parsers in 'Source\DelphiDoom.Tests.Gui.Parsers.pas',
  DelphiDoom.Tests.Gui.OpenArena in 'Source\DelphiDoom.Tests.Gui.OpenArena.pas',
  DelphiDoom.Tests.Gui.DrawFakes in 'Source\DelphiDoom.Tests.Gui.DrawFakes.pas',
  DelphiDoom.Tests.Gui.Harness in 'Source\DelphiDoom.Tests.Gui.Harness.pas',
  DelphiDoom.Tests.Gui.DrawParity in 'Source\DelphiDoom.Tests.Gui.DrawParity.pas',
  DelphiDoom.Tests.Gui.DrawContext in 'Source\DelphiDoom.Tests.Gui.DrawContext.pas',
  DelphiDoom.Tests.Gui.Manager in 'Source\DelphiDoom.Tests.Gui.Manager.pas',
  DelphiDoom.Tests.Gui.SaveGame in 'Source\DelphiDoom.Tests.Gui.SaveGame.pas',
  DelphiDoom.Tests.Gui.MarkerRender in 'Source\DelphiDoom.Tests.Gui.MarkerRender.pas',
  DelphiDoom.Tests.Gui.EditExtras in 'Source\DelphiDoom.Tests.Gui.EditExtras.pas';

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
