{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the health pool of the       }
{  player (TD3PlayerHealthPool)                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHealthPool;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PlayerHealthPool;

type
  /// <summary>
  ///   idPlayer::GiveHealthPool and the pulse of UpdatePowerUps (attesi da Player.cpp, nessun oracolo del C++)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerHealthPool = class
  strict private
    FPool: TD3PlayerHealthPool;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The pool takes at most what the player misses, and nothing for a dead player</summary>
    [Test]
    procedure DovrebbeLimitareLaRiservaACioCheMancaAllaSalute;
    /// <summary>5 points a pulse, one pulse after 333 ms, the rest truncated, the maximum empties the pool</summary>
    [Test]
    procedure DovrebbeDareCinquePuntiOgni333Millisecondi;
    /// <summary>healthPulse is shown once</summary>
    [Test]
    procedure DovrebbeSegnalareIlBattitoUnaVolta;
  end;

implementation

const
  MAX_HEALTH = 100;

procedure TTestD3GamePlayerHealthPool.Setup;
begin
  FPool := TD3PlayerHealthPool.Create;
end;

procedure TTestD3GamePlayerHealthPool.TearDown;
begin
  FPool.Free;
end;

procedure TTestD3GamePlayerHealthPool.DovrebbeLimitareLaRiservaACioCheMancaAllaSalute;
begin
  FPool.Give(1000, True, 40, MAX_HEALTH, 100);
  Assert.AreEqual(Single(0), FPool.HealthPool, 'dead');
  FPool.Give(1000, False, 0, MAX_HEALTH, 100);
  Assert.AreEqual(Single(0), FPool.HealthPool, 'no health');
  FPool.Give(20, False, 40, MAX_HEALTH, 100);
  Assert.AreEqual(Single(20), FPool.HealthPool, 'twenty');
  Assert.AreEqual(100, FPool.NextHealthPulse, 'the pulse is now');
  FPool.Give(1000, False, 40, MAX_HEALTH, 200);
  Assert.AreEqual(Single(60), FPool.HealthPool, 'what is missing');
end;

procedure TTestD3GamePlayerHealthPool.DovrebbeDareCinquePuntiOgni333Millisecondi;
var
  LHealth: Integer;
begin
  LHealth := 90;
  FPool.Give(7.5, False, LHealth, MAX_HEALTH, 1000);
  Assert.IsFalse(FPool.Pulse(LHealth, False, MAX_HEALTH, 1000), 'not at the same time');
  Assert.IsTrue(FPool.Pulse(LHealth, False, MAX_HEALTH, 1016));
  Assert.AreEqual(95, LHealth, 'five');
  Assert.AreEqual(1016 + 333, FPool.NextHealthPulse);
  Assert.IsFalse(FPool.Pulse(LHealth, False, MAX_HEALTH, 1349), 'not before 333 ms');
  Assert.IsFalse(FPool.Pulse(LHealth, True, MAX_HEALTH, 1350), 'not when dead');
  Assert.IsTrue(FPool.Pulse(LHealth, False, MAX_HEALTH, 1350));
  // 2.5 left: the int of the original truncates it
  Assert.AreEqual(97, LHealth, 'the rest truncated');
  Assert.AreEqual(Single(0.5), FPool.HealthPool);
  // up to the maximum: the pool is emptied
  LHealth := MAX_HEALTH;
  FPool.Give(30, False, 80, MAX_HEALTH, 2000);
  Assert.IsTrue(FPool.Pulse(LHealth, False, MAX_HEALTH, 2016));
  Assert.AreEqual(MAX_HEALTH, LHealth);
  Assert.AreEqual(Single(0), FPool.HealthPool, 'emptied at the maximum');
end;

procedure TTestD3GamePlayerHealthPool.DovrebbeSegnalareIlBattitoUnaVolta;
var
  LHealth: Integer;
begin
  LHealth := 50;
  Assert.IsFalse(FPool.TakePulse);
  FPool.Give(10, False, LHealth, MAX_HEALTH, 0);
  FPool.Pulse(LHealth, False, MAX_HEALTH, 16);
  Assert.IsTrue(FPool.HealthPulse);
  Assert.IsTrue(FPool.TakePulse);
  Assert.IsFalse(FPool.TakePulse, 'once');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerHealthPool);

end.
