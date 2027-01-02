{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a game played on the real    }
{  data: fight, take damage, die, restart and go to the next level             }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 and game/mc_underground,   }
{  read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. No console command 'script': the player does what a  }
{  player does (aims, fires, clicks the guis), the test only spawns the        }
{  monsters it fights (spawn), gives the weapons (give) and moves the player   }
{  in front of the exits (Teleport). The restart menu is clicked on its        }
{  window, as -guievents does.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.RealPlay;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.Engine,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

type
  /// <summary>
  ///   What a player does on mars_city1 and mc_underground: fights a monster with the pistol and takes its blows,
  ///   dies, restarts the level from the restart menu, and leaves the level through the gui of its elevator with
  ///   what he carries
  /// </summary>
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameRealPlay = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure Start(const AMap: AnsiString);
    procedure PlayTheIntro;
    procedure RunFrames(const ACount: Integer);
    function Player: TD3Player;
    procedure Command(const AText: AnsiString);
    procedure Give(const AItem: AnsiString);
    procedure RaiseWeapon(const ASlot: Integer);
    procedure Aim(const APoint: TIdVec3);
    function Center(const AEntity: TD3Entity): TIdVec3;
    procedure Fight(const AMonster: AnsiString);
    procedure Die;
    procedure Restart(const AMap: AnsiString);
    procedure ClickGuiOf(const AEntityName: AnsiString);
    procedure LeaveBy(const AEntityName, ANextMap: AnsiString);
    procedure EnableWeapons;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   mars_city1: a zombie spawned in front of the player is shot dead with the pistol and hits the player; a
    ///   turret kills the player; the restart menu starts the level again as it was (health 100, no weapon); the gui
    ///   of the elevator of the exit loads mc_underground with the pistol and the health the player had
    /// </summary>
    [Test]
    procedure SuMarsCity1DovrebbeCombattereMorireRicominciareEPassareAlLivelloDopo;
    /// <summary>
    ///   mc_underground, reached from mars_city1 with the pistol and less health: an imp is fought, the player dies
    ///   and the restart gives back what he brought into the level, not what he had when he died
    /// </summary>
    [Test]
    procedure SuMcUndergroundDovrebbeRicominciareConCioCheIlGiocatoreHaPortato;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Host.Types,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.Session, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.SysCmds.Damage,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.EntityGuiTrace.Intf, DelphiDoom.D3Render.GuiTrace.Intf,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.GuiWindowProbe.Intf;

const
  SPak = 'base\pak000.pk4';
  SMarsCity = 'game/mars_city1';
  SUnderground = 'game/mc_underground';
  SMarsCity2 = 'game/mars_city2';
  // the elevators of the exits: guis/transfer/exit_mars_city1.gui (activate -> trigger_relay_36 ->
  // tim_target_endlevel_1) and guis/transfer/exit_mc_underground.gui (activate -> trigger_relay_92 ->
  // target_endlevel_1)
  SMarsCityExit = 'func_static_4315';
  SUndergroundExit = 'light_51518';
  SRestartGui = 'guis/restart.gui';
  SRestartWindow = 'Restart';
  SMonsterName = 'dd_realplay_monster';
  STurretName = 'dd_realplay_turret';
  // the end of the intro of mars_city1 (trigger_relay_21 -> the camera -> activate of the player start)
  SIntroExit = 'info_player_teleport_1';
  // the camera of the intro freezes the player for 5707 frames
  INTRO_FRAMES = 7000;
  // monster_turret hangs from a ceiling (bounds z -24 .. 0, the joint barrel 32 below the origin): spawned at the feet
  // of the player (Cmd_Spawn_f) its muzzle is under the floor and canHitEnemyFromJoint is false, as in the original
  TURRET_DISTANCE = 80.0;
  TURRET_HEIGHT = 80.0;
  // the slots and the ammo of player_doommarine
  PISTOL_SLOT = 1;
  AMMO_BULLETS = 2;
  START_FRAMES = 100;
  RAISE_FRAMES = 240;
  FIGHT_FRAMES = 1500;
  DEATH_FRAMES = 2000;
  // the restart menu: the button Restart takes events 1.9 s after the gui is activated
  RESTART_MENU_FRAMES = 160;
  LEAVE_FRAMES = 60;
  SWalkOutTrigger = 'trigger_once_74';
  CHECK_FRAMES = 4000;
  WALK_OUT_FRAMES = 120;
  // FOCUS_DISTANCE of idPlayer::UpdateFocus; the grid of the places looked for in front of a gui
  FOCUS_DISTANCE = 80.0;
  GRID_STEP = 16;
  GRID_YAWS = 16;
  GRID_PITCH = 20.0;
  // around the bounds of the entity: a light with the model of an elevator has the bounds of a point at its origin
  GRID_REACH = 160.0;

class function TTestD3GameRealPlay.Base: string;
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

procedure TTestD3GameRealPlay.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameRealPlay.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameRealPlay.Start(const AMap: AnsiString);
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255realplay' + TPath.GetGUIDFileName);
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
  // g_playerScript 1: the player has the model of its animations, the combat model the shots of the monsters hit
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+set',
    'g_playerScript', '1', '+map', AMap]);
  RunFrames(START_FRAMES);
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);
  if AMap = SMarsCity then
    PlayTheIntro;
