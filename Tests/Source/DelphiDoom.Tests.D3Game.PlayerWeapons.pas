{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the slots and the change of  }
{  weapon of a player (idPlayer::SelectWeapon, NextWeapon, PrevWeapon,         }
{  NextBestWeapon, Event_SelectWeapon) and the ammo and weapon part of         }
{  idInventory::RestoreInventory, on a game with fakes and synthetic           }
{  entityDefs (no class idWeapon: there is no weapon entity)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.WorldRig;

type
  /// <summary>TD3PlayerWeapons and the new parts of TD3Inventory; the expected values are read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerWeapons = class
  strict private
    FRig: TD3WorldRig;
    function SpawnPlayer: TD3Player;
    function HasTrace(const AText: string): Boolean;
  public
    /// <summary>A rig with the kinds of ammo, a player with four slots and their entityDefs</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SlotForWeaponDovrebbeTrovareIlPostoDelNome;
    [Test]
    procedure UnArmaPresaDovrebbeDiventareQuellaIdeale;
    [Test]
    procedure SelectWeaponDovrebbeScegliereSoloUnArmaPosseduta;
    [Test]
    procedure SelectWeaponSenzaMunizioniDovrebbeRichiedereAllowEmpty;
    [Test]
    procedure SelectWeaponConNoWeaponsDovrebbeDareIPugni;
    [Test]
    procedure NextWeaponDovrebbeSaltareIPostiSenzaCycle;
    [Test]
    procedure PrevWeaponDovrebbeGirareAllIndietro;
    [Test]
    procedure NextBestWeaponDovrebbeScegliereLaMiglioreConMunizioni;
    [Test]
    procedure LImpulsoDovrebbeScegliereIlPosto;
    [Test]
    procedure SelectWeaponByNameDovrebbeAvvisareSeNonLaPorta;
    [Test]
    procedure RestoreDovrebbeLeggereMunizioniEArmiDelleChiavi;
    [Test]
    procedure AmmoNameDovrebbeDareIlNomeDelNumero;
    [Test]
    procedure HasAmmoForWeaponDovrebbeUsareAmmoRequired;
    [Test]
    procedure SenzaClasseIdWeaponNonDovrebbeEsserciUnArma;
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.Types;

procedure TTestD3GamePlayerWeapons.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('ammo_types', ['ammo_none', '0', 'ammo_bullets', '1', 'ammo_shells', '2']);
  FRig.World.AddDef('player_test', ['spawnclass', 'idPlayer', 'max_ammo_bullets', '50', 'max_ammo_shells', '20',
    'def_weapon0', 'weapon_fists', 'weapon0_cycle', '1', 'weapon0_allowempty', '1',
    'def_weapon1', 'weapon_pistol', 'weapon1_cycle', '1', 'weapon1_best', '1',
    'def_weapon2', 'weapon_shotgun', 'weapon2_cycle', '1', 'weapon2_best', '1',
    'def_weapon3', 'weapon_pda', 'weapon3_cycle', '0', 'weapon3_allowempty', '1']);
  FRig.World.AddDef('weapon_fists', ['ammoType', '', 'ammoRequired', '0']);
  FRig.World.AddDef('weapon_pistol', ['ammoType', 'ammo_bullets', 'ammoRequired', '1']);
  FRig.World.AddDef('weapon_shotgun', ['ammoType', 'ammo_shells', 'ammoRequired', '2']);
  FRig.World.AddDef('weapon_pda', ['ammoType', '', 'ammoRequired', '0']);
  FRig.World.AddDef('worldspawn', ['spawnclass', 'idWorldspawn']);
end;

procedure TTestD3GamePlayerWeapons.TearDown;
begin
  FRig.Free;
end;

function TTestD3GamePlayerWeapons.SpawnPlayer: TD3Player;
begin
  Result := TD3Player(FRig.Spawn(['classname', 'player_test', 'name', 'p1']));
end;

function TTestD3GamePlayerWeapons.HasTrace(const AText: string): Boolean;
var
  LLine: string;
begin
  for LLine in FRig.World.Trace do
    if Pos(AText, LLine) > 0 then
      Exit(True);
  Result := False;
end;

procedure TTestD3GamePlayerWeapons.SlotForWeaponDovrebbeTrovareIlPostoDelNome;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.AreEqual(2, LPlayer.Weapons.SlotForWeapon('weapon_shotgun'));
  Assert.AreEqual(-1, LPlayer.Weapons.SlotForWeapon('weapon_bfg'));
  // idStr::Cmp: the case counts
  Assert.AreEqual(-1, LPlayer.Weapons.SlotForWeapon('Weapon_Shotgun'));
end;

procedure TTestD3GamePlayerWeapons.UnArmaPresaDovrebbeDiventareQuellaIdeale;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.AreEqual(-1, LPlayer.Weapons.IdealWeapon);
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol,weapon_shotgun'));
  // ui_autoSwitch: the last one taken
  Assert.AreEqual(2, LPlayer.Weapons.IdealWeapon);
  // already carried: nothing changes
  LPlayer.Weapons.IdealWeapon := 0;
  Assert.IsFalse(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.SelectWeaponDovrebbeScegliereSoloUnArmaPosseduta;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Give('ammo_bullets', '10');
  LPlayer.Weapons.SelectWeapon(1, False);
  Assert.AreEqual(-1, LPlayer.Weapons.IdealWeapon, 'not carried');
  LPlayer.Weapons.SelectWeapon(1, True);
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon, 'forced');
  LPlayer.Weapons.SelectWeapon(16, True);
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon, 'out of range');
end;

