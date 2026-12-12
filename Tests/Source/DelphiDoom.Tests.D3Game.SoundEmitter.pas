{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the sound emitter without    }
{  audio                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SoundEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.SoundEmitter;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSoundEmitter = class
  strict private
    FEmitter: TD3SoundEmitter;
  public
    /// <summary>A silent emitter</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the emitter</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A sound on a channel takes the place of the one there, even if it does not loop</summary>
    [Test]
    procedure DovrebbeSostituireIlSuonoDelCanale;
    /// <summary>Channel "any" adds a voice each time, up to 8</summary>
    [Test]
    procedure DovrebbeAvereAlMassimoOttoVoci;
    /// <summary>playonce</summary>
    [Test]
    procedure NonDovrebbeRiavviareUnoShaderPlayOnce;
    /// <summary>Stop of one channel and of all</summary>
    [Test]
    procedure DovrebbeFermareUnCanaleOTutti;
    /// <summary>The fade is kept on the voices of the channel</summary>
    [Test]
    procedure DovrebbeRicordareLaDissolvenza;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Sound.Types;

const
  ANY_CHANNEL = 0;

procedure TTestD3GameSoundEmitter.Setup;
begin
  FEmitter := TD3SoundEmitter.Create;
end;

procedure TTestD3GameSoundEmitter.TearDown;
begin
  FreeAndNil(FEmitter);
end;

procedure TTestD3GameSoundEmitter.DovrebbeSostituireIlSuonoDelCanale;
begin
  FEmitter.StartSound('a', 1, SSF_LOOPING);
  FEmitter.StartSound('b', 1, SSF_LOOPING);
  Assert.AreEqual(1, FEmitter.Count);
  Assert.AreEqual('b', string(FEmitter[0].Shader));
  FEmitter.StartSound('c', 1, 0);
  Assert.IsFalse(FEmitter.CurrentlyPlaying);
end;

procedure TTestD3GameSoundEmitter.DovrebbeAvereAlMassimoOttoVoci;
var
  LIndex: Integer;
begin
  for LIndex := 1 to 10 do
    FEmitter.StartSound('a', ANY_CHANNEL, SSF_LOOPING);
  Assert.AreEqual(8, FEmitter.Count);
end;

procedure TTestD3GameSoundEmitter.NonDovrebbeRiavviareUnoShaderPlayOnce;
begin
  FEmitter.StartSound('a', ANY_CHANNEL, SSF_LOOPING or SSF_PLAY_ONCE);
  FEmitter.StartSound('a', ANY_CHANNEL, SSF_LOOPING or SSF_PLAY_ONCE);
  Assert.AreEqual(1, FEmitter.Count);
end;

procedure TTestD3GameSoundEmitter.DovrebbeFermareUnCanaleOTutti;
begin
  FEmitter.StartSound('a', 1, SSF_LOOPING);
  FEmitter.StartSound('b', 2, SSF_LOOPING);
  FEmitter.StopSound(1);
  Assert.AreEqual(1, FEmitter.Count);
  Assert.AreEqual(2, FEmitter[0].Channel);
  FEmitter.StartSound('a', 1, SSF_LOOPING);
  FEmitter.StopSound(ANY_CHANNEL);
  Assert.IsFalse(FEmitter.CurrentlyPlaying);
end;

procedure TTestD3GameSoundEmitter.DovrebbeRicordareLaDissolvenza;
begin
  FEmitter.StartSound('a', 1, SSF_LOOPING);
  FEmitter.StartSound('b', 2, SSF_LOOPING);
  FEmitter.FadeSound(2, -60, 3);
  Assert.AreEqual(Double(0), Double(FEmitter[0].FadeTime));
  Assert.AreEqual(Double(-60), Double(FEmitter[1].FadeTo));
  Assert.AreEqual(Double(3), Double(FEmitter[1].FadeTime));
end;

end.
