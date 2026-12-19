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
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.StageTexturing,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendStageTexturing = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FViewState: TD3BackendViewState;
    FTexturing: TD3StageTexturing;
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
    [TestCase('riflesso', '2')]
    [TestCase('cielo', '3')]
    [TestCase('cielo ondulato', '4')]
    [TestCase('vetro', '7')]
    procedure DovrebbeRifiutareITexgenDiUnaFettaSuccessiva(const ATexgen: Integer);
    [Test]
    procedure DovrebbeRichiedereLeDipendenze;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.RecordingGlDevice;

{ TTestD3BackendStageTexturing }

procedure TTestD3BackendStageTexturing.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FViewState := TD3BackendViewState.Create;
  FTexturing := TD3StageTexturing.Create(TD3RecordingGlDevice.Create(FRecorder), TD3BackendDrawSettings.Create,
    FViewState);
end;

procedure TTestD3BackendStageTexturing.TearDown;
begin
  FTexturing.Free;
  FViewState.Free;
  FRecorderReference := nil;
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

procedure TTestD3BackendStageTexturing.DovrebbeRifiutareITexgenDiUnaFettaSuccessiva(const ATexgen: Integer);
var
  LStage: TMaterialStage;
  LSurface: TD3BackendSurface;
  LVertex: TD3DrawVert;
begin
  LStage := Default(TMaterialStage);
  LStage.Texture.Texgen := TMaterialTexgen(ATexgen);
  LSurface := Default(TD3BackendSurface);
  Assert.WillRaise(
    procedure
    begin
      FTexturing.Prepare(LStage, LSurface, @LVertex);
    end, ED3BackendException);
  // nothing was called before the error
  Assert.AreEqual(0, FRecorder.Lines.Count);
end;

procedure TTestD3BackendStageTexturing.DovrebbeRichiedereLeDipendenze;
var
  LDevice: ID3GlDevice;
  LSettings: ID3BackendDrawSettings;
  LViewState: TD3BackendViewState;
begin
  // local references: an object made in the argument of a const interface parameter is never released
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  LSettings := TD3BackendDrawSettings.Create;
  LViewState := FViewState;
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(nil, LSettings, LViewState).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, nil, LViewState).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3StageTexturing.Create(LDevice, LSettings, nil).Free;
    end, EArgumentNilException);
end;

end.
