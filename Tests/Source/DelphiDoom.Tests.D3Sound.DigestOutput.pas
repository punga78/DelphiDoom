{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the digest of the mixing      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.DigestOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundDigestOutput = class
  public
    [Test]
    procedure DovrebbeDareLaBaseDiFnvSenzaBlocchi;
    [Test]
    procedure DovrebbeDareLFnv1aDeiByteDeiCampioni;
    [Test]
    procedure DovrebbeDareLImprontaDiOgniBlocco;
  end;

implementation

uses
  DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.DigestOutput, DelphiDoom.Tests.Shared.Fnv;

{ TTestD3SoundDigestOutput }

procedure TTestD3SoundDigestOutput.DovrebbeDareLaBaseDiFnvSenzaBlocchi;
var
  LDigest: TD3DigestSoundOutput;
  LRef: ID3SoundOutput;
begin
  LDigest := TD3DigestSoundOutput.Create;
  LRef := LDigest;
  Assert.AreEqual('cbf29ce484222325', LDigest.DigestText);
  Assert.AreEqual(0, LDigest.Blocks);
  Assert.AreEqual(2, LRef.GetNumberOfSpeakers);
end;

procedure TTestD3SoundDigestOutput.DovrebbeDareLFnv1aDeiByteDeiCampioni;
var
  LDigest: TD3DigestSoundOutput;
  LRef: ID3SoundOutput;
  LFirst: array[0..3] of SmallInt;
  LSecond: array[0..1] of SmallInt;
  LAll: TBytes;
begin
  LDigest := TD3DigestSoundOutput.Create;
  LRef := LDigest;
  LFirst[0] := 1;
  LFirst[1] := -1;
  LFirst[2] := 32767;
  LFirst[3] := -32768;
  LSecond[0] := 256;
  LSecond[1] := 0;
  LRef.Write(@LFirst[0], Length(LFirst));
  LRef.Write(@LSecond[0], Length(LSecond));
  // the bytes as the file of a recording has them: low byte first, block after block
  LAll := TBytes.Create($01, $00, $FF, $FF, $FF, $7F, $00, $80, $00, $01, $00, $00);
  Assert.IsTrue(TTestFnv.Hash64(LAll) = LDigest.Digest);
  Assert.AreEqual(Int64(6), LDigest.Values);
end;

procedure TTestD3SoundDigestOutput.DovrebbeDareLImprontaDiOgniBlocco;
var
  LDigest: TD3DigestSoundOutput;
  LRef: ID3SoundOutput;
  LBlock: array[0..1] of SmallInt;
  LIndex: Integer;
begin
  LDigest := TD3DigestSoundOutput.Create;
  LRef := LDigest;
  LBlock[0] := 7;
  LBlock[1] := 8;
  // more blocks than the first room of the list
  for LIndex := 1 to 100 do
    LRef.Write(@LBlock[0], Length(LBlock));
  Assert.AreEqual(100, LDigest.Blocks);
  Assert.IsTrue(TTestFnv.Hash64(@LBlock[0], SizeOf(LBlock)) = LDigest.BlockDigests[0]);
  Assert.IsTrue(LDigest.BlockDigests[0] = LDigest.BlockDigests[99]);
  Assert.IsFalse(LDigest.BlockDigests[99] = LDigest.Digest);
  Assert.WillRaise(
    procedure
    var
      LValue: UInt64;
    begin
      LValue := LDigest.BlockDigests[100];
      Assert.Fail(IntToHex(LValue, 16));
    end, EArgumentOutOfRangeException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundDigestOutput);

end.
