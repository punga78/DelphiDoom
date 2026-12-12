{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - default.cfg, the bindings of   }
{  the program and autoexec.cfg at the start                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.StartupConfig;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Tests.Quake3.InputRig;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3StartupConfig = class
  strict private
    FRig: TQ3InputRig;
    procedure CheckOurKeys;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaFileDovrebbeLegareITastiDelProgramma;
    [Test]
    procedure IlDefaultDelGiocoNonDovrebbeCambiareITastiDelProgramma;
    [Test]
    procedure IBindDelGiocoSugliAltriTastiDovrebberoRestare;
    [Test]
    procedure LAutoexecDovrebbeAvereLUltimaParola;
  end;

implementation

const
  // what a default.cfg of a game may say: all away, then keys of its own
  GAME_CONFIG: AnsiString = '// keys'#13#10'unbindall'#13#10'bind w "echo gioco"'#13#10'bind CTRL ""'#13#10 +
    'bind MOUSE2 +strafe'#13#10'bind TAB +scores'#13#10'set cg_prova 3'#13#10;

procedure TTestQ3StartupConfig.Setup;
begin
  FRig := TQ3InputRig.Create;
end;

procedure TTestQ3StartupConfig.TearDown;
begin
  FRig.Free;
end;

// the keys that answered before there were bindings
procedure TTestQ3StartupConfig.CheckOurKeys;
begin
  Assert.AreEqual('+forward', FRig.Binding(Ord('w')));
  Assert.AreEqual('+back', FRig.Binding(Ord('s')));
  Assert.AreEqual('+moveleft', FRig.Binding(Ord('a')));
  Assert.AreEqual('+moveright', FRig.Binding(Ord('d')));
  Assert.AreEqual('+moveup', FRig.Binding(32));
  Assert.AreEqual('+movedown', FRig.Binding(Ord('c')));
  Assert.AreEqual('+attack', FRig.Binding(137));
  Assert.AreEqual('+attack', FRig.Binding(178));
  Assert.AreEqual('+speed', FRig.Binding(138));
  Assert.AreEqual('weapon 1', FRig.Binding(Ord('1')));
  Assert.AreEqual('weapon 10', FRig.Binding(Ord('0')));
  Assert.AreEqual('weapprev', FRig.Binding(184));
  Assert.AreEqual('weapnext', FRig.Binding(183));
end;

procedure TTestQ3StartupConfig.SenzaFileDovrebbeLegareITastiDelProgramma;
begin
  FRig.Startup;
  CheckOurKeys;
  Assert.IsTrue(FRig.Host.Output.Contains('couldn''t exec default.cfg'), FRig.Host.Output);
  Assert.IsTrue(FRig.Host.Output.Contains('couldn''t exec autoexec.cfg'), FRig.Host.Output);
end;

procedure TTestQ3StartupConfig.IlDefaultDelGiocoNonDovrebbeCambiareITastiDelProgramma;
begin
  FRig.Host.AddFile('default.cfg', GAME_CONFIG);
  FRig.Startup;
  CheckOurKeys;
  Assert.IsTrue(FRig.Host.Output.Contains('execing default.cfg'), FRig.Host.Output);
  Assert.AreEqual('', FRig.Host.Unhandled);
end;

procedure TTestQ3StartupConfig.IBindDelGiocoSugliAltriTastiDovrebberoRestare;
begin
  FRig.Host.AddFile('default.cfg', GAME_CONFIG);
  FRig.Startup;
  Assert.AreEqual('+strafe', FRig.Binding(179));
  Assert.AreEqual('+scores', FRig.Binding(9));
end;

procedure TTestQ3StartupConfig.LAutoexecDovrebbeAvereLUltimaParola;
begin
  FRig.Host.AddFile('default.cfg', GAME_CONFIG);
  FRig.Host.AddFile('autoexec.cfg', 'bind w +back'#10'unbind MOUSE2'#10);
  FRig.Startup;
  Assert.AreEqual('+back', FRig.Binding(Ord('w')));
  Assert.AreEqual('', FRig.Binding(179));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3StartupConfig);

end.
