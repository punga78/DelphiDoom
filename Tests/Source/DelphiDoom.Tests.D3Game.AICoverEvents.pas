{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events of idAI that hide }
{  it (moveToCover, getClosestHiddenTarget), its attack cone, its slide and    }
{  what burns its corpse, in a game of the composition root (synthetic data).  }
{  Expected values worked out by hand from AI.cpp and AI_events.cpp: no C++    }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AICoverEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   An AI at -400 400 facing the player (100 0 20) past a solid pillar at 40 0 (the door of the rig is made from
  ///   a size: not solid for a trace). Hidden by the pillar: <c>behind1</c> (-100 0) and <c>behind2</c>
  ///   (-60 0); in sight: <c>open1</c> (-200 300) and <c>open2</c> (-300 300), and <c>corner1</c>
  ///   behind the pillar but of another type
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAICoverEvents = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const ATargets, AInit: AnsiString; const AWithAreas: Boolean; const AEntities: AnsiString = '');
    function Entity(const AName: AnsiString): TD3Entity;
    function Watcher: TD3AI;
    procedure SeeThePlayer;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The nearest of the targets of the type that the pillar hides; none without an enemy</summary>
    [Test]
    procedure GetClosestHiddenTargetDovrebbeDareIlPiuVicinoNascosto;
    /// <summary>The only target is given if it is hidden, not if it is in sight or of another type</summary>
    [Test]
    procedure GetClosestHiddenTargetDovrebbeProvareIlSoloBersaglio;
    /// <summary>An actor in an area that cannot see that of the AI sees no position of it, whatever the trace</summary>
    [Test]
    procedure EntityCanSeePositionDovrebbeChiedereAllaPvs;
    /// <summary>The first area of the search that the PVS of the player does not hold; done if already there</summary>
    [Test]
    procedure MoveToCoverDovrebbeAndareNellAreaCheIlNemicoNonVede;
    /// <summary>In a map without areas nothing hides: the destination is unreachable; without an enemy not found</summary>
    [Test]
    procedure MoveToCoverSenzaAreeNonDovrebbeTrovareNulla;
    /// <summary>findEnemyAI: an actor whose areas the AI does not see is not an enemy, whatever the trace</summary>
    [Test]
    procedure FindEnemyAIDovrebbeChiedereAllaPvs;
    /// <summary>moveToAttackPosition: the first area with a free line of fire that is in the PVS of the target</summary>
    [Test]
    procedure MoveToAttackPositionDovrebbeScartareLeAreeFuoriDallaPvs;
    /// <summary>Within attack_cone (70 degrees: 35 for each side) of the ideal yaw, at any height</summary>
    [Test]
    procedure EntityInAttackConeDovrebbeGuardareAttornoAlloYawIdeale;
    /// <summary>With the movement not allowed the AI is at the position after the time, then the move is done</summary>
    [Test]
    procedure SlideToDovrebbePortareLIAAllaPosizioneNelTempoDato;
    /// <summary>preBurn: no shadow; burn: the time of death; clearBurn: both as at the spawn</summary>
    [Test]
    procedure BurnDovrebbeTogliereLOmbraEDareIlTempo;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files, DelphiDoom.D3Game.AI.CoverEvents,
  DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData,
  DelphiDoom.Tests.D3Game.FakeNavigator;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent void allowMovement( float flag );'#10 +
    'scriptEvent void slideTo( vector pos, float time );'#10 +
    'scriptEvent void moveToCover();'#10 +
    'scriptEvent entity getClosestHiddenTarget( string type );'#10 +
    'scriptEvent float entityInAttackCone( entity ent );'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'scriptEvent void preBurn();'#10 +
    'scriptEvent void burn();'#10 +
    'scriptEvent void clearBurn();'#10 +
    'object watcher { boolean AI_MOVE_DONE; boolean AI_DEST_UNREACHABLE; void init(); };'#10 +
    'void watcher::init() {'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" }'#10 +
    'entityDef ai_shooter { "inherit" "ai_thing" "def_projectile" "projectile_cover_test" "attack_accuracy" "0" }'#10 +
    'entityDef projectile_cover_test { "spawnclass" "idProjectile" "size" "2 2 2" "mass" "1" ' +
    '"velocity" "400 0 0" "gravity" "0" }'#10 +
    'entityDef ai_lostcombat { "spawnclass" "idPathCorner" }'#10 +
    'entityDef corner { "spawnclass" "idPathCorner" }'#10 +
    'entityDef pillar { "spawnclass" "idStaticEntity" "size" "8 64 200" "solid" "1" }'#10;
  // four areas split by the planes x = -350, -200 and -50, with portals low, high and low in y: no line goes through
  // the three, so the first area (the AI) and the last one (the player) do not see each other
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10'model { "_area1" 0 }'#10'model { "_area2" 0 }'#10'model { "_area3" 0 }'#10 +
    'interAreaPortals { 4 3'#10 +
    '4 0 1 ( -350 -300 -200 ) ( -350 -200 -200 ) ( -350 -200 200 ) ( -350 -300 200 )'#10 +
    '4 1 2 ( -200 200 -200 ) ( -200 300 -200 ) ( -200 300 200 ) ( -200 200 200 )'#10 +
    '4 2 3 ( -50 -300 -200 ) ( -50 -200 -200 ) ( -50 -200 200 ) ( -50 -300 200 )'#10 +
    '}'#10 +
    'nodes { 3'#10 +
    '( 1 0 0 200 ) 1 2'#10 +
    '( 1 0 0 50 ) -4 -3'#10 +
    '( 1 0 0 350 ) -2 -1'#10 +
    '}'#10;
  SNodes =
    '// entity 4'#10'{'#10'"classname" "ai_lostcombat"'#10'"name" "behind1"'#10'"origin" "-100 0 20"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "ai_lostcombat"'#10'"name" "behind2"'#10'"origin" "-60 0 20"'#10'}'#10 +
    '// entity 6'#10'{'#10'"classname" "ai_lostcombat"'#10'"name" "open1"'#10'"origin" "-200 300 20"'#10'}'#10 +
    '// entity 7'#10'{'#10'"classname" "ai_lostcombat"'#10'"name" "open2"'#10'"origin" "-300 300 20"'#10'}'#10 +
    '// entity 8'#10'{'#10'"classname" "corner"'#10'"name" "corner1"'#10'"origin" "-110 0 20"'#10'}'#10 +
    '// entity 9'#10'{'#10'"classname" "pillar"'#10'"name" "pillar1"'#10'"origin" "40 0 0"'#10'}'#10;
  SAllTargets = '"target" "open2"'#10'"target1" "behind2"'#10'"target2" "corner1"'#10'"target3" "behind1"'#10 +
    '"target4" "open1"'#10;
  // an AI of the third team in the area of the player, on a free line from the watcher
  SFoe = '// entity 10'#10'{'#10'"classname" "ai_thing"'#10'"name" "foe1"'#10'"origin" "200 400 40"'#10 +
    '"team" "2"'#10'}'#10;
  SShooter = '// entity 10'#10'{'#10'"classname" "ai_shooter"'#10'"name" "shooter1"'#10'"origin" "-400 -400 40"'#10 +
    '}'#10;
  STargetType = 'ai_lostcombat';
  SHADERPARM_TIME_OF_DEATH = 7;

