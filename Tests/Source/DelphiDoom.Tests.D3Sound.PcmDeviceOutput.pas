{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the mixing on a PCM output    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.PcmDeviceOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.GameHost.Audio.Intf, DelphiDoom.D3Sound.PcmDeviceOutput,
  DelphiDoom.Tests.D3Sound.FakePcmOutput;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundPcmDeviceOutput = class
  strict private
    FFake: TFakePcmOutput;
    FFakeRef: IGameHostPcmOutput;
    FOutput: TD3PcmDeviceSoundOutput;
    FOutputRef: IInterface;
    procedure MakeOutput(const AAccept: Boolean);
    class function Block(const AFirst: SmallInt): TArray<SmallInt>; static;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAprireA44100HzInStereo;
    [Test]
    procedure DovrebbeScartareIBlocchiSenzaSchedaAudio;
    [Test]
    procedure DovrebbeSuonareIBlocchiInOrdineAttraversoLaFineDellaCoda;
    [Test]
    procedure DovrebbeDareSilenzioEContareIBuchiQuandoLaCodaEVuota;
    [Test]
    procedure DovrebbeScartareUnBloccoSeLaCodaEPienaSenzaAttesa;
    [Test]
    procedure DovrebbeChiudereLUscitaUnaVolta;
    [Test]
    procedure DovrebbeRifiutareUnUscitaNulla;
    [Test]
    procedure DovrebbeChiedereUnBloccoFinoAUnBloccoMenoDellaCoda;
  end;

implementation

const
  // a block of the mixing: 4096 frames of two speakers
  BLOCK_VALUES = 8192;

{ TTestD3SoundPcmDeviceOutput }

class function TTestD3SoundPcmDeviceOutput.Block(const AFirst: SmallInt): TArray<SmallInt>;
var
  LIndex: Integer;
begin
  SetLength(Result, BLOCK_VALUES);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := SmallInt(AFirst + LIndex mod 7);
end;

procedure TTestD3SoundPcmDeviceOutput.MakeOutput(const AAccept: Boolean);
begin
  FFake := TFakePcmOutput.Create(AAccept);
  FFakeRef := FFake;
  // two blocks of queue, no waiting: a full queue drops the block at once
  FOutput := TD3PcmDeviceSoundOutput.Create(FFakeRef, 2, 0);
  FOutputRef := FOutput as IInterface;
end;

procedure TTestD3SoundPcmDeviceOutput.TearDown;
begin
  // a closed output does not play the queue out: the output closes at once
  if Assigned(FFake) then
    FFake.Close;
  FOutputRef := nil;
  FOutput := nil;
  FFakeRef := nil;
  FFake := nil;
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeAprireA44100HzInStereo;
begin
  MakeOutput(True);
  Assert.IsTrue(FOutput.Open);
  Assert.AreEqual(44100, FFake.Rate);
  Assert.AreEqual(2, FOutput.GetNumberOfSpeakers);
  Assert.IsTrue(FOutput.IsOpen);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeScartareIBlocchiSenzaSchedaAudio;
var
  LBlock: TArray<SmallInt>;
begin
  MakeOutput(False);
  Assert.IsFalse(FOutput.Open);
  LBlock := Block(1);
  FOutput.Write(@LBlock[0], Length(LBlock));
  Assert.AreEqual(1, FOutput.DroppedBlocks);
  Assert.AreEqual(0, FOutput.QueuedBlocks);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeSuonareIBlocchiInOrdineAttraversoLaFineDellaCoda;
var
  LFirst: TArray<SmallInt>;
  LSecond: TArray<SmallInt>;
  LThird: TArray<SmallInt>;
  LPlayed: TArray<SmallInt>;
  LIndex: Integer;
begin
  MakeOutput(True);
  FOutput.Open;
  LFirst := Block(100);
  LSecond := Block(200);
  LThird := Block(300);
  FOutput.Write(@LFirst[0], BLOCK_VALUES);
  FOutput.Write(@LSecond[0], BLOCK_VALUES);
  // the output plays one block and a half: the third block goes round the end of the queue
  LPlayed := FFake.Pull(BLOCK_VALUES + BLOCK_VALUES div 2);
  FOutput.Write(@LThird[0], BLOCK_VALUES);
  Assert.AreEqual(3, FOutput.QueuedBlocks);
  Assert.AreEqual(0, FOutput.DroppedBlocks);
  for LIndex := 0 to BLOCK_VALUES - 1 do
    Assert.AreEqual(Integer(LFirst[LIndex]), Integer(LPlayed[LIndex]));
  Assert.AreEqual(Integer(LSecond[0]), Integer(LPlayed[BLOCK_VALUES]));
  LPlayed := FFake.Pull(BLOCK_VALUES + BLOCK_VALUES div 2);
  Assert.AreEqual(Integer(LSecond[BLOCK_VALUES div 2]), Integer(LPlayed[0]));
  for LIndex := 0 to BLOCK_VALUES - 1 do
    Assert.AreEqual(Integer(LThird[LIndex]), Integer(LPlayed[BLOCK_VALUES div 2 + LIndex]));
  Assert.AreEqual(0, FOutput.Underruns);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeDareSilenzioEContareIBuchiQuandoLaCodaEVuota;
var
  LBlock: TArray<SmallInt>;
  LPlayed: TArray<SmallInt>;
begin
  MakeOutput(True);
  FOutput.Open;
  // before the first block the silence is not a hole: the game is still loading
  LPlayed := FFake.Pull(16);
  Assert.AreEqual(0, Integer(LPlayed[15]));
  Assert.AreEqual(0, FOutput.Underruns);
  LBlock := Block(9);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  LPlayed := FFake.Pull(BLOCK_VALUES + 4);
  Assert.AreEqual(Integer(LBlock[BLOCK_VALUES - 1]), Integer(LPlayed[BLOCK_VALUES - 1]));
  Assert.AreEqual(0, Integer(LPlayed[BLOCK_VALUES]));
  Assert.AreEqual(0, Integer(LPlayed[BLOCK_VALUES + 3]));
  // the silence after the last block is not a hole: nothing came after it
  Assert.AreEqual(0, FOutput.Underruns);
  // a block after the silence: one hole, however long it was
  FFake.Pull(16);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  Assert.AreEqual(1, FOutput.Underruns);
  FFake.Pull(BLOCK_VALUES);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  Assert.AreEqual(1, FOutput.Underruns);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeScartareUnBloccoSeLaCodaEPienaSenzaAttesa;
var
  LBlock: TArray<SmallInt>;
begin
  MakeOutput(True);
  FOutput.Open;
  LBlock := Block(5);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  Assert.AreEqual(2, FOutput.QueuedBlocks);
  Assert.AreEqual(1, FOutput.DroppedBlocks);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeChiudereLUscitaUnaVolta;
begin
  MakeOutput(True);
  FOutput.Open;
  // an empty queue: Close does not wait
  FOutput.Close;
  FOutput.Close;
  Assert.IsFalse(FOutput.IsOpen);
  Assert.AreEqual(1, FFake.Closes);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeRifiutareUnUscitaNulla;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3PcmDeviceSoundOutput.Create(nil).Free;
    end, EArgumentNilException);
