{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - the names of the        }
{  languages (the list of the language screen)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.LanguageNames;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Language;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomLanguageNames = class(TObject)
  public
    /// <summary>The names that are plain ASCII</summary>
    [Test]
    [TestCase('UsEnglish', 'en-US,English (US)')]
    [TestCase('UkEnglish', 'en-GB,English (UK)')]
    [TestCase('Danish', 'da,Dansk')]
    [TestCase('German', 'de,Deutsch')]
    [TestCase('Estonian', 'et,Eesti')]
    [TestCase('Finnish', 'fi,Suomi')]
    [TestCase('Irish', 'ga,Gaeilge')]
    [TestCase('Croatian', 'hr,Hrvatski')]
    [TestCase('Hungarian', 'hu,Magyar')]
    [TestCase('Italian', 'it,Italiano')]
    [TestCase('Dutch', 'nl,Nederlands')]
    [TestCase('Norwegian', 'no,Norsk')]
    [TestCase('Polish', 'pl,Polski')]
    [TestCase('Swedish', 'sv,Svenska')]
    [TestCase('Welsh', 'cy,Cymraeg')]
    procedure DovrebbeDareIlNomeNellaLinguaStessa(const AId, AExpected: string);
    /// <summary>The languages with accents or another script have a name that is not the id</summary>
    [Test]
    [TestCase('Bulgarian', 'bg')]
    [TestCase('Catalan', 'ca-ES')]
    [TestCase('Czech', 'cs')]
    [TestCase('Greek', 'el')]
    [TestCase('SpanishSpain', 'es-ES')]
    [TestCase('SpanishLatin', 'es-419')]
    [TestCase('French', 'fr')]
    [TestCase('FrenchCanada', 'fr-CA')]
    [TestCase('Icelandic', 'is')]
    [TestCase('Japanese', 'ja')]
    [TestCase('Korean', 'ko')]
    [TestCase('Luxembourgish', 'lb')]
    [TestCase('Latvian', 'lv')]
    [TestCase('PortugueseBrazil', 'pt-BR')]
    [TestCase('PortuguesePortugal', 'pt-PT')]
    [TestCase('Romanian', 'ro')]
    [TestCase('Russian', 'ru')]
    [TestCase('Slovak', 'sk')]
    [TestCase('Slovenian', 'sl')]
    [TestCase('Turkish', 'tr')]
    [TestCase('Ukrainian', 'uk')]
    [TestCase('Vietnamese', 'vi')]
    [TestCase('ChineseSimplified', 'zh-CN')]
    [TestCase('ChineseTraditional', 'zh-TW')]
    procedure DovrebbeDareUnNomeDiversoDallIdentificatore(const AId: string);
    /// <summary>A language that the game does not know is shown by its id</summary>
    [Test]
    procedure DovrebbeDareLIdentificatoreSeLaLinguaNonELaConosciuta;
  end;

implementation

{ TTestXcomLanguageNames }

procedure TTestXcomLanguageNames.DovrebbeDareIlNomeNellaLinguaStessa(const AId, AExpected: string);
begin
  Assert.AreEqual(AExpected, TXcomLanguage.NameOf(AId));
end;

procedure TTestXcomLanguageNames.DovrebbeDareUnNomeDiversoDallIdentificatore(const AId: string);
begin
  Assert.IsTrue(TXcomLanguage.NameOf(AId) <> '');
  Assert.AreNotEqual(AId, TXcomLanguage.NameOf(AId));
end;

procedure TTestXcomLanguageNames.DovrebbeDareLIdentificatoreSeLaLinguaNonELaConosciuta;
begin
  Assert.AreEqual('xx-YY', TXcomLanguage.NameOf('xx-YY'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomLanguageNames);

end.