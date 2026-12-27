{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the turning car of the menu of Speed Haste             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.CarPreview;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework,
  DelphiDoom.Logging.Intf, DelphiDoom.Speed.FileSource.Intf, DelphiDoom.Speed.GamePalettes.Intf,
  DelphiDoom.Speed.CarPictures.Types, DelphiDoom.Speed.CarPreview.Intf, DelphiDoom.Tests.Speed.Fakes,
  DelphiDoom.Tests.Speed.FakeFileSource, DelphiDoom.Tests.Speed.FakeGamePalettes;

type
  [TestFixture]
  [Category('speed')]
  TTestSpeedCarPreview = class(TObject)
  strict private
    FFiles: TFakeSpeedFileSource;
    FFilesReference: ISpeedFileSource;
    FPalettes: TFakeSpeedGamePalettes;
    FPalettesReference: ISpeedGamePalettes;
    FLog: TFakeLog;
    FLogReference: ILog;
    FPreview: ISpeedCarPreview;
    function CountOpaque(const AImage: TSpeedCarSpriteImage): Integer;
    function SameImage(const AFirst, ASecond: TSpeedCarSpriteImage): Boolean;
    class function LiveryModel: TBytes; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareIServiziNil;
    [Test]
    procedure DovrebbeDisegnareLAutoDalSuoModello;
    [Test]
    procedure DovrebbeDareImmaginiDiverseDaDueLati;
    [Test]
    procedure DovrebbeRipartireDaCapoDopoUnGiro;
    [Test]
    procedure DovrebbeLeggereIlModelloUnaVoltaSola;
    [Test]
    procedure DovrebbeDareFalsoEAvvisareUnaVoltaSenzaModello;
    [Test]
    procedure DovrebbeDareFalsoPerUnModelloRovinato;
    [Test]
    procedure DovrebbeDareFalsoPerUnModelloSenzaFacce;
    [Test]
    procedure DovrebbeAspettareLePaletteDelGioco;
    [Test]
    procedure DovrebbeDareFalsoPerUnaAutoFuoriDallaTabella;
    [Test]
    procedure DovrebbeMettereLaLivreaQuandoCiSonoLeTexture;
    [Test]
    procedure DovrebbeDisegnareConRenderLoStessoAngoloDiRenderAngle;
  end;

implementation

uses
  DelphiDoom.Models.I3d.Factory, DelphiDoom.Models.I3dMeshBuilder.Intf, DelphiDoom.Racing.Types,
  DelphiDoom.Racing.CarData, DelphiDoom.Speed.CarSpriteRenderer, DelphiDoom.Speed.CarPreview,
  DelphiDoom.Speed.Factory, DelphiDoom.Tests.Models.I3dFileBuilder, DelphiDoom.Tests.Speed.FakeTextureSource;

const
  TRANSPARENT_INDEX = 255;
  // the cars 0 and 1 have the same model, the car 1 has the texture f_1_4 replaced by f_1_4_01_03.png
  FIRST_CAR = 0;
  LIVERY_CAR = 1;

{ TTestSpeedCarPreview }

procedure TTestSpeedCarPreview.Setup;
begin
  FFiles := TFakeSpeedFileSource.Create;
  FFilesReference := FFiles;
  FFiles.Add(RACING_CAR_DATA[FIRST_CAR].Model3d, TI3dFileBuilder.CarModel);
  FPalettes := TFakeSpeedGamePalettes.Create;
  FPalettesReference := FPalettes;
  FPalettes.Ready := True;
  FLog := TFakeLog.Create;
  FLogReference := FLog;
  FPreview := TSpeedFactory.CreateCarPreview(FFilesReference, FPalettesReference, FLogReference);
end;

procedure TTestSpeedCarPreview.TearDown;
begin
  FPreview := nil;
  FPalettesReference := nil;
  FFilesReference := nil;
  FLogReference := nil;
end;

function TTestSpeedCarPreview.CountOpaque(const AImage: TSpeedCarSpriteImage): Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(AImage.Pixels) do
    if AImage.Pixels[LIndex] <> TRANSPARENT_INDEX then
      Inc(Result);
end;

function TTestSpeedCarPreview.SameImage(const AFirst, ASecond: TSpeedCarSpriteImage): Boolean;
begin
  Result := (AFirst.Width = ASecond.Width) and (AFirst.Height = ASecond.Height) and
    (AFirst.LeftOffset = ASecond.LeftOffset) and (AFirst.TopOffset = ASecond.TopOffset) and
    (Length(AFirst.Pixels) = Length(ASecond.Pixels)) and
    ((Length(AFirst.Pixels) = 0) or CompareMem(@AFirst.Pixels[0], @ASecond.Pixels[0], Length(AFirst.Pixels)));
end;

class function TTestSpeedCarPreview.LiveryModel: TBytes;
var
  LBuilder: TI3dFileBuilder;
  LTextured, LBase, LFace: Integer;
begin
  // a body of quads with the texture that the table of the cars replaces for the car 1
  LBuilder := TI3dFileBuilder.Create;
  try
    LTextured := LBuilder.AddMaterial(1, 0, 'f_1_4', 5);
    LBuilder.AddNormal(0, 65536, 0);
    for LFace := 0 to 3 do
    begin
      LBase := LBuilder.AddVertex(-800000, 100000 + LFace * 50000, -2000000);
      LBuilder.AddVertex(800000, 100000 + LFace * 50000, -2000000);
      LBuilder.AddVertex(800000, 400000, 2000000 - LFace * 3000);
      LBuilder.AddVertex(-800000, 400000, 2000000);
      LBuilder.AddFace(LTextured, 0, [TI3dFileBuilder.Corner(LBase, 0, 0, 0),
        TI3dFileBuilder.Corner(LBase + 1, 0, 8388608, 0), TI3dFileBuilder.Corner(LBase + 2, 0, 8388608, 8388608),
        TI3dFileBuilder.Corner(LBase + 3, 0, 0, 8388608)]);
    end;
    Result := LBuilder.Build;
  finally
    LBuilder.Free;
  end;
end;

procedure TTestSpeedCarPreview.DovrebbeRifiutareIServiziNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TSpeedFactory.CreateCarPreview(nil, FPalettesReference, FLogReference);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TSpeedFactory.CreateCarPreview(FFilesReference, nil, FLogReference);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TSpeedFactory.CreateCarPreview(FFilesReference, FPalettesReference, nil);
    end, EArgumentNilException);
