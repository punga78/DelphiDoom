{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the commands and the passes       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.Backend;

{$I DelphiDoom.D3Backend.inc}

// What the parity scenarios do not show: the errors, the dependencies, and which passes of TD3DrawViewPlan go to
// which method of ID3BackendViewPasses.

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.Factory,
  DelphiDoom.D3Backend.Backend,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeViewPasses,
  DelphiDoom.Tests.D3Backend.FakeWindow;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendBackend = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FFactory: TD3BackendFactory;
    FImages: ID3BackendImages;
    FCache: TD3VertexCache;
    FCacheReference: IInterface;
    FPasses: TTestD3BackendViewPasses;
    FPassesReference: IInterface;
    FWindow: TTestD3BackendWindow;
    FWindowReference: IInterface;
    FBackend: TD3Backend;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonFareNullaConUnSoloNop;
    [Test]
    procedure DovrebbeNonCopiareSenzaImmagineERifiutareUnImmagineSenzaCopia;
    [Test]
    procedure DovrebbeFareIlBackendUnaVolta;
    [Test]
    procedure DovrebbeRichiedereLeDipendenze;
    [Test]
    procedure DovrebbeDareLePassateDellaLuceEDellaNebbia;
    [Test]
    procedure DovrebbeNonDisegnareUnaVistaSenzaSuperfici;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.DrawSettings,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

{ TTestD3BackendBackend }

procedure TTestD3BackendBackend.Setup;
var
  LDevice: ID3GlDevice;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  FFactory := TD3BackendFactory.Create(LDevice, TD3BackendSettings.Create, TD3BackendDrawSettings.Create,
    TTestD3BackendLog.Create, TD3GlConfig.Make(640, 480, 4, 16));
  FImages := FFactory.CreateImages(FFactory.CreateImage('_white', TD3TextureType.Texture2D, 5),
    FFactory.CreateImage('_alphaNotch', TD3TextureType.Texture2D, 6));
  FCache := TD3VertexCache.Create;
  FCacheReference := FCache;
  FPasses := TTestD3BackendViewPasses.Create(FRecorder.Lines);
  FPassesReference := FPasses;
  FWindow := TTestD3BackendWindow.Create(FRecorder.Lines);
  FWindowReference := FWindow;
  FBackend := FFactory.CreateBackend(FImages, FCache, FPasses, FWindow);
end;

procedure TTestD3BackendBackend.TearDown;
begin
  FFactory.Free;
  FImages := nil;
  FCacheReference := nil;
  FPassesReference := nil;
  FWindowReference := nil;
  FRecorderReference := nil;
end;

procedure TTestD3BackendBackend.DovrebbeNonFareNullaConUnSoloNop;
begin
  FBackend.ExecuteCommands([TD3BackendCommand.Make(TD3BackendCommandKind.Nop)]);
  Assert.AreEqual(0, FRecorder.Lines.Count);
  FBackend.ExecuteCommands([]);
  Assert.AreEqual(0, FRecorder.Lines.Count);
  // two are a list: the state is reset and the texture unbound
  FBackend.ExecuteCommands([TD3BackendCommand.Make(TD3BackendCommandKind.Nop),
    TD3BackendCommand.Make(TD3BackendCommandKind.Nop)]);
  Assert.AreEqual('glClearDepth(#3FF0000000000000)', FRecorder.Lines[0]);
  Assert.AreEqual('glBindTexture($0DE1,0)', FRecorder.Lines[FRecorder.Lines.Count - 1]);
end;

procedure TTestD3BackendBackend.DovrebbeNonCopiareSenzaImmagineERifiutareUnImmagineSenzaCopia;
var
  LCount: Integer;
begin
  // RB_CopyRender without an image copies nothing (the state is reset and the texture unbound as for a NOP)
  FBackend.ExecuteCommands([TD3BackendCommand.Make(TD3BackendCommandKind.CopyRender),
    TD3BackendCommand.Make(TD3BackendCommandKind.Nop)]);
  LCount := FRecorder.Lines.Count;
  FRecorder.Lines.Clear;
  FBackend.ExecuteCommands([TD3BackendCommand.Make(TD3BackendCommandKind.Nop),
    TD3BackendCommand.Make(TD3BackendCommandKind.Nop)]);
  Assert.AreEqual(LCount, FRecorder.Lines.Count);
  // an image that cannot receive a copy is an error, never a silent copy
  Assert.WillRaise(
    procedure
    begin
      FBackend.ExecuteCommands([TD3BackendCommand.MakeCopyRender(0, 0, 64, 64,
        FFactory.CreateImage('_scratch', TD3TextureType.Texture2D, 7))]);
    end, ED3BackendException);
end;

procedure TTestD3BackendBackend.DovrebbeFareIlBackendUnaVolta;
begin
  Assert.WillRaise(
    procedure
    begin
      FFactory.CreateBackend(FImages, FCache, FPasses, FWindow);
    end, ED3BackendException);
end;

procedure TTestD3BackendBackend.DovrebbeRichiedereLeDipendenze;
var
  LDevice: ID3GlDevice;
  LSettings: ID3BackendSettings;
  LDrawSettings: ID3BackendDrawSettings;
  LLog: ILog;
  LFactory: TD3BackendFactory;
begin
  // local references: an object made in the argument of a const interface parameter is never released
  LDevice := TD3RecordingGlDevice.Create(FRecorder);
  LSettings := TD3BackendSettings.Create;
  LDrawSettings := TD3BackendDrawSettings.Create;
  LLog := TTestD3BackendLog.Create;
  Assert.WillRaise(
    procedure
    begin
      TD3BackendFactory.Create(LDevice, LSettings, nil, LLog, TD3GlConfig.Make(640, 480, 4, 16)).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3BackendFactory.Create(nil, LSettings, LDrawSettings, LLog, TD3GlConfig.Make(640, 480, 4, 16)).Free;
    end, EArgumentNilException);
  LFactory := TD3BackendFactory.Create(LDevice, LSettings, LDrawSettings, LLog, TD3GlConfig.Make(640, 480, 4, 16));
  try
    Assert.WillRaise(
      procedure
      begin
        LFactory.CreateBackend(FImages, FCache, nil, FWindow);
      end, EArgumentNilException);
    // the failed attempt leaves nothing behind: the backend can still be made
    Assert.IsNotNull(LFactory.CreateBackend(FImages, FCache, FPasses, FWindow));
    Assert.WillRaise(
      procedure
      begin
        LFactory.CreateImages(nil, nil);
      end, EArgumentNilException);
  finally
    LFactory.Free;
  end;
end;

procedure TTestD3BackendBackend.DovrebbeDareLePassateDellaLuceEDellaNebbia;
var
  LView: TD3BackendView;
  LSurface: TD3BackendSurface;

  function Pass(const AKind: TD3DrawPassKind; const ALight: Integer): TD3DrawPass;
  begin
    Result := Default(TD3DrawPass);
    Result.Kind := AKind;
    Result.LightIndex := ALight;
    Result.SubviewIndex := -1;
  end;

begin
  LView := Default(TD3BackendView);
  // a 2D view: no depth fill, the other passes are called all the same
  LSurface := Default(TD3BackendSurface);
  LSurface.Material := TTestD3BackendMaterial.Create('gui', True, TMaterialCoverage.Translucent, -2, 0, 0);
  LView.DrawSurfs := [LSurface];
  LView.Passes := [Pass(TD3DrawPassKind.SubviewView, -1), Pass(TD3DrawPassKind.BeginLight, 0),
    Pass(TD3DrawPassKind.Interactions, 0), Pass(TD3DrawPassKind.LightScale, -1),
    Pass(TD3DrawPassKind.ShaderPasses, -1), Pass(TD3DrawPassKind.FogLight, 1), Pass(TD3DrawPassKind.BlendLight, 2),
    Pass(TD3DrawPassKind.StencilShadows, 0)];
  FBackend.ExecuteCommands([TD3BackendCommand.MakeDrawView(LView)]);
  Assert.AreEqual(4, FPasses.Calls, 'interazioni, scala, shader, nebbia');
  Assert.AreEqual(3, Integer(Length(FPasses.LightPasses)));
  Assert.IsTrue(FPasses.LightPasses[0].Kind = TD3DrawPassKind.BeginLight);
  Assert.IsTrue(FPasses.LightPasses[1].Kind = TD3DrawPassKind.Interactions);
  Assert.IsTrue(FPasses.LightPasses[2].Kind = TD3DrawPassKind.StencilShadows);
  Assert.AreEqual(2, Integer(Length(FPasses.FogPasses)));
  Assert.IsTrue(FPasses.FogPasses[0].Kind = TD3DrawPassKind.FogLight);
  Assert.IsTrue(FPasses.FogPasses[1].Kind = TD3DrawPassKind.BlendLight);
end;

procedure TTestD3BackendBackend.DovrebbeNonDisegnareUnaVistaSenzaSuperfici;
var
  LView: TD3BackendView;
begin
  LView := Default(TD3BackendView);
  LView.HasViewEntities := True;
  FBackend.ExecuteCommands([TD3BackendCommand.MakeDrawView(LView)]);
  Assert.AreEqual(0, FPasses.Calls);
end;

end.
