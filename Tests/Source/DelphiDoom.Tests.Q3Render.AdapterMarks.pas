{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - RE_MarkFragments      }
{  through the host adapter: the points and the fragments written in the       }
{  memory of the module, the call still counted by the inner renderer, and     }
{  the neutral answer without a world or without the renderer of R1           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.AdapterMarks;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Qvm.Intf, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientRecordingRenderer,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Tests.Q3Render.Support;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3AdapterMarks = class
  strict private
    FFiles: TMemoryFiles;
    FKeep: IQ3RenderFiles;
    FSystem: IQ3RenderSystem;
    FRecorder: TQ3RecordingRenderer;
    FRecorderIntf: IQ3HostRenderer;
    FMemory: TFlatMemory;
    FMemoryIntf: IQvmMemory;
    procedure WriteSquare;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereFrammentiEPuntiNellaMemoriaDelModulo;
    [Test]
    procedure SenzaMondoDovrebbeRispondereZero;
    [Test]
    procedure SenzaRendererDiR1DovrebbeRispondereZero;
    [Test]
    procedure DovrebbeDimenticareIlMondoAlCambioDiMappa;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Q3Host.Arguments,
  DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Tests.MapFile.BspSample;

const
  POINTS_ADDRESS = 1024;
  PROJECTION_ADDRESS = 1200;
  POINT_BUFFER_ADDRESS = 4096;
  FRAGMENT_BUFFER_ADDRESS = 12288;
  // the corners of a square of 16 units around (20, 20) on the floor of the room in the order of CG_ImpactMark
  // (clockwise seen from above), and the projection down
  SQUARE: array[0..3, 0..1] of Single = ((4, 4), (4, 36), (36, 36), (36, 4));

procedure TTestQ3AdapterMarks.Setup;
var
  LBuilder: TBspSampleBuilder;
begin
  FFiles := TMemoryFiles.Create;
  FKeep := FFiles;
  LBuilder := TBspSampleBuilder.Create;
  try
    FFiles.Add('maps/room.bsp', LBuilder.Build(0));
  finally
    LBuilder.Free;
  end;
  // no script: no shader of the room has flags, so the floor and the patch at (0, 0) both take the mark
  FSystem := TTestSupport.BuildSystem(FKeep, []);
  FRecorder := TQ3RecordingRenderer.Create;
  FRecorderIntf := FRecorder;
  FMemory := TFlatMemory.Create;
  FMemoryIntf := FMemory;
  WriteSquare;
end;

procedure TTestQ3AdapterMarks.TearDown;
begin
  FMemoryIntf := nil;
  FRecorderIntf := nil;
  FSystem := nil;
  FKeep := nil;
end;

procedure TTestQ3AdapterMarks.WriteSquare;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 3 do
  begin
    FMemory.WriteInt32(POINTS_ADDRESS + 12 * LIndex, TQ3SyscallArguments.FromSingle(SQUARE[LIndex, 0]));
    FMemory.WriteInt32(POINTS_ADDRESS + 12 * LIndex + 4, TQ3SyscallArguments.FromSingle(SQUARE[LIndex, 1]));
    FMemory.WriteInt32(POINTS_ADDRESS + 12 * LIndex + 8, 0);
  end;
  FMemory.WriteInt32(PROJECTION_ADDRESS, 0);
  FMemory.WriteInt32(PROJECTION_ADDRESS + 4, 0);
  FMemory.WriteInt32(PROJECTION_ADDRESS + 8, TQ3SyscallArguments.FromSingle(-20));
end;

function NoTime: Integer;
begin
  Result := 0;
end;

procedure TTestQ3AdapterMarks.DovrebbeScrivereFrammentiEPuntiNellaMemoriaDelModulo;
var
  LRenderer: IQ3HostRenderer;
  LAdapter: TQ3HostRendererAdapter;
  LStream: TMemoryStream;
  LCount, LIndex, LPoints, LFirst, LNumber: Integer;
  LZ: Single;
begin
  LStream := TMemoryStream.Create;
  try
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(FRecorderIntf, FSystem, TGlCallRecorder.Create(LStream),
      nil, NoTime);
    LAdapter := LRenderer as TQ3HostRendererAdapter;
    LRenderer.LoadWorld('maps/room.bsp');
    LCount := LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
      POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS);
    Assert.IsTrue(LCount >= 2, 'the two triangles of the floor at least: ' + IntToStr(LCount));
    Assert.AreEqual(1, FRecorder.CallCount('MarkFragments'), 'the recorder still counts the call');
    Assert.AreEqual(1, LAdapter.MarkCalls);
    Assert.AreEqual(LCount, LAdapter.MarkFragmentCount);
    // markFragment_t: firstPoint then numPoints, one after the other in the point buffer
    LPoints := 0;
    for LIndex := 0 to LCount - 1 do
    begin
      LFirst := FMemory.ReadInt32(FRAGMENT_BUFFER_ADDRESS + 8 * LIndex);
      LNumber := FMemory.ReadInt32(FRAGMENT_BUFFER_ADDRESS + 8 * LIndex + 4);
      Assert.AreEqual(LPoints, LFirst);
      Assert.IsTrue(LNumber >= 3);
      Inc(LPoints, LNumber);
    end;
    for LIndex := 0 to LPoints - 1 do
    begin
      LZ := TQ3SyscallArguments.ToSingle(FMemory.ReadInt32(POINT_BUFFER_ADDRESS + 12 * LIndex + 8));
      Assert.IsTrue(Abs(LZ) <= 32, 'a point of the mark near the floor or a patch');
    end;
  finally
    LRenderer := nil;
    LStream.Free;
  end;