end;

procedure TTestD3SoundPcmDeviceOutput.DovrebbeChiedereUnBloccoFinoAUnBloccoMenoDellaCoda;
var
  LBlock: TArray<SmallInt>;
  LFake: TFakePcmOutput;
  LFakeRef: IGameHostPcmOutput;
  LOutput: TD3PcmDeviceSoundOutput;
  LOutputRef: IInterface;
begin
  MakeOutput(True);
  // closed: no block is wanted
  Assert.IsFalse(FOutput.NeedsBlock);
  FOutput.Open;
  LBlock := Block(3);
  // two blocks of queue: the lead is one block
  Assert.IsTrue(FOutput.NeedsBlock);
  FOutput.Write(@LBlock[0], BLOCK_VALUES);
  Assert.IsFalse(FOutput.NeedsBlock);
  Assert.AreEqual(BLOCK_VALUES, FOutput.PendingValues);
  FFake.Pull(2);
  Assert.IsTrue(FOutput.NeedsBlock);
  Assert.AreEqual(BLOCK_VALUES - 2, FOutput.PendingValues);
  // four blocks of queue: three blocks ahead, the fourth never waits
  LFake := TFakePcmOutput.Create(True);
  LFakeRef := LFake;
  LOutput := TD3PcmDeviceSoundOutput.Create(LFakeRef, 4, 0);
  LOutputRef := LOutput as IInterface;
  try
    LOutput.Open;
    LOutput.Write(@LBlock[0], BLOCK_VALUES);
    LOutput.Write(@LBlock[0], BLOCK_VALUES);
    Assert.IsTrue(LOutput.NeedsBlock);
    LOutput.Write(@LBlock[0], BLOCK_VALUES);
    Assert.IsFalse(LOutput.NeedsBlock);
    LOutput.Write(@LBlock[0], BLOCK_VALUES);
    Assert.AreEqual(0, LOutput.DroppedBlocks);
    Assert.AreEqual(4, LOutput.QueuedBlocks);
  finally
    // a closed output does not play the queue out
    LFake.Close;
    LOutputRef := nil;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundPcmDeviceOutput);

end.
