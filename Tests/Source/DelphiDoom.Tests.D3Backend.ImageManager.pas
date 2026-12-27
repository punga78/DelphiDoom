{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the table of the images           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageManager;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.ImageManager.Intf,
  DelphiDoom.D3Backend.ImageManager,
  DelphiDoom.D3Backend.GlImage,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeImageFileLoader;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImageManager = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLines: TStringList;
    FLog: ILog;
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FLoader: TTestD3BackendImageFileLoader;
    FLoaderReference: IInterface;
    FManager: TD3ImageManager;
    FImages: ID3ImageManager;
    function FileImage(const AName: AnsiString; const AFilter: TMaterialTextureFilter = TMaterialTextureFilter.Default;
      const ARepeat: TMaterialTextureRepeat = TMaterialTextureRepeat.Repeated;
      const ADepth: TMaterialTextureDepth = TMaterialTextureDepth.Default;
      const ACube: TMaterialCubeMap = TMaterialCubeMap.Flat2D): ID3BackendImage;
    class function GlImage(const AImage: ID3BackendImage): TD3GlImage; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeAvereLeImmaginiDiInit;
    [Test]
    procedure DovrebbeDareLImmagineDiDefaultPerINomiVuotiEDefault;
    [Test]
    procedure DovrebbeTrovareLoStessoNomeSenzaTgaMaiuscoleEBarre;
    [Test]
    procedure DovrebbeFareUnaNuovaImmagineConUnAltroFiltroOUnAltraRipetizione;
    [Test]
    procedure DovrebbeDareLeImmaginiIncorporateQualunqueSianoIParametri;
    [Test]
    procedure DovrebbeTrovareUnNomeRimastoVuotoSenzaTga;
    [Test]
    procedure DovrebbeRifiutareIlBindDiUnaImmagineMaiCaricataDopoLaTabella;
    [Test]
    procedure DovrebbeRifiutareUnCuboCheCambiaStato;
    [Test]
    procedure DovrebbeTenereLaProfonditaPiuAlta;
    [Test]
    procedure DovrebbeCaricareIlFileSoloAlPrimoBind;
    [Test]
    procedure DovrebbeDareIPixelDiDefaultAUnFileCheNonSiCarica;
    [Test]
    procedure DovrebbeDareLaProfonditaBumpDelProgramma;
    [Test]
    procedure DovrebbeCaricareUnCuboDaSeiFile;
    [Test]
    procedure DovrebbeDareLeStesseIstanzeAlleInterazioniEAiMateriali;
    [Test]
    procedure DovrebbeRisolvereLImmagineDiUnoStadio;
    /// <summary>PurgeAllImages: the textures of the files and the built in images go, a bind loads them</summary>
    [Test]
    procedure DovrebbeRestituireOgniTexturaERicaricarlaAlBind;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.LineLog;

{ TTestD3BackendImageManager }

procedure TTestD3BackendImageManager.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLines := TStringList.Create;
  FLog := TTestD3BackendLineLog.Create(FLines);
  FDevice := TD3RecordingGlDevice.Create(FRecorder);
  FState := TD3GlState.Create(FDevice, TD3BackendSettings.Create, FLog, TD3GlConfig.Make(640, 480, 8, 16));
  FLoader := TTestD3BackendImageFileLoader.Create;
  FLoaderReference := FLoader;
  FManager := TD3ImageManager.Create(FDevice, FState, TD3ImageSettings.Create, FLog, TD3ImageConfig.Make, FLoader);
  FImages := FManager;
end;

procedure TTestD3BackendImageManager.TearDown;
begin
  FImages := nil;
  FManager := nil;
  FLoaderReference := nil;
  FState := nil;
  FDevice := nil;
  FLog := nil;
  FLines.Free;
  FRecorderReference := nil;
end;

function TTestD3BackendImageManager.FileImage(const AName: AnsiString; const AFilter: TMaterialTextureFilter;
  const ARepeat: TMaterialTextureRepeat; const ADepth: TMaterialTextureDepth;
  const ACube: TMaterialCubeMap): ID3BackendImage;
begin
  Result := FImages.ImageFromFile(AName, AFilter, True, ARepeat, ADepth, ACube);
end;

class function TTestD3BackendImageManager.GlImage(const AImage: ID3BackendImage): TD3GlImage;
begin
  Result := (AImage as TObject) as TD3GlImage;
end;

procedure TTestD3BackendImageManager.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ImageManager.Create(FDevice, FState, TD3ImageSettings.Create, FLog, TD3ImageConfig.Make, nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ImageManager.Create(nil, FState, TD3ImageSettings.Create, FLog, TD3ImageConfig.Make, FLoader);
    end, EArgumentNilException);
end;

procedure TTestD3BackendImageManager.DovrebbeAvereLeImmaginiDiInit;
const
  NAMES: array[0..21] of AnsiString = ('_default', '_white', '_black', '_borderClamp', '_flat', '_ambient',
    '_specularTable', '_specular2DTable', '_ramp', '_alphaRamp', '_alphaNotch', '_fog', '_fogEnter',
    '_normalCubeMap', '_noFalloff', '_quadratic', '_cinematic', '_scratch', '_scratch2', '_accum',
    '_scratchCubeMap', '_currentRender');
var
  LName: AnsiString;
begin
  // idImageManager::Init: 22 images, no file
  Assert.AreEqual(Integer(Length(NAMES)), FImages.ImageCount);
  Assert.AreEqual(0, FImages.FileImageCount);
  for LName in NAMES do
    Assert.IsNotNull(FImages.GetImage(LName), string(LName));
  Assert.IsNull(FImages.GetImage('_rgba8'), 'not an image of Init');
  Assert.AreEqual(0, FRecorder.Lines.Count, 'nothing is uploaded before the first bind');
end;

procedure TTestD3BackendImageManager.DovrebbeDareLImmagineDiDefaultPerINomiVuotiEDefault;
var
  LDefault: ID3BackendImage;
begin
  LDefault := FImages.GetImage('_default');
  Assert.AreEqual(Pointer(LDefault), Pointer(FileImage('')));
  Assert.AreEqual(Pointer(LDefault), Pointer(FileImage('DEFAULT')));
  Assert.AreEqual(Pointer(LDefault), Pointer(FileImage('_Default')));
  Assert.AreEqual(0, FImages.FileImageCount);
end;

procedure TTestD3BackendImageManager.DovrebbeTrovareLoStessoNomeSenzaTgaMaiuscoleEBarre;
var
  LImage: ID3BackendImage;
begin
  LImage := FileImage('textures/base/wall.tga');
  Assert.AreEqual('textures/base/wall', string(LImage.Name));
  Assert.AreEqual(Pointer(LImage), Pointer(FileImage('Textures\Base\WALL')));
  // the replace of the original is case sensitive: ".TGA" stays in the name
  Assert.AreNotEqual(Pointer(LImage), Pointer(FileImage('textures/base/wall.TGA')));
  // also inside an image program
  Assert.AreEqual('addnormals( a, b )', string(FileImage('addnormals( a.tga, b.tga )').Name));
  Assert.AreEqual(3, FImages.FileImageCount);
end;

procedure TTestD3BackendImageManager.DovrebbeFareUnaNuovaImmagineConUnAltroFiltroOUnAltraRipetizione;
var
  LImage: ID3BackendImage;
begin
  LImage := FileImage('a/b');
  Assert.AreNotEqual(Pointer(LImage), Pointer(FileImage('a/b', TMaterialTextureFilter.Nearest)));
  Assert.AreNotEqual(Pointer(LImage), Pointer(FileImage('a/b', TMaterialTextureFilter.Default,
    TMaterialTextureRepeat.Clamp)));
  Assert.AreEqual(Pointer(LImage), Pointer(FileImage('a/b')));
  Assert.AreEqual(3, FImages.FileImageCount);
end;

procedure TTestD3BackendImageManager.DovrebbeDareLeImmaginiIncorporateQualunqueSianoIParametri;
begin
  Assert.AreEqual(Pointer(FImages.GetImage('_white')), Pointer(FileImage('_white', TMaterialTextureFilter.Nearest,
    TMaterialTextureRepeat.Clamp, TMaterialTextureDepth.Bump, TMaterialCubeMap.Native)));
  Assert.AreEqual(0, FImages.FileImageCount);
end;

procedure TTestD3BackendImageManager.DovrebbeTrovareUnNomeRimastoVuotoSenzaTga;
var
  LImage: ID3BackendImage;
begin
  // ".tga" alone is an empty name after the replace: the second reference finds it
  LImage := FileImage('.tga');
  Assert.AreEqual('', string(LImage.Name));
  Assert.AreEqual(Pointer(LImage), Pointer(FileImage('.tga')));
  Assert.AreEqual(1, FImages.FileImageCount);
end;

procedure TTestD3BackendImageManager.DovrebbeRifiutareIlBindDiUnaImmagineMaiCaricataDopoLaTabella;
var
  LFile: ID3BackendImage;
  LBuiltIn: ID3BackendImage;
begin
  FLoader.Add('a/b', 4);
  LFile := FileImage('a/b');
  LBuiltIn := FImages.GetImage('_white');
  FImages := nil;
  FManager := nil;
  Assert.WillRaise(
    procedure
    begin
      LFile.Bind;
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      LBuiltIn.Bind;
    end, ED3BackendException);
  Assert.AreEqual(0, FLoader.Requests.Count);
end;

procedure TTestD3BackendImageManager.DovrebbeRifiutareUnCuboCheCambiaStato;
begin
  FileImage('env/sky', TMaterialTextureFilter.Default, TMaterialTextureRepeat.Repeated,
    TMaterialTextureDepth.Default, TMaterialCubeMap.Camera);
  Assert.WillRaise(
    procedure
    begin
      FileImage('env/sky');
    end, ED3BackendException);
end;

procedure TTestD3BackendImageManager.DovrebbeTenereLaProfonditaPiuAlta;
var
  LImage: ID3BackendImage;
begin
  FLoader.Add('a/b', 4);
  LImage := FileImage('a/b', TMaterialTextureFilter.Default, TMaterialTextureRepeat.Repeated,
    TMaterialTextureDepth.Bump);
  // the same image, with the higher of the two depths
  Assert.AreEqual(Pointer(LImage), Pointer(FileImage('a/b', TMaterialTextureFilter.Default,
    TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Diffuse)));
  LImage.Bind;
  Assert.AreEqual(Ord(TMaterialTextureDepth.Bump), Ord(GlImage(LImage).Depth));
end;

procedure TTestD3BackendImageManager.DovrebbeCaricareIlFileSoloAlPrimoBind;
var
  LImage: ID3BackendImage;
begin
  FLoader.Add('a/b', 8);
  LImage := FileImage('a/b.tga');
  Assert.AreEqual(0, FLoader.Requests.Count, 'not loaded when found');
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, GlImage(LImage).Texture);
  LImage.Bind;
  LImage.Bind;
  Assert.AreEqual('image a/b', FLoader.Requests.Text.Trim);
  Assert.AreEqual(8, GlImage(LImage).UploadWidth);
  Assert.AreEqual(1, FImages.LoadedFileCount);
  Assert.AreEqual(0, FImages.DefaultedFileCount);
