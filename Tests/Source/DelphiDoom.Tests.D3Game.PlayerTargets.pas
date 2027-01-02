{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - targets of the player        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerTargets;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.MoverBinary, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   idTarget_RemoveWeapons, idTarget_EnableStamina and idTarget_LevelTrigger on the composed game; expected values
  ///   read from Target.cpp and Player.cpp
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerTargets = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    function LocalPlayer: TD3Player;
    procedure Activate(const AName: AnsiString);
    procedure Settle;
    procedure EndLevel;
    function NextDoorState: TD3MoverState;
  public
    /// <summary>Two maps with the targets; the first is loaded</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The weapon and its ammo go, the fists come up; the other weapon stays</summary>
    [Test]
    procedure RemoveWeaponsDovrebbeTogliereArmaEMunizioniEMostrareIPugni;
    /// <summary>A key that is not a weapon of the player is an error, as idInventory::Drop</summary>
    [Test]
    procedure UnArmaSconosciutaDovrebbeDareErrore;
    /// <summary>0 without <c>enable</c>, the value of the player with it</summary>
    [Test]
    procedure EnableStaminaDovrebbeScrivereLaCVar;
    /// <summary>The door of the second map opens by itself, the trigger for another map does nothing</summary>
    [Test]
    procedure LevelTriggerDovrebbeAttivareLEntitaDellaMappaSuccessiva;
    /// <summary>Without the target the door stays closed</summary>
    [Test]
    procedure SenzaLevelTriggerLaPortaDovrebbeRestareChiusa;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SFirstMap = 'maps/a';
  SSecondMap = 'maps/b';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "def_weapon0" "weapon_fists" ' +
    '"def_weapon1" "weapon_pistol" "def_weapon2" "weapon_shotgun" "weapon" "weapon_fists" "current_weapon" "-1" ' +
    '"max_ammo_bullets" "200" "max_ammo_shells" "50" "pm_stamina" "24" "weapon_bad" "weapon_none" }'#10 +
    'entityDef weapon_fists { "ammoType" "" }'#10 +
    'entityDef weapon_pistol { "ammoType" "ammo_bullets" }'#10 +
    'entityDef weapon_shotgun { "ammoType" "ammo_shells" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef target_removeweapons { "spawnclass" "idTarget_RemoveWeapons" }'#10 +
    'entityDef target_enablestamina { "spawnclass" "idTarget_EnableStamina" }'#10 +
    'entityDef target_leveltrigger { "spawnclass" "idTarget_LevelTrigger" }'#10 +
    'entityDef target_endlevel { "spawnclass" "idTarget_EndLevel" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" "ammo_shells" "2" }'#10;
  STargets: AnsiString =
    '{'#10'"classname" "target_endlevel"'#10'"name" "end1"'#10'"nextMap" "b"'#10'}'#10 +
    '{'#10'"classname" "target_removeweapons"'#10'"name" "remove1"'#10'"weapon1" "def_weapon1"'#10'}'#10 +
    '{'#10'"classname" "target_removeweapons"'#10'"name" "remove_bad"'#10'"weapon1" "weapon_bad"'#10'}'#10 +
    '{'#10'"classname" "target_enablestamina"'#10'"name" "stamina_off"'#10'}'#10 +
    '{'#10'"classname" "target_enablestamina"'#10'"name" "stamina_on"'#10'"enable" "1"'#10'}'#10 +
    '{'#10'"classname" "target_leveltrigger"'#10'"name" "level1"'#10'"levelName" "B"'#10 +
    '"triggerName" "door_far"'#10'}'#10 +
    '{'#10'"classname" "target_leveltrigger"'#10'"name" "level_other"'#10'"levelName" "c"'#10 +
    '"triggerName" "door_far"'#10'}'#10;
  // far from the start: the player does not open it
  SFarDoor: AnsiString =
    '{'#10'"classname" "func_door"'#10'"name" "door_far"'#10'"origin" "-300 300 64"'#10'"size" "8 64 128"'#10 +
    '"angle" "-1"'#10'"wait" "-1"'#10'}'#10;
  SStaminaCVar = 'pm_stamina';
  FISTS_BIT = 1;
  PISTOL_BIT = 2;
  SHOTGUN_BIT = 4;
  STAMINA_OF_PLAYER = 24;
  SETTLE_FRAMES = 10;

procedure TTestD3GamePlayerTargets.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + STargets);
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True) + SFarDoor);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap(SFirstMap);
  Settle;
