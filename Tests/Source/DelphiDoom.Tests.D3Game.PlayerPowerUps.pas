{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the powerups of the player   }
{                                                                              }
{  TD3PlayerPowerUps alone, and idPlayer::GivePowerUp, ClearPowerup,           }
{  UpdatePowerUps and the berserk and mega stats of idInventory::Give on a     }
{  game with fakes. Expected values worked out by hand from Player.cpp: no C++ }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerPowerUps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.WorldRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerPowerUps = class
  strict private
    FRig: TD3WorldRig;
    function SpawnPlayer: TD3Player;
    function HasTrace(const AText: string): Boolean;
  public
    /// <summary>A rig with the defs of the powerups and a player with two weapon slots</summary>
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>idInventory::GivePowerUp: the bit, the end time, the time of the def for a duration of 0</summary>
    [Test]
    procedure IlPowerupDovrebbeFinireDopoLaSuaDurata;
    /// <summary>ClearPowerup and ClearPowerUps clear the bit and the end time</summary>
    [Test]
    procedure ClearDovrebbeTogliereBitETempo;
    /// <summary>The bits and the end times go through the save</summary>
    [Test]
    procedure DovrebbeSalvareERimettereIPowerup;
    /// <summary>The berserk makes the fists the ideal weapon and ends at its time</summary>
    [Test]
    procedure IlBerserkDovrebbeScegliereIPugniEFinire;
    /// <summary>The adrenaline fills the stamina</summary>
    [Test]
    procedure LAdrenalinaDovrebbeRiempireLaStamina;
    /// <summary>The megahealth is not in the inventory: the health is inv_health of powerup_megahealth</summary>
    [Test]
    procedure LaMegasaluteDovrebbeDareLaSaluteDellaDef;
    /// <summary>A powerup out of range warns and gives nothing</summary>
    [Test]
    procedure UnPowerupFuoriIntervalloDovrebbeAvvisare;
    /// <summary>The stats berserk and mega of idInventory::Give set the bit only (idInventory::GivePowerUp)</summary>
    [Test]
    procedure LeStatisticheBerserkEMegaDovrebberoDareSoloIlBit;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.PlayerPowerUps, DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3GamePlayerPowerUps.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('ammo_types', ['ammo_none', '0', 'ammo_bullets', '1']);
  FRig.World.AddDef('player_test', ['spawnclass', 'idPlayer', 'max_ammo_bullets', '50',
    'def_weapon0', 'weapon_fists', 'def_weapon1', 'weapon_pistol']);
  FRig.World.AddDef('weapon_fists', ['ammoType', '', 'ammoRequired', '0']);
  FRig.World.AddDef('weapon_pistol', ['ammoType', 'ammo_bullets', 'ammoRequired', '1']);
  FRig.World.AddDef('powerup_berserk', ['time', '30']);
  FRig.World.AddDef('powerup_megahealth', ['time', '0', 'inv_health', '200']);
  FRig.World.AddDef('worldspawn', ['spawnclass', 'idWorldspawn']);
end;

procedure TTestD3GamePlayerPowerUps.TearDown;
begin
  FRig.Free;
end;

function TTestD3GamePlayerPowerUps.SpawnPlayer: TD3Player;
begin
  Result := TD3Player(FRig.Spawn(['classname', 'player_test', 'name', 'p1']));
end;

function TTestD3GamePlayerPowerUps.HasTrace(const AText: string): Boolean;
var
  LLine: string;
begin
  for LLine in FRig.World.Trace do
    if Pos(AText, LLine) > 0 then
      Exit(True);
  Result := False;
end;

procedure TTestD3GamePlayerPowerUps.IlPowerupDovrebbeFinireDopoLaSuaDurata;
var
  LPowerUps: TD3PlayerPowerUps;
begin
  LPowerUps := TD3PlayerPowerUps.Create;
  try
    LPowerUps.Give(D3_POWERUP_ADRENALINE, 5000, 1000, 99);
    Assert.IsTrue(LPowerUps.Active(D3_POWERUP_ADRENALINE));
    Assert.IsFalse(LPowerUps.Active(D3_POWERUP_BERSERK));
    Assert.AreEqual(6000, LPowerUps.EndTime(D3_POWERUP_ADRENALINE));
    // no duration: the seconds of the def
    LPowerUps.Give(D3_POWERUP_BERSERK, 0, 1000, 30);
    Assert.AreEqual(31000, LPowerUps.EndTime(D3_POWERUP_BERSERK));
    Assert.AreEqual(1 or 8, LPowerUps.Bits);
  finally
    LPowerUps.Free;
  end;
end;

procedure TTestD3GamePlayerPowerUps.ClearDovrebbeTogliereBitETempo;
var
  LPowerUps: TD3PlayerPowerUps;