end;

procedure TTestD3BackendImageManager.DovrebbeDareIPixelDiDefaultAUnFileCheNonSiCarica;
var
  LImage: ID3BackendImage;
begin
  LImage := FileImage('missing/one');
  LImage.Bind;
  Assert.IsTrue(GlImage(LImage).Defaulted, 'MakeDefault');
  Assert.AreEqual(1, FImages.DefaultedFileCount);
  Assert.AreEqual('missing/one', string(FImages.DefaultedFileNames[0]));
  Assert.AreEqual(0, FImages.LoadedFileCount);
  Assert.IsTrue(FLines.IndexOf('WARNING Couldn''t load image: missing/one') >= 0, FLines.Text);
end;

procedure TTestD3BackendImageManager.DovrebbeDareLaProfonditaBumpDelProgramma;
var
  LImage: ID3BackendImage;
begin
  FLoader.Add('heightmap( a, 4 )', 4, True);
  LImage := FileImage('heightmap( a, 4 )');
  LImage.Bind;
  Assert.AreEqual(Ord(TMaterialTextureDepth.Bump), Ord(GlImage(LImage).Depth));
end;

procedure TTestD3BackendImageManager.DovrebbeCaricareUnCuboDaSeiFile;
var
  LImage: ID3BackendImage;
