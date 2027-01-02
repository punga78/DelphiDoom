{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - an AI that flies, its charge }
{  and the events of its script, in a game of the composition root             }
{  (synthetic data). Expected values worked out by hand from AI.cpp and        }
{  AI_events.cpp: no C++ parity.                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIFlyEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>An AI at -400 400, 40 units over the floor, facing the player (100 0 20) with nothing between</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIFlyEvents = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const AInit: AnsiString; const AKeys: AnsiString = '');
    function Entity(const AName: AnsiString): TD3Entity;
    function Watcher: TD3AI;
    procedure SeeThePlayer;
    procedure Frames(const ACount: Integer);
    /// <summary>The height of the eyes of the player in the world</summary>
    function EyesOfThePlayer: Single;
    function VelocityOfWatcher: TIdVec3;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The keys of the spawn and the events of the script that change them</summary>
    [Test]
    procedure GliEventiDovrebberoCambiareVelocitaEQuota;
    /// <summary>Who walks falls: the flight needs its move type</summary>
    [Test]
    procedure ChiCamminaDovrebbeCadere;
    /// <summary>Without gravity, and with an enemy toward the height of its eyes</summary>
    [Test]
    procedure ChiVolaDovrebbeAndareAllaQuotaDelNemicoSenzaCadere;
    /// <summary>Killed: the gravity is back</summary>
    [Test]
    procedure ChiMuoreInVoloDovrebbeCadere;
    /// <summary>The distance from the eyes of the enemy (the fly offset over them); 0 without an enemy</summary>
    [Test]
    procedure TestChargeAttackDovrebbeDareLaDistanzaSeLaViaELibera;
    /// <summary>A solid between the two: no charge</summary>
    [Test]
    procedure TestChargeAttackDovrebbeDareZeroSeUnOstacoloFermaLaCarica;
    /// <summary>The charge goes straight at the fly speed, hurts the enemy once and ends</summary>
    [Test]
    procedure LaCaricaInVoloDovrebbeColpireIlNemicoUnaVolta;
    /// <summary>Who walks charges the origin of the enemy; the flying one the point over its eyes</summary>
    [Test]
    procedure LaCaricaDiChiCamminaDovrebbePuntareAllOrigine;
    /// <summary>Only the height of the destination changes; an AI that walks does not go</summary>
    [Test]
    procedure MoveToEnemyHeightDovrebbeCambiareSoloLaQuota;
    /// <summary>The first area far enough in the plane; none: the destination is unreachable</summary>
    [Test]
    procedure MoveOutOfRangeDovrebbeAndareNellAreaLontana;
    /// <summary>The destination of a move to the enemy rises to its eyes and to the fly offset</summary>
    [Test]
    procedure MoveToEnemyInVoloDovrebbeMirareAgliOcchi;
    /// <summary>A flying AI without a joint to tilt leans with its whole body, and stands upright when it stops</summary>
    [Test]
    procedure ChiVolaDovrebbeInclinarsi;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Aas.D3.Intf, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData,
  DelphiDoom.Tests.D3Game.FakeNavigator;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent void setMoveType( float type );'#10 +
    'scriptEvent void setFlySpeed( float speed );'#10 +
    'scriptEvent void setFlyOffset( float offset );'#10 +
    'scriptEvent void clearFlyOffset();'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'object watcher { boolean AI_MOVE_DONE; boolean AI_DEST_UNREACHABLE; void init(); };'#10 +
    'void watcher::init() {'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  // MOVETYPE_FLY of the scripts is 3
  SFly = '  setMoveType( 3 );'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" ' +
    '"fly_speed" "140" "fly_offset" "-20" "melee_range" "20" }'#10 +
    'entityDef damage_charge { "damage" "10" }'#10 +
    'entityDef pillar { "spawnclass" "idStaticEntity" "size" "64 64 200" "solid" "1" }'#10;
  SHeavyOffset = '"fly_offset" "40"'#10;
  FLY_SPEED = 140;
  FLY_OFFSET = -20;
  FRAMES_A_SECOND = 62;

