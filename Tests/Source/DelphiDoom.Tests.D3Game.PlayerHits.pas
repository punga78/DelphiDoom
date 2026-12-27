{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the hits of the player and   }
{  the modifier of its powerups (TD3PlayerHits, TD3PlayerPowerUps.Modifier)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHits;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PlayerHits, DelphiDoom.D3Game.PlayerPowerUps;

type
  /// <summary>
  ///   idPlayer::AddProjectileHits, SetLastHitTime and PowerUpModifier (attesi da Player.cpp, nessun oracolo del C++)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerHits = class
  strict private
    FHits: TD3PlayerHits;
    FHitTimeEvents: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>numProjectileHits adds up</summary>
    [Test]
    procedure DovrebbeSommareIColpi;
    /// <summary>
    ///   A new time changes the toggle and sends hitTime; the same time again only sends hitTime; 0 clears the time
    ///   and sends nothing
    /// </summary>
    [Test]
    procedure DovrebbeCambiareIlToggleAOgniTempoNuovo;
    /// <summary>The three members come back from the save</summary>
    [Test]
    procedure DovrebbeSalvareERimettereIColpi;
    /// <summary>Without the berserk every type is 1; with it 1.7, 2, 30, 2</summary>
    [Test]
    [TestCase('Velocita', '0,1.7')]
    [TestCase('DannoDeiProiettili', '1,2')]
    [TestCase('DannoInMischia', '2,30')]
    [TestCase('DistanzaInMischia', '3,2')]
    procedure IlModificatoreDovrebbeValereSoloConIlBerserk(const AType: Integer; const AValue: Single);
  end;

implementation

uses
  System.Classes, DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3GamePlayerHits.Setup;
begin
  FHitTimeEvents := 0;
  FHits := TD3PlayerHits.Create(
    procedure
    begin
      Inc(FHitTimeEvents);
    end);
end;

procedure TTestD3GamePlayerHits.TearDown;
begin
  FHits.Free;
end;

procedure TTestD3GamePlayerHits.DovrebbeSommareIColpi;
begin
  Assert.AreEqual(0, FHits.ProjectileHits);
  FHits.AddProjectileHits(1);
  FHits.AddProjectileHits(2);
  Assert.AreEqual(3, FHits.ProjectileHits);
end;

procedure TTestD3GamePlayerHits.DovrebbeCambiareIlToggleAOgniTempoNuovo;
begin
  FHits.SetLastHitTime(0);
  Assert.IsFalse(FHits.LastHitToggle, 'the level start');
  Assert.AreEqual(0, FHitTimeEvents, 'no hitTime at the level start');
  FHits.SetLastHitTime(1000);
  Assert.IsTrue(FHits.LastHitToggle, 'a new time');
  Assert.AreEqual(1000, FHits.LastHitTime);
  Assert.AreEqual(1, FHitTimeEvents);
  FHits.SetLastHitTime(1000);
  Assert.IsTrue(FHits.LastHitToggle, 'the same time');
  Assert.AreEqual(2, FHitTimeEvents, 'hitTime again');
  FHits.SetLastHitTime(1016);
  Assert.IsFalse(FHits.LastHitToggle, 'another time');
  FHits.SetLastHitTime(0);
  Assert.AreEqual(0, FHits.LastHitTime, 'cleared');
  Assert.IsFalse(FHits.LastHitToggle, 'the toggle stays');
  Assert.AreEqual(3, FHitTimeEvents);
end;

procedure TTestD3GamePlayerHits.DovrebbeSalvareERimettereIColpi;
var
  LStream: TMemoryStream;
  LCopy: TD3PlayerHits;
begin
  FHits.AddProjectileHits(4);
  FHits.SetLastHitTime(2000);
  LStream := TMemoryStream.Create;
  LCopy := TD3PlayerHits.Create(nil);
  try
    FHits.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LCopy.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream));
    Assert.AreEqual(4, LCopy.ProjectileHits);
    Assert.AreEqual(2000, LCopy.LastHitTime);
    Assert.IsTrue(LCopy.LastHitToggle);
  finally
    LCopy.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GamePlayerHits.IlModificatoreDovrebbeValereSoloConIlBerserk(const AType: Integer;
  const AValue: Single);
var
  LPowerUps: TD3PlayerPowerUps;
begin
  LPowerUps := TD3PlayerPowerUps.Create;
  try
    Assert.AreEqual(Single(1.0), LPowerUps.Modifier(AType), 'no berserk');
    LPowerUps.Give(D3_POWERUP_INVISIBILITY, 1000, 0, 0);
    Assert.AreEqual(Single(1.0), LPowerUps.Modifier(AType), 'another powerup');
    LPowerUps.Give(D3_POWERUP_BERSERK, 1000, 0, 0);
    Assert.AreEqual(AValue, LPowerUps.Modifier(AType), 'the berserk');
  finally
    LPowerUps.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerHits);

end.