begin
  FLoader.Add('env/cloudy', 4);
  LImage := FileImage('env/cloudy', TMaterialTextureFilter.Default, TMaterialTextureRepeat.Repeated,
    TMaterialTextureDepth.Default, TMaterialCubeMap.Camera);
  LImage.Bind;
  Assert.AreEqual('cube env/cloudy 2', FLoader.Requests.Text.Trim);
  Assert.AreEqual(Ord(TD3TextureType.Cubic), Ord(GlImage(LImage).TextureType));
  FileImage('env/none', TMaterialTextureFilter.Default, TMaterialTextureRepeat.Repeated,
    TMaterialTextureDepth.Default, TMaterialCubeMap.Native).Bind;
  Assert.IsTrue(FLines.IndexOf('WARNING Couldn''t load cube image: env/none') >= 0, FLines.Text);
end;

procedure TTestD3BackendImageManager.DovrebbeDareLeStesseIstanzeAlleInterazioniEAiMateriali;
begin
  // the interactions compare _black by address with the image of a stage
  Assert.AreEqual(Pointer(FImages.GetImage('_black')), Pointer(FManager.BlackImage));
  Assert.AreEqual(Pointer(FileImage('_black')), Pointer(FManager.BlackImage));
  Assert.AreEqual(Pointer(FImages.GetImage('_flat')), Pointer(FManager.FlatNormalMap));
  Assert.AreEqual(Pointer(FImages.GetImage('_ambient')), Pointer(FManager.AmbientNormalMap));
  Assert.AreEqual(Pointer(FImages.GetImage('_normalCubeMap')), Pointer(FManager.NormalCubeMap));
  Assert.AreEqual(Pointer(FImages.GetImage('_specularTable')), Pointer(FManager.SpecularTable));
  Assert.AreEqual(Pointer(FImages.GetImage('_specular2DTable')), Pointer(FManager.Specular2DTable));
