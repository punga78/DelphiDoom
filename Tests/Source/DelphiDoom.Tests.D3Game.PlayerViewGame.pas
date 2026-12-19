{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the view and the user info   }
{  of the player in a game of the composition root (synthetic data): the      }
{  first person view of the tic, the kick of a damage, ui_autoSwitch,          }
{  ui_autoReload and weapon_nightmare                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerViewGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>TD3Player with TD3PlayerView in the game of the composition root; expected values read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerViewGame = class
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
  public
    /// <summary>The files of a map with a player start</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaVistaDelTicDovrebbeEssereLOcchioDelGiocatore;
    [Test]
    procedure IlColpoDovrebbeInclinareLaVistaPerMezzoSecondo;
    [Test]
    procedure ConUiAutoSwitchAccesoUnArmaPresaDovrebbeDiventareIdeale;
    [Test]
    procedure ConUiAutoSwitchSpentoUnArmaPresaNonDovrebbeDiventareIdeale;
    [Test]
    procedure UiAutoReloadDovrebbeVenireDalleUserInfo;
    [Test]
    procedure AllaSkillTreDovrebbeDareLeArmiDiWeaponNightmare;
    [Test]
    procedure AllaSkillUnoDovrebbeDareLeArmiDiWeapon;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.D3Game.PlayerGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  // TD3SyntheticData.DECLS with two weapon slots on the player, the nightmare weapons and a damage that kicks
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "def_weapon0" "weapon_fists" ' +
    '"def_weapon1" "weapon_pistol" "weapon" "weapon_fists" "weapon_nightmare" "weapon_fists,weapon_pistol" ' +
    '"current_weapon" "-1" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef damage_kick { "damage" "1" "kick_time" "400" "kick_amplitude" "1" }'#10;
  // pm_normalviewheight
  EYE_HEIGHT: Single = 68;
  // 1 << slot of the weapons
  FISTS_BIT = 1;
  PISTOL_BIT = 2;

procedure TTestD3GamePlayerViewGame.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GamePlayerViewGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePlayerViewGame.Compose;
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

function TTestD3GamePlayerViewGame.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

procedure TTestD3GamePlayerViewGame.LaVistaDelTicDovrebbeEssereLOcchioDelGiocatore;
var
  LPlayer: TD3Player;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  Compose;
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LPlayer := LocalPlayer;
  Assert.IsTrue(LPlayer.HasRenderViewAt(FComposition.Game.Time), 'the view of the tic');
  LOrigin := LPlayer.GetPhysics.GetOrigin;
  // standing still: GetEyePosition, no bob, no kick, the nodal offsets are 0
  Assert.AreEqual(LOrigin.X, LPlayer.RenderView.Origin.X);
  Assert.AreEqual(LOrigin.Y, LPlayer.RenderView.Origin.Y);
  Assert.AreEqual(Single(LOrigin.Z + EYE_HEIGHT), LPlayer.RenderView.Origin.Z);
  LAxis := TIdRotationConversions.AnglesToMat(LPlayer.ViewAngles);
  Assert.IsTrue(LAxis.Compare(LPlayer.RenderView.Axis, 0), 'the axis of the view angles');
  // g_fov 90 at 4:3
  Assert.AreEqual(Single(90), LPlayer.RenderView.FovX);
  Assert.IsTrue(LPlayer.RenderView.FovY > 0, 'fov_y');
  // the eye is pm_normalviewheight
  Assert.AreEqual(EYE_HEIGHT, LPlayer.View.Bob.EyeHeight);
end;

procedure TTestD3GamePlayerViewGame.IlColpoDovrebbeInclinareLaVistaPerMezzoSecondo;
var
  LPlayer: TD3Player;
  LAxis: TIdMat3;
  LFinish: Integer;
begin
  Compose;
  FComposition.Loader.LoadMap(SMapName);
  FComposition.Runner.RunFrame(1);
  LPlayer := LocalPlayer;
  LPlayer.Damage(nil, nil, TIdVec3.Create(1, 0, 0), 'damage_kick', 1, -1);
  // kickFinishTime = time + g_kickTime * kick_time (in milliseconds as written in the def)
  LFinish := LPlayer.View.Feedback.KickFinishTime;
  Assert.IsTrue(LFinish > FComposition.Game.Time, 'the kick is in progress');
  FComposition.Runner.RunFrame(1);
  LAxis := TIdRotationConversions.AnglesToMat(LPlayer.ViewAngles);
  Assert.IsFalse(LAxis.Compare(LPlayer.RenderView.Axis, 0.001), 'the view is kicked');
  while FComposition.Game.Time < LFinish do
    FComposition.Runner.RunFrame(1);
  FComposition.Runner.RunFrame(1);
  LAxis := TIdRotationConversions.AnglesToMat(LPlayer.ViewAngles);
  Assert.IsTrue(LAxis.Compare(LPlayer.RenderView.Axis, 0), 'the view is back');
end;

procedure TTestD3GamePlayerViewGame.ConUiAutoSwitchAccesoUnArmaPresaDovrebbeDiventareIdeale;
var
  LPlayer: TD3Player;
begin
  Compose;
  FComposition.Loader.LoadMap(SMapName);
  LPlayer := LocalPlayer;
  LPlayer.Weapons.IdealWeapon := 0;
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol'));
  Assert.AreEqual(1, LPlayer.Weapons.IdealWeapon);
end;

procedure TTestD3GamePlayerViewGame.ConUiAutoSwitchSpentoUnArmaPresaNonDovrebbeDiventareIdeale;
var
  LPlayer: TD3Player;
begin
  Compose;
  FConsole.CVars.SetCVarString('ui_autoSwitch', '0');
  FComposition.Loader.LoadMap(SMapName);
  LPlayer := LocalPlayer;
  LPlayer.Weapons.IdealWeapon := 0;
  Assert.IsTrue(LPlayer.Give('weapon', 'weapon_pistol'), 'the weapon is taken');
  Assert.AreEqual(0, LPlayer.Weapons.IdealWeapon, 'but it is not the ideal one');
end;

procedure TTestD3GamePlayerViewGame.UiAutoReloadDovrebbeVenireDalleUserInfo;
var
  LGame: ID3PlayerGame;
begin
  Compose;
  Assert.IsTrue(Supports(FComposition.Game, ID3PlayerGame, LGame));
  Assert.IsTrue(LGame.GetUserInfoBool(0, 'ui_autoReload', False), 'the default of the cvar');
  FConsole.CVars.SetCVarString('ui_autoReload', '0');
  Assert.IsFalse(LGame.GetUserInfoBool(0, 'ui_autoReload', True), 'set from the console');
end;

procedure TTestD3GamePlayerViewGame.AllaSkillTreDovrebbeDareLeArmiDiWeaponNightmare;
begin
  Compose;
  FConsole.CVars.SetCVarString('g_skill', '3');
  FComposition.Loader.LoadMap(SMapName);
  Assert.AreEqual(FISTS_BIT or PISTOL_BIT, LocalPlayer.Inventory.Weapons);
end;

procedure TTestD3GamePlayerViewGame.AllaSkillUnoDovrebbeDareLeArmiDiWeapon;
begin
  Compose;
  FComposition.Loader.LoadMap(SMapName);
  Assert.AreEqual(FISTS_BIT, LocalPlayer.Inventory.Weapons);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerViewGame);

end.
