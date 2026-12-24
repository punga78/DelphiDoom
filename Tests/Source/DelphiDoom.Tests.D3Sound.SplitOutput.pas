{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - one block to many devices     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.SplitOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundSplitOutput = class
  public
    [Test]
    procedure DovrebbeDareLoStessoBloccoAOgniDispositivo;
    [Test]
    procedure DovrebbeRifiutareAltoparlantiDiversi;
    [Test]
    procedure DovrebbeRifiutareUnDispositivoNulloONessuno;
  end;

implementation

uses
  DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.NullOutput,
  DelphiDoom.D3Sound.DigestOutput, DelphiDoom.D3Sound.SplitOutput;

{ TTestD3SoundSplitOutput }

procedure TTestD3SoundSplitOutput.DovrebbeDareLoStessoBloccoAOgniDispositivo;
var
  LCounter: TD3NullSoundOutput;
  LDigest: TD3DigestSoundOutput;
  LCounterRef: ID3SoundOutput;
  LDigestRef: ID3SoundOutput;
  LSplit: ID3SoundOutput;
  LBlock: array[0..5] of SmallInt;
begin
  LCounter := TD3NullSoundOutput.Create(6);
  LCounterRef := LCounter;
  LDigest := TD3DigestSoundOutput.Create(6);
  LDigestRef := LDigest;
  LSplit := TD3SplitSoundOutput.Create([LCounterRef, LDigestRef]);
  FillChar(LBlock, SizeOf(LBlock), 0);
  LBlock[3] := 1234;
  LSplit.Write(@LBlock[0], Length(LBlock));
  Assert.AreEqual(6, LSplit.GetNumberOfSpeakers);
  Assert.AreEqual(1, LCounter.Blocks);
  Assert.AreEqual(1234, LCounter.Peak);
  Assert.AreEqual(1, LDigest.Blocks);
  Assert.AreEqual(Int64(6), LDigest.Values);
end;

procedure TTestD3SoundSplitOutput.DovrebbeRifiutareAltoparlantiDiversi;
begin
  Assert.WillRaise(
    procedure
    var
      LOutput: ID3SoundOutput;
    begin
      LOutput := TD3SplitSoundOutput.Create([TD3NullSoundOutput.Create(2), TD3DigestSoundOutput.Create(6)]);
    end, ED3SoundException);
end;

procedure TTestD3SoundSplitOutput.DovrebbeRifiutareUnDispositivoNulloONessuno;
begin
  Assert.WillRaise(
    procedure
    var
      LOutput: ID3SoundOutput;
    begin
      LOutput := TD3SplitSoundOutput.Create([TD3NullSoundOutput.Create(2), nil]);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    var
      LOutput: ID3SoundOutput;
    begin
      LOutput := TD3SplitSoundOutput.Create([]);
    end, ED3SoundException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundSplitOutput);

end.
