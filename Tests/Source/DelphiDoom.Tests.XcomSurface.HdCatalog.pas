{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the catalog of the HD pack of sprites (issue      }
{  217): files, decoders, cache by scale, warnings                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdCatalog;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomSurface.HdImage,
  DelphiDoom.XcomSurface.HdCatalog, DelphiDoom.Tests.XcomSurface.HdFakes;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdCatalog = class
  strict private
    FFiles: TFakeHdFiles;
    FFilesRef: IXcomHdFiles;
    FDecoder: TFakeHdDecoder;
    FDecoderRef: IXcomHdDecoder;
    FCatalog: TXcomHdCatalog;
    FCatalogRef: IXcomHdCatalog;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLImmagineAllaScalaChiesta;
    [Test]
    procedure UnoSpriteSenzaFileDovrebbeDareNil;
    [Test]
    procedure LaSecondaRichiestaNonDovrebbeDecodificareDiNuovo;
    [Test]
    procedure UnaScalaNuovaDovrebbeRifareLImmagine;
    [Test]
    procedure IlNomeDelSetNonDovrebbeGuardareLeMaiuscole;
    [Test]
    procedure UnFileSenzaDecoderDovrebbeDareNilEUnAvviso;
    [Test]
    procedure UnFileRifiutatoDovrebbeDareNilUnAvvisoEUnaSolaLettura;
    [Test]
    procedure UnDecoderCheSollevaNonDovrebbeFermareIlGioco;
    [Test]
    procedure DovrebbeElencareSetEIndici;
    [Test]
    procedure UnAvvisoDovrebbeArrivareSubitoAChiAscolta;
  end;

implementation

const
  RED = $FFFF0000;
  GREEN = $FF00FF00;

procedure TTestXcomHdCatalog.Setup;
begin
  FFiles := TFakeHdFiles.Create;
  FFilesRef := FFiles;
  FDecoder := TFakeHdDecoder.Create;
  FDecoderRef := FDecoder;
  FCatalog := TXcomHdCatalog.Create(FFilesRef);
  FCatalogRef := FCatalog;
  FCatalog.AddDecoder('png', FDecoderRef);
end;

procedure TTestXcomHdCatalog.TearDown;
begin
  FCatalogRef := nil;
  FDecoderRef := nil;
  FFilesRef := nil;
end;

procedure TTestXcomHdCatalog.DovrebbeDareLImmagineAllaScalaChiesta;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TFakeHdDecoder.FileOf(RED));
  LImage := FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2);
  Assert.IsNotNull(LImage);
  Assert.AreEqual(64, LImage.Width);
  Assert.AreEqual(80, LImage.Height);
  Assert.AreEqual(2, LImage.Scale);
  Assert.AreEqual(Cardinal(RED), LImage.Pixels[0]);
end;

procedure TTestXcomHdCatalog.UnoSpriteSenzaFileDovrebbeDareNil;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TFakeHdDecoder.FileOf(RED));
  Assert.IsNull(FCatalogRef.Find('BLANKS.PCK', 4, 32, 40, 2));
  Assert.IsNull(FCatalogRef.Find('CURSOR.PCK', 3, 32, 40, 2));
  Assert.AreEqual(0, FDecoder.Calls);
end;

procedure TTestXcomHdCatalog.LaSecondaRichiestaNonDovrebbeDecodificareDiNuovo;
var
  LFirst: TXcomHdImage;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TFakeHdDecoder.FileOf(RED));
  LFirst := FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2);
  Assert.AreSame(LFirst, FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.AreEqual(1, FDecoder.Calls);
  Assert.AreEqual(1, FCatalog.DecodeCount);
end;

procedure TTestXcomHdCatalog.UnaScalaNuovaDovrebbeRifareLImmagine;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TFakeHdDecoder.FileOf(RED));
  FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2);
  LImage := FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 4);
  Assert.AreEqual(2, FDecoder.Calls);
  Assert.AreEqual(128, LImage.Width);
  Assert.AreEqual(4, LImage.Scale);
  // and back: the pictures of the old scale were forgotten
  FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2);
  Assert.AreEqual(3, FDecoder.Calls);