procedure TTestD3GameAICoverEvents.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameAICoverEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAICoverEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAICoverEvents.Compose(const ATargets, AInit: AnsiString; const AWithAreas: Boolean;
  const AEntities: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN +
    AnsiString(Format(string(SScript), [string(AInit)])));
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) +
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "watcher1"'#10'"origin" "-400 400 40"'#10 +
    '"angle" "-38.66"'#10'"scriptobject" "watcher"'#10 + ATargets + '}'#10 + SNodes + AEntities);
  if AWithAreas then
    FFiles.SetFile('maps/a.proc', SProc);
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/ai.def', SDefinitions);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  Frames(2);
end;

function TTestD3GameAICoverEvents.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameAICoverEvents.Watcher: TD3AI;
begin
  Result := Entity('watcher1') as TD3AI;
end;

procedure TTestD3GameAICoverEvents.SeeThePlayer;
begin
  Watcher.Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Assert.AreEqual<TObject>(FComposition.Game.GetLocalPlayer, Watcher.Enemy.GetEnemy, FLog.Entries.Text);
end;

procedure TTestD3GameAICoverEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameAICoverEvents.GetClosestHiddenTargetDovrebbeDareIlPiuVicinoNascosto;
begin
  Compose(SAllTargets, '', False);
  Assert.IsNull(TD3AICoverEvents.GetClosestHiddenTarget(Watcher, STargetType), 'no enemy to hide from');
  SeeThePlayer;
  // open2 (141 units away) and open1 (224) are nearer but in sight, corner1 is of another type
  Assert.AreEqual<TObject>(Entity('behind1'), TD3AICoverEvents.GetClosestHiddenTarget(Watcher, STargetType),
    FLog.Entries.Text);
  // idStr::Cmp: the case counts
  Assert.IsNull(TD3AICoverEvents.GetClosestHiddenTarget(Watcher, 'AI_LostCombat'));
