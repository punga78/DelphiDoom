{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the weapon entity of the     }
{  player in a game of the composition root (synthetic data): the error of     }
{  idPlayer::Init without ammo_types, the weapon that goes with its player     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerWeaponEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>TD3PlayerWeapons with the class idWeapon of the composition root; the expected values are read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerWeaponEntity = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure Compose(const ADecls: AnsiString);
    procedure FreeLocalPlayer;
  public
    /// <summary>The files of a map with a player start</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaAmmoTypesDovrebbeFermareIlGioco;
    [Test]
    procedure IlGiocatoreDovrebbeAvereLArmaEIlSuoModello;
    [Test]
    procedure LArmaDovrebbeAndarseneColGiocatoreSenzaToccareLaMemoriaLiberata;
    /// <summary>idPlayer::Restore zeroes usercmd.flags and oldFlags</summary>
    [Test]
    procedure UnImpulsoGiaEseguitoNonDovrebbeRipetersiDopoIlCaricamento;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.D3Game.TestUsercmds, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData,
  DelphiDoom.Tests.D3Game.FreedInstancePoison;

const
  SMapName = 'maps/a';
  SWeaponName = 'player1_weapon';
  SWorldModelName = 'player1_weapon_worldmodel';
  // the entityDefs of TD3SyntheticData.DECLS without ammo_types
  SDeclsWithoutAmmoTypes: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10;

procedure TTestD3GamePlayerWeaponEntity.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GamePlayerWeaponEntity.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePlayerWeaponEntity.Compose(const ADecls: AnsiString);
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
end;

procedure TTestD3GamePlayerWeaponEntity.FreeLocalPlayer;
var
  LPlayer: TD3Entity;
begin
  // in a method of its own: nothing of the player stays in a temporary of the test method
  LPlayer := FComposition.Game.GetLocalPlayer;
  Assert.IsNotNull(LPlayer, 'the local player');
  Assert.IsFalse(FComposition.Game.IsShuttingDown, 'not while the map goes');
  LPlayer.Free;
end;

procedure TTestD3GamePlayerWeaponEntity.SenzaAmmoTypesDovrebbeFermareIlGioco;
begin
  Compose(SDeclsWithoutAmmoTypes);
  // idPlayer::Init -> RestorePersistantInfo -> idWeapon::GetAmmoNameForNum -> gameLocal.Error
  Assert.WillRaiseWithMessage(
    procedure
    begin
      FComposition.Loader.LoadMap(SMapName);
    end, ED3GameException, 'Could not find entity definition for ''ammo_types''' + #10);
end;

procedure TTestD3GamePlayerWeaponEntity.IlGiocatoreDovrebbeAvereLArmaEIlSuoModello;
var
  LWeapon: TD3Entity;
begin
  Compose(TD3SyntheticData.DECLS);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LWeapon := FComposition.Game.FindEntity(SWeaponName);
  Assert.IsNotNull(LWeapon, FLog.Entries.Text);
  Assert.IsTrue(LWeapon is TD3Weapon, LWeapon.ClassName);
  Assert.IsNotNull(FComposition.Game.FindEntity(SWorldModelName), 'the world model');
end;

procedure TTestD3GamePlayerWeaponEntity.LArmaDovrebbeAndarseneColGiocatoreSenzaToccareLaMemoriaLiberata;
begin
  Compose(TD3SyntheticData.DECLS);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  Assert.IsNotNull(FComposition.Game.FindEntity(SWeaponName), FLog.Entries.Text);
  // ~idPlayer outside MapClear frees the weapon entity; a release of its interface after the Free reads the poison
  TD3FreedInstancePoison.Start(TD3Weapon);
  try
    FreeLocalPlayer;
  finally
    TD3FreedInstancePoison.Stop;
  end;
  Assert.IsNull(FComposition.Game.FindEntity(SWeaponName), 'the weapon goes with the player');
  Assert.IsNull(FComposition.Game.FindEntity(SWorldModelName), 'and its world model');
end;

procedure TTestD3GamePlayerWeaponEntity.UnImpulsoGiaEseguitoNonDovrebbeRipetersiDopoIlCaricamento;
var
  LRestored: TD3GameComposition;
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
  LPlayer: TD3Player;
begin
  FFiles.SetFile('maps/a.map', AnsiString(StringReplace(string(TD3MapRig.MapText(True)),
    '"classname" "worldspawn"', '"classname" "worldspawn"'#10'"no_Weapons" "1"', [])));
  Compose(TD3SyntheticData.DECLS);
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LPlayer := FComposition.Game.GetLocalPlayer as TD3Player;
  Assert.IsTrue(LPlayer.Weapons.HiddenWeapon, 'no_Weapons hides the weapon');
  // impulse 0 raises the fists: the synthetic usercmds flip UCF_IMPULSE_SEQUENCE
  FComposition.TestUsercmds.SendImpulse(0);
  FComposition.Runner.RunFrame(1);
  Assert.IsFalse(LPlayer.Weapons.HiddenWeapon, 'the impulse raises the weapon');
  LStream := TMemoryStream.Create;
  LRestored := nil;
  try
    LSaver := FComposition.CreateSaveGame;
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    LRestored := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
    LRestored.Loader.LoadMap(SMapName);
    LSaver := LRestored.CreateSaveGame;
    try
      LStream.Position := 0;
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
    LPlayer := LRestored.Game.GetLocalPlayer as TD3Player;
    // the usercmds of the new composition start with no sequence bit, as those of a new process
    LRestored.Runner.RunFrame(1);
    LRestored.Runner.RunFrame(1);
    Assert.IsFalse(LPlayer.Weapons.HiddenWeapon, 'the impulse of before the save is not performed again');
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerWeaponEntity);

end.
