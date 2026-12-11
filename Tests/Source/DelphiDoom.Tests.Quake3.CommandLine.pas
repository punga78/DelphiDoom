{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the command line               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.CommandLine;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3CommandLine = class
  public
    [Test]
    procedure UnaRigaDiComandiDovrebbeDarePiuComandiConLeLoroParole;
    [Test]
    procedure IComandiDovrebberoStareNellOrdineDato;
    [Test]
    procedure LeScorciatoieDovrebberoDiventareComandiSet;
    [Test]
    procedure UnPercorsoConSpaziDovrebbeAndareTraVirgolette;
    [Test]
    procedure FramesENoClientDovrebberoEssereOpzioniEnonComandi;
    [Test]
    procedure UnNumeroNegativoDopoUnComandoDovrebbeEssereUnArgomento;
    [Test]
    procedure SenzaFramesDovrebbeGirareFinoAQuit;
    [TestCase('framesSenzaNumero', '-frames,')]
    [TestCase('framesNegativo', '-frames,-3')]
    [TestCase('framesTesto', '-frames,abc')]
    [TestCase('parolaSenzaPiu', 'oa_dm1,')]
    [TestCase('scorciatoiaSenzaValore', '-fs_basepath,')]
    procedure UnaRigaSbagliataDovrebbeDareFalsoConLaRagione(const AFirst: string; const ASecond: string);
    [Test]
    procedure SoloLeRigheDellaFamigliaSetDovrebberoEssereRigheSet;
    [Test]
    procedure LUsoDovrebbeNominareLeOpzioni;
    [Test]
    procedure CgameDovrebbeEssereUnOpzioneSpentaPerDefault;
    [Test]
    procedure CgameSenzaClientDovrebbeEssereRifiutato;
    [Test]
    procedure LaFinestraDovrebbeEssereSpentaPerDefaultEChiedereCgame;
  end;


implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine;

{ TTestQ3CommandLine }

procedure TTestQ3CommandLine.UnaRigaDiComandiDovrebbeDarePiuComandiConLeLoroParole;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+set', 'fs_game', 'baseoa', '+map', 'oa_dm1', '+addbot', 'Sarge', '3'],
    LOptions, LError), LError);
  Assert.AreEqual<Integer>(3, Length(LOptions.Commands));
  Assert.AreEqual('set fs_game baseoa', string(LOptions.Commands[0]));
  Assert.AreEqual('map oa_dm1', string(LOptions.Commands[1]));
  Assert.AreEqual('addbot Sarge 3', string(LOptions.Commands[2]));
end;

procedure TTestQ3CommandLine.IComandiDovrebberoStareNellOrdineDato;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+quit', '+map', 'x', '+echo'], LOptions, LError), LError);
  Assert.AreEqual('quit', string(LOptions.Commands[0]));
  Assert.AreEqual('map x', string(LOptions.Commands[1]));
  Assert.AreEqual('echo', string(LOptions.Commands[2]));
end;

procedure TTestQ3CommandLine.LeScorciatoieDovrebberoDiventareComandiSet;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', 'C:\giochi', '-fs_game', 'missionpack', '-fs_homepath', 'D:\h'],
    LOptions, LError), LError);
  Assert.AreEqual<Integer>(3, Length(LOptions.Commands));
  Assert.AreEqual('set fs_basepath C:\giochi', string(LOptions.Commands[0]));
  Assert.AreEqual('set fs_game missionpack', string(LOptions.Commands[1]));
  Assert.AreEqual('set fs_homepath D:\h', string(LOptions.Commands[2]));
end;

procedure TTestQ3CommandLine.UnPercorsoConSpaziDovrebbeAndareTraVirgolette;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', 'C:\Open Arena'], LOptions, LError), LError);
  Assert.AreEqual('set fs_basepath "C:\Open Arena"', string(LOptions.Commands[0]));
  Assert.IsTrue(TQ3CommandLine.Parse(['+set', 'sv_hostname', 'a b'], LOptions, LError), LError);
  Assert.AreEqual('set sv_hostname "a b"', string(LOptions.Commands[0]));
end;

