{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events of idEntity on    }
{  its place (getOrigin, setOrigin, getWorldOrigin, setWorldOrigin,            }
{  setAngles, getLinearVelocity, touches, restorePosition) and the travel      }
{  distances of idAI,                                                          }
{  called by the script of an AI in a game of the composition root (synthetic }
{  data). Expected values worked out by hand from Entity.cpp, AI.cpp and       }
{  AI_events.cpp: no C++ parity.                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityPlaceEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   An AI with no navigation (its object writes what the events answer in its keys) and a still entity next to
  ///   it; the sentry of mars_city1 waits for the player with getOrigin and travelDistanceToEntity
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityPlaceEvents = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const AInit: AnsiString);
    function Entity(const AName: AnsiString): TD3Entity;
    function Key(const AName: AnsiString): string;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>setOrigin moves the entity, getOrigin and getWorldOrigin give where it is (no master)</summary>
    [Test]
    procedure DovrebbeSpostareERileggereLOrigine;
    /// <summary>setWorldOrigin and setAngles: the place and the yaw of the axis</summary>
    [Test]
    procedure DovrebbeMettereLOrigineDelMondoEGliAngoli;
    /// <summary>touches: the absolute bounds that meet, not those apart; no entity is false</summary>
    [Test]
    procedure TouchesDovrebbeConfrontareILimitiAssoluti;
    /// <summary>A physics that does not move by itself has no velocity</summary>
    [Test]
    procedure GetLinearVelocityDovrebbeEssereZeroPerUnEntitaFerma;
    /// <summary>idPhysics_Parametric::GetLinearVelocity: the speed of a mover in its linear stage</summary>
    [Test]
    procedure GetLinearVelocityDovrebbeDareLaVelocitaDiUnMover;
    /// <summary>restorePosition: back to the origin and the angle of the map, or to its rotation</summary>
    [Test]
    procedure RestorePositionDovrebbeRimettereLEntitaDoveLaMettevaLaMappa;
    /// <summary>restorePosition names the pushing mover bound to the entity, and that comes along</summary>
    [Test]
    procedure RestorePositionDovrebbeAvvisareDelMoverLegato;
    /// <summary>
    ///   idActor::Teleport: a clip epsilon above the point, still, looking along the angle; who stands there is
    ///   telefragged, unless the actor is hidden
    /// </summary>
    [Test]
    procedure RestorePositionDiUnAttoreDovrebbeUccidereChiStaLi;
    /// <summary>A hidden actor kills nobody</summary>
    [Test]
    procedure RestorePositionDiUnAttoreNascostoNonDovrebbeUccidere;
    /// <summary>setHealth: the health (a float into an int), the damage taken again, AI_DEAD from its sign</summary>
    [Test]
    procedure SetHealthDovrebbeCambiareLaSaluteEAiDead;
    /// <summary>Without navigation the travel distance is the distance in the plane (idVec2::LengthFast)</summary>
    [Test]
    procedure TravelDistanceSenzaNavigazioneDovrebbeEssereLaDistanzaNelPiano;
    /// <summary>
    ///   testAnimMove: the move of an animation that nothing blocks is 1, a missing animation 0 (the soldiers of
    ///   mars_city2 ask it before they step aside; before, the event had no handler and answered 0)
    /// </summary>
    [Test]
    procedure TestAnimMoveDovrebbeDireSeLAnimazioneSiPuoFare;
    /// <summary>testAnimMoveTowardEnemy: 0 without an enemy, then as testAnimMove</summary>
    [Test]
    procedure TestAnimMoveTowardEnemyDovrebbeVolereUnNemico;
    /// <summary>getSize: the sides of the box of the clip model</summary>
    [Test]
    procedure GetSizeDovrebbeDareIlRiquadroDelCorpo;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Physics.Intf;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent vector getOrigin();'#10 +
    'scriptEvent void setOrigin( vector origin );'#10 +
    'scriptEvent vector getWorldOrigin();'#10 +
    'scriptEvent void setWorldOrigin( vector origin );'#10 +
    'scriptEvent vector getAngles();'#10 +
    'scriptEvent void setAngles( vector angles );'#10 +
    'scriptEvent vector getLinearVelocity();'#10 +
    'scriptEvent float touches( entity other );'#10 +
    'scriptEvent float travelDistanceToPoint( vector pos );'#10 +
    'scriptEvent float travelDistanceToEntity( entity ent );'#10 +
    'scriptEvent float travelDistanceBetweenPoints( vector source, vector dest );'#10 +
    'scriptEvent void setHealth( float health );'#10 +
    'scriptEvent float testAnimMove( string anim );'#10 +
    'scriptEvent float testAnimMoveTowardEnemy( string anim );'#10 +
    'scriptEvent vector getSize();'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'scriptEvent void restorePosition();'#10 +
    'scriptEvent void hide();'#10 +
    'scriptEvent void speed( float speed );'#10 +
    'scriptEvent void accelTime( float time );'#10 +
    'scriptEvent void decelTime( float time );'#10 +
    'scriptEvent void moveToPos( vector pos );'#10 +
    'object watcher { boolean AI_DEAD; void init(); };'#10 +
    'void watcher::init() {'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" }'#10 +
    'entityDef plain_thing { "spawnclass" "idStaticEntity" "size" "16 16 16" }'#10 +
    'entityDef moving_thing { "spawnclass" "idMover" "size" "8 8 8" }'#10 +
    'entityDef damage_telefrag { "damage" "1000" }'#10;
  SEntities =
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "watcher1"'#10'"origin" "-400 400 40"'#10 +
    '"scriptobject" "watcher"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "plain_thing"'#10'"name" "plain1"'#10'"origin" "-300 400 40"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "plain_thing"'#10'"name" "turned1"'#10'"origin" "-200 400 40"'#10 +
    '"angle" "90"'#10'}'#10 +
    // yaw 180
    '// entity 6'#10'{'#10'"classname" "plain_thing"'#10'"name" "matrix1"'#10'"origin" "-200 300 40"'#10 +
    '"rotation" "-1 0 0 0 -1 0 0 0 1"'#10'"angle" "90"'#10'}'#10 +
    '// entity 7'#10'{'#10'"classname" "moving_thing"'#10'"name" "mover1"'#10'"origin" "-200 200 100"'#10'}'#10 +
    '// entity 8'#10'{'#10'"classname" "moving_thing"'#10'"name" "bound1"'#10'"origin" "-200 420 40"'#10 +
    '"bind" "turned1"'#10'}'#10 +
    '// entity 9'#10'{'#10'"classname" "ai_thing"'#10'"name" "victim1"'#10'"origin" "-400 200 40"'#10'}'#10;

