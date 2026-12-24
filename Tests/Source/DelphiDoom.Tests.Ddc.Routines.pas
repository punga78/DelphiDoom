{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del trasporto verso le DLL dei compilatori (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.Routines;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  ddc_base,
  DelphiDoom.Ddc.LibraryApi.Intf,
  DelphiDoom.Tests.Ddc.FakeLibraryApi;

type
  [TestFixture]
  [Category('Ddc')]
  TTestDdcLibraryRoutines = class
  strict private
    FFake: TFakeLibraryApi;
    FApi: IDdcLibraryApi;
    function Compile(const ACode: string; out APCode, AMessages: string): Boolean;
    procedure FreeUnits(const AUnits: TStringList);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSegnalareLaDllMancante;
    [Test]
    procedure DovrebbeSegnalareLaFunzioneDiCompilazioneMancante;
    [Test]
    procedure DovrebbePassareIlCodiceERestituireRisultatoEMessaggi;
    [Test]
    procedure DovrebbeLiberareLaDllDopoLaCompilazione;
    [Test]
    procedure DovrebbeDareFalsoSeIlCompilatoreFallisce;
    [Test]
    procedure DovrebbeCompilareUnCodiceVuoto;
    [Test]
    procedure DovrebbeRipetereLaCompilazioneSeIlCompilatoSuperaIlBuffer;
    [Test]
    procedure DovrebbeRipetereLaCompilazioneSeIMessaggiSuperanoIlBuffer;
    [Test]
    procedure DovrebbeElencareLeUnitConLeDichiarazioni;
    [Test]
    procedure DovrebbeDareNilPerLeUnitSeMancaLaDll;
    [TestCase('elenco delle unit', 'dd_getavailableunits_doom')]
    [TestCase('funzioni di una unit', 'dd_getunitfunctions_doom')]
    procedure DovrebbeDareNilPerLeUnitSeMancaUnaFunzione(const AExport: string);
    [Test]
    procedure DovrebbeRestituireLeRigheDiUnaEsportazioneConGliZeriComeSpazi;
    [Test]
    procedure DovrebbeDareNilPerLeRigheSeMancaLaDll;
    [Test]
    procedure DovrebbeDareNilPerLeRigheSeMancaLaFunzione;
    [Test]
    procedure DovrebbeDisassemblareConGliZeriComeSpazi;
    [Test]
    procedure DovrebbeDareStringaVuotaPerIlDisassemblatoSeMancaLaDll;
    [Test]
    procedure DovrebbeDareStringaVuotaPerIlDisassemblatoSeMancaLaFunzione;
    [Test]
    procedure DovrebbeTenereCaricataLaDllTraApertureEChiusura;
    [Test]
    procedure DovrebbeNonLiberareNullaSeNienteECaricato;
    [Test]
    procedure DovrebbeRicaricareLaDllAllaSecondaLetturaSenzaApertura;
    [Test]
    procedure DovrebbeRicaricareLaDllTraLettureDiGiochiDiversi;
    [Test]
    procedure DovrebbeRicaricareLaDllDopoUnaFunzioneMancante;
  end;

implementation

procedure TTestDdcLibraryRoutines.Setup;
begin
  FakeExports := Default(TFakeExports);
  FakeExports.CompileResult := True;
  FFake := TFakeLibraryApi.Create;
  FApi := FFake;
  TDdcLibraryRoutines.Configure(FApi);
end;

procedure TTestDdcLibraryRoutines.TearDown;
begin
  TDdcLibraryRoutines.dll_freelibrary;
  TDdcLibraryRoutines.Configure(nil);
  FApi := nil;
end;

function TTestDdcLibraryRoutines.Compile(const ACode: string; out APCode, AMessages: string): Boolean;
begin
  APCode := '';
  AMessages := '';
  Result := TDdcLibraryRoutines.dll_compile('doom', ACode, APCode, AMessages);
end;

procedure TTestDdcLibraryRoutines.FreeUnits(const AUnits: TStringList);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AUnits.Count - 1 do
    AUnits.Objects[LIndex].Free;
  AUnits.Free;
end;

procedure TTestDdcLibraryRoutines.DovrebbeSegnalareLaDllMancante;
var
  LPCode, LMessages: string;
begin
  FFake.LibraryExists := False;

  Assert.IsFalse(Compile('begin end.', LPCode, LMessages));
  Assert.AreEqual('ERROR: ddc_doom.dll not found.', LMessages);
end;

procedure TTestDdcLibraryRoutines.DovrebbeSegnalareLaFunzioneDiCompilazioneMancante;
var
  LPCode, LMessages: string;
begin
  FFake.MissingExports.Add('dd_compile_doom');

  Assert.IsFalse(Compile('begin end.', LPCode, LMessages));
  Assert.AreEqual('ERROR: dd_compile_doom() could not be loaded. (incorrect version?)', LMessages);
end;

procedure TTestDdcLibraryRoutines.DovrebbePassareIlCodiceERestituireRisultatoEMessaggi;
var
  LPCode, LMessages: string;
begin
  FakeExports.PCode := 'PC' + #0 + 'ODE';
  FakeExports.Messages := 'compilato';

  Assert.IsTrue(Compile('begin' + #$00E8 + ' end.', LPCode, LMessages));
  Assert.AreEqual('begin' + #$00E8 + ' end.', FakeExports.ReceivedCode);
  Assert.AreEqual('PC' + #0 + 'ODE', LPCode);
  Assert.AreEqual('compilato', LMessages);
  Assert.AreEqual('load ddc_doom.dll', FFake.Calls[0]);
  Assert.AreEqual('proc dd_compile_doom', FFake.Calls[1]);
end;

procedure TTestDdcLibraryRoutines.DovrebbeLiberareLaDllDopoLaCompilazione;
var
  LPCode, LMessages: string;
begin
  Compile('x', LPCode, LMessages);

  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareFalsoSeIlCompilatoreFallisce;
var
  LPCode, LMessages: string;
begin
  FakeExports.CompileResult := False;
  FakeExports.Messages := 'errore alla riga 1';

  Assert.IsFalse(Compile('x', LPCode, LMessages));
  Assert.AreEqual('errore alla riga 1', LMessages);
  Assert.AreEqual('', LPCode);
end;

procedure TTestDdcLibraryRoutines.DovrebbeCompilareUnCodiceVuoto;
var
  LPCode, LMessages: string;
begin
  Assert.IsTrue(Compile('', LPCode, LMessages));
  Assert.AreEqual('', FakeExports.ReceivedCode);
  Assert.AreEqual(1, FakeExports.CompileCalls);
end;

procedure TTestDdcLibraryRoutines.DovrebbeRipetereLaCompilazioneSeIlCompilatoSuperaIlBuffer;
var
  LPCode, LMessages: string;
begin
  FakeExports.PCode := StringOfChar('p', 40000);

  Compile('x', LPCode, LMessages);

  Assert.AreEqual(2, FakeExports.CompileCalls);
  Assert.AreEqual(FakeExports.PCode, LPCode);
end;

procedure TTestDdcLibraryRoutines.DovrebbeRipetereLaCompilazioneSeIMessaggiSuperanoIlBuffer;
var
  LPCode, LMessages: string;
begin
  FakeExports.Messages := StringOfChar('m', 40000);

  Compile('x', LPCode, LMessages);

  Assert.AreEqual(2, FakeExports.CompileCalls);
  Assert.AreEqual(FakeExports.Messages, LMessages);
end;

procedure TTestDdcLibraryRoutines.DovrebbeElencareLeUnitConLeDichiarazioni;
var
  LUnits: TStringList;
begin
  FakeExports.UnitNames := 'System' + sLineBreak + 'Math' + sLineBreak;

  LUnits := TDdcLibraryRoutines.dll_getuntisfuncdeclarations('doom');
  try
    Assert.AreEqual(2, LUnits.Count);
    Assert.AreEqual('Math', LUnits[1]);
    Assert.AreEqual('procedure MathRun;', TStringList(LUnits.Objects[1])[0]);
    Assert.AreEqual('System;Math;', FakeExports.RequestedUnits);
    Assert.AreEqual(1, FFake.CountCalls('free '));
  finally
    FreeUnits(LUnits);
  end;
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareNilPerLeUnitSeMancaLaDll;
begin
  FFake.LibraryExists := False;

  Assert.IsNull(TDdcLibraryRoutines.dll_getuntisfuncdeclarations('doom'));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareNilPerLeUnitSeMancaUnaFunzione(const AExport: string);
begin
  FFake.MissingExports.Add(AExport);

  Assert.IsNull(TDdcLibraryRoutines.dll_getuntisfuncdeclarations('doom'));
  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeRestituireLeRigheDiUnaEsportazioneConGliZeriComeSpazi;
var
  LLines: TStringList;
begin
  FakeExports.ExportText := 'uno' + #0 + 'due' + sLineBreak + 'tre';

  LLines := TDdcLibraryRoutines.dll_getpcharfunc('hexen', 'dd_gettypes_');
  try
    Assert.AreEqual(2, LLines.Count);
    Assert.AreEqual('uno due', LLines[0]);
    Assert.AreEqual('tre', LLines[1]);
    Assert.AreEqual('load ddc_hexen.dll', FFake.Calls[0]);
    Assert.AreEqual('proc dd_gettypes_hexen', FFake.Calls[1]);
    Assert.AreEqual(1, FFake.CountCalls('free '));
  finally
    LLines.Free;
  end;
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareNilPerLeRigheSeMancaLaDll;
begin
  FFake.LibraryExists := False;

  Assert.IsNull(TDdcLibraryRoutines.dll_getpcharfunc('doom', 'dd_gettypes_'));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareNilPerLeRigheSeMancaLaFunzione;
begin
  FFake.MissingExports.Add('dd_gettypes_doom');

  Assert.IsNull(TDdcLibraryRoutines.dll_getpcharfunc('doom', 'dd_gettypes_'));
  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDisassemblareConGliZeriComeSpazi;
var
  LText: string;
begin
  FakeExports.Disassembly := 'PUSH' + #0 + '1';

  LText := TDdcLibraryRoutines.dll_getdisassembly('strife', 'ab' + #0);

  Assert.AreEqual('PUSH 1', LText);
  Assert.AreEqual('ab' + #0, FakeExports.ReceivedPCode);
  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareStringaVuotaPerIlDisassemblatoSeMancaLaDll;
begin
  FFake.LibraryExists := False;

  Assert.AreEqual('', TDdcLibraryRoutines.dll_getdisassembly('doom', 'x'));
end;

procedure TTestDdcLibraryRoutines.DovrebbeDareStringaVuotaPerIlDisassemblatoSeMancaLaFunzione;
begin
  FFake.MissingExports.Add('dd_getdisassembly_doom');

  Assert.AreEqual('', TDdcLibraryRoutines.dll_getdisassembly('doom', 'x'));
  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeTenereCaricataLaDllTraApertureEChiusura;
var
  LLines: TStringList;
begin
  TDdcLibraryRoutines.dll_loadlibrary('doom');
  LLines := TDdcLibraryRoutines.dll_getpcharfunc('doom', 'dd_gettypes_');
  LLines.Free;
  TDdcLibraryRoutines.dll_getdisassembly('doom', 'x');

  Assert.AreEqual(1, FFake.CountCalls('load '));
  Assert.AreEqual(0, FFake.CountCalls('free '));

  TDdcLibraryRoutines.dll_freelibrary;

  Assert.AreEqual(1, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeNonLiberareNullaSeNienteECaricato;
begin
  TDdcLibraryRoutines.dll_freelibrary;

  Assert.AreEqual(0, FFake.CountCalls('free '));
end;

// refs #270: chi carica la DLL per una sola lettura deve anche dimenticarne l'handle
procedure TTestDdcLibraryRoutines.DovrebbeRicaricareLaDllAllaSecondaLetturaSenzaApertura;
begin
  FakeExports.Disassembly := 'PUSH';

  TDdcLibraryRoutines.dll_getdisassembly('doom', 'x');

  Assert.AreEqual('PUSH', TDdcLibraryRoutines.dll_getdisassembly('doom', 'x'));
  Assert.AreEqual(2, FFake.CountCalls('load '));
  Assert.AreEqual(2, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeRicaricareLaDllTraLettureDiGiochiDiversi;
var
  LUnits, LLines: TStringList;
begin
  LUnits := TDdcLibraryRoutines.dll_getuntisfuncdeclarations('doom');
  FreeUnits(LUnits);
  LLines := TDdcLibraryRoutines.dll_getpcharfunc('hexen', 'dd_gettypes_');
  LLines.Free;

  Assert.AreEqual(1, FFake.CountCalls('load ddc_doom.dll'));
  Assert.AreEqual(1, FFake.CountCalls('load ddc_hexen.dll'));
  Assert.AreEqual(2, FFake.CountCalls('free '));
end;

procedure TTestDdcLibraryRoutines.DovrebbeRicaricareLaDllDopoUnaFunzioneMancante;
begin
  FFake.MissingExports.Add('dd_gettypes_doom');

  Assert.IsNull(TDdcLibraryRoutines.dll_getpcharfunc('doom', 'dd_gettypes_'));
  Assert.IsNull(TDdcLibraryRoutines.dll_getpcharfunc('doom', 'dd_gettypes_'));

  Assert.AreEqual(2, FFake.CountCalls('load '));
  Assert.AreEqual(2, FFake.CountCalls('free '));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDdcLibraryRoutines);

end.
