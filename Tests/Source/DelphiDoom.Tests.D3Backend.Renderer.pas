{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the renderer of the frames        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.Renderer;

{$I DelphiDoom.D3Backend.inc}

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.Renderer,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeWindow,
  DelphiDoom.Tests.D3Backend.FakeImageFileLoader,
  DelphiDoom.Tests.D3Backend.FakeProgramSource,
  DelphiDoom.Tests.D3Backend.FakeDeclFinder,
  DelphiDoom.Tests.D3Backend.FakeRenderDefs;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendRenderer = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLines: TStringList;
    FLog: ILog;
    FDevice: ID3GlDevice;
    function CreateRenderer(const AWindow: ID3BackendWindow = nil): TD3BackendRenderer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeCaricareIProgrammiEAvereLeImmaginiDiInit;
    [Test]
    procedure DovrebbeEseguireUnFotogrammaSenzaScene;
    [Test]
    procedure DovrebbeMascherareAncheLeEccezioniSseSoloDentroIlFotogramma;
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  DelphiDoom.Tests.D3Backend.MaskWindow,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.RoqCinematic,
  DelphiDoom.Tests.D3Backend.LineLog;

function NoCinematic(const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic;
begin
  Result := TD3RoqCinematic.Create(nil);
end;

{ TTestD3BackendRenderer }

procedure TTestD3BackendRenderer.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLines := TStringList.Create;
  FLog := TTestD3BackendLineLog.Create(FLines);
  FDevice := TD3RecordingGlDevice.Create(FRecorder);
end;

procedure TTestD3BackendRenderer.TearDown;
begin
  FDevice := nil;
  FLog := nil;
  FLines.Free;
  FRecorderReference := nil;
end;

function TTestD3BackendRenderer.CreateRenderer(const AWindow: ID3BackendWindow): TD3BackendRenderer;
var
  LPrograms: TTestD3FakeProgramSource;
  LWindow: ID3BackendWindow;
begin
  LWindow := AWindow;
  if not Assigned(LWindow) then
    LWindow := TTestD3BackendWindow.Create(FRecorder.Lines);
  LPrograms := TTestD3FakeProgramSource.Create;
  LPrograms.Add('glprogs/interaction.vfp', '!!ARBvp1.0 END !!ARBfp1.0 END');
  Result := TD3BackendRenderer.Create(FDevice, TD3BackendRendererConfig.Make(640, 480), FLog,
    TTestD3BackendImageFileLoader.Create, LPrograms, NoCinematic, TTestD3BackendDeclFinder.Create,
    TTestD3BackendRenderDefs.Create, LWindow);
end;

procedure TTestD3BackendRenderer.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3BackendRenderer.Create(nil, TD3BackendRendererConfig.Make(640, 480), FLog,
        TTestD3BackendImageFileLoader.Create, TTestD3FakeProgramSource.Create, NoCinematic,
        TTestD3BackendDeclFinder.Create, TTestD3BackendRenderDefs.Create, TTestD3BackendWindow.Create(FLines));
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3BackendRenderer.Create(FDevice, TD3BackendRendererConfig.Make(640, 480), FLog, nil,
        TTestD3FakeProgramSource.Create, NoCinematic, TTestD3BackendDeclFinder.Create,
        TTestD3BackendRenderDefs.Create, TTestD3BackendWindow.Create(FLines));
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3BackendRenderer.Create(FDevice, TD3BackendRendererConfig.Make(640, 480), FLog,
        TTestD3BackendImageFileLoader.Create, TTestD3FakeProgramSource.Create, NoCinematic,
        TTestD3BackendDeclFinder.Create, TTestD3BackendRenderDefs.Create, nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendRenderer.DovrebbeCaricareIProgrammiEAvereLeImmaginiDiInit;
var
  LRenderer: TD3BackendRenderer;
begin
  LRenderer := CreateRenderer;
  try
    Assert.IsTrue(LRenderer.Programs.AllowArb2Path, 'R_ARB2_Init');
    Assert.IsTrue(LRenderer.Programs.Count > 0, 'progs[]');
    Assert.IsTrue(FRecorder.Lines.IndexOf('glBindProgramARB($8620,1)') >= 0, 'interaction.vfp loaded: ' +
      FRecorder.Lines.Text);
    Assert.AreEqual(22, LRenderer.Images.ImageCount, 'idImageManager::Init');
    Assert.AreEqual(0, LRenderer.Images.FileImageCount);
  finally
    LRenderer.Free;
  end;
end;

procedure TTestD3BackendRenderer.DovrebbeEseguireUnFotogrammaSenzaScene;
var
  LRenderer: TD3BackendRenderer;
  LStats: TD3BackendFrameStats;
begin
  LRenderer := CreateRenderer;
  try
    FRecorder.Lines.Clear;
    LStats := LRenderer.RenderFrame(nil, 7);
    Assert.AreEqual(0, LStats.Scenes);
    // RC_SET_BUFFER and RC_SWAP_BUFFERS
    Assert.AreEqual(2, LStats.Commands);
    Assert.AreEqual(0, LStats.Views);
    Assert.AreEqual(0, LStats.Failures);
    Assert.IsTrue(FRecorder.Lines.IndexOf('glDrawBuffer($0405)') >= 0, FRecorder.Lines.Text);
  finally
    LRenderer.Free;
  end;
end;

procedure TTestD3BackendRenderer.DovrebbeMascherareAncheLeEccezioniSseSoloDentroIlFotogramma;
var
  LRenderer: TD3BackendRenderer;
  LWindow: TTestD3BackendMaskWindow;
  LWindowReference: ID3BackendWindow;
  LMask: TArithmeticExceptionMask;
  LSseMask: TSSEExceptionMask;
  LUnmasked: TSSEExceptionMask;
  LProgram: TArithmeticExceptionMask;
begin
  LWindow := TTestD3BackendMaskWindow.Create;
  LWindowReference := LWindow;
  LRenderer := CreateRenderer(LWindowReference);
  try
    LSseMask := GetSSEExceptionMask;
    LMask := GetExceptionMask;
    try
      // the masks of a program of the run time library: a division by zero traps
      SetExceptionMask([TArithmeticException.exDenormalized, TArithmeticException.exUnderflow,
        TArithmeticException.exPrecision]);
      LProgram := GetExceptionMask;
      Byte(LUnmasked) := Byte(LProgram);
      SetSSEExceptionMask(LUnmasked);
      LRenderer.RenderFrame(nil, 1);
      // the six mask bits
      Assert.AreEqual($3F, Integer(LWindow.SseBits), 'SSE inside the frame');
      Assert.IsTrue(LWindow.Mask = exAllArithmeticExceptions, 'FPU inside the frame');
      LUnmasked := GetSSEExceptionMask;
      Assert.AreEqual(Integer(Byte(LProgram)), Integer(Byte(LUnmasked)), 'SSE put back');
      Assert.IsFalse(TArithmeticException.exZeroDivide in GetExceptionMask, 'FPU put back');
    finally
      SetExceptionMask(LMask);
      SetSSEExceptionMask(LSseMask);
    end;
  finally
    LRenderer.Free;
  end;
end;

end.
