{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the DMA of the sound on a      }
{  fake output (no audio)                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.SoundDevice;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.Quake3.Sound.Intf,
  DelphiDoom.Quake3.Sound.Device, DelphiDoom.Tests.Quake3.PcmOutputFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3PcmSoundDevice = class
  strict private
    FOutput: TQ3FakePcmOutput;
    FOutputKeeper: IGameHostPcmOutput;
    FDevice: IQ3OutputSoundDevice;
    procedure Write(ASample: Integer; AValue: SmallInt);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlFormatoDovrebbeEssereQuelloDiWinSnd;
    [Test]
    procedure DovrebbeAprireLUscitaAlDoppioDellaFrequenza;
    [Test]
    procedure OgniFrameDelBufferDovrebbeSuonareDueVolte;
    [Test]
    procedure CioCheELettoDovrebbeTornareSilenzio;
    [Test]
    procedure LaPosizioneDovrebbeEssereInCampioniMonoERipartireInFondo;
    [Test]
    procedure LaDistruzioneDovrebbeChiudereLUscita;
  end;

implementation

uses
  DelphiDoom.Audio.Q3.Types;

procedure TTestQ3PcmSoundDevice.Setup;
begin
  FOutput := TQ3FakePcmOutput.Create;
  FOutputKeeper := FOutput;
  FDevice := TQ3PcmSoundDevice.Create(FOutput);
  Assert.IsTrue(FDevice.Open);
end;

procedure TTestQ3PcmSoundDevice.TearDown;
begin
  FDevice := nil;
  FOutputKeeper := nil;
end;

procedure TTestQ3PcmSoundDevice.Write(ASample: Integer; AValue: SmallInt);
begin
  PSmallInt(FDevice.GetBuffer + ASample * SizeOf(SmallInt))^ := AValue;
end;

procedure TTestQ3PcmSoundDevice.IlFormatoDovrebbeEssereQuelloDiWinSnd;
var
  LDma: TQ3DmaInfo;
begin
  LDma := FDevice.GetDma;
  Assert.AreEqual<Integer>(2, LDma.Channels);
  Assert.AreEqual<Integer>(32768, LDma.Samples);
  Assert.AreEqual<Integer>(16, LDma.SampleBits);
  Assert.AreEqual<Integer>(22050, LDma.Speed);
  Assert.AreEqual<Integer>(1, LDma.SubmissionChunk);
end;

procedure TTestQ3PcmSoundDevice.DovrebbeAprireLUscitaAlDoppioDellaFrequenza;
begin
  Assert.AreEqual<Integer>(1, FOutput.Opens);
  Assert.AreEqual<Integer>(44100, FOutput.Rate);
end;

procedure TTestQ3PcmSoundDevice.OgniFrameDelBufferDovrebbeSuonareDueVolte;
var
  LSamples: TArray<SmallInt>;
begin
  Write(0, 100);
  Write(1, -200);
  Write(2, 300);
  Write(3, -400);
  LSamples := FOutput.Pull(4);
  Assert.AreEqual('100,-200,100,-200,300,-400,300,-400', Format('%d,%d,%d,%d,%d,%d,%d,%d',
    [LSamples[0], LSamples[1], LSamples[2], LSamples[3], LSamples[4], LSamples[5], LSamples[6], LSamples[7]]));
end;

procedure TTestQ3PcmSoundDevice.CioCheELettoDovrebbeTornareSilenzio;
var
  LSamples: TArray<SmallInt>;
begin
  Write(0, 100);
  // one output frame: the frame of the ring is not over yet
  FOutput.Pull(1);
  Assert.AreEqual<Integer>(100, PSmallInt(FDevice.GetBuffer)^);
  LSamples := FOutput.Pull(1);
  Assert.AreEqual<Integer>(100, LSamples[0]);
  Assert.AreEqual<Integer>(0, PSmallInt(FDevice.GetBuffer)^);
end;

procedure TTestQ3PcmSoundDevice.LaPosizioneDovrebbeEssereInCampioniMonoERipartireInFondo;
begin
  Assert.AreEqual<Integer>(0, FDevice.GetPosition);
  FOutput.Pull(1024);
  // 512 frames of the ring, two mono samples each
  Assert.AreEqual<Integer>(1024, FDevice.GetPosition);
  FOutput.Pull(32768 - 1024);
  Assert.AreEqual<Integer>(0, FDevice.GetPosition, 'in fondo ricomincia');
  FOutput.Pull(4);
  Assert.AreEqual<Integer>(4, FDevice.GetPosition);
end;

procedure TTestQ3PcmSoundDevice.LaDistruzioneDovrebbeChiudereLUscita;
begin
  Assert.IsTrue(FOutput.IsOpen);
  FDevice := nil;
  Assert.IsFalse(FOutput.IsOpen);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PcmSoundDevice);

end.