procedure TTestD3GameEntityPlaceEvents.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameEntityPlaceEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameEntityPlaceEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameEntityPlaceEvents.Compose(const AInit: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN +
    AnsiString(Format(string(SScript), [string(AInit)])));
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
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
  Frames(3);
end;

function TTestD3GameEntityPlaceEvents.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameEntityPlaceEvents.Key(const AName: AnsiString): string;
begin
  Result := string(Entity('watcher1').SpawnArgs.GetString(AName));
end;

procedure TTestD3GameEntityPlaceEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameEntityPlaceEvents.DovrebbeSpostareERileggereLOrigine;
begin
  Compose(
    // idAI::Spawn lifts the body by CM_CLIP_EPSILON: only x and y are those of the map
    '  vector start;'#10 +
    '  start = getOrigin();'#10 +
    '  if ( ( start_x == -400 ) && ( start_y == 400 ) ) { setKey( "before", "ok" ); }'#10 +
    '  setOrigin( ''-350 380 48'' );'#10 +
    '  if ( getOrigin() == ''-350 380 48'' ) { setKey( "after", "ok" ); }'#10 +
    '  if ( getWorldOrigin() == ''-350 380 48'' ) { setKey( "world", "ok" ); }');
  Assert.AreEqual('ok', Key('before'), 'getOrigin at the spawn ' + FLog.Entries.Text);
  Assert.AreEqual('ok', Key('after'), 'getOrigin after setOrigin');
  Assert.AreEqual('ok', Key('world'), 'getWorldOrigin without a master');
  Assert.AreEqual(Double(-350), Double(Entity('watcher1').GetPhysics.GetOrigin.X), 0.001, 'the physics moved');
end;

procedure TTestD3GameEntityPlaceEvents.DovrebbeMettereLOrigineDelMondoEGliAngoli;
var
  LForward: TIdVec3;
begin
  Compose(
    '  setWorldOrigin( ''-420 410 40'' );'#10 +
    '  setAngles( ''0 90 0'' );');
  Assert.AreEqual(Double(-420), Double(Entity('watcher1').GetPhysics.GetOrigin.X), 0.001, FLog.Entries.Text);
  Assert.AreEqual(Double(410), Double(Entity('watcher1').GetPhysics.GetOrigin.Y), 0.001);
  // yaw 90: the forward axis is +y
  LForward := Entity('watcher1').GetPhysics.GetAxis.Rows[0];
  Assert.AreEqual(Double(0), Double(LForward.X), 0.0001);
  Assert.AreEqual(Double(1), Double(LForward.Y), 0.0001);
end;