end;

procedure TTestSpeedCarPreview.DovrebbeDisegnareLAutoDalSuoModello;
var
  LImage: TSpeedCarSpriteImage;
begin
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 0, LImage));
  Assert.AreEqual(SPEED_CAR_PREVIEW_STEPS, FPreview.StepCount);
  Assert.AreEqual<Integer>(TRANSPARENT_INDEX, FPreview.TransparentIndex);
  Assert.AreEqual(LImage.Width * LImage.Height, Integer(Length(LImage.Pixels)));
  Assert.IsTrue(CountOpaque(LImage) > 50, 'the car is not drawn');
  Assert.IsTrue(CountOpaque(LImage) < Length(LImage.Pixels), 'the picture has no transparent pixel');
  Assert.AreEqual(0, FLog.Warnings.Count);
end;

procedure TTestSpeedCarPreview.DovrebbeDareImmaginiDiverseDaDueLati;
var
  LFront, LSide: TSpeedCarSpriteImage;
begin
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 0, LFront));
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, SPEED_CAR_PREVIEW_STEPS div 4, LSide));
  Assert.IsFalse(SameImage(LFront, LSide), 'the car does not turn');
end;

procedure TTestSpeedCarPreview.DovrebbeRipartireDaCapoDopoUnGiro;
var
  LFirst, LAgain, LLast, LBefore: TSpeedCarSpriteImage;