end;

procedure TTestD3GameRealPlay.PlayTheIntro;
var
  LFrame, LStartFrozen, LFrozen: Integer;
  LExit: TD3Entity;
  LOffset: TIdVec3;
begin
  // the intro is played to its end, as a player sees it: frozen under the camera, then taken to the exit of the intro
  LStartFrozen := Player.Movement.FrozenFrames;
  LFrame := 0;
  repeat
    LFrozen := Player.Movement.FrozenFrames;
    FEngine.RunFrame;
    Inc(LFrame);
  until (LFrame >= INTRO_FRAMES) or ((LFrozen > LStartFrozen) and (Player.Movement.FrozenFrames = LFrozen));
  LExit := FEngine.Game.Game.FindEntity(SIntroExit);
  Assert.IsNotNull(LExit, SIntroExit);
  LOffset := Player.GetPhysics.GetOrigin - LExit.GetPhysics.GetOrigin;
  System.Writeln(Format('%s: the intro ended after %d frames (%d frozen), the player %.1f from %s',
    [string(FEngine.Session.MapName), LFrame, Player.Movement.FrozenFrames - LStartFrozen, LOffset.Length,
    SIntroExit]));
  Assert.IsTrue(Player.Movement.FrozenFrames > LStartFrozen, 'the camera of the intro froze the player');
  Assert.AreEqual(LFrozen, Player.Movement.FrozenFrames, 'the intro ended');
  Assert.IsTrue(LOffset.Length < 1.0, 'the player at the exit of the intro');
  RunFrames(START_FRAMES);
end;

procedure TTestD3GameRealPlay.RunFrames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FEngine.RunFrame;
end;

function TTestD3GameRealPlay.Player: TD3Player;
begin
  Assert.IsTrue(FEngine.Game.Game.GetLocalPlayer is TD3Player, 'the player');
  Result := TD3Player(FEngine.Game.Game.GetLocalPlayer);
end;

procedure TTestD3GameRealPlay.Command(const AText: AnsiString);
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

procedure TTestD3GameRealPlay.Give(const AItem: AnsiString);
begin
  Command('give ' + AItem);
  // the item touches its owner with an event posted at 0 ms
  RunFrames(2);
end;

procedure TTestD3GameRealPlay.RaiseWeapon(const ASlot: Integer);
var
  LFrame: Integer;
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := Player.Weapons.GetWeapon;
  LFrame := 0;
  while (LFrame < RAISE_FRAMES) and not ((Player.Weapons.CurrentWeapon = ASlot) and LWeapon.IsReady) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  Assert.AreEqual(ASlot, Player.Weapons.CurrentWeapon, 'the weapon in the hand');
  Assert.IsTrue(LWeapon.IsReady, Format('weapon %d raised', [ASlot]));
end;

function TTestD3GameRealPlay.Center(const AEntity: TD3Entity): TIdVec3;
begin
  Result := (AEntity.GetPhysics.GetAbsBoundsMin + AEntity.GetPhysics.GetAbsBoundsMax) * 0.5;
