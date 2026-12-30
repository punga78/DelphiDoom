{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events with which an AI  }
{  leaps (predictEnemyPos, getJumpVelocity, setLinearVelocity) in a game of    }
{  the composition root (synthetic data). Expected values worked out by hand   }
{  from AI_events.cpp and AI_pathing.cpp: no C++ parity.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIJumpEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>An AI at -400 400 on the floor, the player at 100 0 and a solid pillar at 40 0 between -100 0 and it</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIJumpEvents = class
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
    procedure Compose(const AInit: AnsiString);
    function Leaper: TD3AI;
    procedure SeeThePlayer;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Without an enemy the origin of the AI</summary>
    [Test]
    procedure PredictEnemyPosSenzaNemicoDovrebbeDareLaPropriaOrigine;
    /// <summary>The last visible position plus the velocity of the enemy for the seconds</summary>
    [Test]
    procedure PredictEnemyPosDovrebbeSeguireLaVelocitaDelNemico;
    /// <summary>The speed asked, up and toward the position; zero without an enemy</summary>
    [Test]
    procedure GetJumpVelocityDovrebbeAndareVersoLaPosizione;
    /// <summary>A pillar in the way that is not the enemy: no leap</summary>
    [Test]
    procedure GetJumpVelocityDovrebbeEssereNullaConUnOstacolo;
    /// <summary>gameLocal.Error</summary>
    [Test]
    procedure GetJumpVelocityConVelocitaNullaDovrebbeEssereUnErrore;
    /// <summary>The leap of the scripts: the AI leaves the floor with the velocity and comes down further on</summary>
    [Test]
    procedure SetLinearVelocityDovrebbeFareSaltareLIA;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.AI.JumpEvents, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'scriptEvent void setLinearVelocity( vector velocity );'#10 +
    'scriptEvent vector predictEnemyPos( float time );'#10 +
    'scriptEvent vector getJumpVelocity( vector pos, float speed, float max_height );'#10 +
    'object leaper { boolean AI_ONGROUND; void init(); };'#10 +
    'void leaper::init() {'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" }'#10 +
    'entityDef pillar { "spawnclass" "idStaticEntity" "size" "8 64 200" "solid" "1" }'#10;
  SEntities =
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "leaper1"'#10'"origin" "-400 400 40"'#10 +
    '"scriptobject" "leaper"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "pillar"'#10'"name" "pillar1"'#10'"origin" "40 0 0"'#10'}'#10;
  // the frames in which the AI falls to the floor
  FALL_FRAMES = 60;
  // IMP_LEAP_SPEED and IMP_LEAP_MAXHEIGHT of ai_monster_demon_imp.script
  LEAP_SPEED = 650;
  LEAP_MAX_HEIGHT = 48;

procedure TTestD3GameAIJumpEvents.Setup;
begin
  FFrame := 0;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameAIJumpEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIJumpEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIJumpEvents.Compose(const AInit: AnsiString);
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
  Frames(FALL_FRAMES);
end;

function TTestD3GameAIJumpEvents.Leaper: TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity('leaper1');
  Assert.IsTrue(LEntity is TD3AI, 'leaper1 ' + FLog.Entries.Text);
  Result := TD3AI(LEntity);
end;

procedure TTestD3GameAIJumpEvents.SeeThePlayer;
begin
  Leaper.Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Assert.AreEqual<TObject>(FComposition.Game.GetLocalPlayer, Leaper.Enemy.GetEnemy, FLog.Entries.Text);
end;

procedure TTestD3GameAIJumpEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

procedure TTestD3GameAIJumpEvents.PredictEnemyPosSenzaNemicoDovrebbeDareLaPropriaOrigine;
var
  LPosition, LOrigin: TIdVec3;
begin
  Compose('');
  LOrigin := Leaper.GetPhysics.GetOrigin;
  LPosition := TD3AIJumpEvents.PredictEnemyPos(Leaper, 1);
  Assert.AreEqual(Double(LOrigin.X), Double(LPosition.X), 0.0);
  Assert.AreEqual(Double(LOrigin.Y), Double(LPosition.Y), 0.0);
  Assert.AreEqual(Double(LOrigin.Z), Double(LPosition.Z), 0.0);
end;

procedure TTestD3GameAIJumpEvents.PredictEnemyPosDovrebbeSeguireLaVelocitaDelNemico;
var
  LBody: ID3BodyVelocity;
  LPosition, LLast: TIdVec3;
begin
  Compose('');
  SeeThePlayer;
  Assert.IsTrue(Supports(FComposition.Game.GetLocalPlayer.GetPhysics, ID3BodyVelocity, LBody));
  LBody.SetBodyLinearVelocity(TIdVec3.Create(0, 100, 0), 0);
  LLast := Leaper.Enemy.LastVisibleEnemyPos;
  LPosition := TD3AIJumpEvents.PredictEnemyPos(Leaper, 0.5);
  Assert.AreEqual(Double(LLast.X), Double(LPosition.X), 0.1);
  Assert.AreEqual(Double(LLast.Y + 50), Double(LPosition.Y), 0.1, 'half a second at 100 units per second');
end;

procedure TTestD3GameAIJumpEvents.GetJumpVelocityDovrebbeAndareVersoLaPosizione;
var
  LTarget, LVelocity: TIdVec3;
begin
  Compose('');
  LTarget := Leaper.GetPhysics.GetOrigin + TIdVec3.Create(200, -100, 0);
  LVelocity := TD3AIJumpEvents.GetJumpVelocity(Leaper, FComposition.Game, LTarget, LEAP_SPEED, LEAP_MAX_HEIGHT);
  Assert.AreEqual(Double(0), Double(LVelocity.Length), 0.0, 'no enemy');
  SeeThePlayer;
  LVelocity := TD3AIJumpEvents.GetJumpVelocity(Leaper, FComposition.Game, LTarget, LEAP_SPEED, LEAP_MAX_HEIGHT);
  // the tables of idMath::InvSqrt and the approximation of SinCos
  Assert.AreEqual(Double(LEAP_SPEED), Double(LVelocity.Length), 0.5);
  Assert.IsTrue(LVelocity.X > 0, 'toward the position');
  Assert.AreEqual(Double(-0.5), Double(LVelocity.Y / LVelocity.X), 0.001, 'in its direction');
  // the low arc: sin( 2a ) = ( sqrt( 200^2 + 100^2 ) - 16 ) * 1066 / 650^2, a = 15.8 degrees
  Assert.AreEqual(Double(177), Double(LVelocity.Z), 2);
end;

procedure TTestD3GameAIJumpEvents.GetJumpVelocityDovrebbeEssereNullaConUnOstacolo;
var
  LOrigin, LVelocity: TIdVec3;
begin
  Compose('');
  SeeThePlayer;
  LOrigin := Leaper.GetPhysics.GetOrigin;
  Leaper.SetOrigin(TIdVec3.Create(-100, 0, LOrigin.Z));
  LVelocity := TD3AIJumpEvents.GetJumpVelocity(Leaper, FComposition.Game, TIdVec3.Create(100, 0, LOrigin.Z),
    LEAP_SPEED, LEAP_MAX_HEIGHT);
  Assert.AreEqual(Double(0), Double(LVelocity.Length), 0.0, 'the pillar');
end;

procedure TTestD3GameAIJumpEvents.GetJumpVelocityConVelocitaNullaDovrebbeEssereUnErrore;
begin
  Compose('');
  SeeThePlayer;
  Assert.WillRaise(
    procedure
    begin
      TD3AIJumpEvents.GetJumpVelocity(Leaper, FComposition.Game, TIdVec3.Create(0, 0, 0), 0, LEAP_MAX_HEIGHT);
    end, ED3GameException);
end;

procedure TTestD3GameAIJumpEvents.SetLinearVelocityDovrebbeFareSaltareLIA;
var
  LFloor: TIdVec3;
  LHighest: Single;
  LIndex: Integer;
begin
  Compose('  while( getFloatKey( "go" ) == 0 ) { sys.waitFrame(); }'#10 +
    '  setLinearVelocity( ''200 0 300'' );'#10'  sys.waitFrame();'#10 +
    '  while( !AI_ONGROUND ) { sys.waitFrame(); }'#10'  setKey( "landed", "yes" );');
  LFloor := Leaper.GetPhysics.GetOrigin;
  Leaper.SpawnArgs.SetValue('go', '1');
  LHighest := LFloor.Z;
  for LIndex := 1 to FALL_FRAMES do
  begin
    Frames(1);
    if Leaper.GetPhysics.GetOrigin.Z > LHighest then
      LHighest := Leaper.GetPhysics.GetOrigin.Z;
  end;
  // 300^2 / ( 2 * 1066 ) = 42 up, 200 * 2 * 300 / 1066 = 113 along (steps of 16 ms)
  Assert.AreEqual(Double(42), Double(LHighest - LFloor.Z), 4, FLog.Entries.Text);
  Assert.AreEqual(Double(113), Double(Leaper.GetPhysics.GetOrigin.X - LFloor.X), 8);
  Assert.AreEqual(Double(LFloor.Z), Double(Leaper.GetPhysics.GetOrigin.Z), 1, 'on the floor again');
  Assert.AreEqual('yes', string(Leaper.SpawnArgs.GetString('landed')), 'AI_ONGROUND');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIJumpEvents);

end.
