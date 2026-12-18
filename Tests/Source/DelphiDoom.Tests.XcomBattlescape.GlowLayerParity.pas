{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the sum of the     }
{  glow on TImagingColorMath.Add of Framework\Formati\Imaging against a copy   }
{  of the function it had before (issue #259): the same colors                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.GlowLayerParity;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomGlowLayerParity = class
  public
    [Test]
    procedure DovrebbeDareLoStessoColoreDellaVecchiaSommaPerOgniCoppiaDiCanali;
    [Test]
    procedure DovrebbeDareLoStessoColoreSuValoriACasoComprendendoLAlfa;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Imaging.ColorMath;

/// <summary>TXcomGlowLayer.AddSaturated before issue #259, copied as it was</summary>
function LegacyAddSaturated(AUnder, ALight: Cardinal): Cardinal;
begin
  Result := $FF000000 or Min((AUnder and $FF0000) + (ALight and $FF0000), Cardinal($FF0000))
    or Min((AUnder and $FF00) + (ALight and $FF00), Cardinal($FF00))
    or Min((AUnder and $FF) + (ALight and $FF), Cardinal($FF));
end;

function NewAddSaturated(AUnder, ALight: Cardinal): Cardinal;
begin
  Result := $FF000000 or TImagingColorMath.Add(AUnder, ALight);
end;

{ TTestXcomGlowLayerParity }

procedure TTestXcomGlowLayerParity.DovrebbeDareLoStessoColoreDellaVecchiaSommaPerOgniCoppiaDiCanali;
var
  LFirst: Cardinal;
  LSecond: Cardinal;
  LShift: Integer;
begin
  for LShift := 0 to 2 do
    for LFirst := 0 to 255 do
      for LSecond := 0 to 255 do
        Assert.AreEqual(LegacyAddSaturated($00123456 xor (LFirst shl (LShift * 8)), $00ABCDEF xor (LSecond shl (LShift * 8))),
          NewAddSaturated($00123456 xor (LFirst shl (LShift * 8)), $00ABCDEF xor (LSecond shl (LShift * 8))));
end;

procedure TTestXcomGlowLayerParity.DovrebbeDareLoStessoColoreSuValoriACasoComprendendoLAlfa;
var
  LState: Cardinal;
  LIndex: Integer;
  LFirst: Cardinal;
  LSecond: Cardinal;
begin
  LState := 2463534242;
  for LIndex := 1 to 200000 do
  begin
    LState := LState xor (LState shl 13);
    LState := LState xor (LState shr 17);
    LState := LState xor (LState shl 5);
    LFirst := LState;
    LState := LState xor (LState shl 13);
    LState := LState xor (LState shr 17);
    LState := LState xor (LState shl 5);
    LSecond := LState;
    // the light is $00RRGGBB in the layer, the pixel under it has any alpha
    LSecond := LSecond and $FFFFFF;
    Assert.AreEqual(LegacyAddSaturated(LFirst, LSecond), NewAddSaturated(LFirst, LSecond));
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGlowLayerParity);

end.
