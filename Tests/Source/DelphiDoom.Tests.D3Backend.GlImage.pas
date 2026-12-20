{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - an image and its texture          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlImage;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.GlImage,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlImage = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLines: TStringList;
    FLog: ILog;
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: TD3ImageSettings;
    FSettingsReference: IInterface;
    function CreateImage(const AConfig: TD3ImageConfig; const AGenerator: TD3ImageGenerator): TD3GlImage;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeNascereSenzaTexture;
    [Test]
    procedure DovrebbeChiamareIlGeneratoreSoloAlPrimoBind;
    [Test]
    procedure DovrebbeDareErroreSenzaGeneratoreNeTexture;
    [Test]
    procedure DovrebbeCancellareLaTextureEDimenticareILegami;
    [Test]
    procedure DovrebbeTenereIParametriSenzaContesto;
    [Test]
    procedure DovrebbeRifiutareLaTavolozzaDelleNormalMap;
    [Test]
    procedure DovrebbeRifiutarePixelDiTroppoPochiByte;
    [Test]
    procedure DovrebbeRifiutareUnFotogrammaDiTroppoPochiByte;
    [Test]
    procedure DovrebbeRifiutareUnCuboSenzaSeiFacce;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.LineLog;

function Pixels(const AWidth, AHeight: Integer; const AValue: Byte): TBytes;
begin
  SetLength(Result, AWidth * AHeight * 4);
  FillChar(Result[0], Length(Result), AValue);
end;

{ TTestD3BackendGlImage }

procedure TTestD3BackendGlImage.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLines := TStringList.Create;
  FLog := TTestD3BackendLineLog.Create(FLines);
  FDevice := TD3RecordingGlDevice.Create(FRecorder);
  FState := TD3GlState.Create(FDevice, TD3BackendSettings.Create, FLog, TD3GlConfig.Make(640, 480, 4, 16));
  FSettings := TD3ImageSettings.Create;
  FSettingsReference := FSettings;
end;

procedure TTestD3BackendGlImage.TearDown;
begin
  FState := nil;
  FDevice := nil;
  FLog := nil;
  FLines.Free;
  FSettingsReference := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendGlImage.CreateImage(const AConfig: TD3ImageConfig;
  const AGenerator: TD3ImageGenerator): TD3GlImage;
begin
  Result := TD3GlImage.Create(FDevice, FState, FSettings, FLog, AConfig, 'picture', AGenerator);
end;

procedure TTestD3BackendGlImage.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlImage.Create(nil, FState, FSettings, FLog, TD3ImageConfig.Make, 'a', nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3GlImage.Create(FDevice, nil, FSettings, FLog, TD3ImageConfig.Make, 'a', nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3GlImage.Create(FDevice, FState, nil, FLog, TD3ImageConfig.Make, 'a', nil);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3GlImage.Create(FDevice, FState, FSettings, nil, TD3ImageConfig.Make, 'a', nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendGlImage.DovrebbeNascereSenzaTexture;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, LImage.Texture);
  Assert.IsTrue(LImage.TextureType = TD3TextureType.Disabled);
  Assert.AreEqual(AnsiString('picture'), LImage.Name);
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendGlImage.DovrebbeChiamareIlGeneratoreSoloAlPrimoBind;
var
  LImage: TD3GlImage;
  LReference: IInterface;
  LCalls: Integer;
begin
  LCalls := 0;
  LImage := CreateImage(TD3ImageConfig.Make,
    procedure(const AImage: ID3GeneratedImage)
    begin
      Inc(LCalls);
      AImage.GenerateImage(Pixels(2, 2, 255), 2, 2, TMaterialTextureFilter.Nearest, False,
        TMaterialTextureRepeat.Clamp, TMaterialTextureDepth.HighQuality);
    end);
  LReference := LImage;
  LImage.Bind;
  LImage.Bind;
  Assert.AreEqual(1, LCalls);
  Assert.AreEqual(Cardinal(1), LImage.Texture);
  Assert.AreEqual(2, LImage.UploadWidth);
  Assert.IsTrue(LImage.TextureType = TD3TextureType.Texture2D);
  // 2 x 2 opaque white in high quality: GL_RGB8
  Assert.AreEqual(Cardinal($8051), LImage.InternalFormat);
end;

procedure TTestD3BackendGlImage.DovrebbeDareErroreSenzaGeneratoreNeTexture;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  Assert.WillRaise(
    procedure
    begin
      LImage.Bind;
    end, ED3BackendException);
end;

procedure TTestD3BackendGlImage.DovrebbeCancellareLaTextureEDimenticareILegami;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  LImage.GenerateImage(Pixels(1, 1, 7), 1, 1, TMaterialTextureFilter.Nearest, False, TMaterialTextureRepeat.Clamp,
    TMaterialTextureDepth.HighQuality);
  FRecorder.Lines.Clear;
  LImage.PurgeImage;
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, LImage.Texture);
  Assert.AreEqual(1, FRecorder.Lines.Count);
  Assert.StartsWith('glDeleteTextures(1,h:', FRecorder.Lines[0]);
  // a second purge has nothing to delete
  LImage.PurgeImage;
  Assert.AreEqual(1, FRecorder.Lines.Count);
end;

procedure TTestD3BackendGlImage.DovrebbeTenereIParametriSenzaContesto;
var
  LConfig: TD3ImageConfig;
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LConfig := TD3ImageConfig.Make;
  LConfig.IsInitialized := False;
  LImage := CreateImage(LConfig, nil);
  LReference := LImage;
  LImage.GenerateImage(Pixels(4, 4, 7), 4, 4, TMaterialTextureFilter.Linear, True, TMaterialTextureRepeat.ClampToZero,
    TMaterialTextureDepth.Bump);
  Assert.AreEqual(0, FRecorder.Lines.Count);
  Assert.IsTrue(LImage.Filter = TMaterialTextureFilter.Linear);
  Assert.IsTrue(LImage.RepeatMode = TMaterialTextureRepeat.ClampToZero);
  Assert.IsTrue(LImage.Depth = TMaterialTextureDepth.Bump);
  Assert.AreEqual(D3_TEXTURE_NOT_LOADED, LImage.Texture);
end;

procedure TTestD3BackendGlImage.DovrebbeRifiutareLaTavolozzaDelleNormalMap;
var
  LConfig: TD3ImageConfig;
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  // image_useNormalCompression 1 with a shared palette asks GL_COLOR_INDEX8_EXT, which is not ported
  LConfig := TD3ImageConfig.Make;
  LConfig.SharedTexturePaletteAvailable := True;
  FSettings.SetUseNormalCompression(1);
  LImage := CreateImage(LConfig, nil);
  LReference := LImage;
  Assert.WillRaise(
    procedure
    begin
      LImage.GenerateImage(Pixels(2, 2, 7), 2, 2, TMaterialTextureFilter.Default, True,
        TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Bump);
    end, ED3BackendException);
end;

procedure TTestD3BackendGlImage.DovrebbeRifiutarePixelDiTroppoPochiByte;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  Assert.WillRaise(
    procedure
    begin
      LImage.GenerateImage(Pixels(2, 1, 7), 2, 2, TMaterialTextureFilter.Default, True,
        TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Default);
    end, ED3BackendException);
end;

procedure TTestD3BackendGlImage.DovrebbeRifiutareUnFotogrammaDiTroppoPochiByte;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  // the original reads the frame of a cinematic without a size: here a short frame is an error, before any call
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  Assert.WillRaise(
    procedure
    begin
      LImage.UploadScratch(Pixels(4, 4, 7), 4, 24);
    end, ED3BackendException);
  Assert.WillRaise(
    procedure
    begin
      LImage.UploadScratch(nil, 0, 0);
    end, ED3BackendException);
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendGlImage.DovrebbeRifiutareUnCuboSenzaSeiFacce;
var
  LImage: TD3GlImage;
  LReference: IInterface;
begin
  LImage := CreateImage(TD3ImageConfig.Make, nil);
  LReference := LImage;
  Assert.WillRaise(
    procedure
    begin
      LImage.GenerateCubeImage([Pixels(2, 2, 7)], 2, TMaterialTextureFilter.Default, True,
        TMaterialTextureDepth.Default);
    end, ED3BackendException);
end;

end.