end;

procedure TTestD3GameRealPlay.Aim(const APoint: TIdVec3);
var
  LForward: TIdVec3;
begin
  LForward := APoint - Player.View.FirstPersonViewOrigin;
  if LForward.Length < 1 then
    Exit;
  LForward.Normalize;
  // idVec3::ToAngles: the pitch of the angles is the opposite of the elevation of the vector
  Player.ViewAngles := TIdAngles.Create(-LForward.ToPitch, LForward.ToYaw, 0);
end;

procedure TTestD3GameRealPlay.Fight(const AMonster: AnsiString);
var
  LMonster: TD3Entity;
  LFrame, LHealth, LShots, LAmmo: Integer;
  LHeld: Boolean;
begin
  LHealth := Player.Health;
  LAmmo := Player.Inventory.AmmoCount(AMMO_BULLETS) + Player.Weapons.GetWeapon.AmmoInClip;
  Command('spawn ' + AMonster + ' name ' + SMonsterName);
  LMonster := FEngine.Game.Game.FindEntity(SMonsterName);
  Assert.IsTrue(LMonster is TD3AI, string(AMonster) + ' spawned');
  LShots := 0;
  LHeld := False;
  LFrame := 0;
  // the pistol fires on the press of the button: pressed and let go every other frame while the monster lives. The
  // player holds his fire until the first hit: whether the monster lands one before it dies is a matter of luck
  while (LFrame < FIGHT_FRAMES) and (LMonster.Health > 0) do
  begin
    Aim(Center(LMonster));
    LHeld := not LHeld and (Player.Health < LHealth);
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, LHeld);
    FEngine.RunFrame;
    if LHeld then
      Inc(LShots);
    Inc(LFrame);
    // the pistol is empty: more bullets, as a player who picks up a clip
    if (Player.Inventory.AmmoCount(AMMO_BULLETS) = 0) and (Player.Weapons.GetWeapon.AmmoInClip = 0) then
      Command('give ammo');
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  System.Writeln(Format('%s: %s killed in %d frames (%d presses), %d bullets left of %d; the player %d -> %d health',
    [string(FEngine.Session.MapName), string(AMonster), LFrame, LShots, Player.Inventory.AmmoCount(AMMO_BULLETS) +
    Player.Weapons.GetWeapon.AmmoInClip, LAmmo, LHealth, Player.Health]));
  Assert.IsTrue(LMonster.Health <= 0, string(AMonster) + ' killed by the pistol');
  Assert.IsTrue(Player.Health < LHealth, string(AMonster) + ' hit the player');
  Assert.IsTrue(Player.Health > 0, 'the player survives the fight');
end;

procedure TTestD3GameRealPlay.Die;
var
  LFrame: Integer;
  LOrigin: TIdVec3;
begin
  // where Cmd_Spawn_f puts it (80 in front of the player, the yaw of the view), at the height of a ceiling
  LOrigin := Player.GetPhysics.GetOrigin + TIdAngles.Create(0, Player.ViewAngles.Yaw, 0).ToForward * TURRET_DISTANCE +
    TIdVec3.Create(0, 0, TURRET_HEIGHT);
  Command(AnsiString(Format('spawn monster_turret name %s origin "%.2f %.2f %.2f"', [STurretName, LOrigin.X,
    LOrigin.Y, LOrigin.Z], TFormatSettings.Invariant)));
  Assert.IsTrue(FEngine.Game.Game.FindEntity(STurretName) is TD3AI, 'the turret');
  LFrame := 0;
  while (LFrame < DEATH_FRAMES) and (Player.Health > 0) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  Assert.IsTrue(Player.Health <= 0, 'the turret kills the player');
  Assert.IsTrue(Player.DamageRules.Dead, 'AI_DEAD');
  // attack after the minimum respawn time: idPlayer::EvaluateControls tells the session "died"
  LFrame := 0;
  while (LFrame < DEATH_FRAMES) and (FEngine.Session.Status = ssInGame) do
  begin
    FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, Odd(LFrame));
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  System.Writeln(Format('the player died, the session heard %s after %d frames; active gui %s',
    [string(FEngine.Session.GameCommand), LFrame, string(FEngine.SessionMenu.ActiveGuiName)]));
  Assert.AreEqual('died', string(FEngine.Session.GameCommand), 'the session command');
