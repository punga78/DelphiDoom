{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the SVG files of the HD pack (issue 217): drawn   }
{  at the scale of the screen, kept by the catalog, drawn again when the       }
{  scale changes                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.SvgDecoder;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomSurface.HdImage,
  DelphiDoom.XcomSurface.HdCatalog, DelphiDoom.XcomSurface.SvgDecoder, DelphiDoom.Tests.XcomSurface.HdFakes;

type
  [TestFixture]
  [Category('XcomSvg')]
  TTestXcomSvgDecoder = class
  strict private
    FFiles: TFakeHdFiles;
    FFilesRef: IXcomHdFiles;
    FCatalog: TXcomHdCatalog;
    FCatalogRef: IXcomHdCatalog;
    class function FileOf(const AText: string): TBytes; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnoSvgDovrebbeEssereDisegnatoAllaScalaDelloSchermo;
    [Test]
    procedure LaStessaScalaNonDovrebbeDisegnareDiNuovo;
    [Test]
    procedure UnaScalaNuovaDovrebbeDisegnareDiNuovo;
    [Test]
    procedure SenzaViewBoxLeUnitaDovrebberoEssereIPixelDelloSprite;
    [Test]
    procedure UnoSvgCheNonSiLeggeDovrebbeEssereRifiutatoConIlMotivo;
    [Test]
    [TestCase('testo', '<text x="0">a</text>|text', '|')]
    [TestCase('use in un gruppo', '<g><use href="#a"/></g>|use', '|')]
    [TestCase('css in defs', '<defs><style>rect{}</style></defs>|style', '|')]
    [TestCase('ritaglio', '<rect width="1" height="1" clip-path="url(#c)"/>|clip-path', '|')]
    [TestCase('tratteggio nello stile', '<rect width="1" height="1" style="stroke-dasharray: 2 1"/>|stroke-dasharray',
      '|')]
    [TestCase('fuoco del radiale', '<radialGradient cx="0.5" fx="0.2"/>|fx/fy', '|')]
    procedure CioCheNonSiDisegnaDovrebbeEssereDettoUnaVoltaSola(const AContent, AName: string);
    [Test]
    [TestCase('valori none', '<rect width="1" height="1" clip-path="none" style="filter:none"/>')]
    [TestCase('fuoco nel centro', '<radialGradient cx="0.5" cy="0.5" fx="0.5" fy="0.5"/>')]
    [TestCase('metadati dell''editor', '<metadata/><title>a</title>')]
    procedure CioCheNonCambiaIlDisegnoNonDovrebbeDareAvvisi(const AContent: string);
  end;

implementation

const
  SQUARE = '<svg viewBox="0 0 4 4"><rect x="1" y="1" width="2" height="2" fill="#ff0000"/></svg>';
  RED = $FFFF0000;

class function TTestXcomSvgDecoder.FileOf(const AText: string): TBytes;
begin
  Result := TEncoding.UTF8.GetBytes(AText);
end;

procedure TTestXcomSvgDecoder.Setup;
var
  LDecoder: IXcomHdDecoder;
begin
  FFiles := TFakeHdFiles.Create;
  FFilesRef := FFiles;
  FCatalog := TXcomHdCatalog.Create(FFilesRef);
  FCatalogRef := FCatalog;
  LDecoder := TXcomSvgDecoder.Create;
  FCatalog.AddDecoder('svg', LDecoder);
end;

procedure TTestXcomSvgDecoder.TearDown;
begin
  FCatalogRef := nil;
  FFilesRef := nil;
end;

procedure TTestXcomSvgDecoder.UnoSvgDovrebbeEssereDisegnatoAllaScalaDelloSchermo;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('CURSOR.PCK', 0, 'svg', FileOf(SQUARE));
  // a sprite of 4x4 at 3: 12x12 pixels, the square from 3 to 9
  LImage := FCatalogRef.Find('CURSOR.PCK', 0, 4, 4, 3);
  Assert.IsNotNull(LImage);
  Assert.AreEqual(12, LImage.Width);
  Assert.AreEqual(Cardinal(0), LImage.Pixels[2 * 12 + 2]);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[3 * 12 + 3]);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[8 * 12 + 8]);
  Assert.AreEqual(Cardinal(0), LImage.Pixels[9 * 12 + 9]);