procedure TTestD3GameAIFlyEvents.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameAIFlyEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIFlyEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIFlyEvents.Compose(const AInit: AnsiString; const AKeys: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN +
    AnsiString(Format(string(SScript), [string(AInit)])));
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) +
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "watcher1"'#10'"origin" "-400 400 40"'#10 +
    '"angle" "-38.66"'#10'"scriptobject" "watcher"'#10 + AKeys + '}'#10);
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

function TTestD3GameAIFlyEvents.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameAIFlyEvents.Watcher: TD3AI;
begin
  Result := Entity('watcher1') as TD3AI;
end;

procedure TTestD3GameAIFlyEvents.SeeThePlayer;
begin
  Watcher.Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Assert.AreEqual<TObject>(FComposition.Game.GetLocalPlayer, Watcher.Enemy.GetEnemy, FLog.Entries.Text);
end;

procedure TTestD3GameAIFlyEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

function TTestD3GameAIFlyEvents.EyesOfThePlayer: Single;
begin
  Result := TD3ActorEyes.EyePosition(FComposition.Game.GetLocalPlayer).Z;
end;

function TTestD3GameAIFlyEvents.VelocityOfWatcher: TIdVec3;
begin
  Result := (Watcher.GetPhysics as ID3LinearVelocity).GetLinearVelocity;
end;

