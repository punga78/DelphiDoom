{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the player record after a death in Strife              }
{                                                                              }
{  The record is built in memory; the mission objective is a string of the     }
{  test (the fake of mission_objective). The oracles come from the old text of }
{  G_PlayerReborn: the cheats are always the autohealth one, the allegiance    }
{  and the kills survive, the inventory is emptied.                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Strife.PlayerReborn;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  doomdef,
  d_player,
  DelphiDoom.Strife.PlayerReborn;

type
  [TestFixture]
  [Category('rules')]
  TTestStrifePlayerReborn = class
  strict private
    FPlayer: player_t;
    FSettings: TStrifePlayerRebornSettings;
    FMissionObjective: string;
    procedure Reborn;
  public
    [Setup]
    procedure Setup;

    [Test]
    procedure DovrebbeConservareFragUccisioniEAlleanza;
    [Test]
    procedure DovrebbeAzzerareIlRestoDelRecord;
    [Test]
    procedure DovrebbeDareSempreLaCheatDiAutoguarigione;
    [Test]
    procedure DovrebbeDareSaluteEPugni;
    [Test]
    procedure DovrebbeCopiareILimitiDelleMunizioni;
    [Test]
    procedure DovrebbeSvuotareLInventario;
    [Test]
    procedure DovrebbeImpostareLObiettivoPredefinito;
    [Test]
    procedure DovrebbeSegnalareUnObiettivoNil;
    [Test]
    procedure DovrebbeSegnalareUnRecordNil;
  end;

implementation

const
  EmptySlot = 321;

procedure TTestStrifePlayerReborn.Setup;
var
  LIndex: Integer;
begin
  FillChar(FPlayer, SizeOf(FPlayer), 0);
  FillChar(FSettings, SizeOf(FSettings), 0);
  FSettings.SpawnHealth := 100;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    FSettings.MaxAmmo[LIndex] := 100 + LIndex;
  FSettings.EmptySlotType := EmptySlot;
  FSettings.DefaultObjective := 'Find help';
  FMissionObjective := 'old objective';
  FSettings.MissionObjective := @FMissionObjective;
end;

procedure TTestStrifePlayerReborn.Reborn;
var
  LReborn: TStrifePlayerReborn;
begin
  LReborn := TStrifePlayerReborn.Create(FSettings);
  try
    LReborn.Reborn(@FPlayer);
  finally
    LReborn.Free;
  end;
end;

procedure TTestStrifePlayerReborn.DovrebbeConservareFragUccisioniEAlleanza;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAXPLAYERS - 1 do
    FPlayer.frags[LIndex] := 10 + LIndex;
  FPlayer.killcount := 7;
  FPlayer.allegiance := 2;
  Reborn;
  for LIndex := 0 to MAXPLAYERS - 1 do
    Assert.AreEqual(10 + LIndex, FPlayer.frags[LIndex]);
  Assert.AreEqual(7, FPlayer.killcount);
  Assert.AreEqual(2, FPlayer.allegiance);
end;

procedure TTestStrifePlayerReborn.DovrebbeAzzerareIlRestoDelRecord;
begin
  FPlayer.damagecount := 5;
  FPlayer.bonuscount := 6;
  FPlayer.attackdown := False;
  Reborn;
  Assert.AreEqual(0, FPlayer.damagecount);
  Assert.AreEqual(0, FPlayer.bonuscount);
  Assert.IsTrue(FPlayer.attackdown);
  Assert.IsTrue(FPlayer.usedown);
  Assert.IsTrue(FPlayer.inventorydown);
  Assert.IsTrue(FPlayer.centerview);
end;

procedure TTestStrifePlayerReborn.DovrebbeDareSempreLaCheatDiAutoguarigione;
begin
  FPlayer.cheats := 5;
  FSettings.KeepCheats := True;
  Reborn;
  Assert.AreEqual(CF_AUTOHEALTH, FPlayer.cheats);
  FSettings.KeepCheats := False;
  Reborn;
  Assert.AreEqual(CF_AUTOHEALTH, FPlayer.cheats);
end;

procedure TTestStrifePlayerReborn.DovrebbeDareSaluteEPugni;
begin
  FPlayer.health := -40;
  FPlayer.playerstate := PST_DEAD;
  Reborn;
  Assert.AreEqual(100, FPlayer.health);
  Assert.IsTrue(FPlayer.playerstate = PST_LIVE);
  Assert.IsTrue(FPlayer.readyweapon = wp_fist);
  Assert.IsTrue(FPlayer.pendingweapon = wp_fist);
  Assert.IsTrue(FPlayer.weaponowned[Ord(wp_fist)]);
end;

procedure TTestStrifePlayerReborn.DovrebbeCopiareILimitiDelleMunizioni;
var
  LIndex: Integer;
begin
  Reborn;
  for LIndex := 0 to Ord(NUMAMMO) - 1 do
    Assert.AreEqual(100 + LIndex, FPlayer.maxammo[LIndex]);
end;

procedure TTestStrifePlayerReborn.DovrebbeSvuotareLInventario;
var
  LIndex: Integer;
begin
  FPlayer.inventory[0]._type := 5;
  Reborn;
  for LIndex := 0 to NUMINVENTORY - 1 do
    Assert.AreEqual(EmptySlot, Integer(FPlayer.inventory[LIndex]._type));
end;

procedure TTestStrifePlayerReborn.DovrebbeImpostareLObiettivoPredefinito;
begin
  Reborn;
  Assert.AreEqual('Find help', FMissionObjective);
end;

procedure TTestStrifePlayerReborn.DovrebbeSegnalareUnObiettivoNil;
begin
  FSettings.MissionObjective := nil;
  Assert.WillRaise(
    procedure
    begin
      TStrifePlayerReborn.Create(FSettings).Free;
    end,
    EArgumentNilException);
end;

procedure TTestStrifePlayerReborn.DovrebbeSegnalareUnRecordNil;
var
  LReborn: TStrifePlayerReborn;
begin
  LReborn := TStrifePlayerReborn.Create(FSettings);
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