end;

procedure TTestXcomSvgDecoder.LaStessaScalaNonDovrebbeDisegnareDiNuovo;
var
  LFirst: TXcomHdImage;
begin
  FFiles.Add('CURSOR.PCK', 0, 'svg', FileOf(SQUARE));
  LFirst := FCatalogRef.Find('CURSOR.PCK', 0, 4, 4, 2);
  Assert.AreSame(LFirst, FCatalogRef.Find('CURSOR.PCK', 0, 4, 4, 2));
  Assert.AreEqual(1, FCatalog.DecodeCount);
end;

procedure TTestXcomSvgDecoder.UnaScalaNuovaDovrebbeDisegnareDiNuovo;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('CURSOR.PCK', 0, 'svg', FileOf(SQUARE));
  FCatalogRef.Find('CURSOR.PCK', 0, 4, 4, 2);
  LImage := FCatalogRef.Find('CURSOR.PCK', 0, 4, 4, 4);
  Assert.AreEqual(2, FCatalog.DecodeCount);
  Assert.AreEqual(16, LImage.Width);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[4 * 16 + 4]);
  Assert.AreEqual(Cardinal(0), LImage.Pixels[3 * 16 + 3]);
end;

procedure TTestXcomSvgDecoder.SenzaViewBoxLeUnitaDovrebberoEssereIPixelDelloSprite;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('CURSOR.PCK', 1, 'svg', FileOf('<svg><rect x="2" y="0" width="1" height="1" fill="red"/></svg>'));
  LImage := FCatalogRef.Find('CURSOR.PCK', 1, 4, 4, 2);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[0 * 8 + 4]);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[1 * 8 + 5]);
  Assert.AreEqual(Cardinal(0), LImage.Pixels[0 * 8 + 3]);
end;

procedure TTestXcomSvgDecoder.UnoSvgCheNonSiLeggeDovrebbeEssereRifiutatoConIlMotivo;
begin
  FFiles.Add('CURSOR.PCK', 2, 'svg', FileOf('<svg><g></svg>'));
  Assert.IsNull(FCatalogRef.Find('CURSOR.PCK', 2, 4, 4, 2));
  Assert.AreEqual(1, Integer(Length(FCatalogRef.Warnings)));
  Assert.Contains(FCatalogRef.Warnings[0], 'not closed');
end;

procedure TTestXcomSvgDecoder.CioCheNonSiDisegnaDovrebbeEssereDettoUnaVoltaSola(const AContent, AName: string);
begin
  FFiles.Add('CURSOR.PCK', 3, 'svg', FileOf('<svg viewBox="0 0 4 4">' + AContent + AContent + '</svg>'));
  Assert.IsNotNull(FCatalogRef.Find('CURSOR.PCK', 3, 4, 4, 2), 'il resto si disegna');
  // another scale draws the file again: the warning is not repeated
  Assert.IsNotNull(FCatalogRef.Find('CURSOR.PCK', 3, 4, 4, 3));
  Assert.AreEqual(1, Integer(Length(FCatalogRef.Warnings)));
  Assert.EndsWith(': ' + AName, FCatalogRef.Warnings[0]);
end;

procedure TTestXcomSvgDecoder.CioCheNonCambiaIlDisegnoNonDovrebbeDareAvvisi(const AContent: string);
begin
  FFiles.Add('CURSOR.PCK', 4, 'svg', FileOf('<svg viewBox="0 0 4 4">' + AContent + '</svg>'));
  Assert.IsNotNull(FCatalogRef.Find('CURSOR.PCK', 4, 4, 4, 2));
  Assert.AreEqual(0, Integer(Length(FCatalogRef.Warnings)));
end;

end.