end;

procedure TTestQ3AdapterMarks.SenzaMondoDovrebbeRispondereZero;
var
  LRenderer: IQ3HostRenderer;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(FRecorderIntf, FSystem, TGlCallRecorder.Create(LStream),
      nil, NoTime);
    Assert.AreEqual(0, LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
      POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS));
    Assert.AreEqual(1, FRecorder.CallCount('MarkFragments'));
    Assert.AreEqual(0, FMemory.ReadInt32(FRAGMENT_BUFFER_ADDRESS + 4), 'nothing written');
  finally
    LRenderer := nil;
    LStream.Free;
  end;
end;

procedure TTestQ3AdapterMarks.SenzaRendererDiR1DovrebbeRispondereZero;
var
  LRenderer: IQ3HostRenderer;
begin
  // R0: the flags of the shaders come from the table of the renderer, which R0 does not have
  LRenderer := TQ3RenderFactory.CreateHostRenderer(FRecorderIntf, FSystem);
  LRenderer.LoadWorld('maps/room.bsp');
  Assert.AreEqual(0, LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
    POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS));
  Assert.AreEqual(1, FRecorder.CallCount('MarkFragments'));
end;

procedure TTestQ3AdapterMarks.DovrebbeDimenticareIlMondoAlCambioDiMappa;
var
  LRenderer: IQ3HostRenderer;
  LStream: TMemoryStream;
  LFirst: Integer;
begin
  LStream := TMemoryStream.Create;
  try
    LRenderer := TQ3RenderFactory.CreateRenderingHostRenderer(FRecorderIntf, FSystem, TGlCallRecorder.Create(LStream),
      nil, NoTime);
    LRenderer.LoadWorld('maps/room.bsp');
    LFirst := LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
      POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS);
    // a map that is not there: no world, no marks
    LRenderer.LoadWorld('maps/none.bsp');
    Assert.AreEqual(0, LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
      POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS));
    // and the room again: the same answer
    LRenderer.LoadWorld('maps/room.bsp');
    Assert.AreEqual(LFirst, LRenderer.MarkFragments(FMemoryIntf, 4, POINTS_ADDRESS, PROJECTION_ADDRESS, 384,
      POINT_BUFFER_ADDRESS, 128, FRAGMENT_BUFFER_ADDRESS));
  finally
    LRenderer := nil;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3AdapterMarks);

end.