end;

procedure TTestD3GameRealPlay.Restart(const AMap: AnsiString);
var
  LProbe: ID3GuiWindowProbe;
  LCenterX, LCenterY, LCursorX, LCursorY: Single;
  LLoaded: Integer;
begin
  // idSessionLocal::RunGameTic on died: UnloadMap, SetGUI( guiRestartMenu )
  Assert.AreEqual(SRestartGui, string(FEngine.SessionMenu.ActiveGuiName), 'the restart menu');
  RunFrames(RESTART_MENU_FRAMES);
  Assert.IsTrue(Supports(FEngine.SessionMenu.ActiveGui, ID3GuiWindowProbe, LProbe), 'the probe of the gui');
  Assert.IsTrue(LProbe.TryWindowCenter(SRestartWindow, LCenterX, LCenterY), 'the window Restart');
  LProbe.GetCursor(LCursorX, LCursorY);
  LProbe := nil;
  LLoaded := FEngine.SessionSaves.Loaded;
  FEngine.Session.ProcessEvent(TD3SysEvent.Make(SE_MOUSE, Round(LCenterX - LCursorX), Round(LCenterY - LCursorY)));
  FEngine.Session.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 1));
  FEngine.Session.ProcessEvent(TD3SysEvent.Make(SE_KEY, K_MOUSE1, 0));
  RunFrames(2);
  System.Writeln(Format('restart: session %d on %s, active gui ''%s''; %d autosaves written, %d refused, %d loaded',
    [Ord(FEngine.Session.Status), string(FEngine.Session.MapName), string(FEngine.SessionMenu.ActiveGuiName),
    FEngine.SessionSaves.Saved, FEngine.SessionSaves.Refused, FEngine.SessionSaves.Loaded]));
  Assert.AreEqual(1, FEngine.Session.Restarts, 'the restart of the menu');
  // LoadGame of the autosave of the start of the level, not the level loaded again
  Assert.AreEqual(LLoaded + 1, FEngine.SessionSaves.Loaded, 'the autosave loaded');
  Assert.AreEqual(Ord(ssInGame), Ord(FEngine.Session.Status), 'the game runs again');
  Assert.AreEqual('maps/' + string(AMap), string(FEngine.Session.MapName), 'the same map');
  Assert.AreEqual('', string(FEngine.SessionMenu.ActiveGuiName), 'no gui');
  // the restarted map has its intro again (the autosave is of the start of the level)
  if AMap = SMarsCity then
    PlayTheIntro
  else
    RunFrames(START_FRAMES);
  Assert.IsTrue(Player.Health > 0, 'the player lives again');
end;

procedure TTestD3GameRealPlay.ClickGuiOf(const AEntityName: AnsiString);
var
  LEntity: TD3Entity;
  LTrace: ID3EntityGuiTrace;
  LEyeOffset, LMin, LMax, LEye, LForward, LBestEye, LBestForward: TIdVec3;
  LX, LY, LYaw, LPitch: Integer;
  LPoint: TD3GuiPoint;
  LFound: Boolean;
  LAngles: TIdAngles;