begin
  LPowerUps := TD3PlayerPowerUps.Create;
  try
    LPowerUps.Give(D3_POWERUP_BERSERK, 100, 0, 0);
    LPowerUps.Give(D3_POWERUP_INVISIBILITY, 200, 0, 0);
    LPowerUps.Clear(D3_POWERUP_BERSERK);
    Assert.IsFalse(LPowerUps.Active(D3_POWERUP_BERSERK));
    Assert.AreEqual(0, LPowerUps.EndTime(D3_POWERUP_BERSERK));
    Assert.IsTrue(LPowerUps.Active(D3_POWERUP_INVISIBILITY));
    LPowerUps.ClearAll;
    Assert.AreEqual(0, LPowerUps.Bits);
    Assert.AreEqual(0, LPowerUps.EndTime(D3_POWERUP_INVISIBILITY));
  finally
    LPowerUps.Free;
  end;
end;

procedure TTestD3GamePlayerPowerUps.DovrebbeSalvareERimettereIPowerup;
var
  LFirst, LRestored: TD3PlayerPowerUps;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LFirst := TD3PlayerPowerUps.Create;
  LRestored := TD3PlayerPowerUps.Create;
  try
    LFirst.Give(D3_POWERUP_INVISIBILITY, 700, 300, 0);
    LFirst.Give(D3_POWERUP_ADRENALINE, 900, 300, 0);
    LFirst.SaveTo(TD3FakeSaveClasses.CreateSave(LStream));
    LRestored.RestoreFrom(TD3FakeSaveClasses.CreateRestore(LStream));
    Assert.AreEqual(LFirst.Bits, LRestored.Bits);
    Assert.AreEqual(1000, LRestored.EndTime(D3_POWERUP_INVISIBILITY));
    Assert.AreEqual(1200, LRestored.EndTime(D3_POWERUP_ADRENALINE));
    Assert.AreEqual(0, LRestored.EndTime(D3_POWERUP_BERSERK));
  finally
    LRestored.Free;
    LFirst.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GamePlayerPowerUps.IlBerserkDovrebbeScegliereIPugniEFinire;
var
  LPlayer: TD3Player;
  LStart: Integer;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Weapons.IdealWeapon := 1;
  LStart := FRig.Game.Time;
  Assert.IsTrue(LPlayer.GivePowerUp(D3_POWERUP_BERSERK, 100));
  Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_BERSERK));
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon, 'the fists');
  Assert.AreEqual(LStart + 100, LPlayer.PowerUps.EndTime(D3_POWERUP_BERSERK));
  // UpdatePowerUps at the end of the think: cleared once the game time reaches the end
  FRig.RunUntil(LStart + 100);
  FRig.Frame;
  Assert.IsFalse(LPlayer.PowerUpActive(D3_POWERUP_BERSERK));
  Assert.AreEqual(0, LPlayer.PowerUps.EndTime(D3_POWERUP_BERSERK));
end;

procedure TTestD3GamePlayerPowerUps.LAdrenalinaDovrebbeRiempireLaStamina;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Movement.Speed.Stamina := 12;
  Assert.IsTrue(LPlayer.GivePowerUp(D3_POWERUP_ADRENALINE, 1000));
  Assert.AreEqual(Single(100), LPlayer.Stamina, 0);
  Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_ADRENALINE));
end;

procedure TTestD3GamePlayerPowerUps.LaMegasaluteDovrebbeDareLaSaluteDellaDef;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsTrue(LPlayer.GivePowerUp(D3_POWERUP_MEGAHEALTH, 1000));
  Assert.AreEqual(200, LPlayer.Health);
  Assert.IsFalse(LPlayer.PowerUpActive(D3_POWERUP_MEGAHEALTH), 'not in the inventory');
end;

procedure TTestD3GamePlayerPowerUps.UnPowerupFuoriIntervalloDovrebbeAvvisare;
var
  LPlayer: TD3Player;
begin
  LPlayer := SpawnPlayer;
  Assert.IsFalse(LPlayer.GivePowerUp(D3_MAX_POWERUPS, 1000));
  Assert.IsTrue(HasTrace('Player given power up 4'), FRig.World.Trace.Text);
  Assert.AreEqual(0, LPlayer.PowerUps.Bits);
end;

procedure TTestD3GamePlayerPowerUps.LeStatisticheBerserkEMegaDovrebberoDareSoloIlBit;
var
  LPlayer: TD3Player;
  LStart: Integer;
begin
  LPlayer := SpawnPlayer;
  LPlayer.Weapons.IdealWeapon := 1;
  LStart := FRig.Game.Time;
  Assert.IsTrue(LPlayer.Give('berserk', '1.5'));
  Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_BERSERK));
  Assert.AreEqual(LStart + 1500, LPlayer.PowerUps.EndTime(D3_POWERUP_BERSERK));
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon, 'no effect of idPlayer::GivePowerUp');
  // mega: the bit of the megahealth, whose def has no time (0 s)
  Assert.IsTrue(LPlayer.Give('mega', '0'));
  Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_MEGAHEALTH));
  Assert.AreEqual(LStart, LPlayer.PowerUps.EndTime(D3_POWERUP_MEGAHEALTH));
  Assert.AreNotEqual(200, LPlayer.Health);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerPowerUps);

end.