end;

procedure TTestD3GameAICoverEvents.GetClosestHiddenTargetDovrebbeProvareIlSoloBersaglio;
begin
  Compose('"target" "behind2"'#10, '', False);
  SeeThePlayer;
  Assert.AreEqual<TObject>(Entity('behind2'), TD3AICoverEvents.GetClosestHiddenTarget(Watcher, STargetType),
    FLog.Entries.Text);
  Assert.IsNull(TD3AICoverEvents.GetClosestHiddenTarget(Watcher, 'corner'), 'of another type');
  Assert.IsTrue(Watcher.EntityCanSeePosition(FComposition.Game.GetLocalPlayer,
    Watcher.Enemy.LastVisibleEnemyPos, Entity('open1').GetPhysics.GetOrigin), 'open1 is in sight');
  Assert.IsTrue(Watcher.GetPhysics.GetClipModel.IsEnabled, 'the clip of the AI is on again');
end;

procedure TTestD3GameAICoverEvents.EntityCanSeePositionDovrebbeChiedereAllaPvs;
begin
  Compose(SAllTargets, '', True);
  SeeThePlayer;
  Assert.IsFalse(Watcher.EntityCanSeePosition(FComposition.Game.GetLocalPlayer,
    Watcher.Enemy.LastVisibleEnemyPos, Entity('open1').GetPhysics.GetOrigin), 'the areas do not see each other');
  // now every target is hidden: the nearest one
  Assert.AreEqual<TObject>(Entity('open2'), TD3AICoverEvents.GetClosestHiddenTarget(Watcher, STargetType),
    FLog.Entries.Text);
  // in the area of the player the trace decides again
  Watcher.SetOrigin(TIdVec3.Create(100, 300, 40));
  Assert.IsTrue(Watcher.EntityCanSeePosition(FComposition.Game.GetLocalPlayer,
    Watcher.Enemy.LastVisibleEnemyPos, Entity('open1').GetPhysics.GetOrigin), 'the same area');
end;

procedure TTestD3GameAICoverEvents.MoveToCoverDovrebbeAndareNellAreaCheIlNemicoNonVede;
var
  LNavigator: TD3FakeNavigator;
  LNavigatorRef: IAasNavigator;
begin
  Compose(SAllTargets, '', True);
  LNavigator := TD3FakeNavigator.Create;
  LNavigatorRef := LNavigator;
  // in the area of the player, on the plane of its neighbour, in the first area
  LNavigator.Centers := [TIdVec3.Create(200, 300, 0), TIdVec3.Create(-100, 0, 0), TIdVec3.Create(-450, 0, 0)];
  Watcher.Movement.Aas := LNavigatorRef;
  SeeThePlayer;
  Watcher.MoveToCover;
  Assert.AreEqual(Ord(TD3MoveCommand.ToCover), Ord(Watcher.Movement.State.Command), FLog.Entries.Text);
  Assert.AreEqual(Ord(TD3MoveStatus.Moving), Ord(Watcher.Movement.State.Status));
  Assert.AreEqual(3, Watcher.Movement.State.ToAreaNum, 'the first area without the player in its PVS');
  Assert.AreEqual(Double(-450), Double(Watcher.Movement.State.Destination.X), 0.001);
  // eight sets of the PVS exist: twenty searches do not use them up
  Watcher.SetOrigin(TIdVec3.Create(-450, 0, 1));
  for var LIndex := 1 to 20 do
    Watcher.MoveToCover;
  Assert.AreEqual(Ord(TD3MoveCommand.None), Ord(Watcher.Movement.State.Command), 'already there');
  Assert.AreEqual(Ord(TD3MoveStatus.Done), Ord(Watcher.Movement.State.Status));
end;

procedure TTestD3GameAICoverEvents.MoveToCoverSenzaAreeNonDovrebbeTrovareNulla;
var
  LNavigator: TD3FakeNavigator;
  LNavigatorRef: IAasNavigator;
begin
  Compose(SAllTargets, '', False);
  LNavigator := TD3FakeNavigator.Create;
  LNavigatorRef := LNavigator;
  LNavigator.Centers := [TIdVec3.Create(-450, 0, 0)];
  Watcher.Movement.Aas := LNavigatorRef;
  Watcher.MoveToCover;
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationNotFound), Ord(Watcher.Movement.State.Status), 'no enemy');
  SeeThePlayer;
  Watcher.MoveToCover;
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationUnreachable), Ord(Watcher.Movement.State.Status));
end;

