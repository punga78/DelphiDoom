{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the hud of the player in a   }
{  game of the composition root (synthetic data, fakes of the guis): the gui   }
{  of the key hud, the draw after every frame, the health shown after a        }
{  damage, the pickups of the ammo, the weapons and the objectives             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHudGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>TD3Player with TD3PlayerHud in the game of the composition root; expected from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerHudGame = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    procedure Compose(const AWithGuis: Boolean); overload;
    procedure Compose(const AWithGuis: Boolean; const ADecls: AnsiString); overload;
    function LocalPlayer: TD3Player;
    function Shown(const AKey: AnsiString): string;
  public
    /// <summary>The files of a map with a player start</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaGuiDelMotoreIlGiocatoreNonDovrebbeAvereHud;
    [Test]
    procedure LoSpawnDovrebbeCaricareLHudEMandareGliEventiDiSpawn;
    [Test]
    procedure OgniFotogrammaDovrebbeRidisegnareLHud;
    [Test]
    procedure IlDannoDovrebbeCambiareLaSaluteMostrata;
    [Test]
    procedure LeMunizioniPreseDovrebberoMostrareIlNomeDiAmmoNames;
    [Test]
    procedure UnArmaNuovaDovrebbeMandareNewWeaponEWeaponPulse;
    [Test]
    procedure UnObiettivoDelGiocatoreDovrebbeArrivareAllHud;
    /// <summary>
    ///   idPlayer::Event_SelectWeapon ends with UpdateHudWeapon: the pistol chosen by a script (target_enableweapons
    ///   of mc_underground) is the ideal weapon of the hud
    /// </summary>
    [Test]
    procedure LArmaSceltaDalloScriptDovrebbeDiventareQuellaIdealeDellHud;
    /// <summary>SelectWeapon (the impulses 0..12) and NextWeapon (IMPULSE_14) end with UpdateHudWeapon</summary>
    [Test]
    procedure GliImpulsiDelleArmiDovrebberoAggiornareLHud;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  SHud = 'guis/hud.gui';
  // TD3SyntheticData.DECLS with a hud, two weapon slots, the names of the ammo and a damage
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "hud" "guis/hud.gui" "cursor" "guis/cursor.gui" ' +
    '"def_weapon0" "weapon_fists" "def_weapon1" "weapon_pistol" "weapon" "weapon_fists" "current_weapon" "-1" ' +
    '"max_ammo_bullets" "200" "armor" "0" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef ammo_names { "ammo_bullets" "#str_00101" }'#10 +
    'entityDef damage_hud { "damage" "15" }'#10;
  // SDecls with the defs of the two weapons and their cycle keys (no script object: no frame after the choice)
  SWeaponDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "hud" "guis/hud.gui" "cursor" "guis/cursor.gui" ' +
    '"def_weapon0" "weapon_fists" "def_weapon1" "weapon_pistol" "weapon0_cycle" "1" "weapon1_cycle" "1" ' +
    '"weapon" "weapon_fists" "current_weapon" "-1" "max_ammo_bullets" "200" "armor" "0" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef ammo_names { "ammo_bullets" "#str_00101" }'#10 +
    'entityDef weapon_fists { "ammoType" "" "ammoRequired" "0" }'#10 +
    'entityDef weapon_pistol { "ammoType" "ammo_bullets" "ammoRequired" "1" }'#10;

procedure TTestD3GamePlayerHudGame.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis as ID3HudGuis;
  FGuis.AddString('#str_00101', 'Bullets');
end;

procedure TTestD3GamePlayerHudGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FGuisRef := nil;
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePlayerHudGame.Compose(const AWithGuis: Boolean);
begin
  Compose(AWithGuis, SDecls);
end;

procedure TTestD3GamePlayerHudGame.Compose(const AWithGuis: Boolean; const ADecls: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', ADecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  if AWithGuis then
    FComposition.Game.HudGuis := FGuis;
end;

function TTestD3GamePlayerHudGame.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GamePlayerHudGame.Shown(const AKey: AnsiString): string;
begin
  Result := string(LocalPlayer.Hud.Hud.GetStateString(AKey));
end;

procedure TTestD3GamePlayerHudGame.SenzaGuiDelMotoreIlGiocatoreNonDovrebbeAvereHud;
begin
  Compose(False);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  Assert.IsNull(LocalPlayer.Hud);
  Assert.AreEqual(0, FGuis.Lines.Count);
end;

procedure TTestD3GamePlayerHudGame.LoSpawnDovrebbeCaricareLHudEMandareGliEventiDiSpawn;
var
  LEvents: string;
  LIndex: Integer;
begin
  Compose(True);
  FComposition.Loader.LoadMap(SMapName);
  Assert.IsNotNull(LocalPlayer.Hud);
  Assert.IsNotNull(LocalPlayer.Hud.Hud);
  Assert.AreEqual('FIND guis/hud.gui 0 1', FGuis.Lines[0]);
  Assert.AreEqual('guis/hud.gui ACTIVATE 1 0', FGuis.Lines[1]);
  Assert.AreEqual('FIND guis/cursor.gui 0 0', FGuis.Lines[2]);
  LEvents := '';
  for LIndex := 0 to FGuis.Lines.Count - 1 do
    if Pos(SHud + ' EVENT', FGuis.Lines[LIndex]) = 1 then
      LEvents := LEvents + Copy(FGuis.Lines[LIndex], Length(SHud + ' EVENT ') + 1, MaxInt) + ' ';
  // Init (aim_clear), the end of Spawn (itemPickup), UpdateHudWeapon (weaponChange)
  Assert.AreEqual('aim_clear itemPickup weaponChange ', LEvents);
  Assert.AreEqual('guis/hud.gui STATECHANGED 0', FGuis.Lines[FGuis.Lines.Count - 1]);
  Assert.AreEqual('1', Shown('weapon0'), 'the fists are carried');
end;

procedure TTestD3GamePlayerHudGame.OgniFotogrammaDovrebbeRidisegnareLHud;
var
  LIndex: Integer;
begin
  Compose(True);
  FComposition.Loader.LoadMap(SMapName);
  for LIndex := 1 to 3 do
    FComposition.Runner.RunFrame(LIndex);
  Assert.AreEqual(3, LocalPlayer.Hud.Counts.Drawn);
  Assert.AreEqual(3, LocalPlayer.Hud.Counts.CursorDrawn, 'the fists show the crosshair');
  Assert.AreEqual('100', Shown('player_health'));
  Assert.AreEqual('0', Shown('player_armor'));
end;

procedure TTestD3GamePlayerHudGame.IlDannoDovrebbeCambiareLaSaluteMostrata;
var
  LPlayer: TD3Player;
begin
  Compose(True);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LPlayer := LocalPlayer;
  Assert.AreEqual('100', Shown('player_health'));
  LPlayer.Damage(nil, nil, TIdVec3.Create(1, 0, 0), 'damage_hud', 1, -1);
  Assert.IsTrue(LPlayer.Health < 100, 'the player is hurt');
  Assert.AreEqual('100', Shown('player_health'), 'the hud shows it at the next draw');
  FComposition.Runner.RunFrame(2);
  Assert.AreEqual(IntToStr(LPlayer.Health), Shown('player_health'));
end;

procedure TTestD3GamePlayerHudGame.LeMunizioniPreseDovrebberoMostrareIlNomeDiAmmoNames;
var
  LPlayer: TD3Player;
begin
  Compose(True);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LPlayer := LocalPlayer;
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '20'));
  Assert.AreEqual(1, LPlayer.Hud.PickupCount, 'the name of ammo_names is queued');
  FComposition.Runner.RunFrame(2);
  Assert.AreEqual('Bullets', Shown('itemtext1'));
  Assert.AreEqual(1, LPlayer.Hud.EventCount('ammoPulse'));
  Assert.AreEqual(1, LPlayer.Hud.EventCount('itemPickup1'));
  // nothing taken for 0
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '0'));
  FComposition.Runner.RunFrame(3);
  Assert.AreEqual(1, LPlayer.Hud.EventCount('ammoPulse'));
