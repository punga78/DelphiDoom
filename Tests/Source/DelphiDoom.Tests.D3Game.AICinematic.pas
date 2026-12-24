{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the sequence of the cinematics of idAI of the     }
{  Doom 3 game library (TD3AICinematic)                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AICinematic;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.AI.Cinematic;

type
  /// <summary>
  ///   The counting of idAI::PlayCinematic: <c>current_cinematic</c> grows to <c>num_cinematics</c>, then the
  ///   sequence is finished and starts again. Expected values from the source (no oracle of the original).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAICinematic = class
  strict private
    FCinematic: TD3AICinematic;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePartireDaZero;
    [Test]
    procedure DovrebbeGiocareOgniAnimazioneInOrdine;
    [Test]
    procedure DovrebbeFinireDopoLUltimaERicominciare;
    [Test]
    procedure DovrebbeFinireSubitoSenzaAnimazioni;
  end;

implementation

uses
  System.SysUtils;

const
  ANIMATIONS = 3;

procedure TTestD3GameAICinematic.Setup;
begin
  FCinematic := TD3AICinematic.Create(ANIMATIONS);
end;

procedure TTestD3GameAICinematic.TearDown;
begin
  FCinematic.Free;
  FCinematic := nil;
end;

procedure TTestD3GameAICinematic.DovrebbePartireDaZero;
begin
  Assert.AreEqual(ANIMATIONS, FCinematic.Count);
  Assert.AreEqual(0, FCinematic.Current);
end;

procedure TTestD3GameAICinematic.DovrebbeGiocareOgniAnimazioneInOrdine;
var
  LIndex: Integer;
begin
  for LIndex := 1 to ANIMATIONS do
  begin
    Assert.AreEqual(Ord(TD3CinematicStep.Play), Ord(FCinematic.Advance), 'passo ' + LIndex.ToString);
    Assert.AreEqual(LIndex, FCinematic.Current);
    Assert.AreEqual('anim' + LIndex.ToString, string(FCinematic.AnimKey));
  end;
end;

procedure TTestD3GameAICinematic.DovrebbeFinireDopoLUltimaERicominciare;
var
  LIndex: Integer;
begin
  for LIndex := 1 to ANIMATIONS do
    FCinematic.Advance;
  Assert.AreEqual(Ord(TD3CinematicStep.Finished), Ord(FCinematic.Advance));
  Assert.AreEqual(0, FCinematic.Current);
  Assert.AreEqual(Ord(TD3CinematicStep.Play), Ord(FCinematic.Advance), 'riattivata');
  Assert.AreEqual(1, FCinematic.Current);
end;

procedure TTestD3GameAICinematic.DovrebbeFinireSubitoSenzaAnimazioni;
var
  LEmpty: TD3AICinematic;
begin
  LEmpty := TD3AICinematic.Create(0);
  try
    Assert.AreEqual(Ord(TD3CinematicStep.Finished), Ord(LEmpty.Advance));
    Assert.AreEqual(0, LEmpty.Current);
  finally
    LEmpty.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAICinematic);

end.
