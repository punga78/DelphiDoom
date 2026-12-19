{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the GL state machine              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlState;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeLog;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlState = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: TTestD3BackendLog;
    FLogReference: IInterface;
    FSettings: ID3BackendSettings;
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    procedure MakeState(const AConfig: TD3GlConfig);
    function TakeLines: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnDispositivoNil;
    [Test]
    procedure DovrebbeRifiutareImpostazioniNil;
    [Test]
    procedure DovrebbeRifiutareUnLogNil;
    [Test]
    [TestCase('nessuna unita', '0')]
    [TestCase('nove unita', '9')]
    procedure DovrebbeRifiutareUnNumeroDiUnitaFuoriDallIntervallo(const AUnits: Integer);
    [Test]
    procedure DovrebbePartireDaUnVettoreAZero;
    [Test]
    procedure DovrebbeNonChiamareCullFacePerLeFacceDavantiDopoIlReset;
    [Test]
    procedure DovrebbeImpostareTuttoAlPrimoStateDopoIlReset;
    [Test]
    procedure DovrebbeNonChiamareNullaSeLoStatoNonCambia;
    [Test]
    procedure DovrebbeImpostareTuttoSenzaLaCacheDegliStati;
    [Test]
    procedure DovrebbePreferireEqualAdAlways;
    [Test]
    procedure DovrebbeSollevareUnErroreConUnFattoreDiFusioneNonValido;
    [Test]
    procedure DovrebbeMemorizzareLAmbienteNonValidoPrimaDellErrore;
    [Test]
    procedure DovrebbeSollevareUnErroreSuUnUnitaSenzaAmbiente;
    [Test]
    procedure DovrebbeAvvisareConUnUnitaFuoriDallIntervallo;
    [Test]
    procedure DovrebbeInvertireLeFacceInUnoSpecchio;
    [Test]
    procedure DovrebbeNonChiamareNullaConPiuTestAlfa;
    [Test]
    procedure DovrebbeRifiutareUnAmbienteFuoriDalVettore;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice;

{ TTestD3BackendGlState }

procedure TTestD3BackendGlState.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLog.Create;
  FLogReference := FLog;
  FSettings := TD3BackendSettings.Create;
  FDevice := TD3RecordingGlDevice.Create(FRecorder);
  MakeState(TD3GlConfig.Make(640, 480, 4, 16));
end;

procedure TTestD3BackendGlState.TearDown;
begin
  FState := nil;
  FDevice := nil;
  FSettings := nil;
  FLogReference := nil;
  FRecorderReference := nil;
end;

procedure TTestD3BackendGlState.MakeState(const AConfig: TD3GlConfig);
begin
  FState := TD3GlState.Create(FDevice, FSettings, FLog, AConfig);
end;

function TTestD3BackendGlState.TakeLines: string;
begin
  Result := string.Join('|', FRecorder.Lines.ToStringArray);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendGlState.DovrebbeRifiutareUnDispositivoNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlState.Create(nil, FSettings, FLog, TD3GlConfig.Make(640, 480, 4, 16)).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendGlState.DovrebbeRifiutareImpostazioniNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlState.Create(FDevice, nil, FLog, TD3GlConfig.Make(640, 480, 4, 16)).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendGlState.DovrebbeRifiutareUnLogNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlState.Create(FDevice, FSettings, nil, TD3GlConfig.Make(640, 480, 4, 16)).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendGlState.DovrebbeRifiutareUnNumeroDiUnitaFuoriDallIntervallo(const AUnits: Integer);
begin
  Assert.WillRaise(
    procedure
    begin
      TD3GlState.Create(FDevice, FSettings, FLog, TD3GlConfig.Make(640, 480, AUnits, 16)).Free;
    end, EArgumentOutOfRangeException);
end;

procedure TTestD3BackendGlState.DovrebbePartireDaUnVettoreAZero;
begin
  Assert.AreEqual(0, FState.CurrentTextureUnit);
  Assert.AreEqual(Ord(TMaterialCullType.FrontSided), Ord(FState.FaceCulling));
  Assert.AreEqual(0, FState.StateBits);
  Assert.IsFalse(FState.ForceState);
  Assert.AreEqual(0, FState.TextureEnvironment(0));
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendGlState.DovrebbeNonChiamareCullFacePerLeFacceDavantiDopoIlReset;
begin
  FState.SetDefaultState;
  TakeLines;
  FState.Cull(TMaterialCullType.FrontSided);
  // il reset lascia glCullFace(GL_FRONT_AND_BACK) ma azzera faceCulling: l'originale non chiama nulla
  Assert.AreEqual('', TakeLines);
  FState.Cull(TMaterialCullType.BackSided);
  Assert.AreEqual('glCullFace($0405)', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeImpostareTuttoAlPrimoStateDopoIlReset;
begin
  FState.SetDefaultState;
  Assert.IsTrue(FState.ForceState);
  TakeLines;
  FState.State(0);
  Assert.AreEqual('glDepthFunc($0203)|glBlendFunc($0001,$0000)|glDepthMask(1)|glColorMask(1,1,1,1)|' +
    'glPolygonMode($0408,$1B02)|glDisable($0BC0)', TakeLines);
  Assert.IsFalse(FState.ForceState);
end;

procedure TTestD3BackendGlState.DovrebbeNonChiamareNullaSeLoStatoNonCambia;
begin
  FState.SetDefaultState;
  FState.State(GLS_DEPTHMASK);
  TakeLines;
  FState.State(GLS_DEPTHMASK);
  Assert.AreEqual('', TakeLines);
  FState.State(0);
  Assert.AreEqual('glDepthMask(1)', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeImpostareTuttoSenzaLaCacheDegliStati;
begin
  FState.SetDefaultState;
  FState.State(0);
  TakeLines;
  FSettings.SetUseStateCaching(False);
  FState.State(0);
  Assert.AreEqual(6, FRecorder.Lines.Count);
end;

procedure TTestD3BackendGlState.DovrebbePreferireEqualAdAlways;
begin
  FState.SetDefaultState;
  FState.State(0);
  TakeLines;
  FState.State(GLS_DEPTHFUNC_EQUAL or GLS_DEPTHFUNC_ALWAYS);
  Assert.AreEqual('glDepthFunc($0202)', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeSollevareUnErroreConUnFattoreDiFusioneNonValido;
begin
  FState.SetDefaultState;
  TakeLines;
  Assert.WillRaise(
    procedure
    begin
      FState.State(2);
    end, ED3BackendException);
  // la funzione di profondita' e' gia' stata chiamata, glStateBits no
  Assert.AreEqual('glDepthFunc($0203)', TakeLines);
  Assert.AreEqual(0, FState.StateBits);
  Assert.IsFalse(FState.ForceState);
end;

procedure TTestD3BackendGlState.DovrebbeMemorizzareLAmbienteNonValidoPrimaDellErrore;
begin
  FState.SetDefaultState;
  TakeLines;
  Assert.WillRaise(
    procedure
    begin
      FState.TexEnv($1234);
    end, ED3BackendException);
  Assert.AreEqual($1234, FState.TextureEnvironment(0));
  // la seconda volta lo trova uguale e non da' l'errore
  FState.TexEnv($1234);
  Assert.AreEqual('', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeSollevareUnErroreSuUnUnitaSenzaAmbiente;
begin
  FState.SelectTexture(MAX_MULTITEXTURE_UNITS);
  Assert.AreEqual(MAX_MULTITEXTURE_UNITS, FState.CurrentTextureUnit);
  Assert.WillRaise(
    procedure
    begin
      FState.TexEnv($2100);
    end, ED3BackendException);
end;

procedure TTestD3BackendGlState.DovrebbeAvvisareConUnUnitaFuoriDallIntervallo;
begin
  FState.SelectTexture(16);
  FState.SelectTexture(-1);
  Assert.AreEqual(2, FLog.Warnings.Count);
  Assert.AreEqual('GL_SelectTexture: unit = 16', FLog.Warnings[0]);
  Assert.AreEqual(0, FState.CurrentTextureUnit);
  Assert.AreEqual('', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeInvertireLeFacceInUnoSpecchio;
begin
  FState.SetMirrorView(True);
  FState.Cull(TMaterialCullType.BackSided);
  FState.Cull(TMaterialCullType.FrontSided);
  Assert.AreEqual('glCullFace($0404)|glCullFace($0405)', TakeLines);
end;

procedure TTestD3BackendGlState.DovrebbeNonChiamareNullaConPiuTestAlfa;
begin
  FState.SetDefaultState;
  FState.State(0);
  TakeLines;
  FState.State(GLS_ATEST_EQ_255 or GLS_ATEST_LT_128);
  Assert.AreEqual('', TakeLines);
  Assert.AreEqual(GLS_ATEST_EQ_255 or GLS_ATEST_LT_128, FState.StateBits);
end;

procedure TTestD3BackendGlState.DovrebbeRifiutareUnAmbienteFuoriDalVettore;
begin
  Assert.WillRaise(
    procedure
    begin
      FState.TextureEnvironment(MAX_MULTITEXTURE_UNITS);
    end, EArgumentOutOfRangeException);
end;

end.
