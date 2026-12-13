{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the textures          }
{                                                                              }
{  The expected values are worked out by hand from renderer\tr_image.c of the  }
{  Quake III Arena GPL Source Code: no compiled C gave them.                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Textures;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Texture.Types;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3TextureProcessor = class
  strict private
    class function Image(AWidth, AHeight: Integer; const AReds: array of Byte): TQ3RenderImage; static;
    class function Settings: TQ3TextureSettings; static;
  public
    [Test]
    procedure DovrebbeRicampionareAllaPotenzaDiDueInferiore;
    [Test]
    procedure DovrebbeArrotondareInSuSeRichiesto;
    [Test]
    procedure DovrebbeTroncareLaMediaDeiQuattroTexel;
    [Test]
    procedure DovrebbeMediareLeCoppieSeUnLatoEUno;
    [Test]
    procedure DovrebbeFareLaCatenaDeiMipmapDopoIlPicmip;
    [Test]
    procedure DovrebbeRidurreIValoriSenzaToccareLaSorgente;
    [Test]
    procedure DovrebbeFermarsiAllaDimensioneMassimaDellaScheda;
    [Test]
    procedure DovrebbeScegliereQuattroComponentiSoloConUnAlfaVero;
    [Test]
    procedure DovrebbeRifiutareImmaginiConPochiByte;
    [TestCase('nero', '0,200,100,0')]
    [TestCase('bianco', '255,200,100,255')]
    [TestCase('gamma 2 di 1', '1,200,100,16')]
    [TestCase('gamma 2 di 64', '64,200,100,128')]
    [TestCase('gamma 2 di 128', '128,200,100,181')]
    [TestCase('gamma oltre 3', '64,900,100,161')]
    [TestCase('intensity troncata', '101,100,150,151')]
    [TestCase('intensity al massimo', '200,100,150,255')]
    [TestCase('intensity sotto 1', '101,100,50,101')]
    procedure DovrebbeSchiarireITexelComeRLightScaleTexture(AValue, AGammaPercent, AIntensityPercent,
      AExpected: Integer);
    [Test]
    procedure SenzaMipmapDovrebbeSchiarireSoloUnImmagineRidotta;
  end;

  [TestFixture]
  [Category('Q3Render')]
  // stile-ok: S05 le fixture delle texture stanno insieme
  TTestQ3BuiltinImages = class
  public
    [Test]
    procedure DovrebbeFareLaScatolaDiDefault;
    [Test]
    procedure DovrebbeSfumareLaLuceDinamica;
    [Test]
    procedure DovrebbeMettereLaDensitaDellaNebbiaNellAlfa;
  end;

  [TestFixture]
  [Category('Q3Render')]
  // stile-ok: S05 le fixture delle texture stanno insieme
  TTestQ3TextureStore = class
  public
    [Test]
    procedure DovrebbeCaricareLImmagineConITuttiILivelli;
    [Test]
    procedure DovrebbeDareLImmagineDiDefaultSeIlNomeNonSiCarica;
    [Test]
    procedure DovrebbeCaricareLaLightmapDelMondo;
    [Test]
    procedure DovrebbeSegnareLoShaderSenzaMipmap;
    [Test]
    procedure DovrebbeCancellareLeTextureCheHaFatto;
    [Test]
    procedure DovrebbeApplicareIlGammaAiTexelCaricati;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.MapFile.Bsp.Types, DelphiDoom.MapFile.Bsp.RenderTypes,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.World.Data,
  DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Texture.Intf,
  DelphiDoom.Q3Render.Texture.Processor, DelphiDoom.Q3Render.Texture.Builtins, DelphiDoom.Q3Render.Texture.Store,
  DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Q3Render.Support;

// an uncompressed 32 bit TGA of one colour
function TgaBytes(AWidth, AHeight: Integer; AAlpha: Byte): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 18 + AWidth * AHeight * 4);
  Result[2] := 2;
  Result[12] := AWidth;
  Result[14] := AHeight;
  Result[16] := 32;
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    Result[18 + LIndex * 4] := 10;
    Result[18 + LIndex * 4 + 1] := 20;
    Result[18 + LIndex * 4 + 2] := 30;
    Result[18 + LIndex * 4 + 3] := AAlpha;
  end;
