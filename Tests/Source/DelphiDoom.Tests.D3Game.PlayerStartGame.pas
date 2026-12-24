{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPlayerStart and the        }
{  teleport of the player in a game of the composition root (synthetic data): }
{  the point and the angles of the exit, the floor below a point in the air,   }
{  the stages of visualFx, exitTeleporter and the warning of KillBox           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerStartGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Composition,
  DelphiDoom.D3Game.Player, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   TD3PlayerStart and TD3Player.Teleport in the game of the composition root; expected values read from
  ///   Misc.cpp (idPlayerStart) and Player.cpp (Teleport, Event_ExitTeleporter)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerStartGame = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure Load;
    procedure Frames(const ACount: Integer);
    function LocalPlayer: TD3Player;
    function Entity(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
    function Warnings: string;
  public
    /// <summary>The files of a map with a floor, a player start, the teleports and a box</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure AttivatoDovrebbePortareIlGiocatoreSulPuntoConGliAngoli;
    [Test]
    procedure AttivatoDalGiocatoreDovrebbeUsareQuelGiocatore;
    [Test]
    procedure ConIlGiocatoreInAriaDovrebbeCercareIlPavimentoSotto;
    [Test]
    procedure ConVisualFxDovrebbeTeletrasportareDopoIlRitardoEUnQuarto;
    [Test]
    /// <summary>
    ///   visualEffect with visualView: the player waits hidden in the private camera view, then comes out of the
    ///   teleporter (EV_Player_ExitTeleporter)
    /// </summary>
    procedure ConVisualEffectDovrebbeAttendereNellaVistaPrivataEPoiUscire;
    [Test]
    procedure ExitTeleporterDovrebbeSpingereLungoLAsseDellUscita;
    [Test]
    procedure ExitTeleporterSenzaTeletrasportoNonDovrebbeFareNulla;
    [Test]
    procedure KillBoxDovrebbeNominareCioCheTrovaSullUscita;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Math, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.D3Game.PlayerStart, DelphiDoom.D3Game.PlayerInfluence,
  DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.AseCube;

const
  SMapName = 'maps/a';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef info_player_teleport { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef moveable_box { "spawnclass" "idMoveable" }'#10 +
    'entityDef damage_telefrag { "damage" "1000" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10;
  // tele1 on the floor looking at 90 degrees, tele2 in the air (10 units), tele3 with visualFx, tele4 with
  // visualEffect and a view, tele5 with a box of side 16 on it
  SEntities: AnsiString =
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele1"'#10'"origin" "-200 50 0"'#10'"angle" "90"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele2"'#10'"origin" "200 -100 10"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele3"'#10'"origin" "300 300 0"'#10'"visualFx" "1"'#10 +
    '"teleportDelay" "0.5"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele4"'#10'"origin" "-300 -300 0"'#10 +
    '"visualEffect" "2"'#10'"visualView" "tele1"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele5"'#10'"origin" "400 0 0"'#10'"angle" "180"'#10 +
    '"push" "100"'#10'}'#10 +
    '{'#10'"classname" "moveable_box"'#10'"name" "m1"'#10'"model" "models/cube.ase"'#10'"origin" "400 0 8"'#10'}'#10;
  // the frames for the player to fall from the spawn on the floor
  SETTLE_FRAMES = 20;
  // CM_CLIP_EPSILON
  CLIP_EPSILON: Single = 0.25;
  // a second of frames: far more than the quarter of a second of the last stage
  MAX_STAGE_FRAMES = 60;

procedure TTestD3GamePlayerStartGame.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('models/cube.ase', TD3AseCube.Text);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GamePlayerStartGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePlayerStartGame.Load;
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
  FComposition.Loader.LoadMap(SMapName);
end;

procedure TTestD3GamePlayerStartGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(1);
end;

function TTestD3GamePlayerStartGame.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GamePlayerStartGame.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

procedure TTestD3GamePlayerStartGame.Activate(const AName: AnsiString);
begin
  // ActivateTargets of a camera or a trigger: the activator is the player
  Entity(AName).ProcessEntityEvent(FComposition.Game.GetEvents.Activate, LocalPlayer);
end;

function TTestD3GamePlayerStartGame.Warnings: string;
begin
  Result := FLog.Entries.Text;
end;

procedure TTestD3GamePlayerStartGame.AttivatoDovrebbePortareIlGiocatoreSulPuntoConGliAngoli;
var
  LPlayer: TD3Player;
  LOrigin: TIdVec3;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'on the floor before the teleport');
  Activate('tele1');
  // the ground contacts of the last move are still there: GetFloorPos gives the origin, a clip epsilon above
  LOrigin := LPlayer.GetPhysics.GetOrigin;
  Assert.AreEqual(Single(-200), LOrigin.X);
  Assert.AreEqual(Single(50), LOrigin.Y);
  Assert.AreEqual(CLIP_EPSILON, LOrigin.Z);
  Assert.AreEqual(Single(90), LPlayer.ViewAngles.Yaw, 0.0001);
  Assert.AreEqual(Single(0), LPlayer.ViewAngles.Pitch);
  Assert.AreEqual(Single(0), LPlayer.Movement.Physics.GetLinearVelocity.Length);
  Assert.IsFalse(LPlayer.IsInTeleport, 'no destination: the direct teleport');
  // the player stays there
  Frames(SETTLE_FRAMES);
  Assert.AreEqual(Single(-200), LPlayer.GetPhysics.GetOrigin.X);
  Assert.AreEqual(Single(50), LPlayer.GetPhysics.GetOrigin.Y);
  Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'on the floor after the teleport');
end;

procedure TTestD3GamePlayerStartGame.AttivatoDalGiocatoreDovrebbeUsareQuelGiocatore;
var
  LPlayer: TD3Player;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  // an activator that is not a player: the local player
  Entity('tele1').ProcessEntityEvent(FComposition.Game.GetEvents.Activate, Entity('m1'));
  Assert.AreEqual(Single(-200), LPlayer.GetPhysics.GetOrigin.X);
  // no activator at all
  Entity('tele5').ProcessEntityEvent(FComposition.Game.GetEvents.Activate, nil);
  Assert.AreEqual(Single(400), LPlayer.GetPhysics.GetOrigin.X);
end;

procedure TTestD3GamePlayerStartGame.ConIlGiocatoreInAriaDovrebbeCercareIlPavimentoSotto;
var
  LPlayer: TD3Player;
  LZ: Single;
begin
  Load;
  LPlayer := LocalPlayer;
  // just spawned: the player is 4 units above the floor and has no contacts yet
  Assert.IsFalse(LPlayer.Movement.Physics.HasGroundContacts, 'in the air');
  Activate('tele2');
  LZ := LPlayer.GetPhysics.GetOrigin.Z;
  Assert.AreEqual(Single(200), LPlayer.GetPhysics.GetOrigin.X);
  Assert.AreEqual(Single(-100), LPlayer.GetPhysics.GetOrigin.Y);
  // the point is 10.25 high: the translation of 16 down finds the floor (z 0) at the clip distance
  Assert.IsTrue((LZ >= 0) and (LZ < 1), Format('on the floor: %.4f', [LZ]));
end;

procedure TTestD3GamePlayerStartGame.ConVisualFxDovrebbeTeletrasportareDopoIlRitardoEUnQuarto;
var
  LPlayer: TD3Player;
  LStart: TD3PlayerStart;
  LTime, LFrames, LElapsed: Integer;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  LStart := Entity('tele3') as TD3PlayerStart;
  LTime := FComposition.Game.Time;
  Activate('tele3');
  Assert.AreEqual(1, LStart.TeleportStage, 'the first stage');
  Assert.AreEqual(Single(100), LPlayer.GetPhysics.GetOrigin.X, 'not yet');
  // the stages run under an influence of level 3 (SetInfluenceLevel( INFLUENCE_LEVEL3 ))
  Assert.AreEqual(D3_INFLUENCE_LEVEL3, LPlayer.GetInfluenceLevel, 'the influence of the teleport');
  // teleportDelay 0.5 s, then 0.25 s
  while FComposition.Game.Time < LTime + 500 do
    Frames(1);
  Assert.AreEqual(2, LStart.TeleportStage, 'the second stage');
  Assert.AreEqual(Single(100), LPlayer.GetPhysics.GetOrigin.X, 'not yet after the delay');
  // each stage runs at the first frame after its time: 0.25 s after the second one, within two frames of 16 ms
  LFrames := 0;
  while (LStart.TeleportStage <> 0) and (LFrames < MAX_STAGE_FRAMES) do
  begin
    Frames(1);
    Inc(LFrames);
  end;
  Assert.AreEqual(0, LStart.TeleportStage, 'the stages are over');
  LElapsed := FComposition.Game.Time - LTime;
  Assert.IsTrue((LElapsed >= 750) and (LElapsed <= 750 + 2 * 16), Format('teleported after %d ms', [LElapsed]));
  Assert.AreEqual(Single(300), LPlayer.GetPhysics.GetOrigin.X);
  Assert.AreEqual(Single(300), LPlayer.GetPhysics.GetOrigin.Y);
  Assert.AreEqual(D3_INFLUENCE_NONE, LPlayer.GetInfluenceLevel, 'the influence is over');
end;

procedure TTestD3GamePlayerStartGame.ConVisualEffectDovrebbeAttendereNellaVistaPrivataEPoiUscire;
var
  LPlayer: TD3Player;
  LTime: Integer;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  LTime := FComposition.Game.Time;
  Activate('tele4');
  // idPlayerStart::TeleportPlayer: the player waits at the view (tele1), hidden, which is its private camera view
  Assert.AreEqual(Single(-200), LPlayer.GetPhysics.GetOrigin.X, 'at the view');
  Assert.AreEqual(Single(50), LPlayer.GetPhysics.GetOrigin.Y, 'at the view');
  Assert.IsTrue(LPlayer.IsHidden, 'hidden in the private camera view');
  Assert.IsTrue(LPlayer.PrivateCameraView = Entity('tele1'), 'the private camera view');
  Assert.IsTrue(LPlayer.IsInTeleport, 'the exit is the teleporter');
  // EV_Player_ExitTeleporter after visualEffect (2) seconds
  while FComposition.Game.Time < LTime + 1900 do
    Frames(1);
  Assert.IsTrue(LPlayer.IsHidden, 'still in the view');
  while (FComposition.Game.Time < LTime + 2100) and LPlayer.IsHidden do
    Frames(1);
  Assert.IsFalse(LPlayer.IsHidden, 'shown again');
  Assert.IsNull(LPlayer.PrivateCameraView, 'no private camera view');
  Assert.AreEqual(Single(-300), LPlayer.GetPhysics.GetOrigin.X, 'at the exit');
  Assert.AreEqual(Single(-300), LPlayer.GetPhysics.GetOrigin.Y, 'at the exit');
  Assert.IsFalse(Pos('not ported', Warnings) > 0, 'no warning of a part not ported');
end;

procedure TTestD3GamePlayerStartGame.ExitTeleporterDovrebbeSpingereLungoLAsseDellUscita;
var
  LPlayer: TD3Player;
  LVelocity: TIdVec3;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  LPlayer.Teleport(TIdVec3.Create(0, 0, 0), LPlayer.ViewAngles, Entity('tele1'));
  Assert.IsTrue(LPlayer.IsInTeleport, 'a teleport with a destination');
  LPlayer.ExitTeleporter;
  Assert.IsFalse(LPlayer.IsInTeleport, 'over');
  Assert.AreEqual(Single(-200), LPlayer.GetPhysics.GetOrigin.X);
  Assert.AreEqual(Single(50), LPlayer.GetPhysics.GetOrigin.Y);
  Assert.AreEqual(CLIP_EPSILON, LPlayer.GetPhysics.GetOrigin.Z);
  Assert.AreEqual(Single(90), LPlayer.ViewAngles.Yaw, 0.0001);
  // push 300 along the axis of the exit (yaw 90)
  LVelocity := LPlayer.Movement.Physics.GetLinearVelocity;
  Assert.AreEqual(Double(0), Double(LVelocity.X), 0.001);
  Assert.AreEqual(Double(300), Double(LVelocity.Y), 0.001);
  Assert.AreEqual(Single(0), LVelocity.Z);
end;

procedure TTestD3GamePlayerStartGame.ExitTeleporterSenzaTeletrasportoNonDovrebbeFareNulla;
var
  LPlayer: TD3Player;
  LOrigin: TIdVec3;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  LOrigin := LPlayer.GetPhysics.GetOrigin;
  LPlayer.ExitTeleporter;
  Assert.IsTrue(LOrigin.Compare(LPlayer.GetPhysics.GetOrigin, 0), 'not moved');
end;

procedure TTestD3GamePlayerStartGame.KillBoxDovrebbeNominareCioCheTrovaSullUscita;
var
  LPlayer: TD3Player;
  LBox: TD3Entity;
  LHealth: Integer;
begin
  Load;
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  LBox := Entity('m1');
  LHealth := LBox.Health;
  // the teleport of single player catches the telefrag: only the warning
  Activate('tele5');
  Assert.Contains(Warnings, '''player1'' telefragged ''m1''');
  Assert.AreEqual(LHealth, LBox.Health, 'no damage');
  Assert.AreEqual(Single(180), TIdMath.Fabs(LPlayer.ViewAngles.Yaw), 0.0001);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerStartGame);

end.
