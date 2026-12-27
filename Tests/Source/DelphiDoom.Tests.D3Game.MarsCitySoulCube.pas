{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the soul cube of the player  }
{  on mars_city1 (the real data)                                               }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The intro is          }
{  cancelled, the player takes the pistol and the soul cube, a zombie is       }
{  spawned in front of him (spawn) and the cube is fired at it; a second       }
{  zombie is shot dead with the pistol and gives a soul back.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCitySoulCube;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.Engine,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Projectile.SoulCube;

type
  /// <summary>
  ///   The soul cube with its real script, model and def (projectile_soulblast): it seeks the zombie the player aims
  ///   at, kills it, comes back and frees the weapon; a kill with the pistol gives a soul (AddAIKill), a kill of the
  ///   cube does not
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCitySoulCube = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure Start;
    procedure RunFrames(const ACount: Integer);
    function Player: TD3Player;
    procedure Command(const AText: AnsiString);
    procedure Give(const AItem: AnsiString);
    procedure RaiseWeapon(const ASlot: Integer);
    procedure Aim(const APoint: TIdVec3);
    function Spawn(const AName: AnsiString): TD3Entity;
    function FindCube: TD3SoulCubeMissile;
    function Souls: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The cube kills the zombie in front of the player without giving a soul back, returns, hides and frees the
    ///   weapon; then a zombie shot dead with the pistol gives one soul
    /// </summary>
    [Test]
    procedure IlCuboDovrebbeUccidereTornareERicaricarsiConLeUccisioni;
    /// <summary>
    ///   The attack pressed on the first frame the cube is ready (the frame after the last one of the raise): the
    ///   script goes to Fire on that frame and the cube flies on the 59th frame counted from it, when the animation
    ///   reaches the frame command <c>frame 23 object_call Launch</c> of <c>fire</c> (fire.md5anim at 24 fps: index
    ///   22, 916.7 ms, the 58th frame of 16 ms after playAnim); <c>soulCubeNotReady</c> on every one of the 59 frames,
    ///   as FireWeapon of the original succeeds while the attack is held and the weapon is ready
    /// </summary>
    [Test]
    procedure IlCuboDovrebbePartireAlComandoDiLancioDellAnimazione;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.SysCmds.Spawn,
  DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.Doom3.Types,
  DelphiDoom.D3Game.Weapon, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SZombie = 'monster_zombie_maint';
  SVictim = 'dd_soulcube_victim';
  SSecond = 'dd_soulcube_second';
  // the slots and the ammo of player_doommarine
  PISTOL_SLOT = 1;
  SOULCUBE_SLOT = 9;
  AMMO_SOULS = 6;
  START_FRAMES = 100;
  RAISE_FRAMES = 240;
  FIRE_FRAMES = 240;
  HOLD_FRAMES = 120;
  IDLE_FRAMES = 10;
  FLIGHT_FRAMES = 1200;
  FIGHT_FRAMES = 1500;
  // the cube goes 2 s after its return
  REMOVE_FRAMES = 140;

class function TTestD3GameMarsCitySoulCube.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3GameMarsCitySoulCube.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameMarsCitySoulCube.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameMarsCitySoulCube.Start;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255soulcube' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  FOutput := TStringBuilder.Create;
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := FBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', SMap]);
  TD3MarsCityIntro.Cancel(FEngine);
  RunFrames(START_FRAMES);
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);
end;

procedure TTestD3GameMarsCitySoulCube.RunFrames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FEngine.RunFrame;
end;

function TTestD3GameMarsCitySoulCube.Player: TD3Player;
begin
  Assert.IsTrue(FEngine.Game.Game.GetLocalPlayer is TD3Player, 'the player');
  Result := TD3Player(FEngine.Game.Game.GetLocalPlayer);
end;

