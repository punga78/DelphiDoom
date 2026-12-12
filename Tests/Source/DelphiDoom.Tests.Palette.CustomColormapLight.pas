{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the palette library - light of the custom colormaps    }
{                                                                              }
{  The oracle is the text of R_RecalcColormaps (r_colormaps.pas) before the    }
{  engine asked ILightTableCalculator, with the row of the colormap in place   }
{  of the pointer to it                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Palette.CustomColormapLight;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Palette.Types,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Palette.Factory;

type
  [TestFixture]
  [Category('palette')]
  TTestPaletteCustomColormapLight = class(TObject)
  strict private
    FCalculator: ILightTableCalculator;
    class function OldZLight: TArray<Integer>; static;
    class function OldScaleLight(AViewWidth, AScreenWidth: Integer): TArray<Integer>; static;
    class function FirstDifference(const AExpected, AActual: TArray<Integer>): Integer; static;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeDareLeRigheDiZlightDelVecchioTesto;
    [Test]
    [TestCase('320', '320')]
    [TestCase('640', '640')]
    [TestCase('800', '800')]
    [TestCase('1280', '1280')]
    [TestCase('1920', '1920')]
    [TestCase('3840', '3840')]
    procedure DovrebbeDareLeRigheDiScalelightPerOgniLarghezzaDiVista(AScreenWidth: Integer);
  end;

implementation

const
  // the constants of r_main.pas and r_defs.pas
  LIGHTLEVELS = 16;
  MAXLIGHTSCALE = 48;
  MAXLIGHTZ = 128;
  LIGHTZSHIFT = 20;
  LIGHTSCALESHIFT = 12;
  NUMCOLORMAPS = 32;
  DISTMAP = 2;
  FRACUNIT = 1 shl 16;

{ TTestPaletteCustomColormapLight }

procedure TTestPaletteCustomColormapLight.Setup;
begin
  FCalculator := TPaletteFactory.CreateLightTableCalculator;
end;

class function TTestPaletteCustomColormapLight.OldZLight: TArray<Integer>;
var
  LLevel: Integer;
  LStep: Integer;
  LStartMap: Integer;
  LRow: Integer;
  LScale: Integer;
begin
  SetLength(Result, LIGHTLEVELS * MAXLIGHTZ);
  for LLevel := 0 to LIGHTLEVELS - 1 do
  begin
    LStartMap := ((LIGHTLEVELS - 1 - LLevel) * 2 * NUMCOLORMAPS) div LIGHTLEVELS;
    for LStep := 0 to MAXLIGHTZ - 1 do
    begin
      // FixedDiv, which never saturates with these numbers
      LScale := Integer((Int64(160 * FRACUNIT) shl 16) div ((LStep + 1) shl LIGHTZSHIFT));
      LScale := LScale shr LIGHTSCALESHIFT;
      LRow := LStartMap - LScale div DISTMAP;

      if LRow < 0 then
        LRow := 0
      else if LRow >= NUMCOLORMAPS then
        LRow := NUMCOLORMAPS - 1;

      Result[LLevel * MAXLIGHTZ + LStep] := LRow;
    end;
  end;
end;

class function TTestPaletteCustomColormapLight.OldScaleLight(AViewWidth,
  AScreenWidth: Integer): TArray<Integer>;
var
  LLevel: Integer;
  LStep: Integer;
  LStartMap: Integer;
  LRow: Integer;
begin
  SetLength(Result, LIGHTLEVELS * MAXLIGHTSCALE);
  for LLevel := 0 to LIGHTLEVELS - 1 do
  begin
    LStartMap := ((LIGHTLEVELS - 1 - LLevel) * 2) * NUMCOLORMAPS div LIGHTLEVELS;
    for LStep := 0 to MAXLIGHTSCALE - 1 do
    begin
      LRow := LStartMap - LStep * AScreenWidth div AViewWidth div DISTMAP;

      if LRow < 0 then
        LRow := 0
      else
      begin
        if LRow >= NUMCOLORMAPS then
          LRow := NUMCOLORMAPS - 1;
      end;

      Result[LLevel * MAXLIGHTSCALE + LStep] := LRow;
    end;
  end;
end;

class function TTestPaletteCustomColormapLight.FirstDifference(const AExpected,
  AActual: TArray<Integer>): Integer;
var
  LIndex: Integer;
begin
  if Length(AExpected) <> Length(AActual) then
    Exit(0);
  for LIndex := 0 to High(AExpected) do
    if AExpected[LIndex] <> AActual[LIndex] then
      Exit(LIndex);
  Result := -1;
end;

procedure TTestPaletteCustomColormapLight.DovrebbeDareLeRigheDiZlightDelVecchioTesto;
begin
  Assert.AreEqual(-1, FirstDifference(OldZLight, FCalculator.ZLight(TLightTableConfig.Default)));
end;

procedure TTestPaletteCustomColormapLight.DovrebbeDareLeRigheDiScalelightPerOgniLarghezzaDiVista(
  AScreenWidth: Integer);
var
  LViewWidth: Integer;
  LDifference: Integer;
  LFailedWidth: Integer;
begin
  LFailedWidth := 0;
  for LViewWidth := 1 to AScreenWidth do
  begin
    LDifference := FirstDifference(OldScaleLight(LViewWidth, AScreenWidth),
      FCalculator.ScaleLight(TLightTableConfig.Default, LViewWidth, AScreenWidth));
    if LDifference >= 0 then
    begin
      LFailedWidth := LViewWidth;
      Break;
    end;
  end;
  Assert.AreEqual(0, LFailedWidth, Format('screen width %d', [AScreenWidth]));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestPaletteCustomColormapLight);

end.
