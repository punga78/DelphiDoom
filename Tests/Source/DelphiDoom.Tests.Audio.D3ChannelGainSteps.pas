{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D sound of Doom 3 - the steps of the table of     }
{  dB2Scale                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.D3ChannelGainSteps;

{$I DelphiDoom.Audio.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Audio.D3.ChannelGain;

type
  [TestFixture]
  [Category('audio')]
  TTestAudioD3ChannelGainSteps = class
  strict private
    FCalculator: TD3ChannelGainCalculator;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScegliereIlPassoDellaTabellaComeIlC;
    [Test]
    procedure DovrebbeLasciareIPassiEsatti;
  end;

implementation

uses
  System.Math, DelphiDoom.Audio.D3.Types;

{ TTestAudioD3ChannelGainSteps }

procedure TTestAudioD3ChannelGainSteps.Setup;
begin
  FCalculator := TD3ChannelGainCalculator.Create(TD3SoundCvars.Defaults);
end;

procedure TTestAudioD3ChannelGainSteps.TearDown;
begin
  FCalculator.Free;
end;

procedure TTestAudioD3ChannelGainSteps.DovrebbeScegliereIlPassoDellaTabellaComeIlC;
begin
  // ( int )( ( -0.1f + 60.0f ) * 10.0f ) is 598.99999 without a rounding to float in between (the real C++,
  // Tests\Data\D3Sound\mix\golden\db.golden.txt): the step of -0.2 dB, not the one of -0.1 dB that two roundings to
  // Single gave before
  Assert.AreEqual(Power(2, -0.2 / 6), Double(FCalculator.DbToScale(-0.1)), 0.00001);
  Assert.AreEqual(Power(2, -0.3 / 6), Double(FCalculator.DbToScale(-0.2)), 0.00001);
end;

procedure TTestAudioD3ChannelGainSteps.DovrebbeLasciareIPassiEsatti;
begin
  Assert.AreEqual(Power(2, -3 / 6), Double(FCalculator.DbToScale(-3)), 0.00001);
  Assert.AreEqual(Power(2, 0.5 / 6), Double(FCalculator.DbToScale(0.5)), 0.00001);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestAudioD3ChannelGainSteps);

end.
