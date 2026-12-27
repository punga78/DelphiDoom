{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the backend of the map in game    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.MapBackend;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Window.Intf, DelphiDoom.Doom3.Engine, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  /// <summary>
  ///   TD3MapBackend on the engine and the game in memory of TTestDoom3SyntheticGame, the recording device and a
  ///   window that counts: when a backend is needed and what Prepare refuses
  /// </summary>
  [TestFixture]
  [Category('doom3')]
  TTestDoom3MapBackend = class(TObject)
  strict private
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    FDevice: ID3GlDevice;
    FWindow: ID3BackendWindow;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The engine, the device, the log and the window are required</summary>
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    /// <summary>Without a map in game no backend is needed and Prepare is refused</summary>
    [Test]
    procedure DovrebbeRifiutarePrepareSenzaUnaMappaInGioco;
    /// <summary>A map in game needs a backend once; the next map loaded needs a new one</summary>
    [Test]
    procedure DovrebbeChiedereUnBackendPerOgniMappaCaricata;
  end;

implementation

uses
  DelphiDoom.D3Backend.Types, DelphiDoom.D3Backend.Renderer.Types, DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Doom3.NullWindow, DelphiDoom.Doom3.BackendLog, DelphiDoom.Doom3.MapBackend,
  DelphiDoom.Tests.D3Backend.FakeRecorder, DelphiDoom.Tests.Doom3.SyntheticGame;

{ TTestDoom3MapBackend }

procedure TTestDoom3MapBackend.Setup;
begin
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
  TTestDoom3SyntheticGame.AddGame(FDisk);
  FOutput := TStringBuilder.Create;
  FEngine := TD3Engine.Create(TTestDoom3SyntheticGame.Environment(FDisk, FOutput));
  FDevice := TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create);
  FWindow := TD3NullWindow.Create;
end;

procedure TTestDoom3MapBackend.TearDown;
begin
  FWindow := nil;
  FDevice := nil;
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  FDiskRef := nil;
end;

procedure TTestDoom3MapBackend.DovrebbeRifiutareLeDipendenzeNil;
var
  LConfig: TD3BackendRendererConfig;
begin
  LConfig := TD3BackendRendererConfig.Make(640, 480);
  Assert.WillRaise(
    procedure
    begin
      TD3MapBackend.Create(nil, FDevice, LConfig, TD3BackendLog.Create, FWindow).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MapBackend.Create(FEngine, nil, LConfig, TD3BackendLog.Create, FWindow).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MapBackend.Create(FEngine, FDevice, LConfig, nil, FWindow).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3MapBackend.Create(FEngine, FDevice, LConfig, TD3BackendLog.Create, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestDoom3MapBackend.DovrebbeRifiutarePrepareSenzaUnaMappaInGioco;
var
  LBackend: TD3MapBackend;
begin
  FEngine.Init([]);
  FEngine.RunFrame;
  LBackend := TD3MapBackend.Create(FEngine, FDevice, TD3BackendRendererConfig.Make(640, 480), TD3BackendLog.Create,
    FWindow);
  try
    Assert.IsFalse(LBackend.NeedsPreparation);
    Assert.WillRaise(
      procedure
      begin
        LBackend.Prepare;
      end, ED3BackendException);
    Assert.IsNull(LBackend.Backend);
    Assert.AreEqual(0, LBackend.Preparations);
  finally
    LBackend.Free;
  end;
end;

procedure TTestDoom3MapBackend.DovrebbeChiedereUnBackendPerOgniMappaCaricata;
var
  LBackend: TD3MapBackend;
  LFrame: Integer;
begin
  FEngine.Init(['+map', 'a', '+wait', '5', '+script', AnsiString(TTestDoom3SyntheticGame.END_LEVEL_SCRIPT)]);
  FEngine.RunFrame;
  LBackend := TD3MapBackend.Create(FEngine, FDevice, TD3BackendRendererConfig.Make(640, 480), TD3BackendLog.Create,
    FWindow);
  try
    Assert.IsTrue(LBackend.NeedsPreparation, 'the first map');
    LBackend.Prepare;
    Assert.IsNotNull(LBackend.Backend);
    Assert.IsFalse(LBackend.NeedsPreparation, 'made on the map in game');
    for LFrame := 1 to 10 do
      FEngine.RunFrame;
    Assert.AreEqual('maps/b', string(FEngine.Session.MapName));
    Assert.IsTrue(LBackend.NeedsPreparation, 'the next level');
    LBackend.Prepare;
    Assert.IsFalse(LBackend.NeedsPreparation);
    Assert.AreEqual(2, LBackend.Preparations);
  finally
    LBackend.Free;
  end;
end;

end.
