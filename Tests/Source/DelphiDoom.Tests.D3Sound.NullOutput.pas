{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the null device and the       }
{  blocks of the system                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.NullOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundNullOutput = class
  public
    [Test]
    procedure DovrebbeContareIBlocchiEIlPicco;
    [Test]
    procedure DovrebbeMescolareUnBloccoOgni4096Campioni;
    [Test]
    procedure DovrebbeContareIBlocchiSaltati;
    [Test]
    procedure DovrebbeScrivereSilenzioSeMuto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Sound.Types, DelphiDoom.Audio.D3.Types, DelphiDoom.D3Sound.Intf,
  DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.NullOutput, DelphiDoom.D3Sound.System,
  DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

procedure TTestD3SoundNullOutput.DovrebbeContareIBlocchiEIlPicco;
var
  LOutput: TD3NullSoundOutput;
  LOutputRef: ID3SoundOutput;
  LBlock: array[0..3] of SmallInt;
begin
  LOutput := TD3NullSoundOutput.Create(2);
  LOutputRef := LOutput;
  FillChar(LBlock, SizeOf(LBlock), 0);
  LOutputRef.Write(@LBlock[0], Length(LBlock));
  LBlock[2] := -32768;
  LOutputRef.Write(@LBlock[0], Length(LBlock));
  Assert.AreEqual(2, LOutput.Blocks);
  Assert.AreEqual(1, LOutput.AudibleBlocks);
  Assert.AreEqual(32768, LOutput.Peak);
  Assert.AreEqual(2, LOutputRef.GetNumberOfSpeakers);
end;

procedure TTestD3SoundNullOutput.DovrebbeMescolareUnBloccoOgni4096Campioni;
var
  LOutput: TD3NullSoundOutput;
  LSystem: TD3SoundSystem;
  LSystemRef: IInterface;
begin
  LOutput := TD3NullSoundOutput.Create;
  LSystem := TD3SoundSystem.Create(LOutput, TD3SoundCvars.Defaults, nil);
  LSystemRef := LSystem as IInterface;
  LSystem.AsyncUpdateWrite(0);
  Assert.AreEqual(1, LSystem.BlocksMixed);
  // 92 ms are 4057 samples: still the block 0
  LSystem.AsyncUpdateWrite(92);
  Assert.AreEqual(1, LSystem.BlocksMixed);
  LSystem.AsyncUpdateWrite(93);
  Assert.AreEqual(2, LSystem.BlocksMixed);
  Assert.AreEqual(4096, LSystem.GetCurrent44kHzTime);
  Assert.AreEqual(Int64(0), LSystem.MissedBlocks);
end;

procedure TTestD3SoundNullOutput.DovrebbeContareIBlocchiSaltati;
var
  LSystem: TD3SoundSystem;
  LSystemRef: IInterface;
begin
  LSystem := TD3SoundSystem.Create(TD3NullSoundOutput.Create, TD3SoundCvars.Defaults, nil);
  LSystemRef := LSystem as IInterface;
  LSystem.AsyncUpdateWrite(0);
  // a second later: the block of that time, 10 skipped
  LSystem.AsyncUpdateWrite(1000);
  Assert.AreEqual(2, LSystem.BlocksMixed);
  Assert.AreEqual(Int64(9), LSystem.MissedBlocks);
  Assert.AreEqual(10 * 4096, LSystem.GetCurrent44kHzTime);
end;

procedure TTestD3SoundNullOutput.DovrebbeScrivereSilenzioSeMuto;
var
  LRig: TD3SoundRig;
  LEmitter: ID3SoundEmitter;
begin
  LRig := TD3SoundRig.Create;
  try
    LRig.Files.SetFile('sound/tone.wav', TD3SoundMemoryFiles.MakeWav(44100, 1, 44100, 1000));
    LRig.Shaders.Add('tone', TD3FakeShaderSource.Parms(1, 10, SSF_GLOBAL), ['sound/tone.wav']);
    LEmitter := LRig.World.AllocSoundEmitter;
    LEmitter.StartSound('tone', 1, 0, 0);
    LRig.System.SetMute(True);
    LRig.MixNextBlock;
    Assert.AreEqual(0, Integer(LRig.Output.Last[0]));
    LRig.System.SetMute(False);
    LRig.MixNextBlock;
    // not the first block of the sound: the volume ramps up from zero along the block
    Assert.AreEqual(0, Integer(LRig.Output.Last[0]));
    Assert.AreNotEqual(0, Integer(LRig.Output.Last[8000]));
    LEmitter := nil;
  finally
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundNullOutput);

end.
