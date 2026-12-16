{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - the names of the keys}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.KeyNames;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomEngine.KeyNames;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomKeyNames = class(TObject)
  public
    /// <summary>The names of the keys of SDL 1.2 that have a name of their own</summary>
    [Test]
    [TestCase('Backspace', '8,backspace')]
    [TestCase('Tab', '9,tab')]
    [TestCase('Clear', '12,clear')]
    [TestCase('Return', '13,return')]
    [TestCase('Pause', '19,pause')]
    [TestCase('Escape', '27,escape')]
    [TestCase('Space', '32,space')]
    [TestCase('Bracket', '91,[')]
    [TestCase('Backslash', '92,\')]
    [TestCase('BracketClose', '93,]')]
    [TestCase('Caret', '94,^')]
    [TestCase('Underscore', '95,_')]
    [TestCase('Backquote', '96,`')]
    [TestCase('Letter', '97,a')]
    [TestCase('Delete', '127,delete')]
    [TestCase('World', '161,world 1')]
    [TestCase('Keypad0', '256,[0]')]
    [TestCase('KeypadPeriod', '266,[.]')]
    [TestCase('KeypadDivide', '267,[/]')]
    [TestCase('KeypadMultiply', '268,[*]')]
    [TestCase('KeypadMinus', '269,[-]')]
    [TestCase('KeypadPlus', '270,[+]')]
    [TestCase('KeypadEnter', '271,enter')]
    [TestCase('KeypadEquals', '272,equals')]
    [TestCase('Up', '273,up')]
    [TestCase('Down', '274,down')]
    [TestCase('Right', '275,right')]
    [TestCase('Left', '276,left')]
    [TestCase('Insert', '277,insert')]
    [TestCase('Home', '278,home')]
    [TestCase('End', '279,end')]
    [TestCase('PageUp', '280,page up')]
    [TestCase('PageDown', '281,page down')]
    [TestCase('F1', '282,f1')]
    [TestCase('F15', '296,f15')]
    [TestCase('NumLock', '300,numlock')]
    procedure DovrebbeDareIlNomeDelTasto(ACode: Integer; const AExpected: string);
    /// <summary>A code that no key has is an unknown key</summary>
    [Test]
    procedure DovrebbeDareTastoSconosciutoPerUnCodiceFuoriTabella;
    /// <summary>The first letter of every word is in uppercase</summary>
    [Test]
    procedure DovrebbeMettereMaiuscolaLaPrimaLetteraDiOgniParola;
    /// <summary>The text of a key: empty when there is none, else the words capitalised</summary>
    [Test]
    procedure DovrebbeMostrareIlTestoDelTasto;
  end;

implementation

{ TTestXcomKeyNames }

procedure TTestXcomKeyNames.DovrebbeDareIlNomeDelTasto(ACode: Integer; const AExpected: string);
begin
  Assert.AreEqual(AExpected, TXcomKeyNames.Name(ACode));
end;

procedure TTestXcomKeyNames.DovrebbeDareTastoSconosciutoPerUnCodiceFuoriTabella;
begin
  Assert.AreEqual('unknown key', TXcomKeyNames.Name(5000));
end;

procedure TTestXcomKeyNames.DovrebbeMettereMaiuscolaLaPrimaLetteraDiOgniParola;
begin
  Assert.AreEqual('Page Up', TXcomKeyNames.UpperWords('page up'));
end;

procedure TTestXcomKeyNames.DovrebbeMostrareIlTestoDelTasto;
begin
  Assert.AreEqual('', TXcomKeyNames.Display(0));
  Assert.AreEqual('Page Down', TXcomKeyNames.Display(281));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomKeyNames);

end.