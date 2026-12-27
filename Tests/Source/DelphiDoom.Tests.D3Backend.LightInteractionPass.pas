{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the light loop and the shadows    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.LightInteractionPass;

{$I DelphiDoom.D3Backend.inc}

// The light loop and the stencil shadows with fakes: the contracts (nil, a light that is not in the view, the factory
// made twice) and the behaviour that the golden of the real code proves on its scenarios, checked here on the calls.

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.LightInteractionPass,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendLightInteractionPass = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: ILog;
    FSettings: ID3LightPassSettings;
    FCache: TD3ShadowCache;
    FCacheReference: IInterface;
    FFactory: TD3BackendFactory;
    FImages: ID3BackendImages;
    FPass: TD3LightInteractionPass;
    function View(const AShadows: Boolean): TD3BackendView;
    class function BeginLight(const ALightIndex: Integer): TD3DrawPass; static;
    function CountOf(const ALine: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeRifiutareUnaLuceFuoriDallaVista;
    [Test]
    procedure DovrebbeFareIlCicloUnaVoltaSolaPerFabbrica;
    [Test]
    procedure DovrebbeLegareIlProgrammaAncheSenzaOmbre;
    [Test]
    procedure DovrebbePulireLoStencilSoloConLeOmbre;
    [Test]
    procedure DovrebbeNonDisegnareConLeOmbreSpente;
    [Test]
    procedure DovrebbeSaltareUnaSuperficieSenzaCacheDopoLOrigine;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.LightPassSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.StencilShadowPass,
  DelphiDoom.D3Backend.SurfaceChainRenderer,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.FakeInteractionDrawer;

const
  IDENTITY: TD3Matrix4 = (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1);

{ TTestD3BackendLightInteractionPass }

procedure TTestD3BackendLightInteractionPass.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLineLog.Create(FRecorder.Lines);
  FSettings := TD3LightPassSettings.Create;
  FCache := TD3ShadowCache.Create;
  FCacheReference := FCache;
  FFactory := TD3BackendFactory.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create,
    TD3BackendDrawSettings.Create, FLog, TD3GlConfig.Make(640, 480, 4, 16));
  FImages := FFactory.CreateImages(FFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
    FFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
  FPass := FFactory.CreateLightInteractionPass(FImages, FCache, FSettings,
    TTestD3BackendInteractionDrawer.Create(FRecorder.Lines, FFactory.ViewState,
      function(const ALightIndex: Integer; const AList: TD3DrawPassList): Integer
      begin
        Result := 1;
      end));
end;

procedure TTestD3BackendLightInteractionPass.TearDown;
begin
  FImages := nil;
  FreeAndNil(FFactory);
  FCache := nil;
  FCacheReference := nil;
  FSettings := nil;
  FLog := nil;
  FRecorder := nil;
  FRecorderReference := nil;
end;

class function TTestD3BackendLightInteractionPass.BeginLight(const ALightIndex: Integer): TD3DrawPass;
begin
  Result := Default(TD3DrawPass);
  Result.Kind := TD3DrawPassKind.BeginLight;
  Result.LightIndex := ALightIndex;
  Result.SubviewIndex := -1;
end;

function TTestD3BackendLightInteractionPass.View(const AShadows: Boolean): TD3BackendView;
var
  LSurface: TD3BackendShadowSurface;
begin
  Result := Default(TD3BackendView);
  Result.HasViewEntities := True;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.Scissor := Result.Viewport;
  SetLength(Result.Spaces, 1);
  Result.Spaces[0].ModelMatrix := IDENTITY;
  Result.Spaces[0].ModelViewMatrix := IDENTITY;
  SetLength(Result.Lights, 1);
  Result.Lights[0].HasInteractions := True;
  Result.Lights[0].Parms.ScissorRect := TD3ScreenRect.Make(10, 20, 30, 40);
  Result.Lights[0].Parms.GlobalLightOrigin := TIdVec3.Create(1, 2, 3);
  if AShadows then
  begin
    LSurface := Default(TD3BackendShadowSurface);
    LSurface.ScissorRect := Result.Viewport;
    LSurface.Geometry.Indexes := [0, 2, 4];
    LSurface.Geometry.ShadowCapPlaneBits := D3_SHADOW_CAP_INFINITE;
    LSurface.Geometry.ShadowCache := FCache.CreateVertexProgramShadowCache([TIdVec3.Create(0, 0, 0),
      TIdVec3.Create(1, 0, 0), TIdVec3.Create(0, 1, 0)]);
    Result.Lights[0].Shadows.GlobalShadows := [LSurface];
  end;
  FFactory.ViewState.View := Result;
end;

function TTestD3BackendLightInteractionPass.CountOf(const ALine: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FRecorder.Lines do
    if LLine.StartsWith(ALine) then
      Inc(Result);
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeRifiutareLeDipendenzeNil;
var
  LDevice: ID3GlDevice;
  LBackendSettings: ID3BackendSettings;
  LDrawSettings: ID3BackendDrawSettings;
  LChain: TD3SurfaceChainRenderer;
begin
  // local references: an object made in the argument of a const interface parameter is never released
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  LBackendSettings := TD3BackendSettings.Create;
  LDrawSettings := TD3BackendDrawSettings.Create;
  Assert.WillRaise(
    procedure
    begin
      TD3SurfaceChainRenderer.Create(nil, LBackendSettings, FFactory.ViewState).Free;
    end, EArgumentNilException);
  LChain := TD3SurfaceChainRenderer.Create(LDevice, LBackendSettings, FFactory.ViewState);
  try
    Assert.WillRaise(
      procedure
      begin
        TD3StencilShadowPass.Create(nil, FFactory.State, LDrawSettings, FSettings, FImages, FCache,
          TD3GlConfig.Make(640, 480, 4, 16), FFactory.ViewState, LChain).Free;
      end, EArgumentNilException);
    Assert.WillRaise(
      procedure
      begin
        TD3StencilShadowPass.Create(LDevice, FFactory.State, LDrawSettings, FSettings, FImages, nil,
          TD3GlConfig.Make(640, 480, 4, 16), FFactory.ViewState, LChain).Free;
      end, EArgumentNilException);
    Assert.WillRaise(
      procedure
      begin
        TD3StencilShadowPass.Create(LDevice, FFactory.State, LDrawSettings, FSettings, FImages, FCache,
          TD3GlConfig.Make(640, 480, 4, 16), FFactory.ViewState, nil).Free;
      end, EArgumentNilException);
  finally
    LChain.Free;
  end;
  Assert.WillRaise(
    procedure
    begin
      TD3LightInteractionPass.Create(LDevice, FFactory.State, LBackendSettings, FSettings, FFactory.ViewState, nil,
        nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeRifiutareUnaLuceFuoriDallaVista;
var
  LView: TD3BackendView;
begin
  LView := View(False);
  Assert.WillRaise(
    procedure
    begin
      FPass.Draw(LView, [BeginLight(1)]);
    end, ED3BackendException);
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeFareIlCicloUnaVoltaSolaPerFabbrica;
var
  LDrawer: ID3BackendInteractionDrawer;
begin
  LDrawer := TTestD3BackendInteractionDrawer.Create(FRecorder.Lines, FFactory.ViewState, nil);
  Assert.WillRaise(
    procedure
    begin
      FFactory.CreateLightInteractionPass(FImages, FCache, FSettings, LDrawer);
    end, ED3BackendException);
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeLegareIlProgrammaAncheSenzaOmbre;
begin
  // the original enables and binds the shadow program before each of the two shadow passes, even for NULL lists
  FPass.Draw(View(False), [BeginLight(0)]);
  Assert.AreEqual(2, CountOf('glBindProgramARB($8620,5)'));
  Assert.AreEqual(1, CountOf('glDisable($8620)'));
  Assert.AreEqual(0, CountOf('glDrawElements'));
  Assert.AreEqual(3, CountOf('PASS RB_ARB2_CreateDrawInteractions'));
  FRecorder.Lines.Clear;
  FSettings.SetUseShadowVertexProgram(False);
  FPass.Draw(View(False), [BeginLight(0)]);
  Assert.AreEqual(0, CountOf('glBindProgramARB'));
end;

procedure TTestD3BackendLightInteractionPass.DovrebbePulireLoStencilSoloConLeOmbre;
begin
  FPass.Draw(View(False), [BeginLight(0)]);
  Assert.AreEqual(0, CountOf('glClear('));
  FRecorder.Lines.Clear;
  FPass.Draw(View(True), [BeginLight(0)]);
  Assert.AreEqual(1, CountOf('glClear(1024)'));
  Assert.AreEqual(1, CountOf('glScissor(10,20,21,21)'));
  // a turbo shadow outside its projection: external, no preload, two draws without the caps
  Assert.AreEqual(2, CountOf('glDrawElements($0004,0,'));
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeNonDisegnareConLeOmbreSpente;
begin
  FSettings.SetShadows(False);
  FPass.Draw(View(True), [BeginLight(0)]);
  Assert.AreEqual(0, CountOf('glDrawElements'));
  Assert.AreEqual(0, CountOf('glStencilOp'));
  // the stencil is still cleared: the light has shadows
  Assert.AreEqual(1, CountOf('glClear(1024)'));
end;

procedure TTestD3BackendLightInteractionPass.DovrebbeSaltareUnaSuperficieSenzaCacheDopoLOrigine;
var
  LView: TD3BackendView;
begin
  LView := View(True);
  LView.Lights[0].Shadows.GlobalShadows[0].Geometry.ShadowCache := D3_NO_SHADOW_CACHE;
  FFactory.ViewState.View := LView;
  FPass.Draw(LView, [BeginLight(0)]);
  Assert.AreEqual(1, CountOf('glProgramEnvParameter4fvARB($8620,4,h:'));
  Assert.AreEqual(0, CountOf('glVertexPointer'));
  Assert.AreEqual(0, CountOf('glDrawElements'));
end;

end.
