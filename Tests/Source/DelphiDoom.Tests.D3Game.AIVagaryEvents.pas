{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the events of idAI_Vagary,   }
{  that chooses a loose object and throws it at its enemy, in a game of the    }
{  composition root (synthetic data). Expected values worked out by hand from  }
{  AI_Vagary.cpp: no C++ parity.                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIVagaryEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Moveable, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>A vagary at -200 0 on the floor, the player at 100 0 and a box where the test wants it</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIVagaryEvents = class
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
    procedure Compose(const ABoxOrigin: AnsiString; const AInit: AnsiString = '');
    function Vagary: TD3AI;
    function Box: TD3Moveable;
    procedure SeeThePlayer;
    procedure Frames(const ACount: Integer);
    function Choose(const AMinDistance: Single = 200): TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>A box on its side, far from the enemy and with a free way: it is the one</summary>
    [Test]
    procedure DovrebbeScegliereLOggettoConLaTraiettoriaLibera;
    /// <summary>The original would use a nil enemy</summary>
    [Test]
    procedure SenzaNemicoNonDovrebbeScegliereNulla;
    /// <summary>A hidden object stays where it is</summary>
    [Test]
    procedure NonDovrebbeScegliereUnOggettoNascosto;
    /// <summary>Nearer to the eyes of the enemy than the distance of the script</summary>
    [Test]
    procedure NonDovrebbeScegliereUnOggettoTroppoVicinoAlNemico;
    /// <summary>The vagary stands between the object and the enemy</summary>
    [Test]
    procedure NonDovrebbeScegliereUnOggettoDietroDiSe;
    /// <summary>A pillar on the way from the object to the enemy, too high for the other arc</summary>
    [Test]
    procedure NonDovrebbeScegliereUnOggettoConUnOstacolo;
    /// <summary>The object flies at the speed asked to the eyes of the enemy and hurts</summary>
    [Test]
    procedure DovrebbeLanciareLOggettoVersoGliOcchiDelNemico;
    /// <summary>Without an enemy the object flies where the vagary looks</summary>
    [Test]
    procedure SenzaNemicoDovrebbeLanciareInAvanti;
    /// <summary>The two events called by the script of the monster</summary>
    [Test]
    procedure LoScriptDovrebbeScegliereELanciare;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files, DelphiDoom.D3Game.AI.VagaryEvents,
  DelphiDoom.Tests.D3Game.AseCube, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'scriptEvent string getName();'#10 +
    'scriptEvent entity vagary_ChooseObjectToThrow( vector mins, vector maxs, float speed, float minDist, ' +
    'float offset );'#10 +
    'scriptEvent void vagary_ThrowObjectAtEnemy( entity ent, float speed );'#10 +
    'object thrower { void init(); };'#10 +
    'void thrower::init() {'#10'  entity ent;'#10'%s'#10'  while( 1 ) { sys.waitFrame(); }'#10'}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef boss { "spawnclass" "idAI_Vagary" "model" "test_cube" "size" "32 32 64" "health" "20" ' +
    '"team" "1" }'#10 +
    'entityDef loose_box { "spawnclass" "idMoveable" "model" "models/cube.ase" "density" "0.5" "damageWhenActive" "1" }'#10 +
    'entityDef pillar { "spawnclass" "idStaticEntity" "size" "8 64 1000" "solid" "1" }'#10;
  SEntities =
    '// entity 3'#10'{'#10'"classname" "boss"'#10'"name" "vagary1"'#10'"origin" "-200 0 1"'#10 +
    '"scriptobject" "thrower"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "pillar"'#10'"name" "pillar1"'#10'"origin" "0 -200 0"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "loose_box"'#10'"name" "box"'#10'"origin" "%s"'#10'}'#10;
  // the frames in which the box falls and comes to rest
  FALL_FRAMES = 60;
  SBesideBox = '-200 200 9';
  SBehindBox = '-400 0 9';
  // the pillar stands between it and the player
  SScreenedBox = '-100 -400 9';
  // the throw of ai_monster_boss_vagary.script
  THROW_SPEED: Single = 1000;
  THROW_OFFSET: Single = 20;
  BOX_SIDE: Single = 512;

procedure TTestD3GameAIVagaryEvents.Setup;
begin
  FFrame := 0;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('models/cube.ase', TD3AseCube.Text);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
end;

procedure TTestD3GameAIVagaryEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIVagaryEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIVagaryEvents.Compose(const ABoxOrigin, AInit: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN +
    AnsiString(Format(string(SScript), [string(AInit)])));
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + AnsiString(Format(string(SEntities), [string(ABoxOrigin)])));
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

function TTestD3GameAIVagaryEvents.Vagary: TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity('vagary1');
  Assert.IsTrue(LEntity is TD3AI, 'vagary1 ' + FLog.Entries.Text);
  Result := TD3AI(LEntity);
end;

function TTestD3GameAIVagaryEvents.Box: TD3Moveable;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity('box');
  Assert.IsTrue(LEntity is TD3Moveable, 'box ' + FLog.Entries.Text);
  Result := TD3Moveable(LEntity);
  Assert.IsNotNull(Result.Body, FLog.Entries.Text);
end;