procedure TTestD3GameMarsCitySoulCube.Command(const AText: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(AText, False);
    if SameText(string(LArgs.Argv(0)), 'spawn') then
      TD3SpawnCommand.Execute(FEngine.Game.Game, LArgs)
    else
      TD3GiveCommand.Execute(FEngine.Game.Game, FEngine.Game.Game, FEngine.Game.Machine.Events, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameMarsCitySoulCube.Give(const AItem: AnsiString);
begin
  Command('give ' + AItem);
  // the item touches its owner with an event posted at 0 ms
  RunFrames(2);
end;

procedure TTestD3GameMarsCitySoulCube.RaiseWeapon(const ASlot: Integer);
var
  LFrame: Integer;
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := Player.Weapons.GetWeapon;
  if Player.Weapons.IdealWeapon <> ASlot then
    Player.Weapons.SelectWeapon(ASlot, False);
  LFrame := 0;
  while (LFrame < RAISE_FRAMES) and not ((Player.Weapons.CurrentWeapon = ASlot) and LWeapon.IsReady) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  Assert.AreEqual(ASlot, Player.Weapons.CurrentWeapon, 'the weapon in the hand');
  Assert.IsTrue(LWeapon.IsReady, Format('weapon %d raised', [ASlot]));
end;

procedure TTestD3GameMarsCitySoulCube.Aim(const APoint: TIdVec3);
var
  LForward: TIdVec3;
begin
  LForward := APoint - Player.View.FirstPersonViewOrigin;
  if LForward.Length < 1 then
    Exit;
  LForward.Normalize;
  Player.ViewAngles := TIdAngles.Create(-LForward.ToPitch, LForward.ToYaw, 0);
end;

function TTestD3GameMarsCitySoulCube.Spawn(const AName: AnsiString): TD3Entity;
begin
  Command('spawn ' + SZombie + ' name ' + AName);
  Result := FEngine.Game.Game.FindEntity(AName);
  Assert.IsTrue(Result is TD3AI, string(AName) + ' spawned');
end;

function TTestD3GameMarsCitySoulCube.FindCube: TD3SoulCubeMissile;
var
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  Result := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FEngine.Game.Game.Entities[LNumber];
    if LEntity is TD3SoulCubeMissile then
      Exit(TD3SoulCubeMissile(LEntity));
  end;
end;

function TTestD3GameMarsCitySoulCube.Souls: Integer;
begin
  Result := Player.Inventory.AmmoCount(AMMO_SOULS);
end;

procedure TTestD3GameMarsCitySoulCube.IlCuboDovrebbeUccidereTornareERicaricarsiConLeUccisioni;
var
  LVictim, LSecond: TD3Entity;
  LCube: TD3SoulCubeMissile;
  LFrame, LLaunchFrame, LKillFrame, LBackFrame, LNumber, LSouls: Integer;
  LHeld: Boolean;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start;
  // the posted selectWeapon of def_weapon1 shows the weapons hidden by no_Weapons
  Give('weapon_pistol');
  RaiseWeapon(PISTOL_SLOT);
  Give('weapon_soulcube');
  Give('ammo');
  RaiseWeapon(SOULCUBE_SLOT);
  // the script of the cube in its idle loop: a fire on the last frame of the raise would see the lowering that the
  // fire asks (SelectWeapon of the weapon before) first, as in the original
  RunFrames(IDLE_FRAMES);
  Assert.AreEqual(5, Souls, 'the souls of give ammo');

  LVictim := Spawn(SVictim);
  // the attack held, then let go, until the cube flies (object_call Launch of the anim fire)
  LCube := nil;
  LFrame := 0;
  while (LFrame < FIRE_FRAMES) and not Assigned(LCube) do
  begin
    Aim((LVictim.GetPhysics.GetAbsBoundsMin + LVictim.GetPhysics.GetAbsBoundsMax) * 0.5);
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LFrame < HOLD_FRAMES);
    FEngine.RunFrame;
    Inc(LFrame);
    LCube := FindCube;
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Assert.IsNotNull(LCube, Format('the cube flies (souls %d, weapon %d, ideal %d, state %s, launched %d)', [Souls,
    Player.Weapons.CurrentWeapon, Player.Weapons.IdealWeapon,
    string(TD3Weapon(Player.Weapons.GetWeapon.GetEntity).Script.State), FEngine.Game.ProjectileStats.GetLaunched]));
  LLaunchFrame := LFrame;
  LNumber := LCube.EntityNumber;
  Assert.IsTrue(LCube.Enemy = LVictim, 'the zombie the player aims at');
  Assert.IsTrue(Player.Weapons.SoulCubeProjectile = LCube, 'the cube of the player');
  Assert.AreEqual(0, Souls, 'the five souls flew with the cube');

  LFrame := 0;
  while (LFrame < FLIGHT_FRAMES) and not LCube.KillPhase do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  Assert.IsTrue(LCube.KillPhase, 'the kill');
  LKillFrame := LFrame;
  Assert.IsTrue(LVictim.Health <= 0, Format('the zombie is dead (%d)', [LVictim.Health]));

  LFrame := 0;
  while (LFrame < FLIGHT_FRAMES) and (LCube.State = TD3ProjectileState.Launched) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  LBackFrame := LFrame;
  Assert.IsTrue(LCube.State = TD3ProjectileState.Fizzled, 'back to the player');
  Assert.IsTrue(LCube.IsHidden, 'hidden');
  Assert.IsNull(Player.Weapons.SoulCubeProjectile, 'the weapon is free again');
  Assert.AreEqual(0, Souls, 'the kill of the cube gives no soul');
  RunFrames(REMOVE_FRAMES);
  Assert.IsNull(FEngine.Game.Game.Entities[LNumber], 'gone 2 s after the return');

  // a kill with the pistol gives a soul back
  RaiseWeapon(PISTOL_SLOT);
  LSecond := Spawn(SSecond);
  LHeld := False;
  LFrame := 0;
  while (LFrame < FIGHT_FRAMES) and (LSecond.Health > 0) do
  begin
    Aim((LSecond.GetPhysics.GetAbsBoundsMin + LSecond.GetPhysics.GetAbsBoundsMax) * 0.5);
    LHeld := not LHeld;
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LHeld);
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  RunFrames(2);
  Assert.IsTrue(LSecond.Health <= 0, 'the second zombie is dead');
  LSouls := Souls;
  System.Writeln(Format('mars_city1: the soul cube flew after %d frames of attack, killed after %d and came back ' +
    'after %d more; the pistol killed the second zombie in %d frames, souls %d', [LLaunchFrame, LKillFrame,
    LBackFrame, LFrame, LSouls]));
  Assert.AreEqual(1, LSouls, 'one soul for the kill of the pistol');