end;

{ TTestQ3TextureProcessor }

class function TTestQ3TextureProcessor.Image(AWidth, AHeight: Integer; const AReds: array of Byte): TQ3RenderImage;
var
  LIndex: Integer;
begin
  Result.Width := AWidth;
  Result.Height := AHeight;
  SetLength(Result.Pixels, AWidth * AHeight * 4);
  // the red of each texel, repeating the list; opaque
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    Result.Pixels[LIndex * 4] := AReds[LIndex mod Length(AReds)];
    Result.Pixels[LIndex * 4 + 3] := 255;
  end;
end;

class function TTestQ3TextureProcessor.Settings: TQ3TextureSettings;
begin
  Result := TQ3TextureSettings.Defaults(2048);
end;

procedure TTestQ3TextureProcessor.DovrebbeRicampionareAllaPotenzaDiDueInferiore;
var
  LData: TQ3TextureData;
begin
  // 3 x 1 goes to 2 x 1: fracstep 98304, the columns read are 0, 1 for the first and 1, 2 for the second texel
  LData := TQ3TextureProcessor.Build(Image(3, 1, [10, 20, 40]), TQ3TextureParams.Make(False, False, False), False,
    Settings);
  Assert.AreEqual<Integer>(1, Length(LData.Levels));
  Assert.AreEqual<Integer>(2, LData.Levels[0].Width);
  Assert.AreEqual<Integer>(1, LData.Levels[0].Height);
  Assert.AreEqual<Integer>(15, LData.Levels[0].Pixels[0]);
  Assert.AreEqual<Integer>(30, LData.Levels[0].Pixels[4]);
end;

procedure TTestQ3TextureProcessor.DovrebbeArrotondareInSuSeRichiesto;
var
  LSettings: TQ3TextureSettings;
  LData: TQ3TextureData;
begin
  LSettings := Settings;
  LSettings.RoundImagesDown := False;
  LData := TQ3TextureProcessor.Build(Image(3, 5, [7]), TQ3TextureParams.Make(False, False, False), False, LSettings);
  Assert.AreEqual<Integer>(4, LData.Levels[0].Width);
  Assert.AreEqual<Integer>(8, LData.Levels[0].Height);
  Assert.AreEqual<Integer>(7, LData.Levels[0].Pixels[0]);
end;

procedure TTestQ3TextureProcessor.DovrebbeTroncareLaMediaDeiQuattroTexel;
var
  LImage: TQ3RenderImage;
begin
  // (1 + 2 + 3 + 5) shr 2 = 2
  LImage := TQ3TextureProcessor.MipMap(Image(2, 2, [1, 2, 3, 5]));
  Assert.AreEqual<Integer>(1, LImage.Width);
  Assert.AreEqual<Integer>(1, LImage.Height);
  Assert.AreEqual<Integer>(2, LImage.Pixels[0]);
  Assert.AreEqual<Integer>(255, LImage.Pixels[3]);
end;

procedure TTestQ3TextureProcessor.DovrebbeMediareLeCoppieSeUnLatoEUno;
var
  LImage: TQ3RenderImage;
begin
  LImage := TQ3TextureProcessor.MipMap(Image(4, 1, [10, 21, 30, 40]));
  Assert.AreEqual<Integer>(2, LImage.Width);
  Assert.AreEqual<Integer>(15, LImage.Pixels[0]);
  Assert.AreEqual<Integer>(35, LImage.Pixels[4]);
  LImage := TQ3TextureProcessor.MipMap(Image(1, 2, [8, 9]));
  Assert.AreEqual<Integer>(1, LImage.Height);
  Assert.AreEqual<Integer>(8, LImage.Pixels[0]);
end;

procedure TTestQ3TextureProcessor.DovrebbeFareLaCatenaDeiMipmapDopoIlPicmip;
var
  LData: TQ3TextureData;
