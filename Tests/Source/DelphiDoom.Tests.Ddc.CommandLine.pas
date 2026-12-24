{******************************************************************************}
{                                                                              }
{  DelphiDoom: test della riga di comando di ddc (DUnitX)                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.CommandLine;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  DUnitX.TestFramework,
  DelphiDoom.Ddc.CommandLine,
  DelphiDoom.Ddc.Console.Intf,
  DelphiDoom.Ddc.ScriptCompiler.Intf,
  DelphiDoom.Tests.Ddc.FakeConsole,
  DelphiDoom.Tests.Ddc.FakeCompiler;

type
  [TestFixture]
  [Category('Ddc')]
  TTestDdcCommandLine = class
  strict private
    FFolder: string;
    FInput: string;
    FConsole: TFakeConsole;
    FConsoleRef: IDdcConsole;
    FCompiler: TFakeCompiler;
    FCompilerRef: IDdcScriptCompiler;
    procedure Run(const AArguments: TArray<string>);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeMostrareLAiutoEAttendereSenzaArgomenti;
    [Test]
    procedure DovrebbeMostrareLAiutoSeInputNonHaValore;
    [Test]
    procedure DovrebbeMostrareLAiutoSeLUnicoArgomentoNonEUnFile;
    [Test]
    procedure DovrebbeCompilareIlFileDatoComeUnicoArgomento;
    [Test]
    procedure DovrebbeScrivereLaVersioneNellaPrimaRiga;
    [TestCase('predefinito', ',doom')]
    [TestCase('doom', '-doom,doom')]
    [TestCase('heretic', '-heretic,heretic')]
    [TestCase('hexen', '-hexen,hexen')]
    [TestCase('strife', '-strife,strife')]
    [TestCase('radix', '-radix,radix')]
    [TestCase('mars', '-mars,mars')]
    [TestCase('mars3d', '-mars3d,mars')]
    [TestCase('maiuscole', '-HEXEN,hexen')]
    procedure DovrebbeScegliereIlGiocoDallOpzione(const ASwitch, AGame: string);
    [TestCase('noto', 'Hexen,hexen')]
    [TestCase('mars3d', 'mars3d,mars3d')]
    procedure DovrebbeScegliereIlGiocoDaGameSenzaAvvisi(const AValue, AGame: string);
    [Test]
    procedure DovrebbeAvvisareDiUnGiocoSconosciuto;
    [Test]
    procedure DovrebbeFarVincereLOpzioneDelGiocoSuGame;
    [Test]
    procedure DovrebbeIgnorareGameSenzaValore;
    [Test]
    procedure DovrebbeScrivereIlCompilatoAccantoAllInput;
    [Test]
    procedure DovrebbeScrivereSoloIlByteBassoDiOgniCarattere;
    [Test]
    procedure DovrebbeScrivereNelFileDiOutput;
    [Test]
    procedure DovrebbeNonScrivereConNoOutput;
    [Test]
    procedure DovrebbeNonScrivereSeLaCompilazioneFallisce;
    [Test]
    procedure DovrebbeRifiutareOutputUgualeAllInput;
    [Test]
    procedure DovrebbeSegnalareLInputCheNonSiCarica;
    [Test]
    procedure DovrebbeSegnalareLOutputCheNonSiSalva;
    [Test]
    procedure DovrebbeAttendereConWait;
  end;

implementation

procedure TTestDdcCommandLine.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddc-test-' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
  FInput := TPath.Combine(FFolder, 'prova.ddscript');
  TFile.WriteAllText(FInput, 'begin end.');
  FConsole := TFakeConsole.Create;
  FConsoleRef := FConsole;
  FCompiler := TFakeCompiler.Create;
  FCompilerRef := FCompiler;
end;

procedure TTestDdcCommandLine.TearDown;
begin
  FConsoleRef := nil;
  FCompilerRef := nil;
  TDirectory.Delete(FFolder, True);
end;

procedure TTestDdcCommandLine.Run(const AArguments: TArray<string>);
var
  LCommandLine: TDdcCommandLine;
begin
  LCommandLine := TDdcCommandLine.Create(AArguments, FConsoleRef, FCompilerRef);
  try
    LCommandLine.Run;
  finally
    LCommandLine.Free;
  end;
end;

procedure TTestDdcCommandLine.DovrebbeMostrareLAiutoEAttendereSenzaArgomenti;
begin
  Run([]);

  Assert.IsTrue(FConsole.Lines.IndexOf('Usage:') > 0);
  Assert.AreEqual(1, FConsole.Waits);
  Assert.AreEqual(0, FCompiler.Calls);
end;

procedure TTestDdcCommandLine.DovrebbeMostrareLAiutoSeInputNonHaValore;
begin
  Run(['-nooutput', '-input']);

  Assert.IsTrue(FConsole.Lines.IndexOf('Usage:') > 0);
  Assert.AreEqual(0, FCompiler.Calls);
end;

procedure TTestDdcCommandLine.DovrebbeMostrareLAiutoSeLUnicoArgomentoNonEUnFile;
begin
  Run([TPath.Combine(FFolder, 'manca.ddscript')]);

  Assert.IsTrue(FConsole.Lines.IndexOf('Usage:') > 0);
  Assert.AreEqual(0, FCompiler.Calls);
end;

procedure TTestDdcCommandLine.DovrebbeCompilareIlFileDatoComeUnicoArgomento;
begin
  Run([FInput]);

  Assert.AreEqual(1, FCompiler.Calls);
  Assert.AreEqual('begin end.' + sLineBreak, FCompiler.Code);
  Assert.AreEqual(0, FConsole.Waits);
  Assert.IsTrue(FConsole.Lines.IndexOf(FCompiler.Messages) >= 0);
end;

procedure TTestDdcCommandLine.DovrebbeScrivereLaVersioneNellaPrimaRiga;
begin
  Run([FInput]);

  Assert.AreEqual('DelphiDoom command line script Compiler (ddc) - Version 1.03', FConsole.Lines[0]);
end;

procedure TTestDdcCommandLine.DovrebbeScegliereIlGiocoDallOpzione(const ASwitch, AGame: string);
begin
  Run(['-input', FInput, ASwitch]);

  Assert.AreEqual(AGame, FCompiler.Game);
end;

procedure TTestDdcCommandLine.DovrebbeScegliereIlGiocoDaGameSenzaAvvisi(const AValue, AGame: string);
begin
  Run(['-input', FInput, '-game', AValue]);

  Assert.AreEqual(AGame, FCompiler.Game);
  Assert.IsFalse(FConsole.Lines.Text.Contains('WARNING'));
end;

procedure TTestDdcCommandLine.DovrebbeAvvisareDiUnGiocoSconosciuto;
begin
  Run(['-input', FInput, '-game', 'Quake']);

  Assert.IsTrue(FConsole.Lines.IndexOf('WARNING: Unknown game "quake"') >= 0);
  Assert.AreEqual('quake', FCompiler.Game);
end;

procedure TTestDdcCommandLine.DovrebbeFarVincereLOpzioneDelGiocoSuGame;
begin
  Run(['-input', FInput, '-game', 'hexen', '-strife']);

  Assert.AreEqual('strife', FCompiler.Game);
end;

procedure TTestDdcCommandLine.DovrebbeIgnorareGameSenzaValore;
begin
  Run(['-input', FInput, '-game']);

  Assert.AreEqual('doom', FCompiler.Game);
end;

procedure TTestDdcCommandLine.DovrebbeScrivereIlCompilatoAccantoAllInput;
begin
  Run(['-input', FInput]);

  Assert.AreEqual('PCODE', TFile.ReadAllText(ChangeFileExt(FInput, '.ddout'), TEncoding.ANSI));
end;

procedure TTestDdcCommandLine.DovrebbeScrivereSoloIlByteBassoDiOgniCarattere;
var
  LBytes: TBytes;
begin
  FCompiler.PCode := #$0141 + #$00FF + #0;

  Run(['-input', FInput]);

  LBytes := TFile.ReadAllBytes(ChangeFileExt(FInput, '.ddout'));
  Assert.AreEqual(3, Integer(Length(LBytes)));
  Assert.AreEqual($41, Integer(LBytes[0]));
  Assert.AreEqual($FF, Integer(LBytes[1]));
  Assert.AreEqual(0, Integer(LBytes[2]));
end;

procedure TTestDdcCommandLine.DovrebbeScrivereNelFileDiOutput;
var
  LOutput: string;
begin
  LOutput := TPath.Combine(FFolder, 'altro.bin');

  Run(['-input', FInput, '-output', LOutput]);

  Assert.IsTrue(TFile.Exists(LOutput));
  Assert.IsFalse(TFile.Exists(ChangeFileExt(FInput, '.ddout')));
end;

procedure TTestDdcCommandLine.DovrebbeNonScrivereConNoOutput;
begin
  Run(['-input', FInput, '-nooutput']);

  Assert.IsFalse(TFile.Exists(ChangeFileExt(FInput, '.ddout')));
end;

procedure TTestDdcCommandLine.DovrebbeNonScrivereSeLaCompilazioneFallisce;
begin
  FCompiler.Succeeds := False;

  Run(['-input', FInput]);

  Assert.IsFalse(TFile.Exists(ChangeFileExt(FInput, '.ddout')));
end;

procedure TTestDdcCommandLine.DovrebbeRifiutareOutputUgualeAllInput;
var
  LInput: string;
begin
  LInput := TPath.Combine(FFolder, 'gia.DDOUT');
  TFile.WriteAllText(LInput, 'x');

  Run(['-input', LInput]);

  Assert.IsTrue(FConsole.Lines.IndexOf('ERROR: Input and output files can not be the same.') >= 0);
  Assert.AreEqual('x', TFile.ReadAllText(LInput));
end;

procedure TTestDdcCommandLine.DovrebbeSegnalareLInputCheNonSiCarica;
var
  LInput: string;
begin
  LInput := TPath.Combine(FFolder, 'manca.ddscript');

  Run(['-input', LInput]);

  Assert.IsTrue(FConsole.Lines.IndexOf('ERROR: Can not load "' + LInput + '".') >= 0);
  Assert.AreEqual(0, FCompiler.Calls);
end;

procedure TTestDdcCommandLine.DovrebbeSegnalareLOutputCheNonSiSalva;
var
  LOutput: string;
begin
  LOutput := TPath.Combine(FFolder, 'cartella-che-manca\x.ddout');

  Run(['-input', FInput, '-output', LOutput]);

  Assert.IsTrue(FConsole.Lines.IndexOf('ERROR: Can not save "' + LOutput + '".') >= 0);
end;

procedure TTestDdcCommandLine.DovrebbeAttendereConWait;
begin
  Run(['-input', FInput, '-WAIT']);

  Assert.AreEqual(1, FConsole.Waits);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDdcCommandLine);

end.
