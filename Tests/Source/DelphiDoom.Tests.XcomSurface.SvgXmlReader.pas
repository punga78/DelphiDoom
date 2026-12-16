{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the XML of an SVG read into elements (issue 217)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.SvgXmlReader;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.SvgTypes, DelphiDoom.XcomSurface.SvgElement,
  DelphiDoom.XcomSurface.SvgXmlReader;

type
  [TestFixture]
  [Category('XcomSvg')]
  TTestXcomSvgXmlReader = class
  public
    [Test]
    procedure DovrebbeLeggereElementiAttributiEFigli;
    [Test]
    procedure DovrebbeSaltareDichiarazioneCommentiEDoctype;
    [Test]
    procedure DovrebbeDecodificareLeEntita;
    [Test]
    procedure IlPrefissoDelloSpazioDeiNomiNonDovrebbeEssereNelNome;
    [Test]
    procedure UnElementoNonChiusoDovrebbeSollevare;
    [Test]
    procedure UnTestoSenzaElementiDovrebbeSollevare;
  end;

implementation

procedure TTestXcomSvgXmlReader.DovrebbeLeggereElementiAttributiEFigli;
var
  LRoot: TXcomSvgElement;
begin
  LRoot := TXcomSvgXmlReader.Parse('<svg viewBox="0 0 4 4"><g id=''a''><rect x="1"/>text<circle r="2"></circle></g></svg>');
  try
    Assert.AreEqual('svg', LRoot.Name);
    Assert.AreEqual('0 0 4 4', LRoot.Attribute('viewBox'));
    Assert.AreEqual(1, LRoot.Children.Count);
    Assert.AreEqual('a', LRoot.Children[0].Attribute('id'));
    Assert.AreEqual(2, LRoot.Children[0].Children.Count);
    Assert.AreEqual('rect', LRoot.Children[0].Children[0].Name);
    Assert.AreEqual('2', LRoot.Children[0].Children[1].Attribute('r'));
  finally
    LRoot.Free;
  end;
end;

procedure TTestXcomSvgXmlReader.DovrebbeSaltareDichiarazioneCommentiEDoctype;
var
  LRoot: TXcomSvgElement;
begin
  LRoot := TXcomSvgXmlReader.Parse('<?xml version="1.0"?>' + sLineBreak + '<!DOCTYPE svg PUBLIC "x" "y">' +
    '<!-- <rect/> --><svg><!-- a comment --><![CDATA[ <g> ]]><path d="M0 0"/></svg>');
  try
    Assert.AreEqual('svg', LRoot.Name);
    Assert.AreEqual(1, LRoot.Children.Count);
    Assert.AreEqual('path', LRoot.Children[0].Name);
  finally
    LRoot.Free;
  end;
end;

procedure TTestXcomSvgXmlReader.DovrebbeDecodificareLeEntita;
var
  LRoot: TXcomSvgElement;
begin
  LRoot := TXcomSvgXmlReader.Parse('<svg title="a&amp;b &lt;&#65;&#x42;&gt; &unknown;"/>');
  try
    Assert.AreEqual('a&b <AB> &unknown;', LRoot.Attribute('title'));
  finally
    LRoot.Free;
  end;
end;

procedure TTestXcomSvgXmlReader.IlPrefissoDelloSpazioDeiNomiNonDovrebbeEssereNelNome;
var
  LRoot: TXcomSvgElement;
begin
  LRoot := TXcomSvgXmlReader.Parse('<svg:svg xmlns:svg="x"><svg:rect xlink:href="#g"/></svg:svg>');
  try
    Assert.AreEqual('svg', LRoot.Name);
    Assert.AreEqual('rect', LRoot.Children[0].Name);
    Assert.AreEqual('#g', LRoot.Children[0].Attribute('xlink:href'));
  finally
    LRoot.Free;
  end;
end;

procedure TTestXcomSvgXmlReader.UnElementoNonChiusoDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomSvgXmlReader.Parse('<svg><g></svg>').Free;
    end, EXcomSvgException);
end;

procedure TTestXcomSvgXmlReader.UnTestoSenzaElementiDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomSvgXmlReader.Parse('just text').Free;
    end, EXcomSvgException);
end;

end.