begin
  // r_picmip 1: 8 x 4 starts from 4 x 2, then 2 x 1 and 1 x 1
  LData := TQ3TextureProcessor.Build(Image(8, 4, [9]), TQ3TextureParams.Make(True, True, True), False, Settings);
  Assert.AreEqual<Integer>(3, Length(LData.Levels));
  Assert.AreEqual<Integer>(4, LData.Levels[0].Width);
  Assert.AreEqual<Integer>(2, LData.Levels[0].Height);
  Assert.AreEqual<Integer>(1, LData.Levels[2].Width);
  Assert.AreEqual<Integer>(1, LData.Levels[2].Height);
  Assert.AreEqual<Cardinal>($2701, LData.MinFilter);
  Assert.AreEqual<Cardinal>($2601, LData.MagFilter);
  Assert.AreEqual<Cardinal>($2900, LData.Wrap);
end;

procedure TTestQ3TextureProcessor.DovrebbeRidurreIValoriSenzaToccareLaSorgente;
var
  LImage: TQ3RenderImage;
  LData: TQ3TextureData;
begin
  // rows 10 20 30 40 and 50 60 70 80; picmip: (10+20+50+60) shr 2 = 35, (30+40+70+80) shr 2 = 55, then their pair 45
  LImage := Image(4, 2, [10, 20, 30, 40, 50, 60, 70, 80]);
  LData := TQ3TextureProcessor.Build(LImage, TQ3TextureParams.Make(True, True, False), False, Settings);
  Assert.AreEqual<Integer>(2, Length(LData.Levels));
  Assert.AreEqual<Integer>(35, LData.Levels[0].Pixels[0]);
  Assert.AreEqual<Integer>(55, LData.Levels[0].Pixels[4]);
  Assert.AreEqual<Integer>(255, LData.Levels[0].Pixels[7]);
  Assert.AreEqual<Integer>(45, LData.Levels[1].Pixels[0]);
  Assert.AreEqual<Integer>(10, LImage.Pixels[0], 'the source keeps its pixels');
  Assert.AreEqual<Integer>(32, Length(LImage.Pixels));
end;

procedure TTestQ3TextureProcessor.DovrebbeFermarsiAllaDimensioneMassimaDellaScheda;
var
  LData: TQ3TextureData;
begin
  LData := TQ3TextureProcessor.Build(Image(8, 4, [9]), TQ3TextureParams.Make(False, False, False), False,
    TQ3TextureSettings.Defaults(2));
  Assert.AreEqual<Integer>(2, LData.Levels[0].Width);
  Assert.AreEqual<Integer>(1, LData.Levels[0].Height);
  Assert.AreEqual<Cardinal>($2601, LData.MinFilter);
  Assert.AreEqual<Cardinal>($2901, LData.Wrap);
end;

procedure TTestQ3TextureProcessor.DovrebbeScegliereQuattroComponentiSoloConUnAlfaVero;
var
  LImage: TQ3RenderImage;
  LParams: TQ3TextureParams;
begin
  LParams := TQ3TextureParams.Make(False, False, False);
  LImage := Image(2, 2, [0]);
  Assert.AreEqual<Integer>(3, TQ3TextureProcessor.Build(LImage, LParams, False, Settings).Components);
  LImage.Pixels[15] := 254;
  Assert.AreEqual<Integer>(4, TQ3TextureProcessor.Build(LImage, LParams, False, Settings).Components);
  Assert.AreEqual<Integer>(3, TQ3TextureProcessor.Build(LImage, LParams, True, Settings).Components, 'lightmap');
end;

procedure TTestQ3TextureProcessor.DovrebbeRifiutareImmaginiConPochiByte;
begin
  Assert.WillRaise(
    procedure
    var
      LImage: TQ3RenderImage;
    begin
      LImage := Image(2, 2, [0]);
      LImage.Width := 4;
      TQ3TextureProcessor.Build(LImage, TQ3TextureParams.Make(False, False, False), False, Settings);
    end, EQ3RenderException);
end;

procedure TTestQ3TextureProcessor.DovrebbeSchiarireITexelComeRLightScaleTexture(AValue, AGammaPercent,
  AIntensityPercent, AExpected: Integer);
var
  LImage, LScaled: TQ3RenderImage;