procedure TTestD3GameAICoverEvents.FindEnemyAIDovrebbeChiedereAllaPvs;
begin
  // no areas: the trace decides (the player is behind the pillar)
  Compose('', '', False, SFoe);
  Assert.AreEqual<TObject>(Entity('foe1'), Watcher.Enemy.FindEnemyAI(False), FLog.Entries.Text);
  TearDown;
  Setup;
  Compose('', '', True, SFoe);
  Assert.IsNull(Watcher.Enemy.FindEnemyAI(False), 'the areas do not see each other');
  // in the next area, seen through the portal
  Entity('foe1').SetOrigin(TIdVec3.Create(-250, 400, 40));
  Assert.AreEqual<TObject>(Entity('foe1'), Watcher.Enemy.FindEnemyAI(False), 'the next area');
end;

procedure TTestD3GameAICoverEvents.MoveToAttackPositionDovrebbeScartareLeAreeFuoriDallaPvs;
const
  // both with a free line of fire to the player: in the first area, in that of the player
  FAR_CENTER: TIdVec3 = (X: -450; Y: -500; Z: 0);
  NEAR_CENTER: TIdVec3 = (X: 100; Y: 300; Z: 0);

  function AreaFound(const AWithAreas: Boolean): Integer;
  var
    LNavigator: TD3FakeNavigator;
    LNavigatorRef: IAasNavigator;
    LShooter: TD3AI;
  begin
    Compose('', '', AWithAreas, SShooter);
    LNavigator := TD3FakeNavigator.Create;
    LNavigatorRef := LNavigator;
    LNavigator.Centers := [FAR_CENTER, NEAR_CENTER];
    LShooter := Entity('shooter1') as TD3AI;
    LShooter.Movement.Aas := LNavigatorRef;
    // twenty searches do not use up the eight sets of the PVS
    for var LIndex := 1 to 20 do
      LShooter.MoveToAttackPosition(FComposition.Game.GetLocalPlayer, 'idle');
    Assert.AreEqual(Ord(TD3MoveCommand.ToAttackPosition), Ord(LShooter.Movement.State.Command), FLog.Entries.Text);
    Result := LShooter.Movement.State.ToAreaNum;
  end;

begin
  Assert.AreEqual(1, AreaFound(False), 'without areas the first one that reaches the player');
  TearDown;
  Setup;
  Assert.AreEqual(2, AreaFound(True), 'the first one is not in the PVS of the player');
end;

procedure TTestD3GameAICoverEvents.EntityInAttackConeDovrebbeGuardareAttornoAlloYawIdeale;
var
  LPlayer: TD3Entity;
