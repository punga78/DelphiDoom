{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the entities born after the  }
{  map that the save could not take: the gibs (figures of DropAFs and          }
{  idMoveable items), an idAnimated spawned during the game and the projectile }
{  that an AI made and did not launch (createMissile); the dead actors, whose   }
{  ragdoll runs (killed, fallen, at rest, gibbed); the actors and the ragdolls }
{  with a head (idAFEntity_WithAttachedHead) born after the map                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveBornAfterFigures;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.AFEntity.WithAttachedHead, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   Before, the save refused them (<c>born after the map and the player</c>, and for the AI <c>a projectile made
  ///   and not launched yet</c>). The restore spawns them again from their arguments at their number and spawn id,
  ///   and the classes read what was done to them after the spawn.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveBornAfterFigures = class
  strict private
    type
      /// <summary>A game of the composition on the synthetic map with an AI that gibs and an AI that shoots</summary>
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
        function AI(const AName: AnsiString): TD3AI;
        function CountOfClass(const AClassName: AnsiString): Integer;
        function SpawnAnimated: TD3Entity;
        function SpawnActor: TD3AI;
        function SpawnRagdoll: TD3AFEntityWithAttachedHead;
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Digest: string;
        property Composition: TD3GameComposition read FComposition;
        property Recorder: TIdLibLogRecorder read FLog;
        property Frame: Integer read FFrame write FFrame;
      end;
      /// <summary>What a game does before the frame of the save</summary>
      TStart = reference to procedure(const AGame: TGame);
    class procedure Gib(const AGame: TGame); static;
    class procedure Shoot(const AGame: TGame); static;
    class procedure Animate(const AGame: TGame); static;
    class function Kill(const AVictim: AnsiString; const APainFirst: Boolean; const ADamage: AnsiString): TStart;
      static;
    class function StartedGame(const AStart: TStart; const AFrames: Integer): TGame; static;
    class function StandsOnTheFloor(const AEntity: TD3Entity): Boolean; static;
    class procedure CheckRun(const AStart: TStart; const ASaveFrame, AFramesAfter: Integer); static;
    class procedure CheckBytes(const AStart: TStart; const ASaveFrame: Integer); static;
  public
    /// <summary>
    ///   The gib of an AI drops a figure (DropAFs) and two items (an idAFEntity_Generic and an idMoveable), blown
    ///   away: saved while they fly or lie, the restored game goes on as the run that was not saved until they are
    ///   removed (4 s)
    /// </summary>
    [Test]
    [TestCase('InVolo', '3,280')]
    [TestCase('APezziFermi', '120,160')]
    procedure IPezziDiUnGibDovrebberoPassareDalSalvataggio(const AFramesAfterTheGib, AFramesAfter: Integer);
    /// <summary>A save of the gibs just after the restore has the same bytes as the first one</summary>
    [Test]
    [TestCase('InVolo', '3')]
    [TestCase('APezziFermi', '120')]
    procedure IPezziDiUnGibDovrebberoRiscrivereGliStessiByte(const AFramesAfterTheGib: Integer);
    /// <summary>
    ///   createMissile: the projectile bound to the AI and not launched comes back, the AI holds it again and
    ///   launchMissile sends that one, as in the run that was not saved; the second save has the same bytes
    /// </summary>
    [Test]
    procedure IlProiettileInManoAUnIADovrebbeTornareELanciarsi;
    /// <summary>
    ///   An idAnimated spawned during the game (sys.spawn) plays its animation; the restored game goes on as the run
    ///   that was not saved, and the second save has the same bytes
    /// </summary>
    [Test]
    procedure UnAnimatoNatoDopoLaMappaDovrebbePassareDalSalvataggio;
    /// <summary>
    ///   A dead actor whose ragdoll runs passes through the save (idAF::Restore switches the entity to the physics
    ///   of the figure): killed in one blow (the figure rests where it is), killed after a pain (the figure falls)
    ///   and saved while it falls, saved at rest after the script stopped, and an AI gibbed (its figure, the figure
    ///   it drops, its removal after 4 s). The restored game goes on as the run that was not saved. Before, the save
    ///   refused it; earlier still the restore read the bodies of the ragdoll into the figure of the map, not
    ///   started, and on mars_city1 stopped with an access violation.
    /// </summary>
    [Test]
    [TestCase('Ucciso', 'victim1,False,damage_kill,3,200')]
    [TestCase('InCaduta', 'victim1,True,damage_kill,3,300')]
    [TestCase('Fermo', 'victim1,True,damage_kill,400,60')]
    [TestCase('FattoAPezzi', 'victim2,True,damage_gib,3,300')]
    procedure UnAttoreMortoDovrebbePassareDalSalvataggio(const AVictim: string; const APainFirst: Boolean;
      const ADamage: string; const AFramesAfterTheDeath, AFramesAfter: Integer);
    /// <summary>
    ///   The contacts of a figure are in the save: a mover that moves before its next step finds who stands on it (a
    ///   dead maggot on the lift of recycling1 missed a push after the load)
    /// </summary>
    [Test]
    procedure UnaFiguraATerraDovrebbePoggiareAncoraDopoIlRestore;
    /// <summary>A save of a dead actor just after the restore has the same bytes as the first one</summary>
    [Test]
    [TestCase('Ucciso', 'victim1,False,damage_kill,3')]
    [TestCase('InCaduta', 'victim1,True,damage_kill,3')]
    [TestCase('Fermo', 'victim1,True,damage_kill,400')]
    [TestCase('FattoAPezzi', 'victim2,True,damage_gib,3')]
    procedure UnAttoreMortoDovrebbeRiscrivereGliStessiByte(const AVictim: string; const APainFirst: Boolean;
      const ADamage: string; const AFramesAfterTheDeath: Integer);
    /// <summary>
    ///   An actor spawned during the game (as sys.spawn) with its head and its attachment, alive or killed after its
    ///   spawn (the ragdoll falls, the attachment with <c>remove</c> goes): the restore spawns it again, its spawn
    ///   makes head and attachment again with the ids that follow, and the restored game goes on as the run that was
    ///   not saved, with the same bytes in a second save
    /// </summary>
    [Test]
    [TestCase('Vivo', 'False')]
    [TestCase('Ucciso', 'True')]
    procedure UnAttoreNatoDopoLaMappaDovrebbePassareDalSalvataggio(const AKilled: Boolean);
    /// <summary>
    ///   An idAFEntity_WithAttachedHead spawned during the game (as sys.spawn), falling, or gibbed (the head hidden):
    ///   the restore spawns it again, its spawn makes the head again with the id that follows, and the restored game
    ///   goes on as the run that was not saved, with the same bytes in a second save. Before, the save refused it
    ///   (<c>born after the map and the player</c>).
    /// </summary>
    [Test]
    [TestCase('Cade', 'False')]
    [TestCase('FattoAPezzi', 'True')]
    procedure UnaFiguraConLaTestaNataDopoLaMappaDovrebbePassareDalSalvataggio(const AGibbed: Boolean);
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Md5.JointMat, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.BoxCollisionModel;

const
  SModelName: AnsiString = 'models/box.lwo';
  SModelFile: AnsiString = 'models/box.cm';
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_ragdoll { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" }'#10 +
    'entityDef damage_kill { "damage" "200" }'#10 +
    'entityDef damage_pain { "damage" "10" }'#10 +
    // an actor spawned during the game, with a head and an attachment (both on the joint arm of the cube) and a script
    // object that waits frame after frame (its threads are in the save)
    'entityDef ai_born { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" ' +
    '"def_head" "test_cube" "head_joint" "arm" "def_attach" "anim_attached" "scriptobject" "idler" }'#10 +
    'entityDef anim_attached { "spawnclass" "idAnimated" "model" "test_cube" "joint" "arm" "remove" "1" }'#10 +
    'entityDef ai_gibbable { "spawnclass" "idAI" "model" "test_cube" "ragdoll" "test_figure" "health" "100" ' +
    '"gib" "1" "def_dropgibAF1" "af_gib_test" }'#10 +
    // the entity that gibs is a figure of the map
    'entityDef af_gibbable { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_figure" "gib" "1" "def_dropgibAF1" "af_gib_test" ' +
    '"def_dropgibItem1" "item_gib_test" "dropgibItem1Joint" "arm" "dropgibItem1Offset" "0 0 16" ' +
    '"def_dropgibItem2" "moveable_gib_test" "dropgibItem2Joint" "origin" "dropgibItem2Offset" "0 0 24" }'#10 +
    'entityDef af_gib_test { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_gib" }'#10 +
    'entityDef item_gib_test { "spawnclass" "idAFEntity_Generic" "model" "test_cube" ' +
    '"articulatedFigure" "test_gib" }'#10 +
    'entityDef moveable_gib_test { "spawnclass" "idMoveable" "model" "models/box.lwo" "density" "0.5" }'#10 +
    'entityDef ai_shooter { "spawnclass" "idAI" "model" "test_cube" "health" "100" ' +
    '"def_projectile" "projectile_ai_test" "attack_accuracy" "0" }'#10 +
    'entityDef projectile_ai_test { "spawnclass" "idProjectile" "size" "2 2 2" "mass" "1" "velocity" "400 0 0" ' +
    '"gravity" "0" "detonate_on_world" "1" "detonate_on_actor" "1" "remove_time" "100" }'#10 +
    'entityDef anim_thing { "spawnclass" "idAnimated" "model" "test_cube" }'#10 +
    // a ragdoll with a head of its own (env_ragdoll_*), spawned during the game
    'entityDef ragdoll_born { "spawnclass" "idAFEntity_WithAttachedHead" "model" "test_cube" ' +
    '"articulatedFigure" "test_figure" "def_head" "test_cube" "head_joint" "arm" }'#10 +
    'entityDef damage_gib { "damage" "200" "gib" "1" }'#10;
  // the script object of the actor born after the map: it waits, frame after frame
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'object idler { void init(); };'#10 +
    'void idler::init() {'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10;
  SFigure =
    'articulatedFigure test_figure {'#10 +
    'settings { model "test_cube" }'#10 +
    'body "base" { joint "origin" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 0, 0, 0 ) ' +
    'density 0.5 containedJoints "origin" }'#10 +
    'body "arm" { joint "arm" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 6, 0, 0 ) ' +
    'density 0.5 containedJoints "arm" }'#10 +
    'ballAndSocketJoint "link" { body1 "arm" body2 "base" anchor ( 3, 0, 0 ) }'#10 +
    '}'#10;
  SGibFigure =
    'articulatedFigure test_gib {'#10 +
    'settings { model "test_cube" }'#10 +
    'body "base" { joint "origin" mod orientation model box( ( -2, -2, -2 ), ( 2, 2, 2 ) ) origin ( 0, 0, 0 ) ' +
    'density 0.5 containedJoints "origin arm" }'#10 +
    '}'#10;
  SEntities =
    '{'#10'"classname" "af_gibbable"'#10'"name" "gib1"'#10'"origin" "0 -200 40"'#10'}'#10 +
    '{'#10'"classname" "ai_shooter"'#10'"name" "shooter1"'#10'"origin" "0 200 40"'#10'}'#10 +
    '{'#10'"classname" "ai_ragdoll"'#10'"name" "victim1"'#10'"origin" "200 200 40"'#10'}'#10 +
    '{'#10'"classname" "ai_gibbable"'#10'"name" "victim2"'#10'"origin" "-200 200 40"'#10'}'#10;
  START_FRAMES = 3;
  // the projectile made and held for a while, then launched down in front of the AI
  HOLD_FRAMES = 20;
  FLIGHT_FRAMES = 40;
  ANIMATED_FRAMES = 30;
  // the frames between the pain and the death of the victim
  PAIN_FRAMES = 5;
  // the frames between the spawn of the actor (or its death) and the save
  BORN_ACTOR_FRAMES = 20;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

// the first entity of the digest that differs, as it was and as it is
function Difference(const AExpected, AActual: string): string;
var
  LExpected: TArray<string>;
  LActual: TArray<string>;
  LIndex: Integer;
begin
  LExpected := AExpected.Split(['|']);
  LActual := AActual.Split(['|']);
  for LIndex := 0 to Length(LExpected) - 1 do
    if (LIndex >= Length(LActual)) or (LExpected[LIndex] <> LActual[LIndex]) then
    begin
      Result := 'expected [' + LExpected[LIndex] + '] got [';
      if LIndex < Length(LActual) then
        Result := Result + LActual[LIndex];
      Exit(Result + ']');
    end;
  Result := 'more entities: ' + AActual;
end;

{ TTestD3GameSaveBornAfterFigures.TGame }

constructor TTestD3GameSaveBornAfterFigures.TGame.Create;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  inherited Create;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FFiles.SetFile(SModelFile, TD3BoxCollisionModel.Text(SModelName));
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('af/test_figure.af', SFigure);
  LSource.Add('af/test_gib.af', SGibFigure);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
end;

destructor TTestD3GameSaveBornAfterFigures.TGame.Destroy;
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

procedure TTestD3GameSaveBornAfterFigures.TGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameSaveBornAfterFigures.TGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameSaveBornAfterFigures.TGame.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameSaveBornAfterFigures.TGame.AI(const AName: AnsiString): TD3AI;
begin
  Result := Find(AName) as TD3AI;
end;

function TTestD3GameSaveBornAfterFigures.TGame.CountOfClass(const AClassName: AnsiString): Integer;
var
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  Result := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.GetEntityByNumber(LNumber);
    if Assigned(LEntity) and (LEntity.SpawnArgs.GetString('classname') = AClassName) then
      Inc(Result);
  end;
end;

function TTestD3GameSaveBornAfterFigures.TGame.SpawnAnimated: TD3Entity;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'anim_thing');
    LArgs.SetValue('name', 'thing_born');
    LArgs.SetValue('origin', '-100 0 0');
    LArgs.SetValue('start_anim', 'idle');
    Assert.IsTrue(FComposition.Game.SpawnEntityDef(LArgs, Result), 'spawn ' + FLog.Entries.Text);
  finally
    LArgs.Free;
  end;
end;

function TTestD3GameSaveBornAfterFigures.TGame.SpawnActor: TD3AI;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'ai_born');
    LArgs.SetValue('name', 'actor_born');
    LArgs.SetValue('origin', '100 -100 40');
    Assert.IsTrue(FComposition.Game.SpawnEntityDef(LArgs, LEntity), 'spawn ' + FLog.Entries.Text);
  finally
    LArgs.Free;
  end;
  Result := LEntity as TD3AI;
  Assert.IsNotNull(Result.GetHead, 'the head of the actor ' + FLog.Entries.Text);
  Assert.AreEqual(1, Result.NumAttachments, 'the attachment of the actor ' + FLog.Entries.Text);
end;

function TTestD3GameSaveBornAfterFigures.TGame.SpawnRagdoll: TD3AFEntityWithAttachedHead;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'ragdoll_born');
    LArgs.SetValue('name', 'ragdoll_born');
    LArgs.SetValue('origin', '-100 -100 60');
    Assert.IsTrue(FComposition.Game.SpawnEntityDef(LArgs, LEntity), 'spawn ' + FLog.Entries.Text);
  finally
    LArgs.Free;
  end;
  Result := LEntity as TD3AFEntityWithAttachedHead;
  Assert.IsNotNull(Result.GetHead, 'the head of the ragdoll ' + FLog.Entries.Text);
