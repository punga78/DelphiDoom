{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Quake III program - the folder the files are  }
{  written in                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.WriteFolder;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.WriteFolder;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3WriteFolder = class
  public
    [Test]
    [TestCase('vuota', ',C:\ripiego')]
    [TestCase('la cartella dei dati', 'C:\dati,C:\ripiego')]
    [TestCase('con la barra e le maiuscole', 'c:\DATI\,C:\ripiego')]
    [TestCase('dentro baseoa', 'C:\dati\baseoa\scritti,C:\ripiego')]
    [TestCase('per giri', 'C:\dati\altro\..,C:\ripiego')]
    [TestCase('una sottocartella dei dati', 'C:\dati\home,C:\dati\home')]
    [TestCase('un''altra cartella', 'C:\utente,C:\utente')]
    [TestCase('un nome che comincia uguale', 'C:\dati2,C:\dati2')]
    procedure LaCartellaDeiDatiNonDovrebbeEssereScritta(const AHomePath, AExpected: string);
    [Test]
    procedure AncheLaCartellaDellaModDovrebbeEssereDeiDati;
  end;

implementation

procedure TTestQ3WriteFolder.LaCartellaDeiDatiNonDovrebbeEssereScritta(const AHomePath, AExpected: string);
begin
  Assert.AreEqual(AExpected, TQ3WriteFolder.Resolve(AHomePath, 'C:\dati', 'baseoa', 'baseoa', 'C:\ripiego'));
end;

procedure TTestQ3WriteFolder.AncheLaCartellaDellaModDovrebbeEssereDeiDati;
begin
  Assert.AreEqual('C:\ripiego', TQ3WriteFolder.Resolve('C:\dati', 'C:\dati', 'baseoa', 'missionpack', 'C:\ripiego'));
  Assert.AreEqual('C:\ripiego',
    TQ3WriteFolder.Resolve('C:\dati\missionpack\x', 'C:\dati', 'baseoa', 'missionpack', 'C:\ripiego'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3WriteFolder);

end.