procedure TTestD3GamePlayerWeapons.SelectWeaponSenzaMunizioniDovrebbeRichiedereAllowEmpty;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Inventory.SetWeapons(7);
  LPlayer.Weapons.IdealWeapon := 0;
  // the shotgun has no shells and no weapon2_allowempty
  LPlayer.Weapons.SelectWeapon(2, False);
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon);
  LPlayer.Give('ammo_shells', '2');
  LPlayer.Weapons.SelectWeapon(2, False);
  Assert.AreEqual(2, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.SelectWeaponConNoWeaponsDovrebbeDareIPugni;
var
  LPlayer: TD3Player;
begin
  FRig.Spawn(['classname', 'worldspawn', 'name', 'world', 'no_Weapons', '1']);
  LPlayer := SpawnPlayer;
  LPlayer.Inventory.SetWeapons(3);
  LPlayer.Give('ammo_bullets', '10');
  Assert.IsFalse(LPlayer.Weapons.HiddenWeapon);
  // the slot of the fists is set by InitWeapons, which needs a weapon entity: with none it is -1 and its key is
  // missing, so nothing is selected; the weapon is hidden and shown again each time
  LPlayer.Weapons.SelectWeapon(1, False);
  Assert.IsTrue(LPlayer.Weapons.HiddenWeapon);
  Assert.IsTrue(HasTrace('Invalid weapon'));
  LPlayer.Weapons.SelectWeapon(1, False);
  Assert.IsFalse(LPlayer.Weapons.HiddenWeapon);
end;

procedure TTestD3GamePlayerWeapons.NextWeaponDovrebbeSaltareIPostiSenzaCycle;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  // fists, pistol and pda; the pda has no weapon3_cycle
  LPlayer.Inventory.SetWeapons(1 or 2 or 8);
  LPlayer.Give('ammo_bullets', '10');
  LPlayer.Weapons.IdealWeapon := 1;
  LPlayer.Weapons.NextWeapon;
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon, 'past the pda and the empty slots, back to the fists');
  Assert.AreEqual(150, LPlayer.Weapons.WeaponSwitchTime, 'WEAPON_SWITCH_DELAY');
end;