procedure TTestD3GameAIVagaryEvents.SeeThePlayer;
begin
  Vagary.Enemy.SetEnemy(FComposition.Game.GetLocalPlayer);
  Assert.AreEqual<TObject>(FComposition.Game.GetLocalPlayer, Vagary.Enemy.GetEnemy, FLog.Entries.Text);
  Assert.IsTrue(Vagary.Enemy.LastVisibleEnemyEyeOffset.Z > 30, 'the eyes of the player are above his feet');
end;

procedure TTestD3GameAIVagaryEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAIVagaryEvents.Choose(const AMinDistance: Single): TD3Entity;
begin
  Result := TD3AIVagaryEvents.ChooseObjectToThrow(Vagary, FComposition.Game,
    TGeoBounds.Make(TIdVec3.Create(-BOX_SIDE, -BOX_SIDE, -BOX_SIDE), TIdVec3.Create(BOX_SIDE, BOX_SIDE, BOX_SIDE)),
    THROW_SPEED, AMinDistance, THROW_OFFSET);
end;

procedure TTestD3GameAIVagaryEvents.DovrebbeScegliereLOggettoConLaTraiettoriaLibera;
begin
  Compose(SBesideBox);
  SeeThePlayer;
  Assert.AreEqual<TObject>(Box, Choose, FLog.Entries.Text);
end;

procedure TTestD3GameAIVagaryEvents.SenzaNemicoNonDovrebbeScegliereNulla;
begin
  Compose(SBesideBox);
  Assert.IsNull(Vagary.Enemy.GetEnemy, 'no enemy');
  Assert.IsNull(Choose);
end;

procedure TTestD3GameAIVagaryEvents.NonDovrebbeScegliereUnOggettoNascosto;
begin
  Compose(SBesideBox);
  SeeThePlayer;
  Box.Hide;
  Assert.IsNull(Choose);
end;

procedure TTestD3GameAIVagaryEvents.NonDovrebbeScegliereUnOggettoTroppoVicinoAlNemico;
begin
  Compose(SBesideBox);
  SeeThePlayer;
  // the box is 360 units from the player
  Assert.IsNull(Choose(400), 'nearer than 400');
  Assert.IsNotNull(Choose(330), 'farther than 330');
end;

procedure TTestD3GameAIVagaryEvents.NonDovrebbeScegliereUnOggettoDietroDiSe;
begin
  Compose(SBehindBox);
  SeeThePlayer;
  Assert.IsNull(Choose);
end;

procedure TTestD3GameAIVagaryEvents.NonDovrebbeScegliereUnOggettoConUnOstacolo;
begin
  Compose(SScreenedBox);
  SeeThePlayer;
  Assert.IsNull(Choose, 'the pillar');
  FComposition.Game.FindEntity('pillar1').GetPhysics.SetContents(0);
  Assert.AreEqual<TObject>(Box, Choose, 'without it');
end;

procedure TTestD3GameAIVagaryEvents.DovrebbeLanciareLOggettoVersoGliOcchiDelNemico;
var
  LVelocity: TIdVec3;
begin
  Compose(SBesideBox);
  SeeThePlayer;
  TD3AIVagaryEvents.ThrowObjectAtEnemy(Vagary, FComposition.Game, Box, THROW_SPEED);
  LVelocity := Box.Body.GetLinearVelocity;
  // the tables of idMath::InvSqrt and the approximation of SinCos
  Assert.AreEqual(Double(THROW_SPEED), Double(LVelocity.Length), 1);
  // from -200 200 to 100 0
  Assert.AreEqual(Double(-200 / 300), Double(LVelocity.Y / LVelocity.X), 0.01, 'toward the enemy');
  Assert.IsTrue(LVelocity.X > 0, 'and not away from it');
  Assert.IsTrue(LVelocity.Z > 0, 'up to the eyes');
  Assert.IsTrue(Box.CanDamage, 'it does damage');
end;

procedure TTestD3GameAIVagaryEvents.SenzaNemicoDovrebbeLanciareInAvanti;
var
  LVelocity: TIdVec3;
begin
  Compose(SBesideBox);
  TD3AIVagaryEvents.ThrowObjectAtEnemy(Vagary, FComposition.Game, Box, THROW_SPEED);
  LVelocity := Box.Body.GetLinearVelocity;
  Assert.AreEqual(Double(THROW_SPEED), Double(LVelocity.X), 0.5, 'the vagary looks along x');
  Assert.AreEqual(Double(0), Double(LVelocity.Y), 0.5);
  Assert.AreEqual(Double(0), Double(LVelocity.Z), 0.5);
end;

procedure TTestD3GameAIVagaryEvents.LoScriptDovrebbeScegliereELanciare;
begin
  Compose(SBesideBox, '  while( getFloatKey( "go" ) == 0 ) { sys.waitFrame(); }'#10 +
    '  ent = vagary_ChooseObjectToThrow( ''-512 -512 -512'', ''512 512 512'', 1000, 200, 20 );'#10 +
    '  setKey( "chosen", ent.getName() );'#10'  vagary_ThrowObjectAtEnemy( ent, 1000 );');
  SeeThePlayer;
  Vagary.SpawnArgs.SetValue('go', '1');
  Frames(2);
  Assert.AreEqual('box', string(Vagary.SpawnArgs.GetString('chosen')), FLog.Entries.Text);
  Assert.IsTrue(Box.Body.GetLinearVelocity.X > 500, 'thrown');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIVagaryEvents);

end.
