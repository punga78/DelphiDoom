{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the size of the frames of the sets of sprites     }
{  (issue 217: the HD pack of the player is made with the sizes of the game)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Xcom.SpriteFrameSize;

{$I DelphiDoom.Xcom.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Xcom.SpriteFrameSize;

type
  [TestFixture]
  [Category('Xcom')]
  TTestXcomSpriteFrameSize = class
  public
    [Test]
    [TestCase('oggetti grandi', 'UNITS/BIGOBS.PCK,32,48')]
    [TestCase('nome senza cartella in minuscolo', 'bigobs.pck,32,48')]
    [TestCase('esplosioni', 'UFOGRAPH\X1.PCK,128,64')]
    [TestCase('unita', 'UNITS\XCOM_0.PCK,32,40')]
    [TestCase('terreno senza estensione', 'XBASES01,32,40')]
    [TestCase('nome che finisce allo stesso modo', 'ABIGOBS.PCK,32,40')]
    [TestCase('nome vuoto', ',32,40')]
    procedure LaMisuraDovrebbeEssereQuellaCheIlGiocoDaAlNome(const AFileName: string; AWidth, AHeight: Integer);
  end;

implementation

procedure TTestXcomSpriteFrameSize.LaMisuraDovrebbeEssereQuellaCheIlGiocoDaAlNome(const AFileName: string; AWidth,
  AHeight: Integer);
var
  LSize: TXcomSpriteFrameSize;
begin
  LSize := TXcomSpriteFrameSize.ForSet(AFileName);
  Assert.AreEqual(AWidth, LSize.Width);
  Assert.AreEqual(AHeight, LSize.Height);
end;

end.
