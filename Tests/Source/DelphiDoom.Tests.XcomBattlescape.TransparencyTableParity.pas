{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library -                    }
{  TXcomTransparencyTable.Build on TNearestColor of Framework\Formati\Palette   }
{  against a copy of the search it had before (issue #259): the same bytes     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.TransparencyTableParity;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomTransparencyTableParity = class
  public
    [Test]
    procedure DovrebbeDareGliStessiByteDelVecchioCicloSuPaletteACaso;
    [Test]
    procedure ConColoriUgualiDovrebbeVincereIlPrimoComePrima;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Palette, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomBattlescape.TransparencyTable;

/// <summary>TXcomTransparencyTable.Build before issue #259, copied as it was</summary>
function LegacyBuild(const APalette: TXcomPalette; const ATints: TArray<TXcomTransparencyColor>): TBytes;
const
  OPACITY_MAX = 4;
var
  LTint, LOpacity, LOpacityStep, LCurrent, LComparator: Integer;
  LCo, LTo, LSingle: Single;
  LRed, LGreen, LBlue, LClosest, LLowest, LDifference, LPosition: Integer;

  function RoundFloat(AValue: Single): Integer;
  begin
    if AValue < 0 then
      Result := Ceil(AValue - 0.5)
    else
      Result := Floor(AValue + 0.5);
  end;

begin
  SetLength(Result, Length(ATints) * 256 * OPACITY_MAX);
  LPosition := 0;
  for LTint := 0 to High(ATints) do
    for LOpacity := 1 to OPACITY_MAX do
    begin
      LOpacityStep := EnsureRange(LOpacity * ATints[LTint].Unused, 0, 64);
      LSingle := LOpacityStep / 64.0;
      LCo := 1.0 - LSingle * LSingle;
      LTo := LOpacityStep * 1.0;
      for LCurrent := 0 to 255 do
      begin
        LRed := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Red * LCo) + Single(ATints[LTint].R * LTo)));
        LGreen := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Green * LCo) + Single(ATints[LTint].G * LTo)));
        LBlue := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Blue * LCo) + Single(ATints[LTint].B * LTo)));
        LClosest := LCurrent;
        LLowest := MaxInt;
        if (LOpacityStep <> 0) and (LCurrent <> 0) then
          for LComparator := 1 to 255 do
          begin
            LDifference := Sqr(LRed - APalette.Colors[LComparator].Red) + Sqr(LGreen - APalette.Colors[LComparator].Green) +
              Sqr(LBlue - APalette.Colors[LComparator].Blue);
            if LDifference < LLowest then
            begin
              LClosest := LComparator;
              LLowest := LDifference;
            end;
          end;
        Result[LPosition] := LClosest;
        Inc(LPosition);
      end;
    end;
end;

function NextByte(var AState: Cardinal): Byte;
begin
  AState := AState xor (AState shl 13);
  AState := AState xor (AState shr 17);
  AState := AState xor (AState shl 5);
  Result := Byte(AState shr 11);
end;

{ TTestXcomTransparencyTableParity }

procedure TTestXcomTransparencyTableParity.DovrebbeDareGliStessiByteDelVecchioCicloSuPaletteACaso;
var
  LState: Cardinal;
  LPalette: TXcomPalette;
  LTints: TArray<TXcomTransparencyColor>;
  LPaletteIndex: Integer;
  LIndex: Integer;
  LExpected: TBytes;
  LActual: TBytes;
begin
  LState := 12345;
  for LPaletteIndex := 1 to 6 do
  begin
    LPalette := TXcomPalette.Create(256);
    for LIndex := 0 to 255 do
    begin
      // few levels, so that ties and exact matches happen
      LPalette.Colors[LIndex].Red := NextByte(LState) and $E0;
      LPalette.Colors[LIndex].Green := NextByte(LState) and $E0;
      LPalette.Colors[LIndex].Blue := NextByte(LState) and $E0;
      LPalette.Colors[LIndex].Alpha := NextByte(LState);
    end;
    SetLength(LTints, 5);
    for LIndex := 0 to High(LTints) do
    begin
      LTints[LIndex].R := NextByte(LState);
      LTints[LIndex].G := NextByte(LState);
      LTints[LIndex].B := NextByte(LState);
      LTints[LIndex].Unused := NextByte(LState) mod 40;
    end;
    // opacity zero and a full opacity as well
    LTints[0].Unused := 0;
    LTints[1].Unused := 100;
    LExpected := LegacyBuild(LPalette, LTints);
    LActual := TXcomTransparencyTable.Build(LPalette, LTints);
    Assert.AreEqual(Length(LExpected), Length(LActual));
    for LIndex := 0 to High(LExpected) do
      if LExpected[LIndex] <> LActual[LIndex] then
        Assert.Fail(Format('palette %d, posizione %d: %d invece di %d',
          [LPaletteIndex, LIndex, LActual[LIndex], LExpected[LIndex]]));
  end;
end;

procedure TTestXcomTransparencyTableParity.ConColoriUgualiDovrebbeVincereIlPrimoComePrima;
var
  LPalette: TXcomPalette;
  LTints: TArray<TXcomTransparencyColor>;
  LActual: TBytes;
begin
  LPalette := TXcomPalette.Create(256);
  SetLength(LTints, 1);
  LTints[0].R := 0;
  LTints[0].G := 0;
  LTints[0].B := 0;
  LTints[0].Unused := 16;
  // every color is black: the first of the search, index 1, wins for every pixel but the transparent one
  LActual := TXcomTransparencyTable.Build(LPalette, LTints);
  Assert.AreEqual(0, Integer(LActual[0]));
  Assert.AreEqual(1, Integer(LActual[1]));
  Assert.AreEqual(1, Integer(LActual[255]));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomTransparencyTableParity);

end.
