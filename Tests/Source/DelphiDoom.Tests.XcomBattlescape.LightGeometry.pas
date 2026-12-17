{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the table of points of the smooth light: the     }
{  rows above and below the floor of a column are the same point               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.LightGeometry;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomBattlescape.LightGeometry;

type
  [TestFixture]
  [Category('XcomBattlescape')]
  TTestXcomLightGeometry = class
  public
    [Test]
    procedure LeRigheSopraLaColonnaDovrebberoEssereLoStessoPunto;
    [Test]
    procedure LeRigheSottoLaColonnaDovrebberoEssereLoStessoPunto;
    [Test]
    procedure IlPuntoSopraEQuelloSottoDovrebberoEssereDiversi;
  end;

implementation

procedure TTestXcomLightGeometry.LeRigheSopraLaColonnaDovrebberoEssereLoStessoPunto;
begin
  Assert.IsTrue(TXcomLightGeometry.Point(5, -1000) = TXcomLightGeometry.Point(5, -2000));
end;

procedure TTestXcomLightGeometry.LeRigheSottoLaColonnaDovrebberoEssereLoStessoPunto;
begin
  Assert.IsTrue(TXcomLightGeometry.Point(5, 1000) = TXcomLightGeometry.Point(5, 2000));
end;

procedure TTestXcomLightGeometry.IlPuntoSopraEQuelloSottoDovrebberoEssereDiversi;
begin
  Assert.IsTrue(TXcomLightGeometry.Point(5, -1000) <> TXcomLightGeometry.Point(5, 1000));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLightGeometry);

end.