end;

procedure TTestD3GamePlayerHudGame.UnArmaNuovaDovrebbeMandareNewWeaponEWeaponPulse;
var
  LPlayer: TD3Player;
  LIndex: Integer;
begin
  Compose(True);
  // no weapon def in the data: the ideal weapon stays the fists, the hud has the pistol as carried
  FConsole.CVars.SetCVarString('ui_autoSwitch', '0');
  FComposition.Loader.LoadMap(SMapName);
  // lastGiveTime + 1000 < time
  for LIndex := 1 to 70 do
    FComposition.Runner.RunFrame(LIndex);
  LPlayer := LocalPlayer;
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.AreEqual(1, LPlayer.Hud.EventCount('newWeapon'));
  Assert.AreEqual('1', Shown('newWeapon'));
  FComposition.Runner.RunFrame(71);
  Assert.AreEqual(1, LPlayer.Hud.EventCount('weaponPulse'));
  Assert.AreEqual('1', Shown('weapon1'), 'the pistol is carried');
end;

procedure TTestD3GamePlayerHudGame.UnObiettivoDelGiocatoreDovrebbeArrivareAllHud;
var
  LPlayer: TD3Player;
begin
  Compose(True);
  FComposition.Loader.LoadMap(SMapName);
  LPlayer := LocalPlayer;
  LPlayer.GiveObjective('title', 'text', '');
  LPlayer.CompleteObjective('title');
  LPlayer.ShowTip('tip title', 'tip text', False);
  Assert.AreEqual(2, LPlayer.Hud.EventCount('newObjective'));
  Assert.AreEqual(2, LPlayer.Hud.EventCount('newObjectiveComplete'));
  Assert.AreEqual(1, LPlayer.Hud.EventCount('tipWindowUp'));
  Assert.AreEqual('tip text', Shown('tip'));
  Assert.AreEqual(0, LPlayer.Journal.Objectives.Count, 'the journal too');
