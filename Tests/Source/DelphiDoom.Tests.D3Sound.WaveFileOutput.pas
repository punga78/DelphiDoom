{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the mixing in a WAV file      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.WaveFileOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundWaveFileOutput = class
  public
    [Test]
    procedure DovrebbeAvereUnIntestazioneDi44Byte;
    [Test]
    procedure DovrebbeScrivereUnWavPcmA44100Hz;
    [Test]
    procedure DovrebbeIgnorareIBlocchiDopoLaFine;
    [Test]
    procedure DovrebbeRifiutareUnFlussoNullo;
  end;

implementation

uses
  DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.WaveFileHeader, DelphiDoom.D3Sound.WaveFileOutput,
  DelphiDoom.Audio.WaveHeader;

{ TTestD3SoundWaveFileOutput }

procedure TTestD3SoundWaveFileOutput.DovrebbeAvereUnIntestazioneDi44Byte;
begin
  Assert.AreEqual(44, Integer(SizeOf(TD3WaveFileHeader)));
end;

procedure TTestD3SoundWaveFileOutput.DovrebbeScrivereUnWavPcmA44100Hz;
var
  LStream: TBytesStream;
  LOutput: TD3WaveFileSoundOutput;
  LRef: ID3SoundOutput;
  LBlock: array[0..3] of SmallInt;
  LBytes: TBytes;
  LHeader: TWaveHeader;
begin
  LStream := TBytesStream.Create;
  try
    LOutput := TD3WaveFileSoundOutput.Create(LStream, False, 2);
    LRef := LOutput;
    LBlock[0] := 1;
    LBlock[1] := -2;
    LBlock[2] := 3;
    LBlock[3] := -4;
    LRef.Write(@LBlock[0], Length(LBlock));
    LRef.Write(@LBlock[0], 2);
    LOutput.Finish;
    Assert.AreEqual(Int64(12), LOutput.DataBytes);
    LRef := nil;
    LBytes := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
  Assert.AreEqual(44 + 12, Integer(Length(LBytes)));
  // read back with the reader of the WAV headers of Doom 3
  Assert.IsTrue(TWaveHeaderReader.TryRead(LBytes, LHeader));
  Assert.AreEqual(2, Integer(LHeader.Channels));
  Assert.AreEqual(44100, Integer(LHeader.SamplesPerSecond));
  Assert.AreEqual(16, Integer(LHeader.BitsPerSample));
  Assert.AreEqual(12, Integer(LHeader.DataSize));
  Assert.AreEqual(44, Integer(LHeader.DataOffset));
  Assert.AreEqual($FE, Integer(LBytes[46]));
  Assert.AreEqual(1, Integer(LBytes[52]));
end;

procedure TTestD3SoundWaveFileOutput.DovrebbeIgnorareIBlocchiDopoLaFine;
var
  LStream: TBytesStream;
  LOutput: TD3WaveFileSoundOutput;
  LRef: ID3SoundOutput;
  LBlock: array[0..1] of SmallInt;
begin
  LStream := TBytesStream.Create;
  LOutput := TD3WaveFileSoundOutput.Create(LStream, True, 2);
  LRef := LOutput;
  LBlock[0] := 5;
  LBlock[1] := 6;
  LRef.Write(@LBlock[0], 2);
  LOutput.Finish;
  LRef.Write(@LBlock[0], 2);
  Assert.AreEqual(Int64(4), LOutput.DataBytes);
  Assert.AreEqual(Int64(48), LStream.Size);
end;

procedure TTestD3SoundWaveFileOutput.DovrebbeRifiutareUnFlussoNullo;
begin
  Assert.WillRaise(
    procedure
    var
      LRef: ID3SoundOutput;
    begin
      LRef := TD3WaveFileSoundOutput.Create(nil, True);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundWaveFileOutput);

end.