begin
  // 255 * pow(v / 255, 1 / gamma) + 0.5 troncato; v * intensity troncato; l'alfa resta
  LImage := Image(1, 1, [AValue]);
  LScaled := TQ3TextureProcessor.LightScale(LImage, False, AGammaPercent / 100, AIntensityPercent / 100);
  Assert.AreEqual<Integer>(AExpected, LScaled.Pixels[0]);
  Assert.AreEqual<Integer>(255, LScaled.Pixels[3]);
  Assert.AreEqual<Integer>(AValue, LImage.Pixels[0], 'the source keeps its pixels');
end;

procedure TTestQ3TextureProcessor.SenzaMipmapDovrebbeSchiarireSoloUnImmagineRidotta;
var
  LSettings: TQ3TextureSettings;
  LData: TQ3TextureData;
begin
  LSettings := Settings;
  LSettings.Gamma := 2;
  LSettings.Intensity := 1.5;
  // gia' alla sua misura e senza mipmap: goto done, i texel restano
  LData := TQ3TextureProcessor.Build(Image(2, 2, [64]), TQ3TextureParams.Make(False, False, False), False,
    LSettings);
  Assert.AreEqual<Integer>(64, LData.Levels[0].Pixels[0]);
  // ridotta dal picmip: solo il gamma, senza intensity
  LData := TQ3TextureProcessor.Build(Image(2, 2, [64]), TQ3TextureParams.Make(False, True, False), False,
    LSettings);
  Assert.AreEqual<Integer>(128, LData.Levels[0].Pixels[0]);
  // con i mipmap: intensity (96) e poi gamma, 156
  LData := TQ3TextureProcessor.Build(Image(2, 2, [64]), TQ3TextureParams.Make(True, False, False), False,
    LSettings);
  Assert.AreEqual<Integer>(156, LData.Levels[0].Pixels[0]);
  Assert.AreEqual<Integer>(156, LData.Levels[1].Pixels[0], 'i livelli vengono da quello schiarito');
end;

{ TTestQ3BuiltinImages }

procedure TTestQ3BuiltinImages.DovrebbeFareLaScatolaDiDefault;
var
  LImage: TQ3RenderImage;
begin
  LImage := TQ3BuiltinImages.DefaultImage;
  Assert.AreEqual<Integer>(16, LImage.Width);
  Assert.AreEqual<Integer>(255, LImage.Pixels[0], 'corner');
  Assert.AreEqual<Integer>(32, LImage.Pixels[(16 + 1) * 4], 'inside');
  Assert.AreEqual<Integer>(32, LImage.Pixels[(16 + 1) * 4 + 3], 'the alpha inside is 32 too');
  Assert.AreEqual<Integer>(255, LImage.Pixels[(7 * 16 + 15) * 4], 'right border');
end;

procedure TTestQ3BuiltinImages.DovrebbeSfumareLaLuceDinamica;
var
  LImage: TQ3RenderImage;
begin
  LImage := TQ3BuiltinImages.Dlight;
  // distance 0.5 -> 8000, clamped; 20.5 -> 195; 112.5 -> 35, below 75
  Assert.AreEqual<Integer>(255, LImage.Pixels[(8 * 16 + 8) * 4]);
  Assert.AreEqual<Integer>(195, LImage.Pixels[(8 * 16 + 3) * 4]);
  Assert.AreEqual<Integer>(0, LImage.Pixels[0]);
  Assert.AreEqual<Integer>(255, LImage.Pixels[3]);
end;

procedure TTestQ3BuiltinImages.DovrebbeMettereLaDensitaDellaNebbiaNellAlfa;
var
  LImage: TQ3RenderImage;
begin
  LImage := TQ3BuiltinImages.Fog;
  Assert.AreEqual<Integer>(256, LImage.Width);
  Assert.AreEqual<Integer>(32, LImage.Height);
  Assert.AreEqual<Integer>(255, LImage.Pixels[0], 'white');
  Assert.AreEqual<Integer>(0, LImage.Pixels[3], 'no distance, no fog');
  Assert.AreEqual<Integer>(255, LImage.Pixels[(31 * 256 + 255) * 4 + 3], 'far and deep');
