{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the index from a frame to the sprite of the HD    }
{  pack (issue 217)                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdSpriteIndex;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.SurfaceSet,
  DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomSurface.HdCatalog, DelphiDoom.XcomSurface.HdSpriteIndex,
  DelphiDoom.Tests.XcomSurface.HdFakes;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdSpriteIndex = class
  strict private
    FFiles: TFakeHdFiles;
    FFilesRef: IXcomHdFiles;
    FCatalogRef: IXcomHdCatalog;
    FSet: TXcomSurfaceSet;
    FTerrain: TXcomSurfaceSet;
    FIndex: TXcomHdSpriteIndex;
    procedure Build;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnFotogrammaDiUnSetDelPacchettoDovrebbeAvereLaSuaImmagine;
    [Test]
    procedure UnFotogrammaSenzaFileNonDovrebbeAvereImmagine;
    [Test]
    procedure UnTerrenoDovrebbeEssereCercatoQuandoIlSetNonCe;
    [Test]
    procedure UnSetSconosciutoDovrebbeDareUnAvviso;
    [Test]
    procedure UnTerrenoCheSollevaDovrebbeDareUnAvviso;
    [Test]
    procedure IlFotogrammaDovrebbeDareLaSuaMisuraAlCatalogo;
    [Test]
    procedure UnNomeSenzaEstensioneDovrebbeEssereUnTerrenoAncheSeCeUnSet;
  end;

implementation

uses
  DelphiDoom.XcomSurface.HdImage;

const
  RED = $FFFF0000;
  SNoTerrain = 'no such terrain';

procedure TTestXcomHdSpriteIndex.Setup;
var
  LCatalog: TXcomHdCatalog;
  LDecoder: IXcomHdDecoder;
begin
  FFiles := TFakeHdFiles.Create;
  FFilesRef := FFiles;
  LCatalog := TXcomHdCatalog.Create(FFilesRef);
  FCatalogRef := LCatalog;
  LDecoder := TFakeHdDecoder.Create;
  LCatalog.AddDecoder('png', LDecoder);
  FSet := TXcomSurfaceSet.Create(32, 40);
  FSet.AddFrame(0);
  FSet.AddFrame(1);
  FTerrain := TXcomSurfaceSet.Create(32, 40);
  FTerrain.AddFrame(5);
  FIndex := TXcomHdSpriteIndex.Create(FCatalogRef);
end;

procedure TTestXcomHdSpriteIndex.TearDown;
begin
  FIndex.Free;
  FTerrain.Free;
  FSet.Free;
  FCatalogRef := nil;
  FFilesRef := nil;
end;

procedure TTestXcomHdSpriteIndex.Build;
begin
  FIndex.Build(
    function(const AName: string): TXcomSurfaceSet
    begin
      if SameText(AName, 'CURSOR.PCK') or SameText(AName, 'XBASES') then
        Result := FSet
      else
        Result := nil;
    end,
    function(const AName: string; AIndex: Integer): TXcomSurface
    begin
      if SameText(AName, 'BOOM') then
        raise EInvalidOpException.Create(SNoTerrain);
      if SameText(AName, 'AVENGER') or SameText(AName, 'XBASES') then
        Result := FTerrain.GetFrame(AIndex)
      else
        Result := nil;
    end);
end;

procedure TTestXcomHdSpriteIndex.UnFotogrammaDiUnSetDelPacchettoDovrebbeAvereLaSuaImmagine;
begin
  FFiles.Add('CURSOR.PCK', 1, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.AreEqual(1, FIndex.Count);
  Assert.IsNotNull(FIndex.Find(FSet.GetFrame(1), 2));
  Assert.AreEqual(Cardinal(RED), FIndex.Find(FSet.GetFrame(1), 2).Pixels[0]);
end;

procedure TTestXcomHdSpriteIndex.UnFotogrammaSenzaFileNonDovrebbeAvereImmagine;
begin
  FFiles.Add('CURSOR.PCK', 1, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.IsNull(FIndex.Find(FSet.GetFrame(0), 2));
  Assert.IsNull(FIndex.Find(FTerrain.GetFrame(5), 2));
end;

procedure TTestXcomHdSpriteIndex.UnTerrenoDovrebbeEssereCercatoQuandoIlSetNonCe;
begin
  FFiles.Add('AVENGER', 5, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.IsNotNull(FIndex.Find(FTerrain.GetFrame(5), 3));
  Assert.AreEqual(0, Integer(Length(FIndex.Warnings)));
end;

procedure TTestXcomHdSpriteIndex.UnSetSconosciutoDovrebbeDareUnAvviso;
begin
  FFiles.Add('NOTHING.PCK', 0, 'png', TFakeHdDecoder.FileOf(RED));
  FFiles.Add('CURSOR.PCK', 9, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.AreEqual(0, FIndex.Count);
  // the set nobody has, and the sprite the set does not have; the catalog has them too, for the log
  Assert.AreEqual(2, Integer(Length(FIndex.Warnings)));
  Assert.AreEqual(2, Integer(Length(FCatalogRef.Warnings)));
end;

procedure TTestXcomHdSpriteIndex.UnTerrenoCheSollevaDovrebbeDareUnAvviso;
begin
  FFiles.Add('BOOM', 0, 'png', TFakeHdDecoder.FileOf(RED));
  FFiles.Add('BOOM', 1, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.AreEqual(0, FIndex.Count);
  Assert.AreEqual(1, Integer(Length(FIndex.Warnings)));
  Assert.Contains(FIndex.Warnings[0], SNoTerrain);
end;

procedure TTestXcomHdSpriteIndex.IlFotogrammaDovrebbeDareLaSuaMisuraAlCatalogo;
var
  LImage: TXcomHdImage;
begin
  FFiles.Add('CURSOR.PCK', 0, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  LImage := FIndex.Find(FSet.GetFrame(0), 4);
  Assert.AreEqual(128, LImage.Width);
  Assert.AreEqual(160, LImage.Height);
end;

procedure TTestXcomHdSpriteIndex.UnNomeSenzaEstensioneDovrebbeEssereUnTerrenoAncheSeCeUnSet;
begin
  // the map draws the frames of the terrain: a set with the same name is another copy of them
  FFiles.Add('XBASES', 5, 'png', TFakeHdDecoder.FileOf(RED));
  Build;
  Assert.IsNotNull(FIndex.Find(FTerrain.GetFrame(5), 2));
  Assert.AreEqual(1, FIndex.Count);
end;

end.