procedure TTestD3GamePlayerWeapons.PrevWeaponDovrebbeGirareAllIndietro;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Inventory.SetWeapons(1 or 2);
  LPlayer.Give('ammo_bullets', '10');
  LPlayer.Weapons.IdealWeapon := 0;
  LPlayer.Weapons.PrevWeapon;
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.NextBestWeaponDovrebbeScegliereLaMiglioreConMunizioni;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Inventory.SetWeapons(1 or 2 or 4);
  LPlayer.Give('ammo_bullets', '10');
  // the shotgun is the best slot from the top, but has one shell for two
  LPlayer.Give('ammo_shells', '1');
  LPlayer.Weapons.NextBestWeapon;
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
  LPlayer.Give('ammo_shells', '1');
  LPlayer.Weapons.NextBestWeapon;
  Assert.AreEqual(2, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.LImpulsoDovrebbeScegliereIlPosto;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Inventory.SetWeapons(1 or 2);
  LPlayer.Give('ammo_bullets', '10');
  LPlayer.Weapons.PerformImpulse(1);
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
  // IMPULSE_14: next weapon
  LPlayer.Weapons.PerformImpulse(14);
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.SelectWeaponByNameDovrebbeAvvisareSeNonLaPorta;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Weapons.SelectWeaponByName('weapon_pistol');
  Assert.IsTrue(HasTrace('p1 is not carrying weapon'));
  LPlayer.Inventory.SetWeapons(2);
  LPlayer.Weapons.HiddenWeapon := True;
  LPlayer.Weapons.SelectWeaponByName('weapon_pistol');
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
  Assert.IsFalse(LPlayer.Weapons.HiddenWeapon);
  Assert.AreEqual('weapon_pistol', string(LPlayer.Weapons.IdealWeaponName));
end;

procedure TTestD3GamePlayerWeapons.RestoreDovrebbeLeggereMunizioniEArmiDelleChiavi;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.SpawnArgs.SetValue('ammo_bullets', '48');
  LPlayer.SpawnArgs.SetValue('weapon_bits', '8');
  LPlayer.Inventory.RestoreAmmoAndWeapons(LPlayer.SpawnArgs, 'weapon_fists,weapon_pistol');
  Assert.AreEqual(48, LPlayer.Inventory.AmmoCount(1));
  Assert.AreEqual(0, LPlayer.Inventory.AmmoCount(2));
  // weapon_bits, then the weapons of the stat
  Assert.AreEqual(8 or 1 or 2, LPlayer.Inventory.Weapons);
  // no ideal weapon from the restore
  Assert.AreEqual(-1, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerWeapons.AmmoNameDovrebbeDareIlNomeDelNumero;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.AreEqual('ammo_shells', string(LPlayer.Inventory.AmmoName(2)));
  Assert.AreEqual('', string(LPlayer.Inventory.AmmoName(9)));
  Assert.AreEqual(20, LPlayer.Inventory.MaxAmmoForAmmoClass('ammo_shells'));
  Assert.AreEqual(0, LPlayer.Inventory.MaxAmmoForAmmoClass(''));
end;

procedure TTestD3GamePlayerWeapons.HasAmmoForWeaponDovrebbeUsareAmmoRequired;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Give('ammo_shells', '5');
  Assert.AreEqual(2, LPlayer.Inventory.HasAmmoForWeapon('weapon_shotgun'));
  // a weapon with no ammo always fires
  Assert.AreEqual(-1, LPlayer.Inventory.HasAmmoForWeapon('weapon_fists'));
  Assert.WillRaise(
    procedure
    begin
      LPlayer.Inventory.HasAmmoForWeapon('weapon_bfg');
    end, ED3GameException);
end;

procedure TTestD3GamePlayerWeapons.SenzaClasseIdWeaponNonDovrebbeEsserciUnArma;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsNull(LPlayer.Weapons.GetWeapon);
  Assert.AreEqual('', string(LPlayer.Weapons.CurrentWeaponName));
  // the previous weapon of no weapon is the one of slot 0
  Assert.AreEqual('weapon_fists', string(LPlayer.Weapons.PreviousWeaponName));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerWeapons);

end.