procedure TTestD3GameEntityPlaceEvents.TouchesDovrebbeConfrontareILimitiAssoluti;
begin
  Compose(
    '  if ( !touches( $plain1 ) ) { setKey( "apart", "ok" ); }'#10 +
    '  setOrigin( ''-310 400 40'' );'#10 +
    '  if ( touches( $plain1 ) ) { setKey( "touching", "ok" ); }'#10 +
    '  if ( !touches( $null_entity ) ) { setKey( "none", "ok" ); }');
  Assert.AreEqual('ok', Key('apart'), '100 units apart ' + FLog.Entries.Text);
  Assert.AreEqual('ok', Key('touching'), 'the bounds meet');
  Assert.AreEqual('ok', Key('none'), 'no entity');
end;

procedure TTestD3GameEntityPlaceEvents.GetLinearVelocityDovrebbeEssereZeroPerUnEntitaFerma;
begin
  Compose(
    '  if ( $plain1.getLinearVelocity() == ''0 0 0'' ) { setKey( "still", "ok" ); }');
  Assert.AreEqual('ok', Key('still'), FLog.Entries.Text);
end;

procedure TTestD3GameEntityPlaceEvents.GetLinearVelocityDovrebbeDareLaVelocitaDiUnMover;
begin
  Compose(
    '  $mover1.accelTime( 0 );'#10 +
    '  $mover1.decelTime( 0 );'#10 +
    '  $mover1.speed( 50 );'#10 +
    // 100 units in 2 s
    '  $mover1.moveToPos( ''-100 200 100'' );'#10 +
    '  sys.waitFrame();'#10 +
    '  if ( $mover1.getLinearVelocity() == ''50 0 0'' ) { setKey( "moving", "ok" ); }');
  Assert.AreEqual('ok', Key('moving'), FLog.Entries.Text);
end;

procedure TTestD3GameEntityPlaceEvents.RestorePositionDovrebbeRimettereLEntitaDoveLaMettevaLaMappa;
var
  LPhysics: ID3Physics;
begin
  Compose(
    '  $turned1.setOrigin( ''0 0 90'' );'#10 +
    '  $turned1.setAngles( ''0 0 0'' );'#10 +
    '  $matrix1.setOrigin( ''0 0 90'' );'#10 +
    '  $matrix1.setAngles( ''0 0 0'' );'#10 +
    '  $turned1.restorePosition();'#10 +
    '  $matrix1.restorePosition();');
  LPhysics := Entity('turned1').GetPhysics;
  Assert.IsTrue(LPhysics.GetOrigin.Compare(TIdVec3.Create(-200, 400, 40)), FLog.Entries.Text);
  Assert.IsTrue(LPhysics.GetAxis.Rows[0].Compare(TIdVec3.Create(0, 1, 0), 0.0001), 'the angle');
  LPhysics := Entity('matrix1').GetPhysics;
  Assert.IsTrue(LPhysics.GetOrigin.Compare(TIdVec3.Create(-200, 300, 40)), 'the origin');
  Assert.IsTrue(LPhysics.GetAxis.Rows[0].Compare(TIdVec3.Create(-1, 0, 0), 0.0001), 'the rotation before the angle');
end;

procedure TTestD3GameEntityPlaceEvents.RestorePositionDovrebbeAvvisareDelMoverLegato;
begin
  Compose(
    '  $turned1.setOrigin( ''-100 300 90'' );'#10 +
    '  sys.waitFrame();'#10 +
    '  $turned1.restorePosition();');
  Assert.Contains(FLog.Entries.Text, 'teleported ''turned1'' which has the pushing mover ''bound1'' bound to it');
  Assert.IsTrue(Entity('bound1').GetPhysics.GetOrigin.Compare(TIdVec3.Create(-200, 420, 40), 0.01), 'it comes along ' +
    string(Entity('bound1').GetPhysics.GetOrigin.ToString));
end;

procedure TTestD3GameEntityPlaceEvents.RestorePositionDiUnAttoreDovrebbeUccidereChiStaLi;
var
  LVictim: TD3AI;
begin
  Compose(
    '  setOrigin( ''-350 300 40'' );'#10 +
    '  $victim1.setOrigin( ''-395 400 40.25'' );'#10 +
    '  restorePosition();'#10 +
    '  if ( getOrigin() == ''-400 400 40.25'' ) { setKey( "origin", "ok" ); }');
  LVictim := Entity('victim1') as TD3AI;
  Assert.AreEqual('ok', Key('origin'), 'a clip epsilon above ' + FLog.Entries.Text);
  Assert.IsTrue(LVictim.Health <= 0, 'telefragged');
  Assert.Contains(FLog.Entries.Text, '''watcher1'' telefragged ''victim1''');
end;