end;

procedure TTestD3GamePlayerHudGame.LArmaSceltaDalloScriptDovrebbeDiventareQuellaIdealeDellHud;
var
  LPlayer: TD3Player;
  LChanges: Integer;
begin
  Compose(True, SWeaponDecls);
  FComposition.Loader.LoadMap(SMapName);
  LPlayer := LocalPlayer;
  // the fists and the pistol carried, the fists ideal (the end of Spawn of a map with no_Weapons)
  LPlayer.Inventory.SetWeapons(1 or 2);
  LPlayer.Weapons.IdealWeapon := 0;
  LChanges := LPlayer.Hud.EventCount('weaponChange');
  LPlayer.Weapons.SelectWeaponByName('weapon_pistol');
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
  Assert.AreEqual('1', Shown('weapon0'), 'the fists are carried');
  Assert.AreEqual('2', Shown('weapon1'), 'the pistol is the ideal weapon');
  Assert.AreEqual(LChanges + 1, LPlayer.Hud.EventCount('weaponChange'));
  // not carried: the warning and no update
  LPlayer.Weapons.SelectWeaponByName('weapon_shotgun');
  Assert.AreEqual(LChanges + 1, LPlayer.Hud.EventCount('weaponChange'));
end;

procedure TTestD3GamePlayerHudGame.GliImpulsiDelleArmiDovrebberoAggiornareLHud;
var
  LPlayer: TD3Player;
  LChanges: Integer;
begin
  Compose(True, SWeaponDecls);
  FComposition.Loader.LoadMap(SMapName);
  LPlayer := LocalPlayer;
  LPlayer.Inventory.SetWeapons(1 or 2);
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '10'));
  LChanges := LPlayer.Hud.EventCount('weaponChange');
  LPlayer.Weapons.PerformImpulse(1);
  Assert.AreEqual('2', Shown('weapon1'), 'SelectWeapon');
  Assert.AreEqual(LChanges + 1, LPlayer.Hud.EventCount('weaponChange'));
  // IMPULSE_14: the next weapon after the pistol is the fists
  LPlayer.Weapons.PerformImpulse(14);
  Assert.AreEqual('2', Shown('weapon0'), 'NextWeapon');
  Assert.AreEqual('1', Shown('weapon1'));
  Assert.AreEqual(LChanges + 2, LPlayer.Hud.EventCount('weaponChange'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerHudGame);

end.
