{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the colors of the particles (issue 211)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.TransparencyTable;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomBattlescape.TransparencyTable;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomTransparencyColor = class
  public
    [Test]
    procedure IlColoreDovrebbeEssereQuelloCheLaTabellaCercaNellaPaletta;
    [Test]
    procedure UnaOpacitaPienaDovrebbeLasciareSoloLaTinta;
  end;

implementation

procedure TTestXcomTransparencyColor.IlColoreDovrebbeEssereQuelloCheLaTabellaCercaNellaPaletta;
var
  LTint: TXcomTransparencyColor;
begin
  FillChar(LTint, SizeOf(LTint), 0);
  LTint.R := 4;
  LTint.Unused := 16;
  // level 0: a quarter of the opacity, 15/16 of what is under it and 16 parts of the tint
  Assert.AreEqual(Cardinal($FF000000 or (158 shl 16) or (94 shl 8) or 188),
    TXcomTransparencyTable.Blend($FF6464C8, LTint, 0));
end;

procedure TTestXcomTransparencyColor.UnaOpacitaPienaDovrebbeLasciareSoloLaTinta;
var
  LTint: TXcomTransparencyColor;
begin
  FillChar(LTint, SizeOf(LTint), 0);
  LTint.R := 1;
  LTint.G := 2;
  LTint.B := 5;
  LTint.Unused := 100;
  Assert.AreEqual(Cardinal($FF000000 or (64 shl 16) or (128 shl 8) or 255),
    TXcomTransparencyTable.Blend($FFFFFFFF, LTint, 3));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomTransparencyColor);

end.