begin
  LEntity := FEngine.Game.Game.FindEntity(AEntityName);
  Assert.IsNotNull(LEntity, string(AEntityName));
  Assert.IsFalse(LEntity.IsHidden, string(AEntityName) + ' shown');
  Assert.IsTrue(Supports(FEngine.Game.Game, ID3EntityGuiTrace, LTrace), 'the game traces the guis');
  // where the eye of the player is above its feet
  LEyeOffset := Player.View.FirstPersonViewOrigin - Player.GetPhysics.GetOrigin;
  LMin := LEntity.GetPhysics.GetAbsBoundsMin;
  LMax := LEntity.GetPhysics.GetAbsBoundsMax;
  // the gui surface is looked for from a grid of eyes on the floor of the model and around it: the first ray of
  // the focus distance that hits the middle of a gui (where the buttons of the exits are)
  LFound := False;
  LX := Trunc(LMin.X - GRID_REACH);
  while (LX <= LMax.X + GRID_REACH) and not LFound do
  begin
    LY := Trunc(LMin.Y - GRID_REACH);
    while (LY <= LMax.Y + GRID_REACH) and not LFound do
    begin
      LEye := TIdVec3.Create(LX, LY, LMin.Z + LEyeOffset.Z);
      for LYaw := 0 to GRID_YAWS - 1 do
      begin
        for LPitch := -1 to 1 do
        begin
          LAngles := TIdAngles.Create(LPitch * GRID_PITCH, LYaw * 360.0 / GRID_YAWS, 0);
          LForward := LAngles.ToForward;
          LPoint := LTrace.GuiTrace(LEntity.EntityNumber, LEye, LEye + LForward * (FOCUS_DISTANCE * 0.75));
          if LPoint.IsHit and (LPoint.X > 0.3) and (LPoint.X < 0.7) and (LPoint.Y > 0.3) and (LPoint.Y < 0.7) then
          begin
            LFound := True;
            LBestEye := LEye;
            LBestForward := LForward;
            Break;
          end;
        end;
        if LFound then
          Break;
      end;
      Inc(LY, GRID_STEP);
    end;
    Inc(LX, GRID_STEP);
  end;
  Assert.IsTrue(LFound, string(AEntityName) + ': a place in front of its gui');
  LAngles := TIdAngles.Create(-LBestForward.ToPitch, LBestForward.ToYaw, 0);
  Player.Teleport(LBestEye - LEyeOffset, LAngles, nil);
  RunFrames(2);
  System.Writeln(Format('%s: the player at (%.0f %.0f %.0f) looking at its gui, focus on %s', [string(AEntityName),
    LBestEye.X, LBestEye.Y, LBestEye.Z, BoolToStr(Player.Focus.GuiEntity = LEntity, True)]));
  Assert.IsTrue(Player.Focus.GuiEntity = LEntity, string(AEntityName) + ': the focus on its gui');
  // the click: the press of the attack button with a gui in focus (idPlayer::Weapon_GUI)
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
  FEngine.RunFrame;
  FEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
  FEngine.RunFrame;
end;

procedure TTestD3GameRealPlay.LeaveBy(const AEntityName, ANextMap: AnsiString);
var
  LFrame: Integer;
begin
  ClickGuiOf(AEntityName);
  LFrame := 0;
  while (LFrame < LEAVE_FRAMES) and (FEngine.Session.MapName <> 'maps/' + ANextMap) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  System.Writeln(Format('the gui of %s: session command ''%s'', map %s after %d frames', [string(AEntityName),
    string(FEngine.Session.GameCommand), string(FEngine.Session.MapName), LFrame]));
  Assert.AreEqual('map ' + string(ANextMap), string(FEngine.Session.GameCommand), 'endlevel');
  Assert.AreEqual('maps/' + string(ANextMap), string(FEngine.Session.MapName), 'the next map');
  Assert.AreEqual(Ord(ssInGame), Ord(FEngine.Session.Status), 'the next map runs');
end;

procedure TTestD3GameRealPlay.EnableWeapons;
var
  LFrame: Integer;
begin
  // the player walks out of the elevator of the start of mc_underground: trigger_once_74 activates the guard of the
  // security check (underground_window_security_1, talktrigger), whose paths talk to the player, open the door and
  // enable trigger_once_96 (triggerFirst); the player waits in it and is given his weapons back
  // (target_enableweapons_1: no_Weapons off)
  Player.Teleport(TIdVec3.Create(3696, -1232, 270), Player.ViewAngles, nil);
  // its action comes after its delay (1 s), then it removes itself
  LFrame := 0;
  while (LFrame < WALK_OUT_FRAMES) and Assigned(FEngine.Game.Game.FindEntity(SWalkOutTrigger)) do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  Assert.IsNull(FEngine.Game.Game.FindEntity(SWalkOutTrigger), SWalkOutTrigger + ' touched');
  Player.Teleport(TIdVec3.Create(3692, -996, 240), Player.ViewAngles, nil);
  LFrame := 0;
  while (LFrame < CHECK_FRAMES) and Player.Weapons.HiddenWeapon do
  begin
    FEngine.RunFrame;
    Inc(LFrame);
  end;
  System.Writeln(Format('mc_underground: the security check gave the weapons back after %d frames', [LFrame]));
  Assert.IsFalse(Player.Weapons.HiddenWeapon, 'the weapons given back');
  // the pistol: as the player who takes it with its key
  if Player.Weapons.IdealWeapon <> PISTOL_SLOT then
    Player.Weapons.SelectWeapon(PISTOL_SLOT, False);
  RaiseWeapon(PISTOL_SLOT);
