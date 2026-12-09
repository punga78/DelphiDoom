{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the player record after a death in Doom                }
{                                                                              }
{  The record is built in memory; the settings are the values that            }
{  G_PlayerReborn reads from the engine. The oracles come from the old text of }
{  routine (what is kept: frags, kills, items, secrets, and the cheats only    }
{  on request; everything else is cleared).                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom.PlayerReborn;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  doomdef,
  d_player,
  DelphiDoom.Doom.PlayerReborn;

type
  [TestFixture]
  [Category('rules')]
  TTestDoomPlayerReborn = class
  strict private
    FPlayer: player_t;
    FSettings: TDoomPlayerRebornSettings;
    procedure Reborn;
  public
    [Setup]
    procedure Setup;

    [Test]
    procedure DovrebbeConservareFragEContatori;
    [Test]
    procedure DovrebbeAzzerareIlRestoDelRecord;
    [Test]
    procedure DovrebbeAzzerareLeCheatSeNonSiConservano;
    [Test]
    procedure DovrebbeConservareLeCheatSeRichiesto;
    [Test]
    procedure DovrebbeDareSaluteArmiEMunizioniIniziali;
    [Test]
    procedure DovrebbeCopiareILimitiDelleMunizioni;
    [Test]
    procedure DovrebbeUsareLeMunizioniInizialiDelleImpostazioni;
    [Test]
    procedure DovrebbeSegnalareUnRecordNil;
  end;

implementation

procedure TTestDoomPlayerReborn.Setup;
var
  LIndex: Integer;
begin
  FillChar(FPlayer, SizeOf(FPlayer), 0);
  FillChar(FSettings, SizeOf(FSettings), 0);
  FSettings.SpawnHealth := 100;
  FSettings.InitialBullets := 50;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    FSettings.MaxAmmo[LIndex] := 100 + LIndex;
end;

procedure TTestDoomPlayerReborn.Reborn;
var
  LReborn: TDoomPlayerReborn;
begin
  LReborn := TDoomPlayerReborn.Create(FSettings);
  try
    LReborn.Reborn(@FPlayer);
  finally
    LReborn.Free;
  end;
end;

procedure TTestDoomPlayerReborn.DovrebbeConservareFragEContatori;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    FPlayer.frags[LIndex] := 10 + LIndex;
  FPlayer.killcount := 7;
  FPlayer.itemcount := 8;
  FPlayer.secretcount := 9;
  Reborn;
  for LIndex := 0 to MAXPLAYERS - 1 do
    Assert.AreEqual(10 + LIndex, FPlayer.frags[LIndex]);
  Assert.AreEqual(7, FPlayer.killcount);
  Assert.AreEqual(8, FPlayer.itemcount);
  Assert.AreEqual(9, FPlayer.secretcount);
end;

procedure TTestDoomPlayerReborn.DovrebbeAzzerareIlRestoDelRecord;
begin
  FPlayer.damagecount := 5;
  FPlayer.bonuscount := 6;
  FPlayer.ammo[1] := 33;
  FPlayer.weaponowned[Ord(wp_shotgun)] := 1;
  FPlayer.attackdown := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.damagecount);
  Assert.AreEqual(0, FPlayer.bonuscount);
  Assert.AreEqual(0, FPlayer.ammo[1]);
  Assert.AreEqual(0, FPlayer.weaponowned[Ord(wp_shotgun)]);
  Assert.IsTrue(FPlayer.attackdown);
  Assert.IsTrue(FPlayer.usedown);
end;

procedure TTestDoomPlayerReborn.DovrebbeAzzerareLeCheatSeNonSiConservano;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.cheats);
end;

procedure TTestDoomPlayerReborn.DovrebbeConservareLeCheatSeRichiesto;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := True;
  Reborn;
  Assert.AreEqual(21, FPlayer.cheats);
end;

procedure TTestDoomPlayerReborn.DovrebbeDareSaluteArmiEMunizioniIniziali;
begin
  FPlayer.health := -40;
  FPlayer.playerstate := PST_DEAD;
  Reborn;
  Assert.AreEqual(100, FPlayer.health);
  Assert.IsTrue(FPlayer.playerstate = PST_LIVE);
  Assert.IsTrue(FPlayer.readyweapon = wp_pistol);
  Assert.IsTrue(FPlayer.pendingweapon = wp_pistol);
  Assert.AreEqual(1, FPlayer.weaponowned[Ord(wp_fist)]);
  Assert.AreEqual(1, FPlayer.weaponowned[Ord(wp_pistol)]);
  Assert.AreEqual(50, FPlayer.ammo[Ord(am_clip)]);
end;

procedure TTestDoomPlayerReborn.DovrebbeCopiareILimitiDelleMunizioni;
var
  LIndex: Integer;
begin
  Reborn;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    Assert.AreEqual(100 + LIndex, FPlayer.maxammo[LIndex]);
end;

procedure TTestDoomPlayerReborn.DovrebbeUsareLeMunizioniInizialiDelleImpostazioni;
begin
  FSettings.InitialBullets := 77;
  Reborn;
  Assert.AreEqual(77, FPlayer.ammo[Ord(am_clip)]);
end;

procedure TTestDoomPlayerReborn.DovrebbeSegnalareUnRecordNil;
var
  LReborn: TDoomPlayerReborn;
begin
  LReborn := TDoomPlayerReborn.Create(FSettings);
  try
    Assert.WillRaise(
      procedure
      begin
        LReborn.Reborn(nil);
      end,
      EArgumentNilException);
  finally
    LReborn.Free;
  end;
end;

end.
