{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the values of the cvars  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.CVarsValues;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.Doom3.CVars;

type
  /// <summary>The values that the host library reads by name</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineCVarsValues = class
  strict private
    FLog: IInterface;
    FConsole: TIdTech4Console;
    FCVars: TD3EngineCVars;
    FReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareZeroEVuotoPerUnCvarCheNonCE;
    [Test]
    procedure DovrebbeLeggereIValoriImpostati;
    [Test]
    procedure DovrebbeLeggereLeImpostazioniDelMotore;
    [Test]
    procedure DovrebbeSpegnereIlFileDiLog;
    [Test]
    procedure DovrebbeSegnareECancellareIFlagModificati;
    [Test]
    procedure DovrebbeImpostareIlLivelloDelGiornale;
    [Test]
    procedure DovrebbeElencareINomiDeiCvar;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Console.CVar.Types, DelphiDoom.Tests.IdLib.Fakes;

procedure TTestD3EngineCVarsValues.Setup;
var
  LLog: IIdLibLog;
begin
  LLog := TIdLibLogRecorder.Create;
  FLog := LLog;
  FConsole := TIdTech4Console.Create(LLog);
  FConsole.Init;
  FCVars := TD3EngineCVars.Create(FConsole.CVars);
  FReference := FCVars as IInterface;
  FCVars.RegisterEngineCVars('base', 'save');
end;

procedure TTestD3EngineCVarsValues.TearDown;
begin
  FReference := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLog := nil;
end;

procedure TTestD3EngineCVarsValues.DovrebbeDareZeroEVuotoPerUnCvarCheNonCE;
begin
  Assert.AreEqual(0, FCVars.GetCVarInteger('none'));
  Assert.IsFalse(FCVars.GetCVarBool('none'));
  Assert.AreEqual('', string(FCVars.GetCVarString('none')));
  Assert.IsTrue(FCVars.GetFloat('none') = 0);
end;

procedure TTestD3EngineCVarsValues.DovrebbeLeggereIValoriImpostati;
begin
  FCVars.SetCVarInteger('a', 12);
  FCVars.SetCVarBool('b', True);
  FCVars.SetCVarString('c', '2.5');
  Assert.AreEqual(12, FCVars.GetInteger('a'));
  Assert.IsTrue(FCVars.GetBool('b'));
  Assert.AreEqual('2.5', string(FCVars.GetCVarString('c')));
  Assert.IsTrue(FCVars.GetFloat('c') = 2.5);
  Assert.IsTrue(FCVars.IsInitialized);
end;

procedure TTestD3EngineCVarsValues.DovrebbeLeggereLeImpostazioniDelMotore;
begin
  Assert.IsFalse(FCVars.Developer);
  Assert.AreEqual(0, FCVars.TimestampPrints);
  Assert.AreEqual(0, FCVars.LogFile);
  Assert.AreEqual('qconsole.log', string(FCVars.LogFileName));
  Assert.AreEqual(0, FCVars.JournalLevel);
end;

procedure TTestD3EngineCVarsValues.DovrebbeSpegnereIlFileDiLog;
begin
  FCVars.SetCVarInteger('logFile', 1);
  FCVars.DisableLogFile;
  Assert.AreEqual(0, FCVars.LogFile);
end;

procedure TTestD3EngineCVarsValues.DovrebbeSegnareECancellareIFlagModificati;
begin
  FCVars.ClearModifiedFlags(-1);
  FCVars.SetModifiedFlags(CVAR_ARCHIVE);
  Assert.AreNotEqual(0, FCVars.GetModifiedFlags and CVAR_ARCHIVE);
  FCVars.ClearModifiedFlags(CVAR_ARCHIVE);
  Assert.AreEqual(0, FCVars.GetModifiedFlags and CVAR_ARCHIVE);
end;

procedure TTestD3EngineCVarsValues.DovrebbeImpostareIlLivelloDelGiornale;
begin
  FCVars.SetJournalLevel(2);
  Assert.AreEqual(2, FCVars.JournalLevel);
end;

procedure TTestD3EngineCVarsValues.DovrebbeElencareINomiDeiCvar;
var
  LNames: string;
begin
  LNames := ',';
  FCVars.CommandCompletion(
    procedure(const AText: AnsiString)
    begin
      LNames := LNames + string(AText) + ',';
    end);
  Assert.Contains(LNames, ',fs_basepath,');
end;

end.