end;

procedure TTestD3BackendImageManager.DovrebbeRisolvereLImmagineDiUnoStadio;
var
  LReference: TMaterialImageReference;
begin
  LReference := Default(TMaterialImageReference);
  LReference.Name := 'textures/a.tga';
  LReference.Filter := TMaterialTextureFilter.Linear;
  LReference.RepeatMode := TMaterialTextureRepeat.Clamp;
  LReference.AllowPicmip := True;
  Assert.AreEqual(Pointer(FManager.ResolveImage(LReference)), Pointer(FileImage('textures/a',
    TMaterialTextureFilter.Linear, TMaterialTextureRepeat.Clamp)));
end;

procedure TTestD3BackendImageManager.DovrebbeRestituireOgniTexturaERicaricarlaAlBind;
var
  LFile: ID3BackendImage;
  LWhite: ID3BackendImage;
begin
  FLoader.Add('a/b', 8);
  LFile := FileImage('a/b');
  LWhite := FImages.GetImage('_white');
  LFile.Bind;
  LWhite.Bind;
  Assert.IsTrue(GlImage(LFile).Texture <> D3_TEXTURE_NOT_LOADED);
  Assert.IsTrue(GlImage(LWhite).Texture <> D3_TEXTURE_NOT_LOADED);
  FImages.PurgeAllImages;
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, GlImage(LFile).Texture, 'the file');
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, GlImage(LWhite).Texture, 'the built in image');
  LFile.Bind;
  LWhite.Bind;
  Assert.IsTrue(GlImage(LFile).Texture <> D3_TEXTURE_NOT_LOADED);
  Assert.IsTrue(GlImage(LWhite).Texture <> D3_TEXTURE_NOT_LOADED);
  Assert.AreEqual('image a/b'#13#10'image a/b', FLoader.Requests.Text.Trim, 'read again');
  Assert.AreEqual(2, FImages.LoadedFileCount, 'counted again');
end;

end.