procedure TTestD3GameAIFlyEvents.GliEventiDovrebberoCambiareVelocitaEQuota;
begin
  Compose(SFly + '  setFlySpeed( 440 );'#10'  setFlyOffset( 33 );'#10 +
    '  while( getFloatKey( "go" ) == 0 ) { sys.waitFrame(); }'#10'  clearFlyOffset();');
  Assert.AreEqual(Ord(TD3MoveType.Fly), Ord(Watcher.Movement.State.MoveType), FLog.Entries.Text);
  Assert.AreEqual(Double(440), Double(Watcher.Movement.FlySpeed), 0.0);
  Assert.AreEqual(33, Watcher.Movement.FlyOffset);
  Watcher.SpawnArgs.SetValue('go', '1');
  Frames(2);
  Assert.AreEqual(FLY_OFFSET, Watcher.Movement.FlyOffset, 'the key again');
  // the speed of a move goes with the fly speed only if it is that
  Watcher.Movement.DirectMoveToPosition(TIdVec3.Create(-400, 0, 40));
  Watcher.Movement.ChangeFlySpeed(200);
  Assert.AreEqual(Double(200), Double(Watcher.Movement.State.Speed), 0.0);
  Watcher.Movement.FlySpeed := 300;
  Watcher.Movement.ChangeFlySpeed(100);
  Assert.AreEqual(Double(200), Double(Watcher.Movement.State.Speed), 0.0, 'a speed of its own');
end;

procedure TTestD3GameAIFlyEvents.ChiVolaDovrebbeAndareAllaQuotaDelNemicoSenzaCadere;
var
  LHeight: Single;
begin
  Compose(SFly);
  Frames(FRAMES_A_SECOND);
  LHeight := Watcher.GetPhysics.GetOrigin.Z;
  Assert.AreEqual(Double(40), Double(LHeight), 15.0, 'it floats and bobs ' + FLog.Entries.Text);
  // without a move the speed fades, but the height of the enemy keeps pulling
  Watcher.Movement.FlyOffset := 60;
  SeeThePlayer;
  Frames(20 * FRAMES_A_SECOND);
  Assert.IsTrue(Watcher.GetPhysics.GetOrigin.Z > LHeight + 30, Format('up to the enemy: %f, eyes at %f',
    [Watcher.GetPhysics.GetOrigin.Z, EyesOfThePlayer]));
end;

procedure TTestD3GameAIFlyEvents.ChiCamminaDovrebbeCadere;
begin
  Compose('');
  Frames(FRAMES_A_SECOND);
  Assert.AreEqual(Double(0), Double(Watcher.GetPhysics.GetOrigin.Z), 1.0, 'who walks falls');
end;

procedure TTestD3GameAIFlyEvents.ChiMuoreInVoloDovrebbeCadere;
begin
  Compose(SFly);
  Frames(FRAMES_A_SECOND);
  Watcher.Damage('damage_charge', 10.0);
  Frames(2 * FRAMES_A_SECOND);
  Assert.IsTrue(Watcher.Health <= 0, FLog.Entries.Text);
  Assert.AreEqual(Double(0), Double(Watcher.GetPhysics.GetOrigin.Z), 1.0);
end;

procedure TTestD3GameAIFlyEvents.TestChargeAttackDovrebbeDareLaDistanzaSeLaViaELibera;
var
  LTarget: TIdVec3;
begin
  Compose(SFly);
  Assert.AreEqual(Double(0), Double(Watcher.TestChargeAttack), 0.0, 'no enemy');
  SeeThePlayer;
  LTarget := FComposition.Game.GetLocalPlayer.GetPhysics.GetOrigin;
  LTarget.Z := EyesOfThePlayer + FLY_OFFSET;
  Assert.AreEqual(Double((LTarget - Watcher.GetPhysics.GetOrigin).Length), Double(Watcher.TestChargeAttack), 2.0,
    FLog.Entries.Text);
end;

procedure TTestD3GameAIFlyEvents.TestChargeAttackDovrebbeDareZeroSeUnOstacoloFermaLaCarica;
begin
  Compose(SFly, '}'#10'// entity 4'#10'{'#10'"classname" "pillar"'#10'"name" "pillar1"'#10 +
    '"origin" "-150 200 0"'#10);
  SeeThePlayer;
  Assert.AreEqual(Double(0), Double(Watcher.TestChargeAttack), 0.0, FLog.Entries.Text);
end;

procedure TTestD3GameAIFlyEvents.LaCaricaInVoloDovrebbeColpireIlNemicoUnaVolta;
var
  LHealth, LFrame, LLost: Integer;
  LVelocity: TIdVec3;
begin
  Compose(SFly);
  SeeThePlayer;
  LHealth := FComposition.Game.GetLocalPlayer.Health;
  Watcher.Movement.ChangeFlySpeed(440);
  Watcher.ChargeAttack('damage_charge');
  Assert.AreEqual(Ord(TD3MoveCommand.ToPositionDirect), Ord(Watcher.Movement.State.Command), FLog.Entries.Text);
  Assert.AreEqual('damage_charge', string(Watcher.Missile.Attack));
  Frames(10);
  LVelocity := VelocityOfWatcher;
  Assert.AreEqual(Double(440), Double(LVelocity.Length), 1.0, 'straight, without damping');
  Assert.AreEqual(LHealth, FComposition.Game.GetLocalPlayer.Health, 'still far');
  LFrame := 0;
  while (Watcher.Missile.Attack <> '') and (LFrame < 3 * FRAMES_A_SECOND) do
  begin
    Frames(1);
    Inc(LFrame);
  end;
  Assert.AreEqual('', string(Watcher.Missile.Attack), 'the attack is over');
  Frames(10);
  // the skill and the dynamic protection of idPlayer take something from the 10 points
  LLost := LHealth - FComposition.Game.GetLocalPlayer.Health;
  Assert.IsTrue((LLost > 0) and (LLost <= 10), Format('hurt once: %d', [LLost]));
end;

procedure TTestD3GameAIFlyEvents.LaCaricaDiChiCamminaDovrebbePuntareAllOrigine;
var
  LOrigin: TIdVec3;
begin
  Compose('');
  Watcher.ChargeAttack('damage_charge');
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationNotFound), Ord(Watcher.Movement.State.Status), 'no enemy');
  Assert.AreEqual('', string(Watcher.Missile.Attack));
  SeeThePlayer;
  LOrigin := FComposition.Game.GetLocalPlayer.GetPhysics.GetOrigin;
  Watcher.ChargeAttack('damage_charge');
  Assert.AreEqual(Double(LOrigin.Z), Double(Watcher.Movement.State.Destination.Z), 0.001);
  Watcher.Movement.SetMoveType(TD3MoveType.Fly);
  Watcher.ChargeAttack('damage_charge');
  Assert.AreEqual(Double(EyesOfThePlayer + FLY_OFFSET), Double(Watcher.Movement.State.Destination.Z), 0.001);
  Assert.AreEqual(Double(FLY_SPEED), Double(VelocityOfWatcher.Length), 0.1, 'launched');
end;

procedure TTestD3GameAIFlyEvents.MoveToEnemyHeightDovrebbeCambiareSoloLaQuota;
var
  LBefore: TIdVec3;
