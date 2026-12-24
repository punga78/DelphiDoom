{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the start up steps with no game
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.EngineSteps;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.EngineSteps, DelphiDoom.Doom3.CVars,
  DelphiDoom.Doom3.EngineLinks, DelphiDoom.Doom3.Files, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  /// <summary>The commands and the cvars that exist before a game is loaded</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineSteps = class
  strict private
    FLog: IIdLibLog;
    FConsole: TIdTech4Console;
    FCVars: TD3EngineCVars;
    FCVarsReference: IInterface;
    FLinks: TD3EngineLinks;
    FLinksReference: IInterface;
    FFiles: TD3EngineFiles;
    FFilesReference: IInterface;
    FSteps: TD3EngineSteps;
    FStepsReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRegistrareICvarConLeCartelleDate;
    [Test]
    procedure DovrebbeRegistrareIComandiDelProgramma;
    [TestCase('mappa senza nome', 'map')]
    [TestCase('mappa senza sessione', 'map a')]
    [TestCase('danno', 'damage x')]
    [TestCase('script', 'script x')]
    [TestCase('give', 'give all')]
    [TestCase('spawn', 'spawn x')]
    [TestCase('usercmd', 'testUsercmd x')]
    procedure DovrebbeIgnorareUnComandoSenzaGioco(const ACommand: string);
    [Test]
    procedure DovrebbeNonAvereGiocoEAccettareUnloadSenzaGioco;
    [Test]
    procedure DovrebbeAccettareIPassiNonPortatiSenzaCreareUnGioco;
  end;

implementation

uses
  DelphiDoom.Console.CmdSystem.Types, DelphiDoom.Console.CVar.Variable, DelphiDoom.Tests.IdLib.Fakes;

procedure TTestD3EngineSteps.Setup;
var
  LDisk: TMemoryWriteDisk;
begin
  FLog := TIdLibLogRecorder.Create;
  FConsole := TIdTech4Console.Create(FLog);
  FConsole.Init;
  FCVars := TD3EngineCVars.Create(FConsole.CVars);
  FCVarsReference := FCVars as IInterface;
  FLinks := TD3EngineLinks.Create;
  FLinksReference := FLinks as IInterface;
  LDisk := TMemoryWriteDisk.Create;
  FFiles := TD3EngineFiles.Create(LDisk, LDisk);
  FFilesReference := FFiles as IInterface;
  FSteps := TD3EngineSteps.Create(FCVars, FConsole.CVars, FConsole.Commands, FFiles, nil, FLinks, FLog, 'base',
    'save');
  FStepsReference := FSteps as IInterface;
end;

procedure TTestD3EngineSteps.TearDown;
begin
  // the console drops its commands, which point to the steps, before the steps go
  FConsole.Shutdown;
  FStepsReference := nil;
  FFilesReference := nil;
  FLinksReference := nil;
  FCVarsReference := nil;
  FreeAndNil(FConsole);
  FLog := nil;
end;

procedure TTestD3EngineSteps.DovrebbeRegistrareICvarConLeCartelleDate;
var
  LVariable: TCVar;
begin
  FSteps.RegisterStaticVars;
  LVariable := FConsole.CVars.Find('fs_basepath');
  Assert.IsNotNull(LVariable);
  Assert.AreEqual('base', string(LVariable.GetString));
  Assert.AreEqual('save', string(FConsole.CVars.Find('fs_savepath').GetString));
end;

procedure TTestD3EngineSteps.DovrebbeRegistrareIComandiDelProgramma;
var
  LInfo: TCmdInfo;
  LNames: string;
begin
  FSteps.InitCommands;
  LNames := ',';
  for LInfo in FConsole.Commands.Commands do
    LNames := LNames + LowerCase(string(LInfo.Name)) + ',';
  Assert.Contains(LNames, ',map,');
  Assert.Contains(LNames, ',damage,');
  Assert.Contains(LNames, ',script,');
  Assert.Contains(LNames, ',give,');
  Assert.Contains(LNames, ',spawn,');
end;

procedure TTestD3EngineSteps.DovrebbeIgnorareUnComandoSenzaGioco(const ACommand: string);
begin
  FSteps.InitCommands;
  Assert.WillNotRaise(
    procedure
    begin
      FConsole.Buffer.BufferCommandText(ceAppend, AnsiString(ACommand + #10));
      FConsole.Buffer.ExecuteCommandBuffer;
    end);
  Assert.IsNull(FSteps.Game);
end;

procedure TTestD3EngineSteps.DovrebbeNonAvereGiocoEAccettareUnloadSenzaGioco;
begin
  FSteps.UnloadGameDLL;
  Assert.IsNull(FSteps.Game);
end;

procedure TTestD3EngineSteps.DovrebbeAccettareIPassiNonPortatiSenzaCreareUnGioco;
begin
  FSteps.InitSIMD;
  FSteps.InitLanguageDict;
  FSteps.InitRenderSystem;
  FSteps.SetMachineSpec;
  FSteps.ExecMachineSpec;
  FSteps.PrintLoadingMessage('x');
  Assert.IsNull(FSteps.Game);
end;

end.
