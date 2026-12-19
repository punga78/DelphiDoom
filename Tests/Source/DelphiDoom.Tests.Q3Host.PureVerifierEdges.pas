{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the verdict on a "cp"      }
{  command of a client (SV_VerifyPaks_f) on the numbers as atoi reads them and   }
{  on every reason that makes a client unpure                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PureVerifierEdges;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Q3Host.PureVerifier;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PureVerifierEdges = class
  strict private
    FExpected: TQ3PureExpectation;
    /// <summary>The "cp" command that the server expects: cgame, ui, the two paks it loaded and the count</summary>
    function GoodCommand: TArray<AnsiString>;
    function Verdict(const AArguments: TArray<AnsiString>): TQ3PureVerdict;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure UnComandoGiustoDovrebbeEssereAutentico;
    [Test]
    procedure UnComandoDiUnFeedVecchioDovrebbeEssereIgnorato;
    [Test]
    procedure SenzaIFileDelGiocoDovrebbeEssereImpuro;
    [Test]
    procedure UnComandoTroppoCortoDovrebbeEssereImpuro;
    [Test]
    procedure UnCgameSbagliatoOCheIniziaConLaChiocciolaDovrebbeEssereImpuro;
    [Test]
    procedure UnUiSbagliatoOCheIniziaConLaChiocciolaDovrebbeEssereImpuro;
    [Test]
    procedure SenzaIlDelimitatoreDovrebbeEssereImpuro;
    [Test]
    procedure UnPakNominatoDueVolteDovrebbeEssereImpuro;
    [Test]
    procedure UnPakCheIlServerNonHaDovrebbeEssereImpuro;
    [Test]
    procedure UnNumeroDiPakSbagliatoDovrebbeEssereImpuro;
    [Test]
    [TestCase('spazi iniziali', ' 12,12')]
    [TestCase('segno piu', '+12,12')]
    [TestCase('segno meno', '-12,-12')]
    [TestCase('troppo grande', '99999999999,2147483647')]
    [TestCase('troppo piccolo', '-99999999999,-2147483648')]
    [TestCase('non numerico', 'abc,0')]
    [TestCase('cifre poi lettere', '7x,7')]
    procedure IlNumeroDovrebbeEssereLettoComeAtoi(const AText: string; AExpectedNumber: Integer);
    [Test]
    procedure IChecksumDelServerDovrebberoEssereSeparatiDaQualsiasiSpazio;
  end;

implementation

const
  CGAME = 111;
  UI = 222;
  FEED = 5000;
  PAK_A = 1001;
  PAK_B = 2002;

procedure TTestQ3PureVerifierEdges.Setup;
begin
  FExpected := Default(TQ3PureExpectation);
  FExpected.GameFilesFound := True;
  FExpected.CgameChecksum := CGAME;
  FExpected.UiChecksum := UI;
  FExpected.ServerChecksums := '1001 2002 3003';
  FExpected.ChecksumFeed := FEED;
  FExpected.FeedServerId := 7;
end;

function TTestQ3PureVerifierEdges.GoodCommand: TArray<AnsiString>;
begin
  // the last number is the feed, every pak and their count xor-ed together
  Result := ['cp', '7', AnsiString(IntToStr(CGAME)), AnsiString(IntToStr(UI)), '@', AnsiString(IntToStr(PAK_A)),
    AnsiString(IntToStr(PAK_B)), AnsiString(IntToStr(FEED xor PAK_A xor PAK_B xor 2))];
end;

function TTestQ3PureVerifierEdges.Verdict(const AArguments: TArray<AnsiString>): TQ3PureVerdict;
begin
  Result := TQ3PureVerifier.Verify(AArguments, FExpected);
end;

procedure TTestQ3PureVerifierEdges.UnComandoGiustoDovrebbeEssereAutentico;
begin
  Assert.AreEqual(Ord(Authentic), Ord(Verdict(GoodCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnComandoDiUnFeedVecchioDovrebbeEssereIgnorato;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[1] := '6';
  Assert.AreEqual(Ord(Outdated), Ord(Verdict(LCommand)));
  // a command with no server id at all is read as 0
  Assert.AreEqual(Ord(Outdated), Ord(Verdict(['cp'])));
end;

procedure TTestQ3PureVerifierEdges.SenzaIFileDelGiocoDovrebbeEssereImpuro;
begin
  FExpected.GameFilesFound := False;
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(GoodCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnComandoTroppoCortoDovrebbeEssereImpuro;
begin
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(['cp', '7', '111', '222', '@'])));
end;

procedure TTestQ3PureVerifierEdges.UnCgameSbagliatoOCheIniziaConLaChiocciolaDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[2] := '112';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
  LCommand := GoodCommand;
  LCommand[2] := '@';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnUiSbagliatoOCheIniziaConLaChiocciolaDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[3] := '223';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
  LCommand := GoodCommand;
  LCommand[3] := '@';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.SenzaIlDelimitatoreDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[4] := '333';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnPakNominatoDueVolteDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[6] := LCommand[5];
  LCommand[7] := AnsiString(IntToStr(FEED xor PAK_A xor PAK_A xor 2));
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnPakCheIlServerNonHaDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[6] := '4004';
  LCommand[7] := AnsiString(IntToStr(FEED xor PAK_A xor 4004 xor 2));
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.UnNumeroDiPakSbagliatoDovrebbeEssereImpuro;
var
  LCommand: TArray<AnsiString>;
begin
  LCommand := GoodCommand;
  LCommand[7] := AnsiString(IntToStr(FEED xor PAK_A xor PAK_B xor 3));
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.IlNumeroDovrebbeEssereLettoComeAtoi(const AText: string; AExpectedNumber: Integer);
var
  LCommand: TArray<AnsiString>;
begin
  // the cgame checksum of the server is what atoi gives for the text: the verdict says whether it read it so
  FExpected.CgameChecksum := AExpectedNumber;
  LCommand := GoodCommand;
  LCommand[2] := AnsiString(AText);
  Assert.AreEqual(Ord(Authentic), Ord(Verdict(LCommand)));
  FExpected.CgameChecksum := AExpectedNumber + 1;
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(LCommand)));
end;

procedure TTestQ3PureVerifierEdges.IChecksumDelServerDovrebberoEssereSeparatiDaQualsiasiSpazio;
begin
  FExpected.ServerChecksums := '  1001'#9'2002'#13#10' 3003  ';
  Assert.AreEqual(Ord(Authentic), Ord(Verdict(GoodCommand)));
  FExpected.ServerChecksums := '';
  Assert.AreEqual(Ord(Unpure), Ord(Verdict(GoodCommand)));
end;

end.
