{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the choice of the next unit not moved (issue 210) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.UnmovedUnits;

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomBattle')]
  TTestXcomUnmovedUnits = class
  public
    /// <summary>AFree: the indexes that have not moved, one digit each</summary>
    [Test]
    [TestCase('il successivo', '5,1,234,2')]
    [TestCase('salta chi ha mosso', '5,1,04,4')]
    [TestCase('riparte dall inizio', '5,4,02,0')]
    [TestCase('nessun scelto', '5,-1,23,2')]
    [TestCase('solo lo scelto', '5,2,2,-1')]
    [TestCase('nessuno', '5,0,,-1')]
    [TestCase('elenco vuoto', '0,-1,,-1')]
    procedure DovrebbeScorrereInTondo(ACount, ACurrent: Integer; const AFree: string; AExpected: Integer);
  end;

implementation

uses
  DelphiDoom.XcomBattle.UnmovedUnits;

procedure TTestXcomUnmovedUnits.DovrebbeScorrereInTondo(ACount, ACurrent: Integer; const AFree: string;
  AExpected: Integer);
begin
  Assert.AreEqual(AExpected, TXcomUnmovedUnits.NextIndex(ACount, ACurrent,
    function(AIndex: Integer): Boolean
    begin
      Result := Pos(IntToStr(AIndex), AFree) > 0;
    end));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomUnmovedUnits);

end.