begin
  Compose(SAllTargets, '', False);
  LPlayer := FComposition.Game.GetLocalPlayer;
  Assert.IsFalse(Watcher.EntityInAttackCone(nil), 'no entity');
  Assert.IsTrue(Watcher.EntityInAttackCone(LPlayer), 'in front');
  // the player is at a yaw of -38.66: 30 degrees off is in the cone, 40 is not
  Watcher.Turning.TurnToward(-68.66);
  Assert.IsTrue(Watcher.EntityInAttackCone(LPlayer), '30 degrees');
  Watcher.Turning.TurnToward(1.34);
  Assert.IsFalse(Watcher.EntityInAttackCone(LPlayer), '40 degrees');
  Watcher.SpawnArgs.SetValue('attack_cone', '90');
  Assert.IsTrue(Watcher.EntityInAttackCone(LPlayer), 'the key attack_cone');
end;

procedure TTestD3GameAICoverEvents.SlideToDovrebbePortareLIAAllaPosizioneNelTempoDato;
var
  LStart, LMiddle: Integer;
begin
  // the body falls to the floor first: in the air a monster is moved only by its velocity
  Compose('', '  while( getFloatKey( "go" ) == 0 ) { sys.waitFrame(); }'#10 +
    '  allowMovement( 0 );'#10'  slideTo( ''-300 400 0'', 0.512 );'#10 +
    '  while( !AI_MOVE_DONE ) { sys.waitFrame(); }'#10'  setKey( "done", "yes" );', False);
  Frames(60);
  Watcher.SpawnArgs.SetValue('go', '1');
  Frames(1);
  LStart := Watcher.Movement.State.StartTime;
  Assert.AreEqual(Ord(TD3MoveCommand.SlideToPosition), Ord(Watcher.Movement.State.Command), FLog.Entries.Text);
  Assert.AreEqual(512, Watcher.Movement.State.Duration);
  while FComposition.Game.Time < LStart + 256 do
    Frames(1);
  LMiddle := FComposition.Game.Time;
  Assert.AreEqual(Double(-400 + 100 * (LMiddle - LStart) / 512), Double(Watcher.GetPhysics.GetOrigin.X), 0.5,
    'on the line, at the time');
  Assert.AreEqual('', string(Watcher.SpawnArgs.GetString('done')));
  while FComposition.Game.Time < LStart + 512 + 64 do
    Frames(1);
  Assert.AreEqual(Double(-300), Double(Watcher.GetPhysics.GetOrigin.X), 0.1, 'arrived');
  Assert.AreEqual(Double(400), Double(Watcher.GetPhysics.GetOrigin.Y), 0.1);
  Assert.AreEqual(Ord(TD3MoveStatus.Done), Ord(Watcher.Movement.State.Status));
  Assert.AreEqual('yes', string(Watcher.SpawnArgs.GetString('done')), 'the script goes on');
end;

procedure TTestD3GameAICoverEvents.BurnDovrebbeTogliereLOmbraEDareIlTempo;
begin
  Compose('', '  preBurn();'#10'  burn();'#10'  setKey( "burning", "yes" );'#10 +
    '  while( getFloatKey( "out" ) == 0 ) { sys.waitFrame(); }'#10'  clearBurn();', False);
  Assert.AreEqual('yes', string(Watcher.SpawnArgs.GetString('burning')), FLog.Entries.Text);
  Assert.IsTrue(Watcher.NoShadow, 'preBurn');
  // the script runs in the first frames: a time in seconds, not zero
  Assert.IsTrue((Watcher.GetShaderParm(SHADERPARM_TIME_OF_DEATH) > 0) and
    (Watcher.GetShaderParm(SHADERPARM_TIME_OF_DEATH) < 0.1), 'burn');
  Watcher.SpawnArgs.SetValue('out', '1');
  Frames(2);
  Assert.IsFalse(Watcher.NoShadow, 'clearBurn');
  Assert.AreEqual(Double(0), Double(Watcher.GetShaderParm(SHADERPARM_TIME_OF_DEATH)), 0.0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAICoverEvents);

end.
