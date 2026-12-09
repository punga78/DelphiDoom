{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the player record after a death in Hexen               }
{                                                                              }
{  The record is built in memory; the earthquake, the inventory cursors and    }
{  the view offset are integers of the test (the fakes of localQuakeHappening, }
{  inv_ptr, curpos, viewangleoffset). The oracles come from the old text of    }
{  G_PlayerReborn.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Hexen.PlayerReborn;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  doomdef,
  d_player,
  DelphiDoom.Hexen.PlayerReborn;

type
  [TestFixture]
  [Category('rules')]
  TTestHexenPlayerReborn = class
  strict private
    FPlayer: player_t;
    FSettings: THexenPlayerRebornSettings;
    FQuakeHappening: Integer;
    FInventoryPointer: Integer;
    FInventoryCursor: Integer;
    FViewAngleOffset: LongWord;
    procedure Reborn;
  public
    [Setup]
    procedure Setup;

    [Test]
    procedure DovrebbeConservareFragContatoriETimerDelMondo;
    [Test]
    procedure DovrebbeAzzerareIlRestoDelRecord;
    [Test]
    procedure DovrebbeAzzerareLeCheatSeNonSiConservano;
    [Test]
    procedure DovrebbeConservareLeCheatSeRichiesto;
    [Test]
    procedure DovrebbeImpostareLaClasseDelGiocatore;
    [Test]
    procedure DovrebbeDareLaSaluteDelGuerriero;
    [Test]
    procedure DovrebbeDareLaSaluteDelChierico;
    [Test]
    procedure DovrebbeDareLaSaluteDelMago;
    [Test]
    procedure DovrebbeDareLaSaluteDiMetamorfosiPerUnaClasseSconosciuta;
    [Test]
    procedure DovrebbeDareLaPrimaArma;
    [Test]
    procedure DovrebbeFermareIlTerremotoDelGiocatore;
    [Test]
    procedure DovrebbeRiportareInventarioEVistaDelGiocatoreDellaConsole;
    [Test]
    procedure DovrebbeLasciareInventarioEVistaDiUnAltroGiocatore;
    [Test]
    procedure DovrebbeSegnalareUnTerremotoNil;
    [Test]
    procedure DovrebbeSegnalareUnRecordNil;
  end;

implementation

procedure TTestHexenPlayerReborn.Setup;
begin
  FillChar(FPlayer, SizeOf(FPlayer), 0);
  FillChar(FSettings, SizeOf(FSettings), 0);
  FSettings.PlayerClass := PCLASS_FIGHTER;
  FSettings.FighterHealth := 100;
  FSettings.ClericHealth := 90;
  FSettings.MageHealth := 80;
  FSettings.MorphHealth := 30;
  FQuakeHappening := 9;
  FInventoryPointer := 4;
  FInventoryCursor := 5;
  FViewAngleOffset := 123456;
  FSettings.QuakeHappening := @FQuakeHappening;
  FSettings.InventoryPointer := @FInventoryPointer;
  FSettings.InventoryCursor := @FInventoryCursor;
  FSettings.ViewAngleOffset := @FViewAngleOffset;
end;

procedure TTestHexenPlayerReborn.Reborn;
var
  LReborn: THexenPlayerReborn;
begin
  LReborn := THexenPlayerReborn.Create(FSettings);
  try
    LReborn.Reborn(@FPlayer);
  finally
    LReborn.Free;
  end;
end;

procedure TTestHexenPlayerReborn.DovrebbeConservareFragContatoriETimerDelMondo;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    FPlayer.frags[LIndex] := 10 + LIndex;
  FPlayer.killcount := 7;
  FPlayer.itemcount := 8;
  FPlayer.secretcount := 9;
  FPlayer.worldTimer := 1234;
  Reborn;
  for LIndex := 0 to MAXPLAYERS - 1 do
    Assert.AreEqual(10 + LIndex, FPlayer.frags[LIndex]);
  Assert.AreEqual(7, FPlayer.killcount);
  Assert.AreEqual(8, FPlayer.itemcount);
  Assert.AreEqual(9, FPlayer.secretcount);
  Assert.AreEqual(1234, FPlayer.worldTimer);
end;

procedure TTestHexenPlayerReborn.DovrebbeAzzerareIlRestoDelRecord;
begin
  FPlayer.damagecount := 5;
  FPlayer.bonuscount := 6;
  FPlayer.attackdown := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.damagecount);
  Assert.AreEqual(0, FPlayer.bonuscount);
  Assert.IsTrue(FPlayer.attackdown);
  Assert.IsTrue(FPlayer.usedown);