begin
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 0, LFirst));
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, SPEED_CAR_PREVIEW_STEPS, LAgain));
  Assert.IsTrue(SameImage(LFirst, LAgain));
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, SPEED_CAR_PREVIEW_STEPS - 1, LLast));
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, -1, LBefore));
  Assert.IsTrue(SameImage(LLast, LBefore));
end;

procedure TTestSpeedCarPreview.DovrebbeLeggereIlModelloUnaVoltaSola;
var
  LImage: TSpeedCarSpriteImage;
  LStep: Integer;
begin
  // the cars 0 and 1 share CAR0N0A.I3D: the model is read and parsed once for both, and for every side
  Assert.AreEqual(RACING_CAR_DATA[FIRST_CAR].Model3d, RACING_CAR_DATA[LIVERY_CAR].Model3d);
  for LStep := 0 to SPEED_CAR_PREVIEW_STEPS - 1 do
    Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, LStep, LImage));
  Assert.IsTrue(FPreview.TryPicture(LIVERY_CAR, 3, LImage));
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 3, LImage));
  Assert.AreEqual(1, FFiles.ReadsOf(RACING_CAR_DATA[FIRST_CAR].Model3d));
end;

procedure TTestSpeedCarPreview.DovrebbeDareFalsoEAvvisareUnaVoltaSenzaModello;
var
  LImage: TSpeedCarSpriteImage;
  LMissing: Integer;
begin
  // the first car whose model the fake files do not have
  LMissing := FIRST_CAR;
  while (LMissing < RACING_CAR_COUNT - 1) and
    (RACING_CAR_DATA[LMissing].Model3d = RACING_CAR_DATA[FIRST_CAR].Model3d) do
    Inc(LMissing);
  Assert.AreNotEqual(RACING_CAR_DATA[FIRST_CAR].Model3d, RACING_CAR_DATA[LMissing].Model3d);
  Assert.IsFalse(FPreview.TryPicture(LMissing, 0, LImage));
  Assert.IsFalse(FPreview.TryPicture(LMissing, 1, LImage));
  Assert.AreEqual(0, Integer(Length(LImage.Pixels)));
  Assert.AreEqual(1, FLog.Warnings.Count);
  Assert.AreEqual(1, FFiles.ReadsOf(RACING_CAR_DATA[LMissing].Model3d));
  // the other cars are drawn anyway
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 0, LImage));
end;

procedure TTestSpeedCarPreview.DovrebbeDareFalsoPerUnModelloRovinato;
var
  LImage: TSpeedCarSpriteImage;
begin
  FFiles.Add(RACING_CAR_DATA[FIRST_CAR].Model3d, TBytes.Create(1, 2, 3, 4));
  Assert.IsFalse(FPreview.TryPicture(FIRST_CAR, 0, LImage));
  Assert.IsFalse(FPreview.TryPicture(FIRST_CAR, 1, LImage));
  Assert.AreEqual(1, FLog.Warnings.Count);
end;

procedure TTestSpeedCarPreview.DovrebbeDareFalsoPerUnModelloSenzaFacce;
var
  LBuilder: TI3dFileBuilder;
  LImage: TSpeedCarSpriteImage;
begin
  // a model that is read but has nothing to draw: no picture and a warning, never an exception in the menu
  LBuilder := TI3dFileBuilder.Create;
  try
    FFiles.Add(RACING_CAR_DATA[FIRST_CAR].Model3d, LBuilder.Build);
  finally
    LBuilder.Free;
  end;
  Assert.IsFalse(FPreview.TryPicture(FIRST_CAR, 0, LImage));
  Assert.IsFalse(FPreview.TryPicture(FIRST_CAR, 1, LImage));
  Assert.AreEqual(1, FLog.Warnings.Count);
  Assert.AreEqual(1, FFiles.ReadsOf(RACING_CAR_DATA[FIRST_CAR].Model3d));