procedure TTestD3GameEntityPlaceEvents.RestorePositionDiUnAttoreNascostoNonDovrebbeUccidere;
begin
  Compose(
    '  setOrigin( ''-350 300 40'' );'#10 +
    '  $victim1.setOrigin( ''-395 400 40.25'' );'#10 +
    '  hide();'#10 +
    '  restorePosition();');
  Assert.IsTrue(Entity('victim1').Health > 0, 'alive ' + FLog.Entries.Text);
end;

procedure TTestD3GameEntityPlaceEvents.SetHealthDovrebbeCambiareLaSaluteEAiDead;
begin
  Compose(
    '  setHealth( 0 );'#10 +
    '  if ( AI_DEAD ) { setKey( "dead", "yes" ); }'#10 +
    '  setHealth( 7.9 );'#10 +
    '  if ( !AI_DEAD ) { setKey( "alive", "yes" ); }');
  Assert.AreEqual('yes', Key('dead'), 'health 0: AI_DEAD ' + FLog.Entries.Text);
  Assert.AreEqual('yes', Key('alive'), 'health 7: not dead');
  Assert.AreEqual(7, Entity('watcher1').Health, 'the float truncated');
  Assert.IsTrue(Entity('watcher1').TakeDamage, 'fl.takedamage');
end;

procedure TTestD3GameEntityPlaceEvents.TravelDistanceSenzaNavigazioneDovrebbeEssereLaDistanzaNelPiano;
var
  LToPoint, LToEntity, LBetween: Single;
begin
  Compose(
    '  setKey( "point", "" + travelDistanceToPoint( ''-400 430 900'' ) );'#10 +
    '  setKey( "entity", "" + travelDistanceToEntity( $plain1 ) );'#10 +
    '  setKey( "between", "" + travelDistanceBetweenPoints( ''0 0 0'', ''30 40 50'' ) );');
  LToPoint := StrToFloat(Key('point'), TFormatSettings.Invariant);
  LToEntity := StrToFloat(Key('entity'), TFormatSettings.Invariant);
  LBetween := StrToFloat(Key('between'), TFormatSettings.Invariant);
  // the height does not count; LengthFast is an estimate, the script writes six decimals
  Assert.AreEqual(Double(TIdVec2.Create(0, 30).LengthFast), Double(LToPoint), 0.00001, FLog.Entries.Text);
  Assert.AreEqual(Double(TIdVec2.Create(100, 0).LengthFast), Double(LToEntity), 0.00001);
  Assert.AreEqual(Double(TIdVec2.Create(30, 40).LengthFast), Double(LBetween), 0.00001);
  Assert.IsTrue(Abs(LBetween - 50) < 0.5, 'about 50');
end;

procedure TTestD3GameEntityPlaceEvents.TestAnimMoveDovrebbeDireSeLAnimazioneSiPuoFare;
begin
  Compose(
    '  setKey( "idle", "" + testAnimMove( "idle" ) );'#10 +
    '  setKey( "missing", "" + testAnimMove( "walk_missing" ) );');
  Assert.AreEqual('1', Key('idle'), 'nothing blocks the idle of the cube ' + FLog.Entries.Text);
  Assert.AreEqual('0', Key('missing'), 'no such animation');
end;

procedure TTestD3GameEntityPlaceEvents.TestAnimMoveTowardEnemyDovrebbeVolereUnNemico;
begin
  Compose(
    '  setKey( "alone", "" + testAnimMoveTowardEnemy( "idle" ) );'#10 +
    '  while( getFloatKey( "enemy" ) == 0 ) { sys.waitFrame(); }'#10 +
    '  setKey( "idle", "" + testAnimMoveTowardEnemy( "idle" ) );'#10 +
    '  setKey( "missing", "" + testAnimMoveTowardEnemy( "walk_missing" ) );');
  Assert.AreEqual('0', Key('alone'), 'no enemy ' + FLog.Entries.Text);
  (Entity('watcher1') as TD3AI).Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Entity('watcher1').SpawnArgs.SetValue('enemy', '1');
  Frames(2);
  Assert.AreEqual('1', Key('idle'), 'nothing blocks the idle of the cube ' + FLog.Entries.Text);
  Assert.AreEqual('0', Key('missing'), 'no such animation');
end;

procedure TTestD3GameEntityPlaceEvents.GetSizeDovrebbeDareIlRiquadroDelCorpo;
begin
  Compose(
    '  if ( getSize() == ''16 16 64'' ) { setKey( "size", "ok" ); }'#10 +
    '  if ( $plain1.getSize() == ''16 16 16'' ) { setKey( "plain", "ok" ); }');
  Assert.AreEqual('ok', Key('size'), 'the AI ' + FLog.Entries.Text);
  Assert.AreEqual('ok', Key('plain'), 'a still entity');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityPlaceEvents);

end.