end;

procedure TTestHexenPlayerReborn.DovrebbeAzzerareLeCheatSeNonSiConservano;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.cheats);
end;

procedure TTestHexenPlayerReborn.DovrebbeConservareLeCheatSeRichiesto;
begin
  FPlayer.cheats := 21;
  FSettings.KeepCheats := True;
  Reborn;
  Assert.AreEqual(21, FPlayer.cheats);
end;

procedure TTestHexenPlayerReborn.DovrebbeImpostareLaClasseDelGiocatore;
begin
  FSettings.PlayerClass := PCLASS_MAGE;
  Reborn;
  Assert.IsTrue(FPlayer._class = PCLASS_MAGE);
end;

procedure TTestHexenPlayerReborn.DovrebbeDareLaSaluteDelGuerriero;
begin
  FSettings.PlayerClass := PCLASS_FIGHTER;
  Reborn;
  Assert.AreEqual(100, FPlayer.health);
end;

procedure TTestHexenPlayerReborn.DovrebbeDareLaSaluteDelChierico;
begin
  FSettings.PlayerClass := PCLASS_CLERIC;
  Reborn;
  Assert.AreEqual(90, FPlayer.health);
end;

procedure TTestHexenPlayerReborn.DovrebbeDareLaSaluteDelMago;
begin
  FSettings.PlayerClass := PCLASS_MAGE;
  Reborn;
  Assert.AreEqual(80, FPlayer.health);
end;

procedure TTestHexenPlayerReborn.DovrebbeDareLaSaluteDiMetamorfosiPerUnaClasseSconosciuta;
begin
  FSettings.PlayerClass := PCLASS_PIG;
  Reborn;
  Assert.AreEqual(30, FPlayer.health);
end;

procedure TTestHexenPlayerReborn.DovrebbeDareLaPrimaArma;
begin
  FPlayer.playerstate := PST_DEAD;
  Reborn;
  Assert.IsTrue(FPlayer.playerstate = PST_LIVE);
  Assert.IsTrue(FPlayer.readyweapon = WP_FIRST);
  Assert.IsTrue(FPlayer.pendingweapon = WP_FIRST);
  Assert.IsTrue(FPlayer.weaponowned[Ord(WP_FIRST)]);
end;

procedure TTestHexenPlayerReborn.DovrebbeFermareIlTerremotoDelGiocatore;
begin
  FSettings.IsConsolePlayer := False;
  Reborn;
  Assert.AreEqual(0, FQuakeHappening);
end;

procedure TTestHexenPlayerReborn.DovrebbeRiportareInventarioEVistaDelGiocatoreDellaConsole;
begin
  FSettings.IsConsolePlayer := True;
  Reborn;
  Assert.AreEqual(0, FInventoryPointer);
  Assert.AreEqual(0, FInventoryCursor);
  Assert.AreEqual<LongWord>(0, FViewAngleOffset);
end;

procedure TTestHexenPlayerReborn.DovrebbeLasciareInventarioEVistaDiUnAltroGiocatore;
begin
  FSettings.IsConsolePlayer := False;
  Reborn;
  Assert.AreEqual(4, FInventoryPointer);
  Assert.AreEqual(5, FInventoryCursor);
  Assert.AreEqual<LongWord>(123456, FViewAngleOffset);
end;

procedure TTestHexenPlayerReborn.DovrebbeSegnalareUnTerremotoNil;
begin
  FSettings.QuakeHappening := nil;
  Assert.WillRaise(
    procedure
    begin
      THexenPlayerReborn.Create(FSettings).Free;
    end,
    EArgumentNilException);
end;

procedure TTestHexenPlayerReborn.DovrebbeSegnalareUnRecordNil;
var
  LReborn: THexenPlayerReborn;
begin
  LReborn := THexenPlayerReborn.Create(FSettings);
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