end;

procedure TTestD3GameMarsCitySoulCube.IlCuboDovrebbePartireAlComandoDiLancioDellAnimazione;
const
  // frame 23 of fire.md5anim (24 fps) is the index 22: 22 * 1000 / 24 = 916.7 ms, reached by the 58th frame of 16 ms
  // after the one of playAnim, which is the frame of the press
  LAUNCH_FRAME = 59;
var
  LVictim: TD3Entity;
  LCube: TD3SoulCubeMissile;
  LFrame, LNotReadyBefore: Integer;
  LFirstState: AnsiString;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start;
  Give('weapon_pistol');
  RaiseWeapon(PISTOL_SLOT);
  Give('weapon_soulcube');
  Give('ammo');
  LVictim := Spawn(SVictim);
  // RaiseWeapon stops on the frame the script entered Idle (weaponReady): the attack comes on the next one
  RaiseWeapon(SOULCUBE_SLOT);
  LNotReadyBefore := Player.Hud.EventCount('soulCubeNotReady');
  LCube := nil;
  LFrame := 0;
  LFirstState := '';
  while (LFrame < FIRE_FRAMES) and not Assigned(LCube) do
  begin
    Aim((LVictim.GetPhysics.GetAbsBoundsMin + LVictim.GetPhysics.GetAbsBoundsMax) * 0.5);
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
    FEngine.RunFrame;
    Inc(LFrame);
    if LFrame = 1 then
      LFirstState := TD3Weapon(Player.Weapons.GetWeapon.GetEntity).Script.State;
    LCube := FindCube;
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  Assert.AreEqual('Fire', string(LFirstState), 'the state of the script on the frame of the press');
  Assert.IsNotNull(LCube, 'the cube flies');
  Assert.AreEqual(LAUNCH_FRAME, LFrame, 'the frame of the launch, counted from the press');
  Assert.AreEqual(LAUNCH_FRAME, Player.Hud.EventCount('soulCubeNotReady') - LNotReadyBefore,
    'soulCubeNotReady on every frame until the launch');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCitySoulCube);

end.
