{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the keys of Windows as keys of    }
{  Doom 3                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.WindowsKeyMap;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3WindowsKeyMap = class
  public
    [Test]
    [TestCase('LetteraInMinuscolo', '65,97')]
    [TestCase('Cifra', '53,53')]
    [TestCase('Spazio', '32,32')]
    [TestCase('Invio', '13,13')]
    [TestCase('FrecciaSu', '38,133')]
    [TestCase('Maiuscole', '16,142')]
    [TestCase('MaiuscoleSinistreNo', '160,0')]
    [TestCase('Controllo', '17,141')]
    [TestCase('F1', '112,149')]
    [TestCase('F13', '124,162')]
    [TestCase('Tastierino5', '101,169')]
    [TestCase('PuntoEVirgola', '186,59')]
    [TestCase('Apostrofo', '222,39')]
    [TestCase('PulsanteDelMouseNo', '1,0')]
    procedure DovrebbeDareIlTastoDiDoom3(const AVirtualKey, AKey: Integer);
  end;

implementation

uses
  DelphiDoom.Doom3.WindowsKeyMap;

procedure TTestDoom3WindowsKeyMap.DovrebbeDareIlTastoDiDoom3(const AVirtualKey, AKey: Integer);
begin
  Assert.AreEqual(AKey, TD3WindowsKeyMap.Translate(AVirtualKey));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3WindowsKeyMap);

end.
