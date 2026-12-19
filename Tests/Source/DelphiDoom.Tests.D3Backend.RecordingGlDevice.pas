{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the device that writes the calls  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.RecordingGlDevice;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendRecordingGlDevice = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FDevice: ID3GlDevice;
    function TakeLines: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnRegistratoreNil;
    [Test]
    procedure DovrebbeScrivereIBooleaniComeInteri;
    [Test]
    procedure DovrebbeScrivereIFloatEIDoubleConIBit;
    [Test]
    procedure DovrebbeScrivereGliEnumInEsadecimale;
    [Test]
    procedure DovrebbeScrivereGliInteriConIlSegno;
    [Test]
    procedure DovrebbeScrivereUnaChiamataSenzaArgomenti;
    [Test]
    procedure DovrebbeNonScrivereFuoriDaUnFotogramma;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.D3Backend.RecordingGlDevice;

{ TTestD3BackendRecordingGlDevice }

procedure TTestD3BackendRecordingGlDevice.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FDevice := TD3RecordingGlDevice.Create(FRecorder);
end;

procedure TTestD3BackendRecordingGlDevice.TearDown;
begin
  FDevice := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendRecordingGlDevice.TakeLines: string;
begin
  Result := string.Join('|', FRecorder.Lines.ToStringArray);
  FRecorder.Lines.Clear;
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeRifiutareUnRegistratoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3RecordingGlDevice.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeScrivereIBooleaniComeInteri;
begin
  FDevice.ColorMask(True, False, True, False);
  FDevice.DepthMask(False);
  Assert.AreEqual('glColorMask(1,0,1,0)|glDepthMask(0)', TakeLines);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeScrivereIFloatEIDoubleConIBit;
begin
  FDevice.ClearDepth(1.0);
  FDevice.AlphaFunc($0206, 0.5);
  FDevice.TexGenf($2000, $2500, $2401);
  Assert.AreEqual('glClearDepth(#3FF0000000000000)|glAlphaFunc($0206,#3F000000)|glTexGenf($2000,$2500,#46100400)',
    TakeLines);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeScrivereGliEnumInEsadecimale;
begin
  FDevice.ActiveTexture($84C3);
  FDevice.Enable($8513);
  FDevice.BlendFunc(0, 1);
  Assert.AreEqual('glActiveTextureARB($84C3)|glEnable($8513)|glBlendFunc($0000,$0001)', TakeLines);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeScrivereGliInteriConIlSegno;
begin
  FDevice.Scissor(-1, 0, 640, 480);
  FDevice.TexEnvi($2300, $2200, $8570);
  Assert.AreEqual('glScissor(-1,0,640,480)|glTexEnvi($2300,$2200,34160)', TakeLines);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeScrivereUnaChiamataSenzaArgomenti;
begin
  FDevice.LoadIdentity;
  Assert.AreEqual('glLoadIdentity()', TakeLines);
end;

procedure TTestD3BackendRecordingGlDevice.DovrebbeNonScrivereFuoriDaUnFotogramma;
var
  LStream: TMemoryStream;
  LRecorder: IGlCallRecorder;
  LDevice: ID3GlDevice;
begin
  LStream := TMemoryStream.Create;
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    LDevice := TD3RecordingGlDevice.Create(LRecorder);
    LDevice.Enable($0B71);
    LRecorder.BeginFrame;
    LDevice.Disable($0B71);
    LRecorder.EndFrame('t');
    Assert.AreEqual(1, LRecorder.FrameCount);
    Assert.IsTrue(TEncoding.ASCII.GetString(BytesOf(LStream.Memory, LStream.Size)).StartsWith('glDisable($0B71)' + #10 +
      'FRAME t calls=1 '));
    LDevice := nil;
    LRecorder := nil;
  finally
    LStream.Free;
  end;
end;

end.
