{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the loading of the image files    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageFileLoader;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Imaging.ImageProgram.Intf,
  DelphiDoom.Tests.D3Backend.FakeProgramImages;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImageFileLoader = class(TObject)
  strict private
    FImages: TTestD3BackendProgramImages;
    FImagesReference: IInterface;
    FLines: TStringList;
    class function Numbered(const ASize: Integer; const AFirst: Byte): TImagingRgbaImage; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeCaricareUnFileComeProgramma;
    [Test]
    procedure DovrebbeDareFalsoPerUnFileCheManca;
    [Test]
    procedure DovrebbeDareBumpPerUnaHeightmap;
    [Test]
    procedure DovrebbeLeggereLeSeiFacceDegliAssi;
    [Test]
    procedure DovrebbeGirareLeFacceDellaCamera;
    [Test]
    procedure DovrebbeAvvisareDiUnaFacciaDiAltraMisura;
    [Test]
    procedure DovrebbeDareFalsoSenzaFacceSenzaAvviso;
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Imaging.Rgba.Sampler,
  DelphiDoom.D3Backend.ImageFileLoader.Intf,
  DelphiDoom.D3Backend.ImageFileLoader,
  DelphiDoom.Tests.D3Backend.LineLog;

{ TTestD3BackendImageFileLoader }

procedure TTestD3BackendImageFileLoader.Setup;
begin
  FImages := TTestD3BackendProgramImages.Create;
  FImagesReference := FImages;
  FLines := TStringList.Create;
end;

procedure TTestD3BackendImageFileLoader.TearDown;
begin
  FLines.Free;
  FImagesReference := nil;
end;

class function TTestD3BackendImageFileLoader.Numbered(const ASize: Integer; const AFirst: Byte): TImagingRgbaImage;
var
  LIndex: Integer;
begin
  Result := TImagingRgbaImage.Create(ASize, ASize);
  for LIndex := 0 to High(Result.Pixels) do
    Result.Pixels[LIndex] := Byte(AFirst + LIndex);
end;

procedure TTestD3BackendImageFileLoader.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ImageFileLoader.Create(nil, TTestD3BackendLineLog.Create(FLines));
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ImageFileLoader.Create(FImages, nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendImageFileLoader.DovrebbeCaricareUnFileComeProgramma;
var
  LLoader: ID3ImageFileLoader;
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
begin
  FImages.Add('textures/a', Numbered(4, 1));
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  LDepth := TMaterialTextureDepth.Diffuse;
  Assert.IsTrue(LLoader.LoadImageProgram('textures/a', LImage, LDepth));
  Assert.IsTrue(LImage.SameAs(Numbered(4, 1)));
  Assert.AreEqual(Ord(TMaterialTextureDepth.Diffuse), Ord(LDepth), 'a plain file keeps the depth');
end;

procedure TTestD3BackendImageFileLoader.DovrebbeDareFalsoPerUnFileCheManca;
var
  LLoader: ID3ImageFileLoader;
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
begin
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  LDepth := TMaterialTextureDepth.Default;
  Assert.IsFalse(LLoader.LoadImageProgram('textures/none', LImage, LDepth));
  Assert.IsTrue(LImage.IsEmpty);
end;

procedure TTestD3BackendImageFileLoader.DovrebbeDareBumpPerUnaHeightmap;
var
  LLoader: ID3ImageFileLoader;
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
begin
  FImages.Add('h', Numbered(4, 0));
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  LDepth := TMaterialTextureDepth.Default;
  Assert.IsTrue(LLoader.LoadImageProgram('heightmap( h, 4 )', LImage, LDepth));
  Assert.AreEqual(Ord(TMaterialTextureDepth.Bump), Ord(LDepth));
  Assert.AreEqual(4, LImage.Width);
end;

procedure TTestD3BackendImageFileLoader.DovrebbeLeggereLeSeiFacceDegliAssi;
const
  SIDES: array[0..5] of string = ('_px.tga', '_nx.tga', '_py.tga', '_ny.tga', '_pz.tga', '_nz.tga');
var
  LLoader: ID3ImageFileLoader;
  LFaces: TArray<TBytes>;
  LSize, LFace: Integer;
begin
  for LFace := 0 to 5 do
    FImages.Add('env/c' + SIDES[LFace], Numbered(2, LFace * 16));
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  Assert.IsTrue(LLoader.LoadCubeImages('env/c', TMaterialCubeMap.Native, LFaces, LSize));
  Assert.AreEqual(2, LSize);
  Assert.AreEqual(6, FImages.Requests.Count);
  for LFace := 0 to 5 do
  begin
    Assert.AreEqual('env/c' + SIDES[LFace], FImages.Requests[LFace]);
    Assert.AreEqual(Integer(LFace * 16), Integer(LFaces[LFace][0]), 'the face is as it is');
  end;
end;

procedure TTestD3BackendImageFileLoader.DovrebbeGirareLeFacceDellaCamera;
const
  SIDES: array[0..5] of string = ('_forward.tga', '_back.tga', '_left.tga', '_right.tga', '_up.tga', '_down.tga');
var
  LLoader: ID3ImageFileLoader;
  LFaces: TArray<TBytes>;
  LSize, LFace: Integer;
  LExpected: TImagingRgbaImage;
begin
  for LFace := 0 to 5 do
    FImages.Add('env/cam' + SIDES[LFace], Numbered(4, LFace * 64));
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  Assert.IsTrue(LLoader.LoadCubeImages('env/cam', TMaterialCubeMap.Camera, LFaces, LSize));
  // R_LoadCubeImages: forward, up and down rotated; back rotated and flipped both ways; left flipped vertically;
  // right horizontally
  for LFace := 0 to 5 do
  begin
    LExpected := Numbered(4, LFace * 64);
    case LFace of
      0, 4, 5:
        TImagingRgbaSampler.RotatePic(LExpected);
      1:
        begin
          TImagingRgbaSampler.RotatePic(LExpected);
          TImagingRgbaSampler.HorizontalFlip(LExpected);
          TImagingRgbaSampler.VerticalFlip(LExpected);
        end;
      2:
        TImagingRgbaSampler.VerticalFlip(LExpected);
      3:
        TImagingRgbaSampler.HorizontalFlip(LExpected);
    end;
    Assert.IsTrue(TImagingRgbaImage.FromBytes(4, 4, LFaces[LFace]).SameAs(LExpected), SIDES[LFace]);
  end;
end;

procedure TTestD3BackendImageFileLoader.DovrebbeAvvisareDiUnaFacciaDiAltraMisura;
var
  LLoader: ID3ImageFileLoader;
  LFaces: TArray<TBytes>;
  LSize: Integer;
begin
  FImages.Add('env/m_px.tga', Numbered(4, 0));
  FImages.Add('env/m_nx.tga', Numbered(2, 0));
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  Assert.IsFalse(LLoader.LoadCubeImages('env/m', TMaterialCubeMap.Native, LFaces, LSize));
  Assert.AreEqual('WARNING Mismatched sizes on cube map ''env/m''', FLines.Text.Trim);
  Assert.AreEqual(2, FImages.Requests.Count, 'the original stops at the face of another size');
end;

procedure TTestD3BackendImageFileLoader.DovrebbeDareFalsoSenzaFacceSenzaAvviso;
var
  LLoader: ID3ImageFileLoader;
  LFaces: TArray<TBytes>;
  LSize: Integer;
begin
  LLoader := TD3ImageFileLoader.Create(FImages, TTestD3BackendLineLog.Create(FLines));
  Assert.IsFalse(LLoader.LoadCubeImages('env/none', TMaterialCubeMap.Native, LFaces, LSize));
  // every face missing has the size 0 of the first one: no warning, the six are asked
  Assert.AreEqual(0, FLines.Count, FLines.Text);
  Assert.AreEqual(6, FImages.Requests.Count);
end;

end.