end;

procedure TTestXcomHdCatalog.IlNomeDelSetNonDovrebbeGuardareLeMaiuscole;
begin
  FFiles.Add('Blanks.pck', 3, 'png', TFakeHdDecoder.FileOf(GREEN));
  Assert.IsNotNull(FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.AreEqual(1, FDecoder.Calls);
  FCatalogRef.Find('blanks.pck', 3, 32, 40, 2);
  Assert.AreEqual(1, FDecoder.Calls);
end;

procedure TTestXcomHdCatalog.UnFileSenzaDecoderDovrebbeDareNilEUnAvviso;
begin
  FFiles.Add('BLANKS.PCK', 3, 'svg', TFakeHdDecoder.FileOf(RED));
  Assert.IsNull(FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.AreEqual(1, Integer(Length(FCatalogRef.Warnings)));
  Assert.Contains(FCatalogRef.Warnings[0], 'svg');
end;

procedure TTestXcomHdCatalog.UnFileRifiutatoDovrebbeDareNilUnAvvisoEUnaSolaLettura;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TBytes.Create(1, 2));
  Assert.IsNull(FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.IsNull(FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.AreEqual(1, FDecoder.Calls);
  Assert.AreEqual(1, Integer(Length(FCatalogRef.Warnings)));
  Assert.Contains(FCatalogRef.Warnings[0], 'too short');
end;

procedure TTestXcomHdCatalog.UnDecoderCheSollevaNonDovrebbeFermareIlGioco;
begin
  FFiles.Add('BLANKS.PCK', 3, 'png', TBytes.Create(Ord('X'), 0, 0, 0));
  Assert.IsNull(FCatalogRef.Find('BLANKS.PCK', 3, 32, 40, 2));
  Assert.AreEqual(1, Integer(Length(FCatalogRef.Warnings)));
  Assert.Contains(FCatalogRef.Warnings[0], 'broken file');
end;

procedure TTestXcomHdCatalog.DovrebbeElencareSetEIndici;
var
  LIndexes: TArray<Integer>;
begin
  FFiles.Add('SMOKE.PCK', 7, 'png', TFakeHdDecoder.FileOf(RED));
  FFiles.Add('SMOKE.PCK', 2, 'png', TFakeHdDecoder.FileOf(RED));
  FFiles.Add('AVENGER', 0, 'png', TFakeHdDecoder.FileOf(RED));
  Assert.AreEqual(2, Integer(Length(FCatalogRef.SetNames)));
  LIndexes := FCatalogRef.Indexes('SMOKE.PCK');
  Assert.AreEqual(2, Integer(Length(LIndexes)));
  Assert.AreEqual(2, LIndexes[0]);
  Assert.AreEqual(7, LIndexes[1]);
end;

procedure TTestXcomHdCatalog.UnAvvisoDovrebbeArrivareSubitoAChiAscolta;
var
  LHeard: string;
  LCatalog: IXcomHdCatalog;
  LTyped: TXcomHdCatalog;
begin
  LHeard := '';
  LTyped := TXcomHdCatalog.Create(FFilesRef,
    procedure(const AText: string)
    begin
      LHeard := LHeard + AText + ';';
    end);
  LCatalog := LTyped;
  LTyped.AddDecoder('png', FDecoderRef);
  FFiles.Add('BLANKS.PCK', 3, 'png', TBytes.Create(1, 2));
  LCatalog.Find('BLANKS.PCK', 3, 32, 40, 2);
  LCatalog.Warn('a note');
  Assert.Contains(LHeard, 'too short');
  Assert.Contains(LHeard, 'a note;');
  Assert.AreEqual(2, Integer(Length(LCatalog.Warnings)));
end;

end.