end;

{ TTestQ3TextureStore }

procedure TTestQ3TextureStore.DovrebbeCaricareLImmagineConITuttiILivelli;
var
  LApi: TQ3FakeGlApi;
  LKeeper: IInterface;
  LFiles: TMemoryFiles;
  LStore: IQ3TextureStore;
begin
  LApi := TQ3FakeGlApi.Create;
  LKeeper := LApi;
  LFiles := TMemoryFiles.Create;
  LFiles.Add('gfx/wall.tga', TgaBytes(4, 4, 128));
  LStore := TQ3GlTextureStore.Create(LApi, TQ3RenderFactory.CreateImageLoader(LFiles as IQ3RenderFiles));
  LStore.Define(7, 'gfx/wall.tga', 0, TQ3TextureParams.Make(True, True, False));
  Assert.AreEqual('BindTexture 0DE1 7', LApi.Lines[0]);
  Assert.AreEqual<Integer>(2, LApi.Count('TexImage2D'), LApi.Lines.Text);
  Assert.IsTrue(LApi.Lines[1].StartsWith('TexImage2D 0 4 2x2 '), LApi.Lines[1]);
  Assert.IsTrue(LApi.Lines[2].StartsWith('TexImage2D 1 4 1x1 '), LApi.Lines[2]);
  Assert.AreEqual('TexParameter 2801 2701', LApi.Lines[3]);
  Assert.AreEqual('TexParameter 2800 2601', LApi.Lines[4]);
  Assert.AreEqual('TexParameter 2802 2901', LApi.Lines[5]);
  Assert.AreEqual('TexParameter 2803 2901', LApi.Lines[6]);
  Assert.AreEqual<Integer>(0, LApi.Count('ActiveTexture'), 'the unit is not changed');
end;

procedure TTestQ3TextureStore.DovrebbeDareLImmagineDiDefaultSeIlNomeNonSiCarica;
var
  LApi: TQ3FakeGlApi;
  LKeeper: IInterface;
  LFiles: TMemoryFiles;
  LStore: IQ3TextureStore;
begin
  LApi := TQ3FakeGlApi.Create;
  LKeeper := LApi;
  LFiles := TMemoryFiles.Create;
  LStore := TQ3GlTextureStore.Create(LApi, TQ3RenderFactory.CreateImageLoader(LFiles as IQ3RenderFiles));
  LStore.Define(1, 'gfx/missing.tga', 0, TQ3TextureParams.Make(False, False, True));
  // *default: 16 x 16 with mipmaps (five levels), repeat
  Assert.AreEqual<Integer>(5, LApi.Count('TexImage2D'), LApi.Lines.Text);
  Assert.IsTrue(LApi.Lines[1].StartsWith('TexImage2D 0 4 16x16 FFFFFFFF'), LApi.Lines[1]);
  Assert.IsTrue(LApi.Lines.IndexOf('TexParameter 2802 2901') >= 0, LApi.Lines.Text);
end;

procedure TTestQ3TextureStore.DovrebbeCaricareLaLightmapDelMondo;
var
  LApi: TQ3FakeGlApi;
  LKeeper: IInterface;
  LStore: IQ3TextureStore;
  LLightmap: TBytes;
  LWorld: IQ3RenderWorld;
begin
  LApi := TQ3FakeGlApi.Create;
  LKeeper := LApi;
  SetLength(LLightmap, 128 * 128 * 4);
  FillChar(LLightmap[0], Length(LLightmap), 255);
  LLightmap[0] := 1;
  LWorld := TQ3RenderWorld.Create(nil, Default(TBspRenderTree), Default(TBspVisibility), Default(TBspLightGrid),
    [LLightmap], nil, nil, nil, 0, 0, 0, nil, nil, nil, nil, 1);
  LStore := TQ3GlTextureStore.Create(LApi,
    TQ3RenderFactory.CreateImageLoader(TMemoryFiles.Create as IQ3RenderFiles));
  LStore.SetWorld(LWorld);
  LStore.Define(3, '$lightmap', 0, TQ3TextureParams.Make(True, True, False));
  // as it is: no mipmap, no picmip, clamp, no alpha
  Assert.AreEqual<Integer>(1, LApi.Count('TexImage2D'), LApi.Lines.Text);
  Assert.AreEqual('TexImage2D 0 3 128x128 FFFFFF01', LApi.Lines[1]);
  Assert.IsTrue(LApi.Lines.IndexOf('TexParameter 2802 2900') >= 0, LApi.Lines.Text);
