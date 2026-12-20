{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the texturing of a stage          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.StageTexturing;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.StageTexturing,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendStageTexturing = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FViewState: TD3BackendViewState;
    FState: ID3GlState;
    FImages: ID3BackendImages;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FMaterial: TTestD3BackendMaterial;
    FMaterialReference: IInterface;
    FTexturing: TD3StageTexturing;
    function JoinedLines: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRiportareLoScorrimentoOltreQuaranta;
    [Test]
    procedure DovrebbeLasciareLoScorrimentoFinoAQuaranta;
    [Test]
    [TestCase('cielo', '3')]
    [TestCase('cielo ondulato', '4')]
    procedure DovrebbeRifiutareUnCieloSenzaCoordinateDinamiche(const ATexgen: Integer);
    [Test]
    procedure DovrebbePuntareLeCoordinateDelCieloSenzaPasso;
    [Test]
    procedure DovrebbeRifiutareIlVetroSenzaLeImmaginiDellePassate;
    [Test]
    procedure DovrebbeLegareIProgrammiDelRiflessoSenzaBump;
    [Test]
    procedure DovrebbeRifiutareIlRiflessoConUnBumpSenzaImmagine;
    [Test]
    procedure DovrebbeRichiedereLeDipendenze;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.Image,
  DelphiDoom.D3Backend.Images,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog;

{ TTestD3BackendStageTexturing }

procedure TTestD3BackendStageTexturing.Setup;
var
  LLog: ILog;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FViewState := TD3BackendViewState.Create;
  LLog := TTestD3BackendLog.Create;
  FState := TD3GlState.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendSettings.Create, LLog,
    TD3GlConfig.Make(640, 480, 4, 16));
  FImages := TD3BackendImages.Create(FState, TD3BackendImage.Create(FState, '_white', TD3TextureType.Texture2D, 5),
    TD3BackendImage.Create(FState, '_alphaNotch', TD3TextureType.Texture2D, 6));
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FMaterial := TTestD3BackendMaterial.Create('stage', True, TMaterialCoverage.Opaque, 2, 0, 0);
  FMaterialReference := FMaterial;
  FTexturing := TD3StageTexturing.Create(TD3RecordingGlDevice.Create(FRecorder), FState, TD3BackendDrawSettings.Create,
    FViewState, FCache, FImages, nil);
end;

procedure TTestD3BackendStageTexturing.TearDown;
begin
  FTexturing.Free;
  FMaterialReference := nil;
  FCacheReference := nil;
  FImages := nil;
  FState := nil;
  FViewState.Free;
  FRecorderReference := nil;
end;

function TTestD3BackendStageTexturing.JoinedLines: string;
begin
  Result := string.Join('|', FRecorder.Lines.ToStringArray);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRiportareLoScorrimentoOltreQuaranta;
var
  LTexture: TMaterialTextureStage;
  LMatrix: TD3Matrix4;
begin
  LTexture := Default(TMaterialTextureStage);
  LTexture.Matrix[0, 0] := 0;
  LTexture.Matrix[0, 1] := 1;
  LTexture.Matrix[0, 2] := 2;
  LTexture.Matrix[1, 0] := 1;
  LTexture.Matrix[1, 1] := 0;
  LTexture.Matrix[1, 2] := 3;
  LMatrix := TD3StageTexturing.ShaderTextureMatrix([1, 0, 45.5, -41.25], LTexture);
  Assert.AreEqual(Single(1), LMatrix[0]);
  Assert.AreEqual(Single(0), LMatrix[4]);
  // (int) truncates toward zero: 45.5 - 45 and -41.25 + 41
  Assert.AreEqual(Single(0.5), LMatrix[12]);
  Assert.AreEqual(Single(-0.25), LMatrix[13]);
  Assert.AreEqual(Single(1), LMatrix[5]);
  Assert.AreEqual(Single(1), LMatrix[10]);
  Assert.AreEqual(Single(1), LMatrix[15]);
  Assert.AreEqual(Single(0), LMatrix[14]);
end;

procedure TTestD3BackendStageTexturing.DovrebbeLasciareLoScorrimentoFinoAQuaranta;
var
  LTexture: TMaterialTextureStage;
  LMatrix: TD3Matrix4;
