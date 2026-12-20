{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the ammo and the weapons of  }
{  a player, on a game with fakes and synthetic entityDefs                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Inventory;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.WorldRig;

type
  /// <summary>TD3Inventory through TD3Player.Give</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameInventory = class
  strict private
    FRig: TD3WorldRig;
    function SpawnPlayer: TD3Player;
    procedure CheckGiveFails(const AStatName, AValue: AnsiString);
  public
    /// <summary>A rig with a player def, the kinds of ammo and two weapons</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LeMunizioniDovrebberoEssereLimitateDalMassimoDelGiocatore;
    [Test]
    procedure SenzaChiaveMaxNonDovrebbePrendereMunizioni;
    [Test]
    procedure UnTipoDiMunizioniSconosciutoDovrebbeDareErrore;
    [Test]
    procedure UnTipoDiMunizioniFuoriIntervalloDovrebbeDareErrore;
    [Test]
    procedure SenzaAmmoTypesDovrebbeDareErrore;
    [Test]
    procedure UnElencoDiArmiDovrebbePrenderleTutte;
    [Test]
    procedure UnArmaGiaPresaNonDovrebbeEssereRipresa;
    [Test]
    procedure UnNomeVuotoDovrebbeValereIlPrimoPostoLibero;
    [Test]
    procedure UnArmaSconosciutaDovrebbeDareErrore;
    [Test]
    procedure ConNoWeaponsDovrebbePrendereSoloIPugni;
    [Test]
    procedure InclipDovrebbeImpostareIlCaricatoreDellArma;
    [Test]
    procedure UnGiocatoreMortoNonDovrebbePrendereNulla;
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

procedure TTestD3GameInventory.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('player_test', ['spawnclass', 'idPlayer', 'max_ammo_bullets', '50', 'max_ammo_far', '10',
    'def_weapon0', 'weapon_fists', 'def_weapon1', 'weapon_pistol', 'def_weapon2', 'weapon_shotgun']);
  FRig.World.AddDef('weapon_pistol', ['ammoType', 'ammo_bullets']);
  FRig.World.AddDef('worldspawn', ['spawnclass', 'idWorldspawn']);
end;

procedure TTestD3GameInventory.TearDown;
begin
  FRig.Free;
end;

function TTestD3GameInventory.SpawnPlayer: TD3Player;
begin
  Result := TD3Player(FRig.Spawn(['classname', 'player_test', 'name', 'p1']));
end;

procedure TTestD3GameInventory.CheckGiveFails(const AStatName, AValue: AnsiString);
var
  LPlayer: TD3Player;
  LStatName: AnsiString;
  LValue: AnsiString;
begin
  LPlayer := SpawnPlayer;
  LStatName := AStatName;
  LValue := AValue;
  Assert.WillRaise(
    procedure
    begin
      LPlayer.Give(LStatName, LValue);
    end, ED3GameException);
end;

procedure TTestD3GameInventory.LeMunizioniDovrebberoEssereLimitateDalMassimoDelGiocatore;
var
  LPlayer: TD3Player;
begin
  FRig.World.AddDef('ammo_types', ['ammo_bullets', '1']);
  LPlayer := SpawnPlayer;
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '20'));
  Assert.AreEqual(20, LPlayer.Inventory.AmmoCount(1));
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '100'));
  Assert.AreEqual(50, LPlayer.Inventory.AmmoCount(1));
  Assert.IsFalse(LPlayer.Give('ammo_bullets', '1'), 'at the limit');
end;

procedure TTestD3GameInventory.SenzaChiaveMaxNonDovrebbePrendereMunizioni;
var
  LPlayer: TD3Player;
begin
  FRig.World.AddDef('ammo_types', ['ammo_cells', '2']);
  LPlayer := SpawnPlayer;
  Assert.IsFalse(LPlayer.Give('ammo_cells', '20'));
  Assert.AreEqual(0, LPlayer.Inventory.AmmoCount(2));
end;

procedure TTestD3GameInventory.UnTipoDiMunizioniSconosciutoDovrebbeDareErrore;
begin
  FRig.World.AddDef('ammo_types', ['ammo_bullets', '1']);
  CheckGiveFails('ammo_unknown', '1');
end;

procedure TTestD3GameInventory.UnTipoDiMunizioniFuoriIntervalloDovrebbeDareErrore;
begin
  FRig.World.AddDef('ammo_types', ['ammo_far', '16']);
  CheckGiveFails('ammo_far', '1');
end;

procedure TTestD3GameInventory.SenzaAmmoTypesDovrebbeDareErrore;
begin
  CheckGiveFails('ammo_bullets', '1');
end;

procedure TTestD3GameInventory.UnElencoDiArmiDovrebbePrenderleTutte;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol,weapon_shotgun'));
  Assert.IsTrue(LPlayer.Inventory.HasWeapon(1));
  Assert.IsTrue(LPlayer.Inventory.HasWeapon(2));
  Assert.AreEqual(6, LPlayer.Inventory.Weapons);
end;

procedure TTestD3GameInventory.UnArmaGiaPresaNonDovrebbeEssereRipresa;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.IsFalse(LPlayer.Give('weapon', 'weapon_pistol'));
end;

procedure TTestD3GameInventory.UnNomeVuotoDovrebbeValereIlPrimoPostoLibero;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsTrue(LPlayer.Give('weapon', ''));
  Assert.IsTrue(LPlayer.Inventory.HasWeapon(3));
end;

procedure TTestD3GameInventory.UnArmaSconosciutaDovrebbeDareErrore;
begin
  // the comparison of the names is case sensitive
  CheckGiveFails('weapon', 'Weapon_Pistol');
end;

procedure TTestD3GameInventory.ConNoWeaponsDovrebbePrendereSoloIPugni;
var
  LPlayer: TD3Player;
begin
  FRig.Spawn(['classname', 'worldspawn', 'name', 'world', 'no_Weapons', '1']);
  LPlayer := SpawnPlayer;
  Assert.IsFalse(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_fists'));
  Assert.AreEqual(1, LPlayer.Inventory.Weapons);
end;

procedure TTestD3GameInventory.InclipDovrebbeImpostareIlCaricatoreDellArma;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.AreEqual(-1, LPlayer.Inventory.ClipAmmo(1));
  Assert.IsTrue(LPlayer.Give('inclip_ammo_bullets', '12'));
  Assert.AreEqual(12, LPlayer.Inventory.ClipAmmo(1));
end;

type
  // the health of a player, protected in the entity
  TD3PlayerHealth = class(TD3Player);

procedure TTestD3GameInventory.UnGiocatoreMortoNonDovrebbePrendereNulla;
var
  LPlayer: TD3Player;
begin
  LPlayer := TD3Player(FRig.Spawn(['classname', 'player_test', 'name', 'p1']));
  // the spawn gives at least 25 of health under skill 2 (idPlayer::Spawn): the player dies after it
  TD3PlayerHealth(LPlayer).ChangeHealth(0);
  Assert.IsFalse(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.AreEqual(0, LPlayer.Inventory.Weapons);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameInventory);

end.
