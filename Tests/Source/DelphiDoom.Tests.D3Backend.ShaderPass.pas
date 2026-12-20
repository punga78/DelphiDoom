{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the passes after the light loop   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShaderPass;

{$I DelphiDoom.D3Backend.inc}

// The shader passes, the fog and blend lights and the light scale made by TD3BackendFactory.CreateViewPasses, on the
// recording device and fakes: the errors of the parts that are not ported, the number of surfaces of
// RB_STD_DrawShaderPasses and the contract of the factory. The lines themselves are proved by the parity
// (TTestD3BackendShaderPassParity).

interface

uses
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ShaderPassSettings,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial,
  DelphiDoom.Tests.D3Backend.FakeShaderPassImages;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShaderPass = class(TObject)
  strict private
    type
      /// <summary>A material of the depth fill only (not ID3BackendShaderMaterial)</summary>
      TPlainMaterial = class(TInterfacedObject, ID3BackendMaterial)
      public
        function Name: AnsiString;
        function IsDrawn: Boolean;
        function Coverage: TMaterialCoverage;
        function Sort: Single;
        function TestMaterialFlag(const AFlag: Integer): Boolean;
        function PolygonOffset: Single;
        function NumStages: Integer;
        function Stage(const AIndex: Integer): TMaterialStage;
        function StageImage(const AIndex: Integer): ID3BackendImage;
      end;
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FFactory: TD3BackendFactory;
    FImages: ID3BackendImages;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FSettings: TD3ShaderPassSettings;
    FSettingsReference: IInterface;
    FNamedImages: TDictionary<AnsiString, ID3BackendImage>;
    FShaderImages: TTestD3BackendShaderPassImages;
    FShaderImagesReference: IInterface;
    FPasses: ID3BackendViewPasses;
    FInteractions: Integer;
    function Material(const ASort: Single; const AStage: TMaterialStage): TTestD3BackendMaterial;
    function Surface(const AMaterial: TTestD3BackendMaterial): TD3BackendSurface;
    function View(const ASurfaces: TArray<TD3BackendSurface>): TD3BackendView;
    function Passes: ID3BackendViewPasses;
    function VariablePasses(const ASkip: Boolean): ID3BackendViewPasses;
    procedure Draw(const AView: TD3BackendView);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFermarsiAlPrimoPostProcessSenzaLaCopia;
    [Test]
    procedure DovrebbeFareTutteLeSuperficiSeLaPrimaEUnPostProcess;
    [Test]
    procedure DovrebbeDareTutteLeSuperficiConSkipAmbient;
    [Test]
    procedure DovrebbeDareZeroConSkipPostProcess;
    [Test]
    procedure DovrebbeChiamareIlCicloDelleLuci;
    [Test]
    procedure DovrebbeRifiutareUnMaterialeSenzaLePassateDegliShader;
    [Test]
    procedure DovrebbeRifiutareLaCopiaSenzaLeImmaginiDellePassate;
    [Test]
    [TestCase('cinematica', 'True,False')]
    [TestCase('immagine dinamica', 'False,True')]
    procedure DovrebbeRifiutareLeImmaginiVariabiliSenzaLeImmaginiDegliStadi(const ACinematic, ADynamic: Boolean);
    [Test]
    procedure DovrebbeRifiutareUnaCinematicaNonData;
    [Test]
    procedure DovrebbeLegareDefaultConSkipDynamicTextures;
    [Test]
    procedure DovrebbeRifiutareIProgrammiSenzaINumeri;
    [Test]
    procedure DovrebbeRifiutareLaNebbiaSenzaLoSpazioDelMondo;
    [Test]
    procedure DovrebbeRifiutareUnaLuceDiFusioneSenzaFalloff;
    [Test]
    procedure DovrebbeSaltareUnaLuceDiFusioneSenzaSuperficiGlobali;
    [Test]
    procedure DovrebbeFareLePassateUnaVoltaSola;
    [Test]
    procedure DovrebbeRifiutareImmaginiDiverseDaQuelleDellaProfondita;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.VariableStageImages,
  DelphiDoom.Tests.D3Backend.FakeLog,
  DelphiDoom.Tests.D3Backend.FakeCopyImage,
  DelphiDoom.Tests.D3Backend.FakeProgramNumbers;

{ TTestD3BackendShaderPass.TPlainMaterial }

function TTestD3BackendShaderPass.TPlainMaterial.Name: AnsiString;
begin
  Result := 'plain';
end;

function TTestD3BackendShaderPass.TPlainMaterial.IsDrawn: Boolean;
begin
  Result := True;
end;

function TTestD3BackendShaderPass.TPlainMaterial.Coverage: TMaterialCoverage;
begin
  Result := TMaterialCoverage.Opaque;
end;

function TTestD3BackendShaderPass.TPlainMaterial.Sort: Single;
begin
  Result := 2;
end;

function TTestD3BackendShaderPass.TPlainMaterial.TestMaterialFlag(const AFlag: Integer): Boolean;
begin
  Result := False;
end;

function TTestD3BackendShaderPass.TPlainMaterial.PolygonOffset: Single;
begin
  Result := 0;
end;

function TTestD3BackendShaderPass.TPlainMaterial.NumStages: Integer;
begin
  Result := 0;
end;

function TTestD3BackendShaderPass.TPlainMaterial.Stage(const AIndex: Integer): TMaterialStage;
begin
  Result := Default(TMaterialStage);
end;

function TTestD3BackendShaderPass.TPlainMaterial.StageImage(const AIndex: Integer): ID3BackendImage;
begin
  Result := nil;
end;

{ TTestD3BackendShaderPass }

procedure TTestD3BackendShaderPass.Setup;
var
  LLog: ILog;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  LLog := TTestD3BackendLog.Create;
  FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, LLog, TD3GlConfig.Make(640, 480, 4, 16));
  FImages := FFactory.CreateImages(FFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
    FFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FSettings := TD3ShaderPassSettings.Create;
  FSettingsReference := FSettings;
  FNamedImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FShaderImages := TTestD3BackendShaderPassImages.Create(FRecorder.Lines, FNamedImages);
  FShaderImagesReference := FShaderImages;
  FShaderImages.SetUpload(1024, 512);
  FInteractions := 0;
end;

procedure TTestD3BackendShaderPass.TearDown;
begin
  FPasses := nil;
  FImages := nil;
  FFactory.Free;
  FShaderImagesReference := nil;
  FNamedImages.Free;
  FSettingsReference := nil;
  FCacheReference := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendShaderPass.Passes: ID3BackendViewPasses;
begin
  if not Assigned(FPasses) then
    FPasses := FFactory.CreateViewPasses(FImages, FCache, FShaderImages, TTestD3BackendProgramNumbers.Create,
      FSettings,
      procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
      begin
        Inc(FInteractions);
      end);
  Result := FPasses;
end;

function TTestD3BackendShaderPass.Material(const ASort: Single; const AStage: TMaterialStage): TTestD3BackendMaterial;
begin
  Result := TTestD3BackendMaterial.Create('shader', True, TMaterialCoverage.Opaque, ASort, 0, 0);
  Result.AddStage(AStage, nil);
end;

function TTestD3BackendShaderPass.Surface(const AMaterial: TTestD3BackendMaterial): TD3BackendSurface;
var
  LVertices: TArray<TD3DrawVert>;
begin
  SetLength(LVertices, 3);
  FillChar(LVertices[0], SizeOf(TD3DrawVert) * 3, 0);
  Result := Default(TD3BackendSurface);
  Result.Material := AMaterial;
  Result.ShaderRegisters := [1, 0];
  Result.Geometry.NumVerts := 3;
  Result.Geometry.Indexes := [0, 1, 2];
  Result.Geometry.AmbientCache := FCache.AllocFrameTemp(LVertices);
end;

function TTestD3BackendShaderPass.View(const ASurfaces: TArray<TD3BackendSurface>): TD3BackendView;
begin
  Result := Default(TD3BackendView);
  Result.HasViewEntities := True;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.Scissor := TD3ScreenRect.Make(0, 0, 639, 479);
  SetLength(Result.Spaces, 1);
  Result.DrawSurfs := ASurfaces;
end;

procedure TTestD3BackendShaderPass.Draw(const AView: TD3BackendView);
begin
  Passes;
  FFactory.ViewState.View := AView;
  FFactory.ViewState.CurrentRenderCopied := False;
end;

procedure TTestD3BackendShaderPass.DovrebbeFermarsiAlPrimoPostProcessSenzaLaCopia;
var
  LView: TD3BackendView;
begin
  LView := View([Surface(Material(2, Default(TMaterialStage))), Surface(Material(SS_POST_PROCESS,
    Default(TMaterialStage))), Surface(Material(2, Default(TMaterialStage)))]);
  Draw(LView);
  Assert.AreEqual(1, Passes.DrawShaderPasses(LView, 0, 3));
  Assert.IsFalse(FFactory.ViewState.CurrentRenderCopied);
  // the second call copies the view and draws the rest
  Assert.AreEqual(2, Passes.DrawShaderPasses(LView, 1, 2));
  Assert.IsTrue(FFactory.ViewState.CurrentRenderCopied);
  Assert.IsTrue(FRecorder.Lines.IndexOf('COPYFRAMEBUFFER _currentRender 0 0 640 480 1') >= 0);
end;

procedure TTestD3BackendShaderPass.DovrebbeFareTutteLeSuperficiSeLaPrimaEUnPostProcess;
var
  LView: TD3BackendView;
begin
  LView := View([Surface(Material(SS_POST_PROCESS, Default(TMaterialStage))), Surface(Material(2,
    Default(TMaterialStage)))]);
  Draw(LView);
  Assert.AreEqual(2, Passes.DrawShaderPasses(LView, 0, 2));
end;

procedure TTestD3BackendShaderPass.DovrebbeDareTutteLeSuperficiConSkipAmbient;
var
  LView: TD3BackendView;
begin
  FSettings.SetSkipAmbient(True);
  LView := View([Surface(Material(2, Default(TMaterialStage))), Surface(Material(SS_POST_PROCESS,
    Default(TMaterialStage)))]);
  Draw(LView);
  Assert.AreEqual(2, Passes.DrawShaderPasses(LView, 0, 2));
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendShaderPass.DovrebbeDareZeroConSkipPostProcess;
var
  LView: TD3BackendView;
begin
  FSettings.SetSkipPostProcess(True);
  LView := View([Surface(Material(SS_POST_PROCESS, Default(TMaterialStage)))]);
  Draw(LView);
  Assert.AreEqual(0, Passes.DrawShaderPasses(LView, 0, 1));
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendShaderPass.DovrebbeChiamareIlCicloDelleLuci;
var
  LView: TD3BackendView;
begin
  LView := View(nil);
  Draw(LView);
  Passes.DrawInteractions(LView, nil);
  Assert.AreEqual(1, FInteractions);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareUnMaterialeSenzaLePassateDegliShader;
var
  LView: TD3BackendView;
  LSurface: TD3BackendSurface;
begin
  // a material that is not ID3BackendShaderMaterial: the material of the depth fill of slice 2 is not enough
  LSurface := Surface(Material(2, Default(TMaterialStage)));
  LSurface.Material := TPlainMaterial.Create;
  LView := View([LSurface]);
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      Passes.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareLaCopiaSenzaLeImmaginiDellePassate;
var
  LView: TD3BackendView;
begin
  FPasses := FFactory.CreateViewPasses(FImages, FCache, nil, nil, FSettings,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
    end);
  LView := View([Surface(Material(SS_POST_PROCESS, Default(TMaterialStage)))]);
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      FPasses.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareLeImmaginiVariabiliSenzaLeImmaginiDegliStadi(const ACinematic,
  ADynamic: Boolean);
var
  LStage: TMaterialStage;
  LView: TD3BackendView;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.HasCinematic := ACinematic;
  if ADynamic then
    LStage.Texture.Dynamic := TMaterialDynamicImage.MirrorRender;
  LView := View([Surface(Material(2, LStage))]);
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      Passes.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

function TTestD3BackendShaderPass.VariablePasses(const ASkip: Boolean): ID3BackendViewPasses;
var
  LSettings: TD3DynamicImageSettings;
  LScratch: ID3BackendImage;
  LCinematicImage: ID3BackendCopyImage;
begin
  LSettings := TD3DynamicImageSettings.Create;
  LSettings.SetSkipDynamicTextures(ASkip);
  LScratch := FFactory.CreateImage('_scratch', TD3TextureType.Texture2D, 8);
  LCinematicImage := TTestD3BackendCopyImage.Create('_cinematic', 16, 16);
  // no cinematic is given for any stage
  Result := FFactory.CreateViewPasses(FImages, FCache, FShaderImages, TTestD3BackendProgramNumbers.Create, FSettings,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
    end, LSettings, TD3VariableStageImages.Create(TD3DynamicStageImages.Create(LScratch, LScratch), nil,
    FFactory.CreateImage('_default', TD3TextureType.Texture2D, 12), FFactory.CreateImage('_black',
    TD3TextureType.Texture2D, 13), LCinematicImage));
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareUnaCinematicaNonData;
var
  LStage: TMaterialStage;
  LView: TD3BackendView;
begin
  FPasses := VariablePasses(False);
  LStage := Default(TMaterialStage);
  LStage.Texture.HasCinematic := True;
  LView := View([Surface(Material(2, LStage))]);
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      FPasses.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeLegareDefaultConSkipDynamicTextures;
var
  LStage: TMaterialStage;
  LView: TD3BackendView;
begin
  // r_skipDynamicTextures binds _default without asking the cinematic (none is given: no error)
  FPasses := VariablePasses(True);
  LStage := Default(TMaterialStage);
  LStage.Texture.HasCinematic := True;
  LView := View([Surface(Material(2, LStage))]);
  Draw(LView);
  FRecorder.Lines.Clear;
  FPasses.DrawShaderPasses(LView, 0, 1);
  Assert.IsTrue(FRecorder.Lines.IndexOf('glBindTexture($0DE1,12)') >= 0, FRecorder.Lines.Text);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareIProgrammiSenzaINumeri;
var
  LStage: TMaterialStage;
  LView: TD3BackendView;
begin
  FPasses := FFactory.CreateViewPasses(FImages, FCache, FShaderImages, nil, FSettings,
    procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
    begin
    end);
  LStage := Default(TMaterialStage);
  LStage.HasNewStage := True;
  LStage.NewStage.VertexProgram := 'heatHaze.vfp';
  LStage.NewStage.FragmentProgram := 'heatHaze.vfp';
  LView := View([Surface(Material(2, LStage))]);
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      FPasses.DrawShaderPasses(LView, 0, 1);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareLaNebbiaSenzaLoSpazioDelMondo;
var
  LView: TD3BackendView;
  LLight: TD3BackendLight;
begin
  LLight := Default(TD3BackendLight);
  LLight.Material := Material(0, Default(TMaterialStage));
  LLight.ShaderRegisters := [1, 0];
  LLight.Parms.FogLight := True;
  LLight.Parms.FrustumTrisCache := Surface(TTestD3BackendMaterial(LLight.Material)).Geometry.AmbientCache;
  LView := View(nil);
  LView.Lights := [LLight];
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      Passes.FogAllLights(LView, nil);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareUnaLuceDiFusioneSenzaFalloff;
var
  LView: TD3BackendView;
  LLight: TD3BackendLight;
begin
  LLight := Default(TD3BackendLight);
  LLight.Material := Material(0, Default(TMaterialStage));
  LLight.ShaderRegisters := [1, 0];
  LLight.Parms.BlendLight := True;
  LLight.GlobalInteractions := [Surface(TTestD3BackendMaterial(LLight.Material))];
  LView := View(nil);
  LView.Lights := [LLight];
  Draw(LView);
  Assert.WillRaise(
    procedure
    begin
      Passes.FogAllLights(LView, nil);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeSaltareUnaLuceDiFusioneSenzaSuperficiGlobali;
var
  LView: TD3BackendView;
  LLight: TD3BackendLight;
begin
  // RB_BlendLight returns when the global chain is empty, even with local surfaces (kept from the original)
  LLight := Default(TD3BackendLight);
  LLight.Material := Material(0, Default(TMaterialStage));
  LLight.ShaderRegisters := [1, 0];
  LLight.Parms.BlendLight := True;
  LLight.LocalInteractions := [Surface(TTestD3BackendMaterial(LLight.Material))];
  LView := View(nil);
  LView.Lights := [LLight];
  Draw(LView);
  Passes.FogAllLights(LView, nil);
  Assert.AreEqual('glDisable($0B90)|glDisable($0B90)|glEnable($0B90)', string.Join('|',
    FRecorder.Lines.ToStringArray));
end;

procedure TTestD3BackendShaderPass.DovrebbeFareLePassateUnaVoltaSola;
begin
  Passes;
  Assert.WillRaise(
    procedure
    begin
      FFactory.CreateViewPasses(FImages, FCache, FShaderImages, nil, FSettings,
        procedure(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>)
        begin
        end);
    end, ED3BackendException);
end;

procedure TTestD3BackendShaderPass.DovrebbeRifiutareImmaginiDiverseDaQuelleDellaProfondita;
var
  LOther: ID3BackendImages;
begin
  // the texturing of the stages is shared by the shader passes and the depth fill: the same images and cache
  Passes;
  LOther := FFactory.CreateImages(FFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
    FFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
  Assert.WillRaise(
    procedure
    begin
      FFactory.CreateBackend(LOther, FCache, FPasses, nil);
    end, ED3BackendException);
end;

end.