end;

procedure TTestD3GameRealPlay.SuMarsCity1DovrebbeCombattereMorireRicominciareEPassareAlLivelloDopo;
var
  LHealth, LBullets: Integer;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start(SMarsCity);
  Give('weapon_pistol');
  RaiseWeapon(PISTOL_SLOT);
  Fight('monster_zombie_maint');
  Die;
  Restart(SMarsCity);
  Assert.AreEqual(100, Player.Health, 'the health of the start of the level');
  Assert.IsFalse(Player.Inventory.HasWeapon(PISTOL_SLOT), 'no pistol at the start of mars_city1');
  Give('weapon_pistol');
  RaiseWeapon(PISTOL_SLOT);
  LHealth := Player.Health;
  LBullets := Player.Inventory.AmmoCount(AMMO_BULLETS);
  LeaveBy(SMarsCityExit, SUnderground);
  RunFrames(START_FRAMES);
  System.Writeln(Format('mc_underground: health %d (was %d), pistol %s, bullets %d (were %d)', [Player.Health,
    LHealth, BoolToStr(Player.Inventory.HasWeapon(PISTOL_SLOT), True), Player.Inventory.AmmoCount(AMMO_BULLETS),
    LBullets]));
  Assert.AreEqual(LHealth, Player.Health, 'the health carried');
  Assert.IsTrue(Player.Inventory.HasWeapon(PISTOL_SLOT), 'the pistol carried');
  Assert.AreEqual(LBullets, Player.Inventory.AmmoCount(AMMO_BULLETS), 'the bullets carried');
end;

procedure TTestD3GameRealPlay.SuMcUndergroundDovrebbeRicominciareConCioCheIlGiocatoreHaPortato;
var
  LHealth, LBullets: Integer;
  LExit: TD3Entity;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start(SMarsCity);
  Give('weapon_pistol');
  RaiseWeapon(PISTOL_SLOT);
  // the player leaves mars_city1 hurt and with fewer bullets: what he brings is not what a new game gives
  Fight('monster_zombie_maint');
  LeaveBy(SMarsCityExit, SUnderground);
  RunFrames(START_FRAMES);
  LHealth := Player.Health;
  LBullets := Player.Inventory.AmmoCount(AMMO_BULLETS);
  EnableWeapons;
  Fight('monster_demon_imp');
  Die;
  Restart(SUnderground);
  System.Writeln(Format('mc_underground restarted: health %d (brought %d), pistol %s, bullets %d (brought %d)',
    [Player.Health, LHealth, BoolToStr(Player.Inventory.HasWeapon(PISTOL_SLOT), True),
    Player.Inventory.AmmoCount(AMMO_BULLETS), LBullets]));
  Assert.AreEqual(LHealth, Player.Health, 'the health brought into the level');
  Assert.IsTrue(Player.Inventory.HasWeapon(PISTOL_SLOT), 'the pistol brought into the level');
  Assert.AreEqual(LBullets, Player.Inventory.AmmoCount(AMMO_BULLETS), 'the bullets brought into the level');
  // the exit is shown by the scripts at the end of the level: here it is shown as they would
  LExit := FEngine.Game.Game.FindEntity(SUndergroundExit);
  Assert.IsNotNull(LExit, SUndergroundExit);
  LExit.Show;
  // the model is presented, with its gui, at the end of a frame
  FEngine.RunFrame;
  LeaveBy(SUndergroundExit, SMarsCity2);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameRealPlay);

end.
