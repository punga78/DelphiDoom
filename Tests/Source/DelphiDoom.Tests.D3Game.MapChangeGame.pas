{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the change of map of         }
{  idTarget_EndLevel in a game of the composition root (synthetic data): what  }
{  the player carries to the next map (idPlayer::SavePersistantInfo,           }
{  RestorePersistantInfo) and the new game from the console, which starts      }
{  with nothing                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapChangeGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>The persistent info of the player between two maps; expected values read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMapChangeGame = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure Compose;
    function LocalPlayer: TD3Player;
    procedure EndLevel;
    procedure Settle;
  public
    /// <summary>Two maps: the first with a target_endlevel to the second</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlGiocatoreDovrebbePortareSaluteArmiOggettiEArmaturaNellaMappaSuccessiva;
    [Test]
    procedure UnaNuovaPartitaDallaConsoleDovrebbeRipartireDaiValoriDellEntityDef;
    [Test]
    procedure SavePersistantInfoDovrebbeScrivereLeChiaviDelloOriginale;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SFirstMap = 'maps/a';
  SSecondMap = 'maps/b';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "def_weapon0" "weapon_fists" ' +
    '"def_weapon1" "weapon_pistol" "weapon" "weapon_fists" "current_weapon" "-1" "max_ammo_bullets" "200" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef target_endlevel { "spawnclass" "idTarget_EndLevel" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef damage_hit { "damage" "25" }'#10;
  SEndLevel: AnsiString =
    '{'#10'"classname" "target_endlevel"'#10'"name" "end1"'#10'"origin" "0 0 64"'#10'"nextMap" "b"'#10'}'#10;
  // 1 << slot of the weapons
  FISTS_BIT = 1;
  PISTOL_BIT = 2;
  SETTLE_FRAMES = 10;

procedure TTestD3GameMapChangeGame.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEndLevel);
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameMapChangeGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameMapChangeGame.Compose;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
end;

function TTestD3GameMapChangeGame.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

procedure TTestD3GameMapChangeGame.Settle;
var
  LIndex: Integer;
begin
  for LIndex := 1 to SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameMapChangeGame.EndLevel;
var
  LCommand: AnsiString;
begin
  // idTarget_EndLevel asks for the next map; the session reads the command after the frame, unloads and loads
  FComposition.Game.FindEntity('end1').ProcessEntityEvent(FComposition.Game.GetEvents.Activate, LocalPlayer);
  LCommand := FComposition.SessionCommands.GetSessionCommand;
  Assert.AreEqual(AnsiString('map b'), LCommand);
  FComposition.Loader.UnloadMap;
  FComposition.Loader.LoadMap(SSecondMap);
end;

procedure TTestD3GameMapChangeGame.IlGiocatoreDovrebbePortareSaluteArmiOggettiEArmaturaNellaMappaSuccessiva;
var
  LPlayer: TD3Player;
  LHealthAfterDamage: Integer;
  LArmorAfterGive: Integer;
begin
  Compose;
  FComposition.Loader.LoadMap(SFirstMap);
  Settle;
  LPlayer := LocalPlayer;
  Assert.AreEqual(FISTS_BIT, LPlayer.Inventory.Weapons, 'the weapon of the entityDef');
  LPlayer.Damage(nil, nil, TIdVec3.Create(0, 0, -1), 'damage_hit', 1, -1);
  // the damage goes through the armor of the player (idPlayer::CalcDamagePoints): the carried values are those read here
  LHealthAfterDamage := LPlayer.Health;
  Assert.IsTrue(LHealthAfterDamage < 100, 'the damage was taken');
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol'), 'the pistol');
  Assert.IsTrue(LPlayer.Give('ammo_bullets', '30'), 'the bullets');
  Assert.IsTrue(LPlayer.Give('armor', '20'), 'the armor');
  LArmorAfterGive := LPlayer.Armor;
  LPlayer.GiveInventoryItem('Security Pass');
  EndLevel;

  LPlayer := LocalPlayer;
  Assert.AreEqual(LHealthAfterDamage, LPlayer.Health, 'health');
  Assert.AreEqual(LArmorAfterGive, LPlayer.Armor, 'armor');
  Assert.AreEqual(FISTS_BIT or PISTOL_BIT, LPlayer.Inventory.Weapons, 'weapon_bits and the weapon of the entityDef');
  Assert.AreEqual(30, LPlayer.Inventory.AmmoCount(LPlayer.Inventory.AmmoIndex('ammo_bullets')), 'ammo');
  Assert.IsTrue(LPlayer.FindInventoryItem('Security Pass'), 'the item');
end;

procedure TTestD3GameMapChangeGame.UnaNuovaPartitaDallaConsoleDovrebbeRipartireDaiValoriDellEntityDef;
var
  LPlayer: TD3Player;
  LHealthAfterDamage: Integer;
begin
  Compose;
  FComposition.Loader.LoadMap(SFirstMap);
  Settle;
  LPlayer := LocalPlayer;
  LPlayer.Damage(nil, nil, TIdVec3.Create(0, 0, -1), 'damage_hit', 1, -1);
  LHealthAfterDamage := LPlayer.Health;
  Assert.IsTrue(LHealthAfterDamage < 100, 'the damage was taken');
  LPlayer.GiveInventoryItem('Security Pass');
  EndLevel;
  Assert.AreEqual(LHealthAfterDamage, LocalPlayer.Health, 'carried');
  // map from the console: StartNewGame
  FComposition.Loader.UnloadMap;
  FComposition.Loader.LoadMap(SSecondMap);
  LPlayer := LocalPlayer;
  Assert.AreEqual(100, LPlayer.Health, 'health');
  Assert.AreEqual(50, LPlayer.Armor, 'armor');
  Assert.AreEqual(FISTS_BIT, LPlayer.Inventory.Weapons, 'weapons');
  Assert.IsFalse(LPlayer.FindInventoryItem('Security Pass'), 'no item');
end;

procedure TTestD3GameMapChangeGame.SavePersistantInfoDovrebbeScrivereLeChiaviDelloOriginale;
var
  LInfo: TIdDict;
begin
  Compose;
  FComposition.Loader.LoadMap(SFirstMap);
  Settle;
  LocalPlayer.GiveInventoryItem('Security Pass');
  LInfo := TIdDict.Create;
  try
    LInfo.SetValue('stale', '1');
    LocalPlayer.SavePersistantInfo(LInfo);
    Assert.AreEqual(AnsiString(''), LInfo.GetString('stale'), 'emptied first');
    Assert.AreEqual(50, LInfo.GetInt('armor'));
    Assert.AreEqual(0, LInfo.GetInt('ammo_bullets'));
    Assert.AreEqual(FISTS_BIT, LInfo.GetInt('weapon_bits'));
    Assert.AreEqual(1, LInfo.GetInt('items'));
    Assert.AreEqual(AnsiString('Security Pass'), LInfo.GetString('item_0 inv_name'));
    Assert.AreEqual(100, LInfo.GetInt('health'));
    Assert.AreEqual(LocalPlayer.Weapons.CurrentWeapon, LInfo.GetInt('current_weapon'));
  finally
    LInfo.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMapChangeGame);

end.