end;

procedure TTestD3GameSaveBornAfterFigures.TGame.SaveTo(const AStream: TStream);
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

procedure TTestD3GameSaveBornAfterFigures.TGame.RestoreFrom(const AStream: TStream);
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

function TTestD3GameSaveBornAfterFigures.TGame.Digest: string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRow: Integer;
  LJoints: TArray<TMd5JointMat>;
  LJoint: Integer;
  LValue: Integer;
  LMaster: TD3Entity;
begin
  Result := Format('time %d seed %d', [FComposition.Game.Time, FComposition.Game.GetSaveState.RandomSeed]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    LMaster := LEntity.GetBindMaster;
    Result := Result + Format(' | %d %d %s %s %d %d %d', [LNumber, FComposition.Game.SpawnIds[LNumber],
      string(LEntity.GetClassname), string(LEntity.GetName), LEntity.ThinkFlags, Ord(LEntity.IsHidden),
      LEntity.GetPhysics.GetContents]) + Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    for LRow := 0 to 2 do
      Result := Result + Bits(LAxis.Rows[LRow].X) + Bits(LAxis.Rows[LRow].Y) + Bits(LAxis.Rows[LRow].Z);
    if Assigned(LMaster) then
      Result := Result + Format(' bound %d', [LMaster.EntityNumber]);
    if LEntity is TD3Projectile then
      Result := Result + Format(' state %d', [Ord(TD3Projectile(LEntity).State)]);
    if (LEntity is TD3AI) and Assigned(TD3AI(LEntity).Missile) and Assigned(TD3AI(LEntity).Missile.Projectile) and
      Assigned(TD3AI(LEntity).Missile.Projectile.GetEntity) then
      Result := Result + Format(' holds %d', [TD3Entity(TD3AI(LEntity).Missile.Projectile.GetEntity).EntityNumber]);
    if LEntity is TD3AnimatedEntity then
    begin
      // the pose of the joints at the time of the game: the animations of the channels and the figure
      TD3AnimatedEntity(LEntity).Animator.CreateFrame(FComposition.Game.Time, False);
      LJoints := TD3AnimatedEntity(LEntity).Animator.Joints;
      for LJoint := 0 to Length(LJoints) - 1 do
        for LValue := 0 to 11 do
          Result := Result + Bits(LJoints[LJoint].M[LValue]);
    end;
  end;
end;

{ TTestD3GameSaveBornAfterFigures }

class procedure TTestD3GameSaveBornAfterFigures.Gib(const AGame: TGame);
var
  LFigure: TD3AFEntityGibbable;
begin
  LFigure := AGame.Find('gib1') as TD3AFEntityGibbable;
  LFigure.Gib(TIdVec3.Create(0, 0, 1), 'damage_gib');
  Assert.IsTrue(LFigure.Gibbed, 'gibbed ' + AGame.Recorder.Entries.Text);
  Assert.AreEqual(1, AGame.CountOfClass('af_gib_test'), 'the figure');
  Assert.AreEqual(1, AGame.CountOfClass('item_gib_test'), 'the item figure');
  Assert.AreEqual(1, AGame.CountOfClass('moveable_gib_test'), 'the moveable ' + AGame.Recorder.Entries.Text);
end;

class procedure TTestD3GameSaveBornAfterFigures.Shoot(const AGame: TGame);
var
  LProjectile: ID3MissileProjectile;
begin
  LProjectile := AGame.AI('shooter1').Missile.CreateMissile('');
  Assert.IsNotNull(LProjectile, 'createMissile');
  Assert.IsTrue(TD3Entity(LProjectile.GetEntity).GetBindMaster = AGame.AI('shooter1'), 'bound to the AI');
end;

class procedure TTestD3GameSaveBornAfterFigures.Animate(const AGame: TGame);
begin
  AGame.SpawnAnimated;
end;

class function TTestD3GameSaveBornAfterFigures.StartedGame(const AStart: TStart; const AFrames: Integer): TGame;
begin
  Result := TGame.Create;
  Result.Frames(START_FRAMES);
  AStart(Result);
  Result.Frames(AFrames);
end;

class function TTestD3GameSaveBornAfterFigures.StandsOnTheFloor(const AEntity: TD3Entity): Boolean;
var
  LBody: ID3PushBody;
begin
  Result := Supports(AEntity.GetPhysics, ID3PushBody, LBody) and LBody.IsGroundEntity(D3_ENTITYNUM_WORLD);
end;

class procedure TTestD3GameSaveBornAfterFigures.CheckRun(const AStart: TStart; const ASaveFrame,
  AFramesAfter: Integer);
var
  LReference, LSaved, LRestored: TGame;
  LExpected: TStringList;
  LStream: TMemoryStream;
  LFrame: Integer;
  LDigest: string;
begin
  LExpected := TStringList.Create;
  LStream := TMemoryStream.Create;
  LReference := nil;
  LSaved := nil;
  LRestored := nil;
  try
    LReference := StartedGame(AStart, ASaveFrame);
    LExpected.Add(LReference.Digest);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(LReference.Digest);
    end;
    LSaved := StartedGame(AStart, ASaveFrame);
    LSaved.SaveTo(LStream);
    FreeAndNil(LSaved);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    LRestored.Frame := START_FRAMES + ASaveFrame;
    LDigest := LRestored.Digest;
    if LDigest <> LExpected[0] then
      Assert.Fail('after the restore: ' + Difference(LExpected[0], LDigest));
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      LDigest := LRestored.Digest;
      if LDigest <> LExpected[LFrame] then
        Assert.Fail(Format('frame %d after the save: %s', [LFrame, Difference(LExpected[LFrame], LDigest)]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

class procedure TTestD3GameSaveBornAfterFigures.CheckBytes(const AStart: TStart; const ASaveFrame: Integer);
var
  LSaved, LRestored: TGame;
  LFirst, LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := StartedGame(AStart, ASaveFrame);
    LSaved.SaveTo(LFirst);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LFirst);
    LRestored.SaveTo(LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'size');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of the two saves');
  finally
    LRestored.Free;
    LSaved.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GameSaveBornAfterFigures.IPezziDiUnGibDovrebberoPassareDalSalvataggio(const AFramesAfterTheGib,
  AFramesAfter: Integer);
begin
  CheckRun(Gib, AFramesAfterTheGib, AFramesAfter);
end;

procedure TTestD3GameSaveBornAfterFigures.IPezziDiUnGibDovrebberoRiscrivereGliStessiByte(
  const AFramesAfterTheGib: Integer);
begin
  CheckBytes(Gib, AFramesAfterTheGib);
end;

procedure TTestD3GameSaveBornAfterFigures.IlProiettileInManoAUnIADovrebbeTornareELanciarsi;
var
  LReference, LRestored: TGame;
  LStream: TMemoryStream;
  LHeld, LLaunched: ID3MissileProjectile;
  LGame: TGame;
  LFrame: Integer;
  LDigests: array[0..1] of TStringList;
  LIndex: Integer;
begin
  CheckBytes(Shoot, HOLD_FRAMES);
  LStream := TMemoryStream.Create;
  LDigests[0] := TStringList.Create;
  LDigests[1] := TStringList.Create;
  LReference := nil;
  LRestored := nil;
  try
    LReference := StartedGame(Shoot, HOLD_FRAMES);
    LReference.SaveTo(LStream);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    LRestored.Frame := LReference.Frame;
    LHeld := LRestored.AI('shooter1').Missile.Projectile;
    Assert.IsNotNull(LHeld, 'the AI holds the projectile again');
    Assert.IsTrue(LHeld.GetEntity is TD3Projectile, 'the projectile spawned again');
    Assert.IsTrue(TD3Entity(LHeld.GetEntity).GetBindMaster = LRestored.AI('shooter1'), 'bound to the AI');
    if LReference.Digest <> LRestored.Digest then
      Assert.Fail('after the restore: ' + Difference(LReference.Digest, LRestored.Digest));
    // launchMissile sends the projectile held, in both games: pitch 90, down in front of the AI
    for LIndex := 0 to 1 do
    begin
      if LIndex = 0 then
        LGame := LReference
      else
        LGame := LRestored;
      LHeld := LGame.AI('shooter1').Missile.Projectile;
      LLaunched := LGame.AI('shooter1').Missile.LaunchMissile(TIdVec3.Create(0, 160, 40), TIdVec3.Create(90, 0, 0));
      Assert.IsTrue(LLaunched.GetEntity = LHeld.GetEntity, 'the projectile held is the one launched');
      Assert.IsTrue(TD3Projectile(LLaunched.GetEntity).State = TD3ProjectileState.Launched, 'launched');
      LDigests[LIndex].Add(LGame.Digest);
      for LFrame := 1 to FLIGHT_FRAMES do
      begin
        LGame.Frames(1);
        LDigests[LIndex].Add(LGame.Digest);
      end;
    end;
    for LFrame := 0 to FLIGHT_FRAMES do
      if LDigests[0][LFrame] <> LDigests[1][LFrame] then
        Assert.Fail(Format('frame %d after the launch: %s', [LFrame,
          Difference(LDigests[0][LFrame], LDigests[1][LFrame])]));
    Assert.AreEqual(1, LRestored.Composition.ProjectileStats.GetExploded, 'exploded on the floor');
  finally
    LHeld := nil;
    LLaunched := nil;
    LRestored.Free;
    LReference.Free;
    LDigests[1].Free;
    LDigests[0].Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveBornAfterFigures.UnAnimatoNatoDopoLaMappaDovrebbePassareDalSalvataggio;
begin
  CheckRun(Animate, ANIMATED_FRAMES, ANIMATED_FRAMES);
  CheckBytes(Animate, ANIMATED_FRAMES);
end;

class function TTestD3GameSaveBornAfterFigures.Kill(const AVictim: AnsiString; const APainFirst: Boolean;
  const ADamage: AnsiString): TStart;
begin
  Result :=
    procedure(const AGame: TGame)
    var
      LVictim: TD3AI;
    begin
      LVictim := AGame.AI(AVictim);
      // a pain puts the figure to rest (af.Rest): killed after it, the figure falls
      if APainFirst then
      begin
        LVictim.Damage('damage_pain', 1.0);
        AGame.Frames(PAIN_FRAMES);
      end;
      LVictim.Damage(ADamage, 1.0);
      Assert.IsTrue(LVictim.IsActiveAF, 'the ragdoll runs ' + AGame.Recorder.Entries.Text);
      if ADamage = 'damage_gib' then
      begin
        Assert.IsTrue(LVictim.Gibbed, 'gibbed ' + AGame.Recorder.Entries.Text);
        Assert.AreEqual(1, AGame.CountOfClass('af_gib_test'), 'the figure of the gib');
      end;
    end;
end;

procedure TTestD3GameSaveBornAfterFigures.UnAttoreMortoDovrebbePassareDalSalvataggio(const AVictim: string;
  const APainFirst: Boolean; const ADamage: string; const AFramesAfterTheDeath, AFramesAfter: Integer);
begin
  CheckRun(Kill(AnsiString(AVictim), APainFirst, AnsiString(ADamage)), AFramesAfterTheDeath, AFramesAfter);
end;

procedure TTestD3GameSaveBornAfterFigures.UnaFiguraATerraDovrebbePoggiareAncoraDopoIlRestore;
const
  SVictim = 'victim1';
  FALLEN_FRAMES = 400;
var
  LSaved, LRestored: TGame;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := StartedGame(Kill(SVictim, True, 'damage_kill'), FALLEN_FRAMES);
    Assert.IsTrue(StandsOnTheFloor(LSaved.Find(SVictim)), 'on the floor at the save');
    LSaved.SaveTo(LStream);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    Assert.IsTrue(StandsOnTheFloor(LRestored.Find(SVictim)), 'on the floor after the load');
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveBornAfterFigures.UnAttoreMortoDovrebbeRiscrivereGliStessiByte(const AVictim: string;
  const APainFirst: Boolean; const ADamage: string; const AFramesAfterTheDeath: Integer);
begin
  CheckBytes(Kill(AnsiString(AVictim), APainFirst, AnsiString(ADamage)), AFramesAfterTheDeath);
end;

procedure TTestD3GameSaveBornAfterFigures.UnAttoreNatoDopoLaMappaDovrebbePassareDalSalvataggio(
  const AKilled: Boolean);
var
  LStart: TStart;
begin
  LStart :=
    procedure(const AGame: TGame)
    var
      LActor: TD3AI;
    begin
      LActor := AGame.SpawnActor;
      // the constructor of the script object runs at the first think
      AGame.Frames(PAIN_FRAMES);
      Assert.IsFalse(LActor.ScriptFailed, 'the script of the actor ' + AGame.Recorder.Entries.Text);
      if not AKilled then
        Exit;
      LActor.Damage('damage_pain', 1.0);
      AGame.Frames(PAIN_FRAMES);
      LActor.Damage('damage_kill', 1.0);
      Assert.IsTrue(LActor.IsActiveAF, 'the ragdoll runs ' + AGame.Recorder.Entries.Text);
    end;
  CheckRun(LStart, BORN_ACTOR_FRAMES, BORN_ACTOR_FRAMES * 4);
  CheckBytes(LStart, BORN_ACTOR_FRAMES);
end;

procedure TTestD3GameSaveBornAfterFigures.UnaFiguraConLaTestaNataDopoLaMappaDovrebbePassareDalSalvataggio(
  const AGibbed: Boolean);
var
  LStart: TStart;
begin
  LStart :=
    procedure(const AGame: TGame)
    var
      LRagdoll: TD3AFEntityWithAttachedHead;
    begin
      LRagdoll := AGame.SpawnRagdoll;
      if not AGibbed then
        Exit;
      AGame.Frames(PAIN_FRAMES);
      LRagdoll.Gib(TIdVec3.Create(0, 0, 1), 'damage_gib');
      Assert.IsTrue(LRagdoll.Gibbed, 'gibbed ' + AGame.Recorder.Entries.Text);
      Assert.IsTrue(LRagdoll.GetHead.IsHidden, 'the head hides');
    end;
  CheckRun(LStart, BORN_ACTOR_FRAMES, BORN_ACTOR_FRAMES * 4);
  CheckBytes(LStart, BORN_ACTOR_FRAMES);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveBornAfterFigures);

end.
