{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events of idAI on its    }
{  combat nodes (getCombatNode, enemyInCombatCone, findEnemyInCombatNodes) in  }
{  a game of the composition root (synthetic data). Expected values worked out }
{  by hand from AI_events.cpp: no C++ parity.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AICombatNodeEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   An AI at -400 400 40 facing the player (100 0 20) with five targets: on the line y 200 node1 (-200, facing
  ///   +x), node2 (the same, <c>start_off</c>), node3 (-390, facing away), node4 (-300), and a path corner
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAICombatNodeEvents = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const ANodes: AnsiString);
    function Entity(const AName: AnsiString): TD3Entity;
    function Watcher: TD3AI;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Without an enemy no node sees it; with one, a node sees it in its cone and not behind</summary>
    [Test]
    procedure EnemyInCombatConeDovrebbeGuardareIlConoDelNodo;
    /// <summary>
    ///   The player in the cone of an enabled node is the enemy found; with only disabled or turned nodes none
    /// </summary>
    [Test]
    procedure FindEnemyInCombatNodesDovrebbeTrovareIlGiocatoreVistoDaUnNodo;
    /// <summary>
    ///   The closest enabled node that sees where the enemy was last seen; none while the enemy is not seen and its
    ///   last place is in sight (the position is not valid)
    /// </summary>
    [Test]
    procedure GetCombatNodeDovrebbeDareIlNodoPiuVicinoCheVedeIlNemico;
    /// <summary>An AI without combat nodes answers nothing</summary>
    [Test]
    procedure SenzaNodiNonDovrebbeRispondereNulla;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.D3Game.AI.CombatNodeEvents, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SFound = 'an enemy in the nodes';
  SNotFound = 'nobody in the nodes';
  // the PVS of the player that the search asks for is there only while the frame runs
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent entity findEnemyInCombatNodes();'#10 +
    'object watcher { boolean AI_ENEMY_VISIBLE; void init(); };'#10 +
    'void watcher::init() { while( 1 ) {'#10 +
    '  if ( findEnemyInCombatNodes() ) { sys.println( "' + SFound + '" ); }'#10 +
    '  else { sys.println( "' + SNotFound + '" ); }'#10 +
    '  sys.waitFrame(); } }'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" }'#10 +
    'entityDef ai_attackcone { "spawnclass" "idCombatNode" }'#10 +
    'entityDef corner { "spawnclass" "idPathCorner" }'#10;
  SNodeKeys = '"min" "16"'#10'"max" "1024"'#10'"height" "256"'#10'"fov" "90"'#10;
  // the AI looks at the player past the door of the rig (around the origin)
  SWatcher = '"classname" "ai_thing"'#10'"name" "watcher1"'#10'"origin" "-400 400 40"'#10'"angle" "-38.66"'#10 +
    '"scriptobject" "watcher"'#10;
  SAllNodes =
    '// entity 3'#10'{'#10 + SWatcher + '"target" "node1"'#10'"target1" "node2"'#10'"target2" "node3"'#10 +
    '"target3" "node4"'#10'"target4" "corner1"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node1"'#10'"origin" "-200 200 20"'#10 + SNodeKeys +
    '}'#10 +
    '// entity 5'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node2"'#10'"origin" "-200 200 20"'#10 + SNodeKeys +
    '"start_off" "1"'#10'}'#10 +
    '// entity 6'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node3"'#10'"origin" "-390 200 20"'#10 +
    '"angle" "180"'#10 + SNodeKeys + '}'#10 +
    '// entity 7'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node4"'#10'"origin" "-300 200 20"'#10 + SNodeKeys +
    '}'#10 +
    '// entity 8'#10'{'#10'"classname" "corner"'#10'"name" "corner1"'#10'"origin" "-400 -200 20"'#10'}'#10;
  // only the disabled node and the one that looks away
  SBlindNodes =
    '// entity 3'#10'{'#10 + SWatcher + '"target" "node2"'#10'"target1" "node3"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node2"'#10'"origin" "-200 200 20"'#10 + SNodeKeys +
    '"start_off" "1"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "ai_attackcone"'#10'"name" "node3"'#10'"origin" "-390 200 20"'#10 +
    '"angle" "180"'#10 + SNodeKeys + '}'#10;
  SNoNodes = '// entity 3'#10'{'#10 + SWatcher + '}'#10;

procedure TTestD3GameAICombatNodeEvents.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameAICombatNodeEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAICombatNodeEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAICombatNodeEvents.Compose(const ANodes: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + ANodes);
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
end;

function TTestD3GameAICombatNodeEvents.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameAICombatNodeEvents.Watcher: TD3AI;
begin
  Result := Entity('watcher1') as TD3AI;
end;

procedure TTestD3GameAICombatNodeEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameAICombatNodeEvents.EnemyInCombatConeDovrebbeGuardareIlConoDelNodo;
var
  LPlayer: TD3Entity;
begin
  Compose(SAllNodes);
  Frames(2);
  LPlayer := FComposition.Game.GetLocalPlayer;
  // have to have an enemy
  Assert.IsFalse(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('node1'), True));
  Watcher.Enemy.SetEnemy(LPlayer);
  Assert.AreEqual<TObject>(LPlayer, Watcher.Enemy.GetEnemy, FLog.Entries.Text);
  Assert.IsTrue(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('node1'), True), 'where it is');
  Assert.IsTrue(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('node1'), False), 'where it was seen');
  Assert.IsFalse(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('node3'), True), 'behind the node');
  // the original does not look at start_off here
  Assert.IsTrue(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('node2'), True), 'disabled but seeing');
  Assert.IsFalse(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, Entity('corner1'), True), 'not a combat node');
  Assert.IsFalse(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, nil, True), 'no entity');
