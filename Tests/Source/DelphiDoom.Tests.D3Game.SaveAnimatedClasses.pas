{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the save of the animated     }
{  entities (T33): the animator, idAnimated, the articulated figures of        }
{  idAFEntity_Generic, saved at a frame and restored into a game made again    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveAnimatedClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.D3Game.Composition, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveAnimatedClasses = class
  strict private
    type
      /// <summary>A game of the composition on the synthetic map with the animated entities</summary>
      TGame = class
      strict private
        FFiles: TIdLibMemoryFileSystem;
        FFilesRef: IIdLibFileSystem;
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
        procedure Activate(const AName: AnsiString);
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Digest: string;
        property Frame: Integer read FFrame write FFrame;
      end;
    class function StartedGame(const AFrames: Integer): TGame; static;
  public
    [Test]
    procedure DovrebbePoterSalvareLeEntitaAnimateEDelleFigureArticolate;
    // the figure falls, hits the floor at about frame 41 and comes to rest: 40 is the frame before the landing
    [Test]
    [TestCase('AlFotogramma5', '5,60')]
    [TestCase('AlFotogramma12', '12,60')]
    [TestCase('AlFotogramma40', '40,60')]
    [TestCase('AlFotogramma90', '90,40')]
    procedure DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    [Test]
    [TestCase('AlFotogramma12', '12')]
    [TestCase('AlFotogramma40', '40')]
    [TestCase('AlFotogramma90', '90')]
    procedure DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types, DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.AI, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim af_pose models/test/cube.md5anim'#10 +
    '  anim drop models/test/cube.md5anim {'#10 +
    '    frame 2 event startRagdoll'#10 +
    '  }'#10 +
    '}'#10 +
    'entityDef anim_thing { "spawnclass" "idAnimated" "model" "test_cube" }'#10 +
    'entityDef ragdoll_thing { "spawnclass" "idAFEntity_Generic" "model" "test_cube" }'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" }'#10;
  // an AI that walks between two points, turns, and plays an animation on the torso with its own thread
  SAIScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void animState( float channel, string name, float blend );'#10 +
    'scriptEvent float playCycle( float channel, string name );'#10 +
    'scriptEvent void moveToPosition( vector pos );'#10 +
    'scriptEvent void waitMove();'#10 +
    'scriptEvent void turnTo( float yaw );'#10 +
    'scriptEvent float facingIdeal();'#10 +
    // hidden, it walks all the same (the invisible wraith of enpro, #299)
    'scriptEvent void allowHiddenMovement( float enable );'#10 +
    'object lurker { void init(); };'#10 +
    'void lurker::init() {'#10 +
    '  allowHiddenMovement( 1 );'#10 +
    '  while( 1 ) {'#10 +
    '    turnTo( 90 );'#10 +
    '    while( !facingIdeal() ) { waitFrame(); }'#10 +
    '    turnTo( -90 );'#10 +
    '    while( !facingIdeal() ) { waitFrame(); }'#10 +
    '  }'#10 +
    '}'#10 +
    'object pacer { void init(); void Torso_Idle(); };'#10 +
    'void pacer::Torso_Idle() {'#10 +
    '  playCycle( 1, "idle" );'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10 +
    'void pacer::init() {'#10 +
    '  animState( 1, "Torso_Idle", 0 );'#10 +
    '  while( 1 ) {'#10 +
    '    moveToPosition( ''200 300 40'' );'#10 +
    '    waitMove();'#10 +
    '    turnTo( 90 );'#10 +
    '    while( !facingIdeal() ) { waitFrame(); }'#10 +
    '    moveToPosition( ''-200 300 40'' );'#10 +
    '    waitMove();'#10 +
    '  }'#10 +
    '}'#10;
  // the figure of the tests of idAnimated: two boxes and a ball joint, high enough to fall for a while
  SFigure =
    'articulatedFigure test_figure {'#10 +
    'settings { model "test_cube" }'#10 +
    'body "base" { joint "origin" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 0, 0, 0 ) ' +
    'density 0.5 containedJoints "origin" }'#10 +
    'body "arm" { joint "arm" mod orientation model box( ( -4, -4, -4 ), ( 4, 4, 4 ) ) origin ( 6, 0, 0 ) ' +
    'density 0.5 containedJoints "arm" }'#10 +
    'ballAndSocketJoint "link" { body1 "arm" body2 "base" anchor ( 3, 0, 0 ) }'#10 +
    '}'#10;
  SEntities =
    '{'#10'"classname" "anim_thing"'#10'"name" "thing1"'#10'"anim" "idle"'#10'"origin" "-100 0 0"'#10'}'#10 +
    '{'#10'"classname" "anim_thing"'#10'"name" "thing2"'#10'"num_anims" "2"'#10'"anim1" "idle"'#10 +
    '"anim2" "af_pose"'#10'"origin" "-150 0 0"'#10'}'#10 +
    // an animation in a cycle from the spawn: every run plays it, whatever the frame of the save
    '{'#10'"classname" "anim_thing"'#10'"name" "thing3"'#10'"start_anim" "idle"'#10'"origin" "-200 0 0"'#10'}'#10 +
    '{'#10'"classname" "ragdoll_thing"'#10'"name" "body1"'#10'"articulatedFigure" "test_figure"'#10 +
    '"origin" "0 100 96"'#10'"angles" "30 45 10"'#10'}'#10 +
    // an animation that starts the ragdoll of its entity (enpro_cin_female of enpro, #299)
    '{'#10'"classname" "anim_thing"'#10'"name" "thing4"'#10'"anim" "drop"'#10'"origin" "-250 0 96"'#10 +
    '"ragdoll" "test_figure"'#10'"velocityTime" "100"'#10'}'#10 +
    '{'#10'"classname" "ai_thing"'#10'"name" "lurker1"'#10'"origin" "300 -300 40"'#10'"hide" "1"'#10 +
    '"scriptobject" "lurker"'#10'}'#10 +
    '{'#10'"classname" "ai_thing"'#10'"name" "pacer1"'#10'"origin" "0 300 40"'#10'"scriptobject" "pacer"'#10'}'#10;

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

{ TTestD3GameSaveAnimatedClasses.TGame }

constructor TTestD3GameSaveAnimatedClasses.TGame.Create;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  inherited Create;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SAIScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLogRef := TIdLibLogRecorder.Create;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('af/test_figure.af', SFigure);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
end;

destructor TTestD3GameSaveAnimatedClasses.TGame.Destroy;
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

procedure TTestD3GameSaveAnimatedClasses.TGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameSaveAnimatedClasses.TGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

procedure TTestD3GameSaveAnimatedClasses.TGame.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName));
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(LEntity.ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

procedure TTestD3GameSaveAnimatedClasses.TGame.SaveTo(const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := FComposition.CreateSaveGame;
  try
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

procedure TTestD3GameSaveAnimatedClasses.TGame.RestoreFrom(const AStream: TStream);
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

function TTestD3GameSaveAnimatedClasses.TGame.Digest: string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRow: Integer;
  LJoints: TArray<TMd5JointMat>;
  LJoint: Integer;
  LValue: Integer;
begin
  Result := Format('time %d random %d', [FComposition.Game.Time, FComposition.Game.RandomInt(1000000)]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    Result := Result + Format(' | %d %s %d %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags,
      Ord(LEntity.IsHidden)]) + Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    for LRow := 0 to 2 do
      Result := Result + Bits(LAxis.Rows[LRow].X) + Bits(LAxis.Rows[LRow].Y) + Bits(LAxis.Rows[LRow].Z);
    if LEntity is TD3AI then
      Result := Result + Format(' ai %d %d', [Ord(TD3AI(LEntity).Movement.State.Command),
        Ord(TD3AI(LEntity).Movement.State.Status)]) + Bits(TD3AI(LEntity).Turning.CurrentYaw) +
        Bits(TD3AI(LEntity).Turning.IdealYaw);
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

{ TTestD3GameSaveAnimatedClasses }

class function TTestD3GameSaveAnimatedClasses.StartedGame(const AFrames: Integer): TGame;
begin
  Result := TGame.Create;
  // the targets are found by an event of the first frames; then the two animated play
  Result.Frames(3);
  Result.Activate('thing1');
  Result.Activate('thing2');
  Result.Activate('thing4');
  Result.Frames(AFrames - 3);
end;

procedure TTestD3GameSaveAnimatedClasses.DovrebbePoterSalvareLeEntitaAnimateEDelleFigureArticolate;
var
  LGame: TGame;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LGame := StartedGame(5);
  try
    LGame.SaveTo(LStream);
    Assert.IsTrue(LStream.Size > 0, 'the save');
  finally
    LGame.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveAnimatedClasses.DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
  AFramesAfter: Integer);
var
  LReference: TGame;
  LSaved: TGame;
  LRestored: TGame;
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
    LReference := StartedGame(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(LReference.Digest);
    end;
    LSaved := StartedGame(ASaveFrame);
    LSaved.SaveTo(LStream);
    FreeAndNil(LSaved);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    LRestored.Frame := ASaveFrame;
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      LDigest := LRestored.Digest;
      if LDigest <> LExpected[LFrame - 1] then
        Assert.Fail(Format('frame %d after the save: %s', [LFrame, Difference(LExpected[LFrame - 1], LDigest)]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameSaveAnimatedClasses.DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
var
  LSaved: TGame;
  LRestored: TGame;
  LFirst: TMemoryStream;
  LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := StartedGame(ASaveFrame);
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

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveAnimatedClasses);

end.