end;

procedure TTestSpeedCarPreview.DovrebbeAspettareLePaletteDelGioco;
var
  LImage: TSpeedCarSpriteImage;
begin
  FPalettes.Ready := False;
  Assert.IsFalse(FPreview.TryPicture(FIRST_CAR, 0, LImage));
  Assert.AreEqual(0, FFiles.ReadsOf(RACING_CAR_DATA[FIRST_CAR].Model3d), 'the model is read before the colors');
  FPalettes.Ready := True;
  Assert.IsTrue(FPreview.TryPicture(FIRST_CAR, 0, LImage));
  Assert.AreEqual(0, FLog.Warnings.Count);
end;

procedure TTestSpeedCarPreview.DovrebbeDareFalsoPerUnaAutoFuoriDallaTabella;
var
  LImage: TSpeedCarSpriteImage;
begin
  Assert.IsFalse(FPreview.TryPicture(-1, 0, LImage));
  Assert.IsFalse(FPreview.TryPicture(RACING_CAR_COUNT, 0, LImage));
  Assert.AreEqual(0, FLog.Warnings.Count);
end;

procedure TTestSpeedCarPreview.DovrebbeMettereLaLivreaQuandoCiSonoLeTexture;
var
  LTextures: TFakeSpeedTextureSource;
  LPlain, LLivery: TSpeedCarSpriteImage;
  LPreview: ISpeedCarPreview;
begin
  FFiles.Add(RACING_CAR_DATA[LIVERY_CAR].Model3d, LiveryModel);
  Assert.IsTrue(FPreview.TryPicture(LIVERY_CAR, 5, LPlain));
  LTextures := TFakeSpeedTextureSource.Create;
  FFiles.TextureSource := LTextures;
  LPreview := TSpeedFactory.CreateCarPreview(FFilesReference, FPalettesReference, FLogReference);
  Assert.IsTrue(LPreview.TryPicture(LIVERY_CAR, 5, LLivery));
  Assert.AreEqual(1, LTextures.Names.Count);
  Assert.AreEqual(RACING_CAR_DATA[LIVERY_CAR].Texture1, LTextures.Names[0]);
  Assert.IsFalse(SameImage(LPlain, LLivery), 'the livery is not on the car');
end;

procedure TTestSpeedCarPreview.DovrebbeDisegnareConRenderLoStessoAngoloDiRenderAngle;
var
  LPalettes: TBytes;
  LColorMap: TBytes;
  LRenderer: TSpeedCarSpriteRenderer;
  LAxes: TSpeedModelAxes;
  LRotation: Integer;
begin
  // Render(N) of the sprites is RenderAngle((N - 1) * Pi / 4): the sprites of the race do not change
  FPalettesReference.TryGetPalettes(LPalettes, LColorMap);
  LAxes.ForwardAxis := 2;
  LAxes.ForwardSign := 1;
  LAxes.LeftAxis := 0;
  LAxes.LeftSign := 1;
  LAxes.UpAxis := 1;
  LAxes.UpSign := 1;
  LRenderer := TSpeedCarSpriteRenderer.Create(TI3dFactory.CreateParser, TI3dFactory.CreateRenderer,
    TI3dFactory.CreateMeshBuilder, LPalettes, LColorMap, TRANSPARENT_INDEX, LAxes, 112, 15);
  try
    LRenderer.Load(TI3dFileBuilder.CarModel);
    for LRotation := 1 to SPEED_SPRITE_ROTATIONS do
      Assert.IsTrue(SameImage(LRenderer.Render(LRotation, LRotation mod SPEED_CAR_VARIANTS),
        LRenderer.RenderAngle((LRotation - 1) * Pi / 4, LRotation mod SPEED_CAR_VARIANTS)),
        Format('rotation %d', [LRotation]));
  finally
    LRenderer.Free;
  end;
end;

end.