end;

procedure TTestD3GameAICombatNodeEvents.FindEnemyInCombatNodesDovrebbeTrovareIlGiocatoreVistoDaUnNodo;
begin
  Compose(SAllNodes);
  Frames(2);
  Assert.IsTrue(FLog.Entries.Text.Contains(SFound), FLog.Entries.Text);
  // with no enemy of its own: the search does not need one
  Assert.IsNull(Watcher.Enemy.GetEnemy);
end;

procedure TTestD3GameAICombatNodeEvents.GetCombatNodeDovrebbeDareIlNodoPiuVicinoCheVedeIlNemico;
var
  LPlayer: TD3Entity;
begin
  Compose(SAllNodes);
  Frames(2);
  LPlayer := FComposition.Game.GetLocalPlayer;
  Assert.IsNull(TD3AICombatNodeEvents.GetCombatNode(Watcher), 'no enemy');
  Watcher.Enemy.SetEnemy(LPlayer);
  // AI_ENEMY_VISIBLE is not set yet and nothing hides where the player was seen
  Assert.IsFalse(Watcher.Enemy.EnemyPositionValid);
  Assert.IsNull(TD3AICombatNodeEvents.GetCombatNode(Watcher), 'the position of the enemy is not valid');
  // the think of the AI sees the player (UpdateEnemyPosition)
  Frames(2);
  Assert.IsTrue(Watcher.Enemy.EnemyPositionValid, FLog.Entries.Text);
  // node4 (224 units away) before node1 (283); node3 (200) is closer but looks away, node2 is off
  Assert.AreEqual<TObject>(Entity('node4'), TD3AICombatNodeEvents.GetCombatNode(Watcher));
end;

procedure TTestD3GameAICombatNodeEvents.SenzaNodiNonDovrebbeRispondereNulla;
var
  LPlayer: TD3Entity;
begin
  Compose(SNoNodes);
  Frames(2);
  LPlayer := FComposition.Game.GetLocalPlayer;
  Watcher.Enemy.SetEnemy(LPlayer);
  Assert.IsNull(TD3AICombatNodeEvents.GetCombatNode(Watcher));
  Assert.IsFalse(TD3AICombatNodeEvents.EnemyInCombatCone(Watcher, LPlayer, True));
  Assert.IsNull(TD3AICombatNodeEvents.FindEnemyInCombatNodes(Watcher));
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  // the disabled node and the one that looks away do not find the player
  Compose(SBlindNodes);
  FLog.Entries.Clear;
  Frames(2);
  Assert.IsTrue(FLog.Entries.Text.Contains(SNotFound), FLog.Entries.Text);
  Assert.IsFalse(FLog.Entries.Text.Contains(SFound), FLog.Entries.Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAICombatNodeEvents);

end.