begin
  LTexture := Default(TMaterialTextureStage);
  LTexture.Matrix[0, 2] := 1;
  LTexture.Matrix[1, 2] := 2;
  LMatrix := TD3StageTexturing.ShaderTextureMatrix([0, 40, -40], LTexture);
  Assert.AreEqual(Single(40), LMatrix[12]);
  Assert.AreEqual(Single(-40), LMatrix[13]);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRifiutareUnCieloSenzaCoordinateDinamiche(const ATexgen: Integer);
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.Texgen := TMaterialTexgen(ATexgen);
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FMaterial;
  Assert.WillRaise(
    procedure
    begin
      FTexturing.Prepare(LStage, LSurface, @LVertex);
    end, ED3BackendException);
  // the original would read the cache of a NULL handle: nothing is called before the error
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendStageTexturing.DovrebbePuntareLeCoordinateDelCieloSenzaPasso;
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.Texgen := TMaterialTexgen.SkyboxCube;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FMaterial;
  LSurface.DynamicTexCoords := FCache.AllocFrameTemp([Default(TD3DrawVert)]);
  FTexturing.Prepare(LStage, LSurface, @LVertex);
  FTexturing.Finish(LStage, LSurface, @LVertex);
  Assert.AreEqual('glTexCoordPointer(3,$1406,0,ptr)|glTexCoordPointer(2,$1406,60,ptr)', JoinedLines);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRifiutareIlVetroSenzaLeImmaginiDellePassate;
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.Texgen := TMaterialTexgen.GlassWarp;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FMaterial;
  Assert.WillRaise(
    procedure
    begin
      FTexturing.Prepare(LStage, LSurface, @LVertex);
    end, ED3BackendException);
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendStageTexturing.DovrebbeLegareIProgrammiDelRiflessoSenzaBump;
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.Texgen := TMaterialTexgen.ReflectCube;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FMaterial;
  FTexturing.Prepare(LStage, LSurface, @LVertex);
  // FPROG_ENVIRONMENT 12 and VPROG_ENVIRONMENT 2 of program_t
  Assert.AreEqual('glNormalPointer($1406,60,ptr)|glEnableClientState($8075)|glBindProgramARB($8804,12)|' +
    'glEnable($8804)|glBindProgramARB($8620,2)|glEnable($8620)', JoinedLines);
  FRecorder.Lines.Clear;
  FTexturing.Finish(LStage, LSurface, @LVertex);
  Assert.AreEqual('glDisableClientState($8075)|glDisable($8804)|glDisable($8620)|glBindProgramARB($8620,0)',
    JoinedLines);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRifiutareIlRiflessoConUnBumpSenzaImmagine;
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Lighting := TMaterialLighting.Bump;
  FMaterial.AddStage(LStage, nil);
  FMaterial.SetShaderMembers(True, False, False, TMaterialCullType.FrontSided, 0);
  LStage.Lighting := TMaterialLighting.Ambient;
  LStage.Texture.Texgen := TMaterialTexgen.ReflectCube;
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := FMaterial;
  Assert.WillRaise(
    procedure
    begin
      FTexturing.Prepare(LStage, LSurface, @LVertex);
    end, ED3BackendException);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRichiedereLeDipendenze;
var
  LDevice: ID3GlDevice;
  LSettings: ID3BackendDrawSettings;
  LViewState: TD3BackendViewState;
  LState: ID3GlState;
  LCache: ID3VertexCache;
  LImages: ID3BackendImages;
begin
  // local references: an object made in the argument of a const interface parameter is never released
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  LSettings := TD3BackendDrawSettings.Create;
  LViewState := FViewState;
  LState := FState;
  LCache := FCache;
  LImages := FImages;
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(nil, LState, LSettings, LViewState, LCache, LImages, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, nil, LSettings, LViewState, LCache, LImages, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, LState, nil, LViewState, LCache, LImages, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, LState, LSettings, nil, LCache, LImages, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, LState, LSettings, LViewState, nil, LImages, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, LState, LSettings, LViewState, LCache, nil, nil).Free;
    end, EArgumentNilException);
end;

end.
