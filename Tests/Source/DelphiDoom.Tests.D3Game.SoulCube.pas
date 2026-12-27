{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idGuidedProjectile and       }
{  idSoulCubeMissile in the composed game (synthetic data: the cube md5 model, }
{  the floor of the rig)                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SoulCube;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Projectile.Guided, DelphiDoom.D3Game.Projectile.SoulCube,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   The guided projectile and the soul cube (attesi da idGuidedProjectile e idSoulCubeMissile di Projectile.cpp;
  ///   nessun oracolo del C++): the turn limited by turn_max, the three random numbers every 200 ms, the burst; the
  ///   cube that seeks a point ahead without an enemy, kills the enemy the player aims at, gives its health to the
  ///   pool of the player, returns, hides and goes; the save in the air, in the orbit of the kill and in the return.
  ///   Before, both classes were an idProjectile that flew straight.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSoulCube = class
  strict private
    type
      /// <summary>A game of the composition with an AI in front of the player and one far behind it</summary>
      TGame = class
      strict private
        FFiles: TIdLibMemoryFileSystem;
        FFilesRef: IIdLibFileSystem;
        FLog: TIdLibLogRecorder;
        FLogRef: IIdLibLog;
        FManager: IDeclManager;
        FConsole: TIdTech4Console;
        FComposition: TD3GameComposition;
        FFrame: Integer;
        procedure SetDataFile(const AName, AFile: string);
      public
        constructor Create;
        destructor Destroy; override;
        procedure Frames(const ACount: Integer);
        function Find(const AName: AnsiString): TD3Entity;
        function Player: TD3Player;
        function Spawn(const AClassName: AnsiString): TD3Entity;
        function LaunchCube(const AOwner: TD3Entity; const AStart, ADir: TIdVec3): TD3SoulCubeMissile;
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Digest: string;
        property Composition: TD3GameComposition read FComposition;
        property Recorder: TIdLibLogRecorder read FLog;
        property Frame: Integer read FFrame write FFrame;
      end;
    class procedure HurtPlayer(const APlayer: TD3Player; const AHealth: Integer); static;
    class function FramesUntil(const AGame: TGame; const ACondition: TFunc<Boolean>; const AMax: Integer): Integer;
      static;
  public
    /// <summary>
    ///   Launched by an AI without an enemy, the cube collides with nothing and seeks the point 256 units ahead of the
    ///   start; there it returns to the eyes of its owner, hides, fizzles and goes 2 s later
    /// </summary>
    [Test]
    procedure DovrebbeCercareUnPuntoDavantiSenzaNemicoETornare;
    /// <summary>
    ///   Launched by the player towards the AI it aims at, the cube kills it (orbit of the kill, the figure, the
    ///   health of the AI into the pool of the hurt player, 5 points every 333 ms), returns and frees the weapon of
    ///   the player
    /// </summary>
    [Test]
    procedure DovrebbeUccidereIlNemicoDelGiocatoreERiempireLaRiserva;
    /// <summary>The guided think draws three numbers, then none for the next 200 ms</summary>
    [Test]
    procedure DovrebbeEstrarreTreNumeriOgni200Millisecondi;
    /// <summary>With turn_max 60 a think turns one degree at most (turn_max / USERCMD_HZ)</summary>
    [Test]
    procedure DovrebbeGirareAlPiuDiTurnMaxPerUnPensiero;
    /// <summary>Within burstDist the projectile stops turning and flies burstVelocity times faster</summary>
    [Test]
    procedure DovrebbeAccelerareESmettereDiGirareNelBurst;
    /// <summary>
    ///   Saved in the air, in the orbit of the kill or in the return, the cube comes back with its phase: the restored
    ///   game goes on as the run that was not saved, and the second save has the same bytes
    /// </summary>
    [Test]
    [TestCase('InVolo', '10')]
    [TestCase('InOrbita', 'orbit')]
    [TestCase('AlRitorno', 'return')]
    procedure DovrebbePassareDalSalvataggioInOgniFase(const APhase: string);
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Random, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

type
  // health = value of a test (ChangeHealth is for the classes that give health)
  TD3EntityAccess = class(TD3Entity);

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_target { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "1000" }'#10 +
    'entityDef projectile_soul_test { "spawnclass" "idSoulCubeMissile" "size" "2 2 2" "mass" "5" ' +
    '"velocity" "55 0 0" "gravity" "0" "fuse" "30" "random" "0 0 0" "clamp_dist" "64" "turn_max" "1000" ' +
    '"startingVelocity" "250" "endingVelocity" "700" "accelTime" "3" "launchDist" "30" "launchOffset" "0 0 -2" ' +
    '"def_damage" "damage_soul_test" "remove_time" "100" "smoke_kill" "soul_test_kill.prt" }'#10 +
    'entityDef projectile_guided_test { "spawnclass" "idGuidedProjectile" "size" "2 2 2" "mass" "5" ' +
    '"velocity" "100 0 0" "gravity" "0" "fuse" "10" "turn_max" "60" "random" "15 15 0" }'#10 +
    'entityDef projectile_burst_test { "spawnclass" "idGuidedProjectile" "size" "2 2 2" "mass" "5" ' +
    '"velocity" "100 0 0" "gravity" "0" "fuse" "10" "burstMode" "1" "burstDist" "100000" "burstVelocity" "1.25" }'#10 +
    'entityDef damage_soul_test { "damage" "5000" }'#10;
  // the player of the rig is at 100 0 20 and looks along x: front1 is in its aim, owner1 is behind
  SEntities =
    '{'#10'"classname" "ai_target"'#10'"name" "front1"'#10'"origin" "420 0 40"'#10'}'#10 +
    '{'#10'"classname" "ai_target"'#10'"name" "owner1"'#10'"origin" "-400 -300 40"'#10'}'#10;
  START_FRAMES = 3;
  MAX_FRAMES = 600;
  // the pool: 1000 of health into a player at 40 of 100
  HURT_HEALTH = 40;
  MAX_HEALTH = 100;
  // frames after the kill: the cube is on its way back
  RETURN_FRAMES = 20;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

{ TTestD3GameSoulCube.TGame }

constructor TTestD3GameSoulCube.TGame.Create;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  inherited Create;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  Frames(START_FRAMES);
end;

destructor TTestD3GameSoulCube.TGame.Destroy;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
  inherited Destroy;
end;

procedure TTestD3GameSoulCube.TGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameSoulCube.TGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameSoulCube.TGame.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameSoulCube.TGame.Player: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GameSoulCube.TGame.Spawn(const AClassName: AnsiString): TD3Entity;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    Assert.IsTrue(FComposition.Game.SpawnEntityDef(LArgs, Result), 'spawn ' + FLog.Entries.Text);
  finally
    LArgs.Free;
  end;
end;

function TTestD3GameSoulCube.TGame.LaunchCube(const AOwner: TD3Entity; const AStart,
  ADir: TIdVec3): TD3SoulCubeMissile;
var
  LEntity: TD3Entity;
begin
  LEntity := Spawn('projectile_soul_test');
  Assert.IsTrue(LEntity is TD3SoulCubeMissile, 'the class of the cube');
  Result := TD3SoulCubeMissile(LEntity);
  Result.CreateProjectile(AOwner, AStart, ADir);
  Result.Launch(AStart, ADir, TIdVec3.Create(0, 0, 0), 0);
  Assert.IsTrue(Result.State = TD3ProjectileState.Launched, 'launched');
end;

procedure TTestD3GameSoulCube.TGame.SaveTo(const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := FComposition.CreateSaveGame;
  try
    Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

procedure TTestD3GameSoulCube.TGame.RestoreFrom(const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := FComposition.CreateSaveGame;
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

function TTestD3GameSoulCube.TGame.Digest: string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LCube: TD3SoulCubeMissile;
begin
  Result := Format('time %d seed %d pool %s', [FComposition.Game.Time, FComposition.Game.GetSaveState.RandomSeed,
    Bits(Player.HealthPool.HealthPool)]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    Result := Result + Format(' | %d %s %d %d %d', [LNumber, string(LEntity.GetName), LEntity.Health,
      LEntity.ThinkFlags, Ord(LEntity.IsHidden)]) + Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    if LEntity is TD3SoulCubeMissile then
    begin
      LCube := TD3SoulCubeMissile(LEntity);
      Result := Result + Format(' state %d kill %d return %d smoke %d', [Ord(LCube.State), Ord(LCube.KillPhase),
        Ord(LCube.ReturnPhase), LCube.SmokeKillTime]) + Bits(LCube.Speed) + Bits(LCube.FlightAngles.Pitch) +
        Bits(LCube.FlightAngles.Yaw);
    end;
  end;
end;

{ TTestD3GameSoulCube }

class procedure TTestD3GameSoulCube.HurtPlayer(const APlayer: TD3Player; const AHealth: Integer);
begin
  TD3EntityAccess(APlayer).ChangeHealth(AHealth);
end;

class function TTestD3GameSoulCube.FramesUntil(const AGame: TGame; const ACondition: TFunc<Boolean>;
  const AMax: Integer): Integer;
begin
  Result := 0;
  while not ACondition() do
  begin
    Assert.IsTrue(Result < AMax, Format('not within %d frames %s', [AMax, AGame.Recorder.Entries.Text]));
    AGame.Frames(1);
    Inc(Result);
  end;
end;

procedure TTestD3GameSoulCube.DovrebbeCercareUnPuntoDavantiSenzaNemicoETornare;
var
  LGame: TGame;
  LCube: TD3SoulCubeMissile;
  LOwner: TD3Entity;
  LStart, LDir: TIdVec3;
  LNumber: Integer;
begin
  LGame := TGame.Create;
  try
    LOwner := LGame.Find('owner1');
    LStart := TIdVec3.Create(-300, -300, 80);
    LDir := TIdVec3.Create(0, 1, 0);
    LCube := LGame.LaunchCube(LOwner, LStart, LDir);
    LNumber := LCube.EntityNumber;
    Assert.IsNull(LCube.Enemy, 'no enemy: the AI has none');
    // destOrg is 256 ahead of the start (not of the start pushed out by launchDist)
    Assert.IsTrue(LCube.DestOrg = TIdVec3.Create(-300, -44, 80), 'destOrg');
    Assert.AreEqual(0, LCube.Body.GetClipMask, 'it collides with nothing');
    FramesUntil(LGame,
      function: Boolean
      begin
        Result := LCube.ReturnPhase;
      end, MAX_FRAMES);
    Assert.IsFalse(LCube.KillPhase, 'no kill without an actor enemy');
    FramesUntil(LGame,
      function: Boolean
      begin
        Result := LCube.State = TD3ProjectileState.Fizzled;
      end, MAX_FRAMES);
    Assert.IsTrue(LCube.IsHidden, 'hidden when back');
    // removed 2 s later
    LGame.Frames(130);
    Assert.IsNull(LGame.Composition.Game.Entities[LNumber], 'gone 2 s after the return');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSoulCube.DovrebbeUccidereIlNemicoDelGiocatoreERiempireLaRiserva;
var
  LGame: TGame;
  LCube: TD3SoulCubeMissile;
  LPlayer: TD3Player;
  LTarget: TD3Entity;
  LCentre: TIdVec3;
  LHealth: Integer;
begin
  LGame := TGame.Create;
  try
    LPlayer := LGame.Player;
    LTarget := LGame.Find('front1');
    HurtPlayer(LPlayer, HURT_HEALTH);
    LCube := LGame.LaunchCube(LPlayer, TIdVec3.Create(130, 0, 70), TIdVec3.Create(1, 0, 0));
    Assert.IsTrue(LCube.Enemy = LTarget, 'the AI the player aims at');
    Assert.IsTrue(LCube.DestOrg = TIdVec3.Create(0, 0, 0), 'no destOrg with an actor enemy');
    Assert.IsTrue(LPlayer.Weapons.SoulCubeProjectile = LCube, 'the cube of the player');
    LHealth := LTarget.Health;
    FramesUntil(LGame,
      function: Boolean
      begin
        Result := LCube.KillPhase;
      end, MAX_FRAMES);
    LCentre := (LTarget.GetPhysics.GetAbsBoundsMin + LTarget.GetPhysics.GetAbsBoundsMax) * 0.5;
    Assert.IsTrue(LCube.OrbitOrg.Compare(LCentre, 0.01), 'the orbit is the centre of the AI');
    Assert.IsTrue(LCube.SmokeKillTime > 0, 'the smoke of the kill (smoke_kill)');
    // ReturnToOwner, then killPhase again: both stay true until the cube is back
    Assert.IsTrue(LCube.ReturnPhase, 'killPhase and returnPhase together');
    Assert.IsTrue(LTarget.Health <= 0, 'the AI is dead');
    // the pool: the health of the AI, at most what the player misses
    Assert.AreEqual(Single(MAX_HEALTH - HURT_HEALTH), LPlayer.HealthPool.HealthPool, 'the pool of ' +
      IntToStr(LHealth));
    LGame.Frames(1);
    Assert.AreEqual(HURT_HEALTH + 5, LPlayer.Health, 'the first pulse');
    FramesUntil(LGame,
      function: Boolean
      begin
        Result := LCube.State = TD3ProjectileState.Fizzled;
      end, MAX_FRAMES);
    Assert.IsNull(LPlayer.Weapons.SoulCubeProjectile, 'the weapon of the player is free again');
    FramesUntil(LGame,
      function: Boolean
      begin
        Result := LPlayer.Health = MAX_HEALTH;
      end, MAX_FRAMES);
    Assert.AreEqual(Single(0), LPlayer.HealthPool.HealthPool, 'the pool is empty');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSoulCube.DovrebbeEstrarreTreNumeriOgni200Millisecondi;
var
  LGame: TGame;
  LEntity: TD3Entity;
  LProjectile: TD3GuidedProjectile;
  LSeed: Integer;
  LRandom: TIdRandom;
  LStart, LDir: TIdVec3;
begin
  LGame := TGame.Create;
  try
    LEntity := LGame.Spawn('projectile_guided_test');
    Assert.IsTrue(LEntity is TD3GuidedProjectile);
    LProjectile := TD3GuidedProjectile(LEntity);
    LStart := TIdVec3.Create(-300, -300, 80);
    LDir := TIdVec3.Create(0, 1, 0);
    LProjectile.CreateProjectile(LGame.Find('owner1'), LStart, LDir);
    LProjectile.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
    LSeed := LGame.Composition.Game.GetSaveState.RandomSeed;
    LProjectile.Think;
    LRandom.SetSeed(LSeed);
    LRandom.CRandomFloat;
    LRandom.CRandomFloat;
    LRandom.CRandomFloat;
    Assert.AreEqual(LRandom.GetSeed, LGame.Composition.Game.GetSaveState.RandomSeed, 'three numbers');
    // the same time: no number until 200 ms later
    LSeed := LGame.Composition.Game.GetSaveState.RandomSeed;
    LProjectile.Think;
    Assert.AreEqual(LSeed, LGame.Composition.Game.GetSaveState.RandomSeed, 'none in the 200 ms');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSoulCube.DovrebbeGirareAlPiuDiTurnMaxPerUnPensiero;
var
  LGame: TGame;
  LEntity: TD3Entity;
  LProjectile: TD3GuidedProjectile;
  LStart, LDir: TIdVec3;
begin
  LGame := TGame.Create;
  try
    LEntity := LGame.Spawn('projectile_guided_test');
    LProjectile := TD3GuidedProjectile(LEntity);
    // launched by the player along y: its enemy (the AI it aims at, along x) is 90 degrees to the right
    LStart := TIdVec3.Create(130, 0, 70);
    LDir := TIdVec3.Create(0, 1, 0);
    LProjectile.CreateProjectile(LGame.Player, LStart, LDir);
    LProjectile.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
    Assert.IsTrue(LProjectile.Enemy = LGame.Find('front1'), 'the enemy');
    Assert.AreEqual(Single(90), LProjectile.FlightAngles.Yaw, 0.001, 'the yaw of the launch');
    LProjectile.Think;
    // 60 / 60 = 1 degree; the random swing (15 degrees at most) does not make the turn larger
    Assert.AreEqual(Single(89), LProjectile.FlightAngles.Yaw, 0.001, 'one degree');
    LProjectile.Think;
    Assert.AreEqual(Single(88), LProjectile.FlightAngles.Yaw, 0.001, 'one more');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSoulCube.DovrebbeAccelerareESmettereDiGirareNelBurst;
var
  LGame: TGame;
  LEntity: TD3Entity;
  LProjectile: TD3GuidedProjectile;
  LStart, LDir: TIdVec3;
  LYaw: Single;
begin
  LGame := TGame.Create;
  try
    LEntity := LGame.Spawn('projectile_burst_test');
    LProjectile := TD3GuidedProjectile(LEntity);
    LStart := TIdVec3.Create(130, 0, 70);
    LDir := TIdVec3.Create(1, 0, 0);
    LProjectile.CreateProjectile(LGame.Player, LStart, LDir);
    LProjectile.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
    Assert.IsFalse(LProjectile.UnGuided);
    LProjectile.Think;
    Assert.IsTrue(LProjectile.UnGuided, 'within burstDist');
    Assert.AreEqual(Single(100 * 1.25), LProjectile.Body.GetLinearVelocity.Length, 0.01, 'burstVelocity');
    LYaw := LProjectile.FlightAngles.Yaw;
    LGame.Frames(10);
    Assert.AreEqual(LYaw, LProjectile.FlightAngles.Yaw, 'no more turns');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSoulCube.DovrebbePassareDalSalvataggioInOgniFase(const APhase: string);
var
  LReference, LRestored: TGame;
  LFirst, LSecond: TMemoryStream;
  LFrame: Integer;
  LCube: TD3SoulCubeMissile;
  LExpected, LDigest: string;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LReference := nil;
  LRestored := nil;
  try
    LReference := TGame.Create;
    HurtPlayer(LReference.Player, HURT_HEALTH);
    LCube := LReference.LaunchCube(LReference.Player, TIdVec3.Create(130, 0, 70), TIdVec3.Create(1, 0, 0));
    if APhase = 'orbit' then
      FramesUntil(LReference,
        function: Boolean
        begin
          Result := LCube.KillPhase;
        end, MAX_FRAMES)
    else if APhase = 'return' then
    begin
      FramesUntil(LReference,
        function: Boolean
        begin
          Result := LCube.ReturnPhase;
        end, MAX_FRAMES);
      // on the way back to the player (killPhase stays true: the orbit smoke lasts 1.5 s)
      LReference.Frames(RETURN_FRAMES);
      Assert.IsTrue(LCube.State = TD3ProjectileState.Launched, 'still on the way back');
    end
    else
      LReference.Frames(StrToInt(APhase));
    LReference.Frames(2);
    LReference.SaveTo(LFirst);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LFirst);
    LRestored.Frame := LReference.Frame;
    Assert.AreEqual(LReference.Digest, LRestored.Digest, 'after the restore');
    LRestored.SaveTo(LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to 200 do
    begin
      LReference.Frames(1);
      LRestored.Frames(1);
      LExpected := LReference.Digest;
      LDigest := LRestored.Digest;
      Assert.AreEqual(LExpected, LDigest, Format('frame %d after the restore', [LFrame]));
    end;
  finally
    LRestored.Free;
    LReference.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSoulCube);

end.