end;

procedure TTestQ3TextureStore.DovrebbeSegnareLoShaderSenzaMipmap;
var
  LFiles: TMemoryFiles;
  LSystem: IQ3RenderSystem;
  LTable: IQ3ShaderTable;
  LNoMip, LMip: TQ3ShaderEntry;
begin
  LFiles := TMemoryFiles.Create;
  LFiles.Add('gfx/icon.tga', TgaBytes(2, 2, 255));
  LFiles.Add('gfx/skin.tga', TgaBytes(2, 2, 255));
  LSystem := TTestSupport.BuildSystem(LFiles as IQ3RenderFiles, []);
  LTable := TQ3ShaderTable.Create(LSystem.Shaders);
  LNoMip := LTable.GetEntry(LTable.FindShader('gfx/icon.tga', LIGHTMAP_2D, False));
  LMip := LTable.GetEntry(LTable.FindShader('gfx/skin.tga', LIGHTMAP_2D));
  Assert.IsTrue(LNoMip.Data.NoMipMaps and LNoMip.Data.NoPicMip, 'RE_RegisterShaderNoMip');
  Assert.IsFalse(LNoMip.Data.ExplicitlyDefined);
  Assert.IsFalse(LMip.Data.NoMipMaps or LMip.Data.NoPicMip, 'RE_RegisterShader');
end;

procedure TTestQ3TextureStore.DovrebbeCancellareLeTextureCheHaFatto;
var
  LApi: TQ3FakeGlApi;
  LKeeper: IInterface;
  LStore: IQ3TextureStore;
begin
  LApi := TQ3FakeGlApi.Create;
  LKeeper := LApi;
  LStore := TQ3GlTextureStore.Create(LApi,
    TQ3RenderFactory.CreateImageLoader(TMemoryFiles.Create as IQ3RenderFiles));
  LStore.Define(1, '$whiteimage', 0, TQ3TextureParams.Make(False, False, False));
  LStore.Define(2, '*dlight', 0, TQ3TextureParams.Make(False, False, True));
  LStore.DeleteAll;
  Assert.AreEqual<Integer>(2, LApi.Count('DeleteTexture'), LApi.Lines.Text);
  Assert.IsTrue(LApi.Lines.IndexOf('DeleteTexture 2') >= 0, LApi.Lines.Text);
  LStore.DeleteAll;
  Assert.AreEqual<Integer>(2, LApi.Count('DeleteTexture'), 'each one once');
end;

procedure TTestQ3TextureStore.DovrebbeApplicareIlGammaAiTexelCaricati;
var
  LApi: TQ3FakeGlApi;
  LKeeper: IInterface;
  LFiles: TMemoryFiles;
  LStore: IQ3TextureStore;
begin
  LApi := TQ3FakeGlApi.Create;
  LKeeper := LApi;
  LFiles := TMemoryFiles.Create;
  // R 30 G 20 B 10 A 255 nel file BGRA
  LFiles.Add('gfx/wall.tga', TgaBytes(4, 4, 255));
  LStore := TQ3GlTextureStore.Create(LApi, TQ3RenderFactory.CreateImageLoader(LFiles as IQ3RenderFiles), nil, 2);
  LStore.Define(7, 'gfx/wall.tga', 0, TQ3TextureParams.Make(True, False, False));
  // 255 * sqrt(30, 20, 10 / 255) + 0.5 = 87, 71, 50; il finto scrive AABBGGRR
  Assert.AreEqual('TexImage2D 0 3 4x4 FF324757', LApi.Lines[1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3TextureProcessor);
  TDUnitX.RegisterTestFixture(TTestQ3BuiltinImages);
  TDUnitX.RegisterTestFixture(TTestQ3TextureStore);

end.
