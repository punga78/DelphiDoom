{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the reserved names of the saved games (issue 215) }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.ReservedSaveNames;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomReservedSaveNames = class
  public
    [Test]
    [TestCase('rapido', '_quick_.asav,1,_quick_.1.asav')]
    [TestCase('geoscape', '_autogeo_.asav,2,_autogeo_.2.asav')]
    [TestCase('attuale', '_autobattle_.asav,0,_autobattle_.asav')]
    procedure LoSlotDovrebbeAvereIlNumeroPrimaDellEstensione(const AName: string; AIndex: Integer;
      const AExpected: string);
    [Test]
    [TestCase('rapido', '_quick_.asav,_quick_.asav,0')]
    [TestCase('secondo autosalvataggio', '_autogeo_.2.asav,_autogeo_.asav,2')]
    procedure DovrebbeRiconoscereINomiDelGioco(const AName, ACurrent: string; AIndex: Integer);
    [Test]
    [TestCase('salvataggio dell utente', '_quick_.sav')]
    [TestCase('slot dell utente', '_autogeo_.2.sav')]
    [TestCase('altro asav', 'mio.asav')]
    [TestCase('zero', '_quick_.0.asav')]
    [TestCase('numero scritto in altro modo', '_quick_.01.asav')]
    [TestCase('altro con numero', 'mio.1.asav')]
    procedure NonDovrebbeRiconoscereINomiDiAltri(const AName: string);
    [Test]
    procedure SoloITreNomiSenzaNumeroSonoAttuali;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ReservedSaveNames;

procedure TTestXcomReservedSaveNames.LoSlotDovrebbeAvereIlNumeroPrimaDellEstensione(const AName: string;
  AIndex: Integer; const AExpected: string);
begin
  Assert.AreEqual(AExpected, TXcomReservedSaveNames.Slot(AName, AIndex));
end;

procedure TTestXcomReservedSaveNames.DovrebbeRiconoscereINomiDelGioco(const AName, ACurrent: string;
  AIndex: Integer);
var
  LCurrent: string;
  LIndex: Integer;
begin
  Assert.IsTrue(TXcomReservedSaveNames.TryParse(AName, LCurrent, LIndex));
  Assert.AreEqual(ACurrent, LCurrent);
  Assert.AreEqual(AIndex, LIndex);
end;

procedure TTestXcomReservedSaveNames.NonDovrebbeRiconoscereINomiDiAltri(const AName: string);
var
  LCurrent: string;
  LIndex: Integer;
begin
  Assert.IsFalse(TXcomReservedSaveNames.TryParse(AName, LCurrent, LIndex));
end;

procedure TTestXcomReservedSaveNames.SoloITreNomiSenzaNumeroSonoAttuali;
begin
  Assert.IsTrue(TXcomReservedSaveNames.IsCurrent(TXcomReservedSaveNames.QUICKSAVE));
  Assert.IsTrue(TXcomReservedSaveNames.IsCurrent(TXcomReservedSaveNames.AUTOSAVE_GEOSCAPE));
  Assert.IsTrue(TXcomReservedSaveNames.IsCurrent(TXcomReservedSaveNames.AUTOSAVE_BATTLESCAPE));
  Assert.IsFalse(TXcomReservedSaveNames.IsCurrent('_quick_.1.asav'));
  Assert.IsFalse(TXcomReservedSaveNames.IsCurrent('partita.sav'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomReservedSaveNames);

end.
