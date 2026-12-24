{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the palette library - TNearestColor                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Palette.NearestColor;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Palette.Fixtures,
  DelphiDoom.Palette.NearestColor;

type
  PLongWordArray = ^TLongWordArray;
  TLongWordArray = array[0..255] of LongWord;

  [TestFixture]
  [Category('palette')]
  TTestPaletteNearestColor = class(TObject)
  strict private
    FPalette: TArray<Cardinal>;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeTrovareIlColoreEsatto;
    [Test]
    procedure DovrebbeDareIlPrimoDegliUguali;
    [Test]
    procedure DovrebbeDareIlPrimoIndiceConUnIntervalloVuoto;
    [Test]
    procedure DovrebbeSaltareLIndiceEscluso;
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioTestoSuColoriCasuali;
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioTestoConEsclusione;
  end;

implementation

// The text of V_FindAproxColorIndex and V_FindAproxColorIndexExcluding of v_video.pas before issue #241, as it was

function OldFindAproxColorIndex(const APal: PLongWordArray; const AC: LongWord;
  const AStart: integer = 0; const AFinish: integer = 255): integer;
var
  LR, LG, LB: integer;
  LRc, LGc, LBc: integer;
  LDr, LDg, LDb: integer;
  LI: integer;
  LCc: LongWord;
  LDist: LongWord;
  LMindist: LongWord;
begin
  LR := AC and $FF;
  LG := (AC shr 8) and $FF;
  LB := (AC shr 16) and $FF;
  result := AStart;
  LMindist := LongWord($ffffffff);
  for LI := AStart to AFinish do
  begin
    LCc := APal[LI];
    LRc := LCc and $FF;
    LGc := (LCc shr 8) and $FF;
    LBc := (LCc shr 16) and $FF;
    LDr := LR - LRc;
    LDg := LG - LGc;
    LDb := LB - LBc;
    LDist := LDr * LDr + LDg * LDg + LDb * LDb;
    if LDist < LMindist then
    begin
      result := LI;
      if LDist = 0 then
        exit
      else
        LMindist := LDist;
    end;
  end;
end;

function OldFindAproxColorIndexExcluding(const APal: PLongWordArray; const AC: LongWord;
  const AStart: integer = 0; const AFinish: integer = 255; const AExclude: integer = -1): integer;
var
  LR, LG, LB: integer;
  LRc, LGc, LBc: integer;
  LDr, LDg, LDb: integer;
  LI: integer;
  LCc: LongWord;
  LDist: LongWord;
  LMindist: LongWord;
begin
  LR := AC and $FF;
  LG := (AC shr 8) and $FF;
  LB := (AC shr 16) and $FF;
  result := AStart;
  LMindist := LongWord($ffffffff);
  for LI := AStart to AFinish do
  begin
    if LI = AExclude then
      continue;
    LCc := APal[LI];
    LRc := LCc and $FF;
    LGc := (LCc shr 8) and $FF;
    LBc := (LCc shr 16) and $FF;
    LDr := LR - LRc;
    LDg := LG - LGc;
    LDb := LB - LBc;
    LDist := LDr * LDr + LDg * LDg + LDb * LDb;
    if LDist < LMindist then
    begin
      result := LI;
      if LDist = 0 then
        exit
      else
        LMindist := LDist;
    end;
  end;
end;

{ TTestPaletteNearestColor }

procedure TTestPaletteNearestColor.Setup;
begin
  FPalette := TPaletteFixtures.PackedColors(TPaletteFixtures.Palette8(11));
end;

procedure TTestPaletteNearestColor.DovrebbeTrovareIlColoreEsatto;
begin
  Assert.AreEqual(77, TNearestColor.Find(@FPalette[0], FPalette[77], 0, 255));
end;

procedure TTestPaletteNearestColor.DovrebbeDareIlPrimoDegliUguali;
begin
  FPalette[10] := $00123456;
  FPalette[20] := $00123456;
  Assert.AreEqual(10, TNearestColor.Find(@FPalette[0], $00123456, 0, 255));
end;

procedure TTestPaletteNearestColor.DovrebbeDareIlPrimoIndiceConUnIntervalloVuoto;
begin
  Assert.AreEqual(5, TNearestColor.Find(@FPalette[0], $123456, 5, 4));
end;

procedure TTestPaletteNearestColor.DovrebbeSaltareLIndiceEscluso;
begin
  Assert.AreNotEqual(77, TNearestColor.Find(@FPalette[0], FPalette[77], 0, 255, 77));
end;

procedure TTestPaletteNearestColor.DovrebbeEssereUgualeAlVecchioTestoSuColoriCasuali;
var
  LSeed: Cardinal;
  LColor: Cardinal;
  LIndex: Integer;
  LLow: Integer;
begin
  LSeed := 12345;
  for LIndex := 0 to 1999 do
  begin
    LSeed := LSeed * 1664525 + 1013904223;
    LColor := LSeed and $FFFFFF;
    LLow := LIndex mod 3;
    Assert.AreEqual(
      OldFindAproxColorIndex(PLongWordArray(@FPalette[0]), LColor, LLow, 255 - (LIndex mod 5)),
      TNearestColor.Find(@FPalette[0], LColor, LLow, 255 - (LIndex mod 5)));
  end;
end;

procedure TTestPaletteNearestColor.DovrebbeEssereUgualeAlVecchioTestoConEsclusione;
var
  LSeed: Cardinal;
  LColor: Cardinal;
  LIndex: Integer;
begin
  LSeed := 777;
  for LIndex := 0 to 1999 do
  begin
    LSeed := LSeed * 1664525 + 1013904223;
    LColor := LSeed and $FFFFFF;
    Assert.AreEqual(
      OldFindAproxColorIndexExcluding(PLongWordArray(@FPalette[0]), LColor, 0, 255, LIndex mod 256),
      TNearestColor.Find(@FPalette[0], LColor, 0, 255, LIndex mod 256));
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestPaletteNearestColor);

end.
