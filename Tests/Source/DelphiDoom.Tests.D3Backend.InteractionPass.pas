{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the interactions with fakes       }
{                                                                              }
{  TD3InteractionPass and TD3SingleInteractions on the recording device with   }
{  fake materials and images: the dependencies, the empty list, the errors of  }
{  the original that are exceptions here, the texture matrix baked into the    }
{  projection, the defaults of the cvars, and the numbers of the programs the  }
{  pass binds against those that TD3ArbPrograms gives.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.InteractionSettings,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendInteractionPass = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: ILog;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FSettings: TD3InteractionSettings;
    FSettingsReference: IInterface;
    FFactory: TD3BackendFactory;
    FNamedImages: TDictionary<AnsiString, ID3BackendImage>;
    FImages: ID3BackendImages;
    FDrawer: ID3BackendInteractionDrawer;
    FLightMaterial: TTestD3BackendMaterial;
    FLightMaterialReference: IInterface;
    FSurfaceMaterial: TTestD3BackendMaterial;
    FSurfaceMaterialReference: IInterface;
    function AddImage(const AName: AnsiString; const ATexture: Cardinal): ID3BackendImage;
    function View(const AWithCache: Boolean): TD3BackendView;
    function CountOf(const ALine: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeFareLeInterazioniUnaVoltaSolaPerFabbrica;
    [Test]
    procedure DovrebbeNonChiamareNullaPerUnaListaVuota;
    [Test]
    procedure DovrebbeDisegnareUnaSuperficieConBumpDiffuseESpecular;
    [Test]
    procedure DovrebbeDareLEccezioneDiUnaSuperficieSenzaCache;
    [Test]
    procedure DovrebbeDareLEccezioneDiUnaLuceFuoriDallaVista;
    [Test]
    procedure DovrebbeDareLEccezioneDiUnImmagineMancante;
    [Test]
    procedure DovrebbeCuocereLaMatriceDellaLuceInSeT;
    [Test]
    procedure DovrebbeAvereLeCvarSpenteDiDefault;
    [Test]
    procedure DovrebbeLegareIProgrammiCheTD3ArbProgramsDaPerInteraction;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.ProgramSource.Intf,
  DelphiDoom.D3Backend.GlDriverAnswers.Intf,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.Interaction.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.ArbPrograms,
  DelphiDoom.D3Backend.InteractionPass,
  DelphiDoom.D3Backend.SingleInteractions,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeProgramSource,
  DelphiDoom.Tests.D3Backend.FakeInteractionImages;

const
  IDENTITY: TD3Matrix4 = (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1);

{ TTestD3BackendInteractionPass }

procedure TTestD3BackendInteractionPass.Setup;
var
  LStage: TMaterialStage;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLineLog.Create(FRecorder.Lines);
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FSettings := TD3InteractionSettings.Create;
  FSettingsReference := FSettings;
  FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, FLog, TD3GlConfig.Make(640, 480, 8, 16));
  FNamedImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FImages := FFactory.CreateImages(AddImage('_white', 5), AddImage('_alphaNotch', 6));
  AddImage('_normalCubeMap', 31);
  AddImage('_ambient', 30);
  AddImage('_specularTable', 32);
  AddImage('_specular2DTable', 33);
  AddImage('_black', 34);
  AddImage('_flat', 35);
  FDrawer := FFactory.CreateInteractionPass(FImages, TTestD3BackendInteractionImages.Create(FNamedImages), FCache,
    FSettings);

  FLightMaterial := TTestD3BackendMaterial.Create('lights/point', True, TMaterialCoverage.Opaque, 0, 0, 0);
  FLightMaterialReference := FLightMaterial;
  LStage := Default(TMaterialStage);
  LStage.ColorRegisters[0] := 1;
  LStage.ColorRegisters[1] := 1;
  LStage.ColorRegisters[2] := 1;
  FLightMaterial.AddStage(LStage, AddImage('lights/round', 41));
  FSurfaceMaterial := TTestD3BackendMaterial.Create('textures/wall', True, TMaterialCoverage.Opaque, 0, 0, 0);
  FSurfaceMaterialReference := FSurfaceMaterial;
  LStage := Default(TMaterialStage);
  LStage.Lighting := TMaterialLighting.Bump;
  FSurfaceMaterial.AddStage(LStage, AddImage('t/bump', 50));
  LStage.Lighting := TMaterialLighting.Diffuse;
  LStage.ColorRegisters[0] := 1;
  LStage.ColorRegisters[1] := 1;
  LStage.ColorRegisters[2] := 1;
  LStage.ColorRegisters[3] := 1;
  FSurfaceMaterial.AddStage(LStage, AddImage('t/diffuse', 51));
  LStage.Lighting := TMaterialLighting.Specular;
  FSurfaceMaterial.AddStage(LStage, AddImage('t/spec', 52));
end;

procedure TTestD3BackendInteractionPass.TearDown;
begin
  FSurfaceMaterialReference := nil;
  FLightMaterialReference := nil;
  FDrawer := nil;
  FImages := nil;
  FreeAndNil(FNamedImages);
  FreeAndNil(FFactory);
  FSettingsReference := nil;
  FCacheReference := nil;
  FLog := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendInteractionPass.AddImage(const AName: AnsiString; const ATexture: Cardinal): ID3BackendImage;
begin
  Result := FFactory.CreateImage(AName, TD3TextureType.Texture2D, ATexture);
  FNamedImages.AddOrSetValue(AName, Result);
end;

function TTestD3BackendInteractionPass.View(const AWithCache: Boolean): TD3BackendView;
var
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  Result := Default(TD3BackendView);
  Result.HasViewEntities := True;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.Scissor := Result.Viewport;
  SetLength(Result.Spaces, 1);
  Result.Spaces[0].ModelMatrix := IDENTITY;
  Result.Spaces[0].ModelViewMatrix := IDENTITY;
  SetLength(Result.Lights, 1);
  Result.Lights[0].Material := FLightMaterial;
  Result.Lights[0].ShaderRegisters := [1, 1];
  Result.Lights[0].HasInteractions := True;
  Result.Lights[0].FalloffImage := FNamedImages['_flat'];
  Result.Lights[0].Parms.ScissorRect := Result.Viewport;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FSurfaceMaterial;
  LSurface.ShaderRegisters := [1, 1];
  LSurface.ScissorRect := Result.Viewport;
  LSurface.Geometry.Indexes := [0, 0, 0];
  LSurface.Geometry.NumVerts := 1;
  if AWithCache then
  begin
    LVertex := Default(TD3DrawVert);
    LSurface.Geometry.AmbientCache := FCache.AllocFrameTemp([LVertex]);
  end;
  Result.Lights[0].GlobalInteractions := [LSurface];
  FFactory.ViewState.View := Result;
  FFactory.ViewState.CurrentScissor := Result.Scissor;
end;

function TTestD3BackendInteractionPass.CountOf(const ALine: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FRecorder.Lines do
    if LLine.StartsWith(ALine) then
      Inc(Result);
end;

procedure TTestD3BackendInteractionPass.DovrebbeRifiutareLeDipendenzeNil;
var
  LViewState: TD3BackendViewState;
  LElements: TD3ElementsDrawer;
  LSingle: TD3SingleInteractions;
  LDevice: ID3GlDevice;
  LBackendSettings: ID3BackendSettings;
  LInteractionImages: ID3BackendInteractionImages;
  LDrawSettings: ID3BackendDrawSettings;
begin
  // local references: an object made in the argument of a const interface parameter is never released
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  LBackendSettings := TD3BackendSettings.Create;
  LDrawSettings := TD3BackendDrawSettings.Create;
  LInteractionImages := TTestD3BackendInteractionImages.Create(FNamedImages);
  Assert.WillRaise(
    procedure
    begin
      TD3SingleInteractions.Create(nil, LBackendSettings, FSettings, LInteractionImages, FFactory.ViewState).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3SingleInteractions.Create(LDevice, LBackendSettings, FSettings, nil, FFactory.ViewState).Free;
    end, EArgumentNilException);
  LViewState := TD3BackendViewState.Create;
  LElements := TD3ElementsDrawer.Create(LDevice, LDrawSettings);
  LSingle := TD3SingleInteractions.Create(LDevice, LBackendSettings, FSettings, LInteractionImages, LViewState);
  try
    Assert.WillRaise(
      procedure
      var
        LDrawer: ID3BackendInteractionDrawer;
      begin
        LDrawer := TD3InteractionPass.Create(LDevice, FFactory.State, FSettings, FImages, LInteractionImages, nil,
          LViewState, LElements, LSingle);
      end, EArgumentNilException);
    Assert.WillRaise(
      procedure
      var
        LDrawer: ID3BackendInteractionDrawer;
      begin
        LDrawer := TD3InteractionPass.Create(LDevice, FFactory.State, FSettings, FImages, LInteractionImages, FCache,
          LViewState, LElements, nil);
      end, EArgumentNilException);
  finally
    LSingle.Free;
    LElements.Free;
    LViewState.Free;
  end;
end;

procedure TTestD3BackendInteractionPass.DovrebbeFareLeInterazioniUnaVoltaSolaPerFabbrica;
begin
  Assert.WillRaise(
    procedure
    begin
      FFactory.CreateInteractionPass(FImages, TTestD3BackendInteractionImages.Create(FNamedImages), FCache, FSettings);
    end, ED3BackendException);
end;

procedure TTestD3BackendInteractionPass.DovrebbeNonChiamareNullaPerUnaListaVuota;
var
  LView: TD3BackendView;
begin
  LView := View(True);
  // the original returns at once for a NULL chain
  FDrawer.CreateDrawInteractions(LView, 0, TD3DrawPassList.LocalInteractions);
  FDrawer.CreateDrawInteractions(LView, 0, TD3DrawPassList.TranslucentInteractions);
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendInteractionPass.DovrebbeDisegnareUnaSuperficieConBumpDiffuseESpecular;
begin
  FDrawer.CreateDrawInteractions(View(True), 0, TD3DrawPassList.GlobalInteractions);
  Assert.AreEqual(1, CountOf('glBindProgramARB($8620,1)'));
  Assert.AreEqual(1, CountOf('glBindProgramARB($8804,11)'));
  // 12 parameters of the vertex program, the two of the vertex colour, the two colours of the fragment program
  Assert.AreEqual(14, CountOf('glProgramEnvParameter4fvARB($8620,'));
  Assert.AreEqual(2, CountOf('glProgramEnvParameter4fvARB($8804,'));
  Assert.AreEqual(1, CountOf('glDrawElements($0004,3,'));
  // the bump, diffuse and specular maps on the units 1, 4, 5
  Assert.AreEqual(1, CountOf('glBindTexture($0DE1,50)'));
  Assert.AreEqual(1, CountOf('glBindTexture($0DE1,51)'));
  Assert.AreEqual(1, CountOf('glBindTexture($0DE1,52)'));
  // the end: the six units unbound, the unit 0 selected again with its client unit
  Assert.AreEqual(4, CountOf('glDisableVertexAttribArrayARB('));
  Assert.AreEqual(0, FFactory.State.CurrentTextureUnit);
  Assert.AreEqual('glDisable($8804)', FRecorder.Lines[FRecorder.Lines.Count - 1]);
end;

procedure TTestD3BackendInteractionPass.DovrebbeDareLEccezioneDiUnaSuperficieSenzaCache;
var
  LView: TD3BackendView;
begin
  LView := View(False);
  // the FatalError of idVertexCache::Position
  Assert.WillRaise(
    procedure
    begin
      FDrawer.CreateDrawInteractions(LView, 0, TD3DrawPassList.GlobalInteractions);
    end, ED3BackendException);
end;

procedure TTestD3BackendInteractionPass.DovrebbeDareLEccezioneDiUnaLuceFuoriDallaVista;
var
  LView: TD3BackendView;
begin
  LView := View(True);
  Assert.WillRaise(
    procedure
    begin
      FDrawer.CreateDrawInteractions(LView, 1, TD3DrawPassList.GlobalInteractions);
    end, ED3BackendException);
end;

procedure TTestD3BackendInteractionPass.DovrebbeDareLEccezioneDiUnImmagineMancante;
var
  LView: TD3BackendView;
begin
  LView := View(True);
  // a light without falloff: the original binds a NULL image
  LView.Lights[0].FalloffImage := nil;
  FFactory.ViewState.View := LView;
  Assert.WillRaise(
    procedure
    begin
      FDrawer.CreateDrawInteractions(LView, 0, TD3DrawPassList.GlobalInteractions);
    end, ED3BackendException);
end;

procedure TTestD3BackendInteractionPass.DovrebbeCuocereLaMatriceDellaLuceInSeT;
var
  LProjection: array[0..3] of TD3Vector4;
  LMatrix: TD3Matrix4;
  LIndex: Integer;
begin
  for LIndex := 0 to 3 do
    LProjection[LIndex] := Default(TD3Vector4);
  // S = x, T = y, Q = 1 (the plane d)
  LProjection[0][0] := 1;
  LProjection[1][1] := 1;
  LProjection[2][3] := 1;
  LProjection[3][2] := 7;
  // a texture matrix that scales s by 2, t by 4 and translates s by 0.5 (column major: [12] is the translation of s)
  LMatrix := IDENTITY;
  LMatrix[0] := 2;
  LMatrix[5] := 4;
  LMatrix[12] := 0.5;
  TD3SingleInteractions.BakeTextureMatrix(LProjection, LMatrix);
  // s' = 2 x + 0.5 q, t' = 4 y; Q and the falloff are not written
  Assert.AreEqual(Single(2), LProjection[0][0]);
  Assert.AreEqual(Single(0.5), LProjection[0][3]);
  Assert.AreEqual(Single(4), LProjection[1][1]);
  Assert.AreEqual(Single(0), LProjection[1][3]);
  Assert.AreEqual(Single(1), LProjection[2][3]);
  Assert.AreEqual(Single(7), LProjection[3][2]);
end;

procedure TTestD3BackendInteractionPass.DovrebbeAvereLeCvarSpenteDiDefault;
var
  LSettings: TD3InteractionSettings;
begin
  LSettings := TD3InteractionSettings.Create;
  try
    Assert.IsFalse(LSettings.SkipInteractions);
    Assert.IsFalse(LSettings.SkipDiffuse);
    Assert.IsFalse(LSettings.SkipSpecular);
    Assert.IsFalse(LSettings.SkipBump);
    Assert.IsFalse(LSettings.TestArbProgram);
    LSettings.SetTestArbProgram(True);
    Assert.IsTrue(LSettings.TestArbProgram);
  finally
    LSettings.Free;
  end;
end;

procedure TTestD3BackendInteractionPass.DovrebbeLegareIProgrammiCheTD3ArbProgramsDaPerInteraction;
var
  LPrograms: TD3ArbPrograms;
  LConsole: TStringList;
  LDevice: ID3GlDevice;
  LSource: ID3ProgramSource;
  LProgramLog: ILog;
  LRecorder: IGlCallRecorder;
  LAnswers: ID3GlDriverAnswers;
begin
  // the pass binds the numbers of program_t, as the original: they are the idents that progs[] gives
  // interaction.vfp and test.vfp, so the programs loaded by TD3ArbPrograms are those the pass binds
  LConsole := TStringList.Create;
  LRecorder := TTestD3BackendRecorder.Create;
  LAnswers := TD3GlDriverAnswers.Create;
  LDevice := TD3RecordingGlDevice.Create(LRecorder, LAnswers);
  LSource := TTestD3FakeProgramSource.Create;
  LProgramLog := TTestD3BackendLineLog.Create(LConsole);
  LPrograms := TD3ArbPrograms.Create(LDevice, LSource, LProgramLog, TD3ProgramConfig.Make);
  try
    Assert.AreEqual(Cardinal(D3_VPROG_INTERACTION), LPrograms.FindProgram(D3_GL_VERTEX_PROGRAM, 'interaction.vfp'));
    Assert.AreEqual(Cardinal(D3_FPROG_INTERACTION), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'interaction.vfp'));
    Assert.AreEqual(Cardinal(D3_VPROG_TEST), LPrograms.FindProgram(D3_GL_VERTEX_PROGRAM, 'test.vfp'));
    Assert.AreEqual(Cardinal(D3_FPROG_TEST), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'test.vfp'));
  finally
    LPrograms.Free;
    LProgramLog := nil;
    LConsole.Free;
  end;
  FDrawer.CreateDrawInteractions(View(True), 0, TD3DrawPassList.GlobalInteractions);
  Assert.AreEqual(1, CountOf(Format('glBindProgramARB($8620,%d)', [D3_VPROG_INTERACTION])));
  Assert.AreEqual(1, CountOf(Format('glBindProgramARB($8804,%d)', [D3_FPROG_INTERACTION])));
  FRecorder.Lines.Clear;
  FSettings.SetTestArbProgram(True);
  FDrawer.CreateDrawInteractions(View(True), 0, TD3DrawPassList.GlobalInteractions);
  Assert.AreEqual(1, CountOf(Format('glBindProgramARB($8620,%d)', [D3_VPROG_TEST])));
  Assert.AreEqual(1, CountOf(Format('glBindProgramARB($8804,%d)', [D3_FPROG_TEST])));
  // the local origins of the light and of the eye in the fragment program
  Assert.AreEqual(4, CountOf('glProgramEnvParameter4fvARB($8804,'));
end;

end.