end;

procedure TTestD3GamePlayerTargets.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GamePlayerTargets.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

procedure TTestD3GamePlayerTargets.Settle;
var
  LIndex: Integer;
begin
  for LIndex := 1 to SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GamePlayerTargets.Activate(const AName: AnsiString);
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName));
  Assert.IsTrue(LEntity.ProcessEntityEvent(FComposition.Game.GetEvents.Activate, LocalPlayer), string(AName));
end;

procedure TTestD3GamePlayerTargets.RemoveWeaponsDovrebbeTogliereArmaEMunizioniEMostrareIPugni;
var
  LPlayer: TD3Player;
begin
  LPlayer := LocalPlayer;
  LPlayer.Give('weapon', 'weapon_pistol');
  LPlayer.Give('weapon', 'weapon_shotgun');
  LPlayer.Give('ammo_bullets', '30');
  LPlayer.Give('ammo_shells', '12');
  LPlayer.Inventory.SetClip(1, 7);
  LPlayer.Weapons.SelectWeapon(2, True);
  Assert.AreEqual(2, LPlayer.Weapons.IdealWeapon, 'before');
  Activate('remove1');
  Assert.AreEqual(FISTS_BIT or SHOTGUN_BIT, LPlayer.Inventory.Weapons, 'weapons');
  Assert.AreEqual(0, LPlayer.Inventory.AmmoCount(1), 'the ammo of the pistol');
  Assert.AreEqual(12, LPlayer.Inventory.AmmoCount(2), 'the ammo of the shotgun');
  Assert.AreEqual(-1, LPlayer.Inventory.ClipAmmo(1), 'the clip of the pistol');
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon, 'the fists');
end;

procedure TTestD3GamePlayerTargets.UnArmaSconosciutaDovrebbeDareErrore;
begin
  Assert.WillRaise(
    procedure
    begin
      Activate('remove_bad');
    end, ED3GameException);
end;

procedure TTestD3GamePlayerTargets.EnableStaminaDovrebbeScrivereLaCVar;
begin
  Activate('stamina_off');
  Assert.AreEqual(Single(0), FConsole.CVars.Find(SStaminaCVar).GetFloat);
  Activate('stamina_on');
  Assert.AreEqual(Single(STAMINA_OF_PLAYER), FConsole.CVars.Find(SStaminaCVar).GetFloat);
end;

// idTarget_EndLevel, then what the session does: the persistent info of the player goes to the second map
procedure TTestD3GamePlayerTargets.EndLevel;
begin
  Activate('end1');
  Assert.AreEqual(AnsiString('map b'), FComposition.SessionCommands.GetSessionCommand);
  FComposition.Loader.UnloadMap;
  FComposition.Loader.LoadMap(SSecondMap);
  Settle;
end;

function TTestD3GamePlayerTargets.NextDoorState: TD3MoverState;
begin
  Result := (FComposition.Game.FindEntity('door_far') as TD3Door).MoverState;
end;

procedure TTestD3GamePlayerTargets.LevelTriggerDovrebbeAttivareLEntitaDellaMappaSuccessiva;
begin
  Activate('level1');
  Assert.AreEqual(1, LocalPlayer.LevelTriggers.Count, 'left to the player');
  EndLevel;
  Assert.AreEqual(1, LocalPlayer.LevelTriggers.Count, 'carried');
  Assert.IsTrue(NextDoorState <> msPos1, 'the door opens by itself');
end;

procedure TTestD3GamePlayerTargets.SenzaLevelTriggerLaPortaDovrebbeRestareChiusa;
begin
  Activate('level_other');
  EndLevel;
  Assert.AreEqual(1, LocalPlayer.LevelTriggers.Count, 'carried');
  Assert.IsTrue(NextDoorState = msPos1, 'another map');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerTargets);

end.