procedure TTestQ3CommandLine.FramesENoClientDovrebberoEssereOpzioniEnonComandi;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+map', 'oa_dm1', '-frames', '300', '-noclient'], LOptions, LError), LError);
  Assert.AreEqual(300, LOptions.Frames);
  Assert.IsTrue(LOptions.NoClient);
  Assert.AreEqual<Integer>(1, Length(LOptions.Commands));
  Assert.AreEqual('map oa_dm1', string(LOptions.Commands[0]));
end;

procedure TTestQ3CommandLine.UnNumeroNegativoDopoUnComandoDovrebbeEssereUnArgomento;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+set', 'x', '-1'], LOptions, LError), LError);
  Assert.AreEqual('set x -1', string(LOptions.Commands[0]));
end;

procedure TTestQ3CommandLine.SenzaFramesDovrebbeGirareFinoAQuit;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+quit'], LOptions, LError), LError);
  Assert.AreEqual(Q3_FRAMES_UNLIMITED, LOptions.Frames);
  Assert.IsFalse(LOptions.NoClient);
  Assert.IsFalse(LOptions.Help);
end;

procedure TTestQ3CommandLine.UnaRigaSbagliataDovrebbeDareFalsoConLaRagione(const AFirst: string;
  const ASecond: string);
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  if ASecond = '' then
    Assert.IsFalse(TQ3CommandLine.Parse([AFirst], LOptions, LError))
  else
    Assert.IsFalse(TQ3CommandLine.Parse([AFirst, ASecond], LOptions, LError));
  Assert.IsTrue(LError <> '', 'la ragione');
end;

procedure TTestQ3CommandLine.SoloLeRigheDellaFamigliaSetDovrebberoEssereRigheSet;
begin
  Assert.IsTrue(TQ3CommandLine.IsSetCommand('set a b'));
  Assert.IsTrue(TQ3CommandLine.IsSetCommand('SETA a b'));
  Assert.IsTrue(TQ3CommandLine.IsSetCommand('sets a b'));
  Assert.IsTrue(TQ3CommandLine.IsSetCommand('setu a b'));
  Assert.IsTrue(TQ3CommandLine.IsSetCommand('set'));
  Assert.IsFalse(TQ3CommandLine.IsSetCommand('setstuff a'));
  Assert.IsFalse(TQ3CommandLine.IsSetCommand('map oa_dm1'));
end;

procedure TTestQ3CommandLine.LUsoDovrebbeNominareLeOpzioni;
var
  LText, LLine: string;
begin
  LText := '';
  for LLine in TQ3CommandLine.Usage do
    LText := LText + LLine + #10;
  Assert.IsTrue(LText.Contains('-frames'));
  Assert.IsTrue(LText.Contains('-fs_basepath'));
  Assert.IsTrue(LText.Contains('+addbot'));
end;

procedure TTestQ3CommandLine.CgameDovrebbeEssereUnOpzioneSpentaPerDefault;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['+quit'], LOptions, LError), LError);
  Assert.IsFalse(LOptions.Cgame);
  Assert.IsTrue(TQ3CommandLine.Parse(['-cgame', '+quit'], LOptions, LError), LError);
  Assert.IsTrue(LOptions.Cgame);
end;

procedure TTestQ3CommandLine.CgameSenzaClientDovrebbeEssereRifiutato;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsFalse(TQ3CommandLine.Parse(['-noclient', '-cgame'], LOptions, LError));
  Assert.IsTrue(LError.Contains('-cgame'), LError);
end;

procedure TTestQ3CommandLine.LaFinestraDovrebbeEssereSpentaPerDefaultEChiedereCgame;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-cgame'], LOptions, LError), LError);
  Assert.IsFalse(LOptions.GlWindow);
  Assert.IsTrue(TQ3CommandLine.Parse(['-cgame', '-glwindow'], LOptions, LError), LError);
  Assert.IsTrue(LOptions.GlWindow);
  Assert.IsFalse(TQ3CommandLine.Parse(['-glwindow'], LOptions, LError));
  Assert.IsTrue(LError.Contains('-cgame'), LError);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3CommandLine);

end.