begin
  Compose('');
  SeeThePlayer;
  Watcher.MoveToEnemyHeight;
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationNotFound), Ord(Watcher.Movement.State.Status), 'it walks');
  Watcher.Movement.SetMoveType(TD3MoveType.Fly);
  LBefore := Watcher.Movement.State.Destination;
  Watcher.MoveToEnemyHeight;
  Assert.AreEqual(Ord(TD3MoveCommand.ToEnemyHeight), Ord(Watcher.Movement.State.Command));
  Assert.AreEqual(Double(EyesOfThePlayer + FLY_OFFSET), Double(Watcher.Movement.State.Destination.Z), 0.5);
  Assert.AreEqual(Double(LBefore.X), Double(Watcher.Movement.State.Destination.X), 0.0);
  Assert.AreEqual(Double(0), Double(Watcher.Movement.State.Speed), 0.0);
end;

procedure TTestD3GameAIFlyEvents.MoveOutOfRangeDovrebbeAndareNellAreaLontana;
var
  LNavigator: TD3FakeNavigator;
  LNavigatorRef: IAasNavigator;
begin
  Compose(SFly);
  LNavigator := TD3FakeNavigator.Create;
  LNavigatorRef := LNavigator;
  LNavigator.Centers := [TIdVec3.Create(0, 300, 0), TIdVec3.Create(-300, 100, 0)];
  Watcher.Movement.Aas := LNavigatorRef;
  Watcher.MoveOutOfRange(nil, 350);
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationUnreachable), Ord(Watcher.Movement.State.Status), 'no entity');
  SeeThePlayer;
  // 316 units from the player, then 412
  Watcher.MoveOutOfRange(FComposition.Game.GetLocalPlayer, 350);
  Assert.AreEqual(Ord(TD3MoveCommand.OutOfRange), Ord(Watcher.Movement.State.Command), FLog.Entries.Text);
  Assert.AreEqual(2, Watcher.Movement.State.ToAreaNum);
  Assert.AreEqual(Double(350), Double(Watcher.Movement.State.Range), 0.0);
  Assert.AreEqual(Double(FLY_SPEED), Double(Watcher.Movement.State.Speed), 0.0);
  Watcher.Movement.SaveMove;
  Watcher.Movement.StopMove(TD3MoveStatus.Done);
  Watcher.RestoreMove;
  Assert.AreEqual(Ord(TD3MoveCommand.OutOfRange), Ord(Watcher.Movement.State.Command), 'restored');
  Assert.AreEqual(Double(350), Double(Watcher.Movement.State.Range), 0.0);
  Watcher.MoveOutOfRange(FComposition.Game.GetLocalPlayer, 1000);
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationUnreachable), Ord(Watcher.Movement.State.Status), 'too far');
end;

procedure TTestD3GameAIFlyEvents.MoveToEnemyInVoloDovrebbeMirareAgliOcchi;
begin
  Compose(SFly, SHeavyOffset);
  SeeThePlayer;
  Watcher.MoveToEnemy;
  Assert.AreEqual(Ord(TD3MoveCommand.ToEnemy), Ord(Watcher.Movement.State.Command), FLog.Entries.Text);
  Frames(2);
  Assert.AreEqual(Double(EyesOfThePlayer + 40), Double(Watcher.Movement.State.Destination.Z), 1.0);
end;

procedure TTestD3GameAIFlyEvents.ChiVolaDovrebbeInclinarsi;
begin
  Compose(SFly);
  SeeThePlayer;
  Watcher.ChargeAttack('damage_charge');
  // straight ahead and up: the pitch follows the vertical part of the velocity
  Frames(20);
  Assert.IsTrue(Watcher.Flight.IsLeaning, FLog.Entries.Text);
  Assert.AreEqual(Double(-Sin(Watcher.Flight.Pitch * Pi / 180)), Double(Watcher.ViewAxis.Rows[0].Z), 0.001,
    'the whole body');
  Watcher.Damage('damage_charge', 10.0);
  Frames(3);
  Assert.AreEqual(Double(0), Double(Watcher.ViewAxis.Rows[0].Z), 0.001, 'a dead one does not lean');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIFlyEvents);

end.
