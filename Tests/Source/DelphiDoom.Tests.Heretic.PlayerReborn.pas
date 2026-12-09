{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the player record after a death in Heretic             }
{                                                                              }
{  The record is built in memory; the status bar and the inventory cursors     }
{  are three integers of the test (the fakes of SB_state, inv_ptr, curpos).    }
{  The oracles come from the old text of G_PlayerReborn.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Heretic.PlayerReborn;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  doomdef,
  d_player,
  DelphiDoom.Heretic.PlayerReborn;

type
  [TestFixture]
  [Category('rules')]
  TTestHereticPlayerReborn = class
  strict private
    FPlayer: player_t;
    FSettings: THereticPlayerRebornSettings;
    FStatusBarState: Integer;
    FInventoryPointer: Integer;
    FInventoryCursor: Integer;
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
    procedure DovrebbeDareSaluteBastoEBacchettaDOro;
    [Test]
    procedure DovrebbeCopiareILimitiDelleMunizioni;
    [Test]
    procedure DovrebbeRiportareBarraEInventarioDelGiocatoreDellaConsole;
    [Test]
    procedure DovrebbeLasciareBarraEInventarioDiUnAltroGiocatore;
    [Test]
    procedure DovrebbeSegnalareUnRecordNil;
  end;

implementation

procedure TTestHereticPlayerReborn.Setup;
var
  LIndex: Integer;
begin
  FillChar(FPlayer, SizeOf(FPlayer), 0);
  FillChar(FSettings, SizeOf(FSettings), 0);
  FSettings.SpawnHealth := 100;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    FSettings.MaxAmmo[LIndex] := 100 + LIndex;
  FStatusBarState := 3;
  FInventoryPointer := 4;
  FInventoryCursor := 5;
  FSettings.StatusBarState := @FStatusBarState;
  FSettings.InventoryPointer := @FInventoryPointer;
  FSettings.InventoryCursor := @FInventoryCursor;
end;

procedure TTestHereticPlayerReborn.Reborn;
var
  LReborn: THereticPlayerReborn;
begin
  LReborn := THereticPlayerReborn.Create(FSettings);
  try
    LReborn.Reborn(@FPlayer);
  finally
    LReborn.Free;
  end;
end;

procedure TTestHereticPlayerReborn.DovrebbeConservareFragEContatori;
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

procedure TTestHereticPlayerReborn.DovrebbeAzzerareIlRestoDelRecord;
begin
  FPlayer.damagecount := 5;
  FPlayer.bonuscount := 6;
  FPlayer.ammo[1] := 33;
  FPlayer.attackdown := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.damagecount);
  Assert.AreEqual(0, FPlayer.bonuscount);
  Assert.AreEqual(0, FPlayer.ammo[1]);
  Assert.IsTrue(FPlayer.attackdown);
  Assert.IsTrue(FPlayer.usedown);
end;

procedure TTestHereticPlayerReborn.DovrebbeAzzerareLeCheatSeNonSiConservano;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.cheats);
end;

procedure TTestHereticPlayerReborn.DovrebbeConservareLeCheatSeRichiesto;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := True;
  Reborn;
  Assert.AreEqual(21, FPlayer.cheats);
end;

procedure TTestHereticPlayerReborn.DovrebbeDareSaluteBastoEBacchettaDOro;
begin
  FPlayer.health := -40;
  FPlayer.playerstate := PST_DEAD;
  Reborn;
  Assert.AreEqual(100, FPlayer.health);
  Assert.IsTrue(FPlayer.playerstate = PST_LIVE);
  Assert.IsTrue(FPlayer.readyweapon = wp_goldwand);
  Assert.IsTrue(FPlayer.pendingweapon = wp_goldwand);
  Assert.AreEqual(1, FPlayer.weaponowned[Ord(wp_staff)]);
  Assert.AreEqual(1, FPlayer.weaponowned[Ord(wp_goldwand)]);
  Assert.AreEqual(50, FPlayer.ammo[Ord(am_goldwand)]);
end;

procedure TTestHereticPlayerReborn.DovrebbeCopiareILimitiDelleMunizioni;
var
  LIndex: Integer;
begin
  Reborn;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    Assert.AreEqual(100 + LIndex, FPlayer.maxammo[LIndex]);
end;

procedure TTestHereticPlayerReborn.DovrebbeRiportareBarraEInventarioDelGiocatoreDellaConsole;
begin
  FSettings.IsConsolePlayer := True;
  Reborn;
  Assert.AreEqual(-1, FStatusBarState);
  Assert.AreEqual(0, FInventoryPointer);
  Assert.AreEqual(0, FInventoryCursor);
end;

procedure TTestHereticPlayerReborn.DovrebbeLasciareBarraEInventarioDiUnAltroGiocatore;
begin
  FSettings.IsConsolePlayer := False;
  Reborn;
  Assert.AreEqual(3, FStatusBarState);
  Assert.AreEqual(4, FInventoryPointer);
  Assert.AreEqual(5, FInventoryCursor);
end;

procedure TTestHereticPlayerReborn.DovrebbeSegnalareUnRecordNil;
var
  LReborn: THereticPlayerReborn;
begin
  LReborn := THereticPlayerReborn.Create(FSettings);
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
