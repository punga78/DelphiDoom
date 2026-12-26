{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the defects of the save that }
{  a review found (issue #255): what the restore draws, gives again or lets    }
{  through, on the game of the composition and on the parts of the entities   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveGuards;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.D3Game.Composition, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   The checks of the save of TD3GameSaveGame and of the parts of the entities that a review of the save found
  ///   missing (#255): the restore that shows a hidden monster, the order of the enemy lists, the entities born after
  ///   the map, the threads of the script taken again, the slots of the weapons, the damage zones and the frames of
  ///   the animations. One fixture for the defects of the save, as the review that found them; the expected values
  ///   are read from Entity.cpp, Actor.cpp, Anim_Blend.cpp and Game_local.cpp
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveGuards = class
  strict private
    type
      /// <summary>A game of the composition on the synthetic map of the AIs on the md5 cube</summary>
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
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Digest: string;
        function ValueOf(const AName: AnsiString): Integer;
        property Composition: TD3GameComposition read FComposition;
        property Frame: Integer read FFrame write FFrame;
      end;
  public
    [Test]
    procedure UnMostroNascostoPoiMostratoDovrebbeProseguireComeLaCorsaIntera;
    [Test]
    procedure DovrebbeRimettereLaListaDeiNemiciNellOrdineDelSalvataggio;
    [Test]
    procedure UnNemicoToltoDallaMappaNonDovrebbeRestareNellaLista;
    [Test]
    procedure UnEntitaNataDopoLaMappaDovrebbeEssereRifiutataPrimaDiScrivere;
    [Test]
    procedure RebindThreadDovrebbeRifiutareUnThreadSenzaControlloManuale;
    [Test]
    procedure RebindThreadDovrebbeRifiutareUnThreadGiaPresoDaUnAltro;
    [Test]
    [TestCase('Novantanove', '99')]
    [TestCase('MenoDue', '-2')]
    [TestCase('Sedici', '16')]
    procedure DovrebbeRifiutareUnPostoDArmaFuoriDaiLimiti(const ASlot: Integer);
    [Test]
    procedure DovrebbeRifiutareZoneDiDannoDiUnAltroNumeroDiGiunti;
    [Test]
    procedure DovrebbeRifiutareUnAnimazioneOltreLUltima;
    [Test]
    procedure DovrebbeRifiutareUnFotogrammaOltreLAnimazione;
    [Test]
    [TestCase('Quattro', '4')]
    [TestCase('MenoUno', '-1')]
    procedure DovrebbeRifiutareUnLivelloDInfluenzaFuoriDaiLimiti(const ALevel: Integer);
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Thread, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.AI, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.ActorScripts.Intf,
  DelphiDoom.D3Game.SavedScriptThread.Intf, DelphiDoom.D3Game.ScriptActors, DelphiDoom.D3Game.AnimatorSave,
  DelphiDoom.D3Game.Actor.DamageGroups, DelphiDoom.D3Game.PlayerInfluence, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef anim_thing { "spawnclass" "idAnimated" "model" "test_cube" }'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" }'#10;
  // an AI that waits, frame after frame
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'object idler { void init(); };'#10 +
    'void idler::init() {'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10;
  SEntities =
    '{'#10'"classname" "anim_thing"'#10'"name" "thing1"'#10'"anim" "idle"'#10'"origin" "-100 0 0"'#10'}'#10 +
    '{'#10'"classname" "ai_thing"'#10'"name" "target1"'#10'"origin" "0 300 40"'#10'"scriptobject" "idler"'#10'}'#10 +
    // hidden at the spawn, with an idle chatter: idAI::Show draws the time of the next one (SetChatSound)
    '{'#10'"classname" "ai_thing"'#10'"name" "hidden1"'#10'"origin" "200 -300 40"'#10'"scriptobject" "idler"'#10 +
    '"hide" "1"'#10'"snd_chatter" "chatter_sound"'#10'"chatter_min" "100"'#10'"chatter_max" "200"'#10'}'#10 +
    '{'#10'"classname" "ai_thing"'#10'"name" "enemyA"'#10'"origin" "-200 300 40"'#10'"scriptobject" "idler"'#10'}'#10 +
    '{'#10'"classname" "ai_thing"'#10'"name" "enemyB"'#10'"origin" "200 300 40"'#10'"scriptobject" "idler"'#10'}'#10;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

// the save of a part of an entity, taken by hand (the parts have no class of their own)
function SavePart(const APart: TProc<ID3SaveGame>): TMemoryStream;
var
  LSave: ID3SaveGame;
begin
  Result := TMemoryStream.Create;
  LSave := TD3FakeSaveClasses.CreateSave(Result);
  APart(LSave);
end;

// the message of the error of the restore of a part, empty if it read the part
function RestoreError(const AStream: TStream; const APart: TProc<ID3RestoreGame>): string;
var
  LRestore: ID3RestoreGame;
begin
  Result := '';
  LRestore := TD3FakeSaveClasses.CreateRestore(AStream);
  try
    APart(LRestore);
  except
    on E: ED3GameException do
      Result := E.Message;
  end;
end;

{ TTestD3GameSaveGuards.TGame }

constructor TTestD3GameSaveGuards.TGame.Create;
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
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLogRef := TIdLibLogRecorder.Create;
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
end;

destructor TTestD3GameSaveGuards.TGame.Destroy;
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

procedure TTestD3GameSaveGuards.TGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameSaveGuards.TGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

procedure TTestD3GameSaveGuards.TGame.SaveTo(const AStream: TStream);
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

procedure TTestD3GameSaveGuards.TGame.RestoreFrom(const AStream: TStream);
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

function TTestD3GameSaveGuards.TGame.Digest: string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
begin
  Result := Format('time %d random %d', [FComposition.Game.Time, FComposition.Game.RandomInt(1000000)]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    Result := Result + Format(' | %d %s %d %d %d %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags,
      Ord(LEntity.IsHidden), Ord(LEntity.TakeDamage), LEntity.GetPhysics.GetContents]) + Bits(LOrigin.X) +
      Bits(LOrigin.Y) + Bits(LOrigin.Z);
  end;
end;

function TTestD3GameSaveGuards.TGame.ValueOf(const AName: AnsiString): Integer;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName));
  Result := TD3EntityPtr.Make(FComposition.Game, LEntity).Value;
end;

{ TTestD3GameSaveGuards }

procedure TTestD3GameSaveGuards.UnMostroNascostoPoiMostratoDovrebbeProseguireComeLaCorsaIntera;
const
  FRAMES_AFTER = 30;
var
  LSaved: TGame;
  LRestored: TGame;
  LStream: TMemoryStream;
  LExpected: TStringList;
  LMonster: TD3Entity;
  LSeed: Integer;
  LFrame: Integer;
begin
  LExpected := TStringList.Create;
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TGame.Create;
    LSaved.Frames(10);
    LMonster := LSaved.Composition.Game.FindEntity('hidden1');
    Assert.IsTrue(LMonster.IsHidden, 'hidden by the spawn');
    // shown (idTarget_Show, a script), then made unhurtable (ignoreDamage): what the save holds is not what Show gives
    LMonster.Show;
    LMonster.TakeDamage := False;
    LSaved.Frames(5);
    LSaved.SaveTo(LStream);
    LSeed := LSaved.Composition.Game.GetSaveState.RandomSeed;
    for LFrame := 1 to FRAMES_AFTER do
    begin
      LSaved.Frames(1);
      LExpected.Add(LSaved.Digest);
    end;
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    LRestored.Frame := 15;
    // idEntity::Restore reads fl as it is: no number of the game is drawn after the seed of the save
    Assert.AreEqual(LSeed, LRestored.Composition.Game.GetSaveState.RandomSeed, 'the seed after the restore');
    LMonster := LRestored.Composition.Game.FindEntity('hidden1');
    Assert.IsFalse(LMonster.IsHidden, 'shown');
    Assert.IsFalse(LMonster.TakeDamage, 'takedamage of the save');
    for LFrame := 1 to FRAMES_AFTER do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], LRestored.Digest, Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRimettereLaListaDeiNemiciNellOrdineDelSalvataggio;
var
  LSaved: TGame;
  LRestored: TGame;
  LStream: TMemoryStream;
  LEnemies: TArray<Integer>;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TGame.Create;
    LSaved.Frames(5);
    // the second AI of the table takes the target first: enemyList is B, A
    LSaved.Composition.Game.EnemyLists.AddToEnd(LSaved.ValueOf('enemyB'), LSaved.ValueOf('target1'));
    LSaved.Composition.Game.EnemyLists.AddToEnd(LSaved.ValueOf('enemyA'), LSaved.ValueOf('target1'));
    LSaved.SaveTo(LStream);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    LEnemies := LRestored.Composition.Game.EnemyLists.GetEnemies(LRestored.ValueOf('target1'));
    Assert.AreEqual(2, Integer(Length(LEnemies)), 'the enemies of target1');
    Assert.AreEqual(LRestored.ValueOf('enemyB'), LEnemies[0], 'first the one added first');
    Assert.AreEqual(LRestored.ValueOf('enemyA'), LEnemies[1]);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.UnNemicoToltoDallaMappaNonDovrebbeRestareNellaLista;
var
  LSaved: TGame;
  LRestored: TGame;
  LStream: TMemoryStream;
  LGone: TD3Entity;
  LEnemies: TArray<Integer>;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TGame.Create;
    LSaved.Frames(5);
    LSaved.Composition.Game.EnemyLists.AddToEnd(LSaved.ValueOf('enemyB'), LSaved.ValueOf('target1'));
    LSaved.Composition.Game.EnemyLists.AddToEnd(LSaved.ValueOf('enemyA'), LSaved.ValueOf('target1'));
    // the enemy goes (a script removes it): its reference stays in the list, never resolved again
    LGone := LSaved.Composition.Game.FindEntity('enemyB');
    LSaved.Composition.Game.RemoveEntity(LGone.EntityNumber);
    LSaved.SaveTo(LStream);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LStream);
    Assert.IsNull(LRestored.Composition.Game.FindEntity('enemyB'), 'gone in the save');
    LEnemies := LRestored.Composition.Game.EnemyLists.GetEnemies(LRestored.ValueOf('target1'));
    Assert.AreEqual(1, Integer(Length(LEnemies)), 'the enemies of target1');
    Assert.AreEqual(LRestored.ValueOf('enemyA'), LEnemies[0]);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.UnEntitaNataDopoLaMappaDovrebbeEssereRifiutataPrimaDiScrivere;
var
  LGame: TGame;
  LStream: TMemoryStream;
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LSaver: TD3GameSaveGame;
  LUnsaved: TArray<AnsiString>;
  LMessage: string;
begin
  LStream := TMemoryStream.Create;
  LArgs := TIdDict.Create;
  LGame := TGame.Create;
  try
    LGame.Frames(3);
    // a target spawned by a script: its class does not say that its spawn makes it again as it was (an idAnimated and
    // an idAI, the examples of before, are spawned again since 2026-12-26)
    LArgs.SetValue('classname', 'target_endlevel');
    LArgs.SetValue('name', 'spawned1');
    Assert.IsTrue(LGame.Composition.Game.SpawnEntityDef(LArgs, LEntity), 'the spawn');
    LSaver := LGame.Composition.CreateSaveGame;
    try
      LUnsaved := LSaver.UnsavedClasses;
      Assert.AreEqual(1, Integer(Length(LUnsaved)));
      Assert.AreEqual('idTarget_EndLevel: born after the map and the player', string(LUnsaved[0]));
      LMessage := '';
      try
        LSaver.Save(LStream);
      except
        on E: ED3GameException do
          LMessage := E.Message;
      end;
    finally
      LSaver.Free;
    end;
    Assert.Contains(LMessage, 'born after the map');
    Assert.AreEqual<Int64>(0, LStream.Size, 'nothing written');
  finally
    LGame.Free;
    LArgs.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.RebindThreadDovrebbeRifiutareUnThreadSenzaControlloManuale;
var
  LGame: TGame;
  LActors: ID3ActorScripts;
  LThread: ID3ScriptThread;
  LSaved: ID3SavedScriptThread;
  LPlain: TDoomScriptThread;
  LIndex: Integer;
begin
  LGame := TGame.Create;
  try
    LActors := TD3ScriptActors.Create(LGame.Composition.Machine);
    LThread := LActors.CreateThread('owned');
    Assert.IsTrue(Supports(LThread, ID3SavedScriptThread, LSaved));
    // a thread of the queue (thread f() of a script): it runs and frees itself
    LPlain := LGame.Composition.Machine.CreateThread;
    LIndex := LGame.Composition.Machine.Context.Threads.IndexOf(LPlain);
    Assert.IsTrue(LIndex >= 0);
    Assert.WillRaise(
      procedure
      begin
        LSaved.RebindThread(LIndex);
      end, EArgumentException);
    // its own thread is taken again
    LSaved.RebindThread(LSaved.GetThreadIndex);
    LSaved := nil;
    LThread := nil;
    LActors := nil;
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSaveGuards.RebindThreadDovrebbeRifiutareUnThreadGiaPresoDaUnAltro;
var
  LGame: TGame;
  LActors: ID3ActorScripts;
  LFirst: ID3ScriptThread;
  LSecond: ID3ScriptThread;
  LFirstSaved: ID3SavedScriptThread;
  LSecondSaved: ID3SavedScriptThread;
begin
  LGame := TGame.Create;
  try
    LActors := TD3ScriptActors.Create(LGame.Composition.Machine);
    LFirst := LActors.CreateThread('first');
    LSecond := LActors.CreateThread('second');
    Assert.IsTrue(Supports(LFirst, ID3SavedScriptThread, LFirstSaved));
    Assert.IsTrue(Supports(LSecond, ID3SavedScriptThread, LSecondSaved));
    // a save that names the same thread for two owners: it would run twice a frame and be freed twice
    Assert.WillRaise(
      procedure
      begin
        LSecondSaved.RebindThread(LFirstSaved.GetThreadIndex);
      end, EArgumentException);
    LFirstSaved := nil;
    LSecondSaved := nil;
    LFirst := nil;
    LSecond := nil;
    LActors := nil;
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRifiutareUnPostoDArmaFuoriDaiLimiti(const ASlot: Integer);
const
  // the weapon entity comes first, then currentWeapon
  SLOT_POSITION = 4;
var
  LGame: TGame;
  LPlayer: TD3Player;
  LStream: TMemoryStream;
  LSlot: Integer;
  LMessage: string;
begin
  LStream := nil;
  LGame := TGame.Create;
  try
    LPlayer := LGame.Composition.Game.GetLocalPlayer as TD3Player;
    LStream := SavePart(
      procedure(ASave: ID3SaveGame)
      begin
        LPlayer.Weapons.SaveTo(ASave);
      end);
    LSlot := ASlot;
    LStream.Position := SLOT_POSITION;
    LStream.WriteBuffer(LSlot, SizeOf(LSlot));
    LMessage := RestoreError(LStream,
      procedure(ARestore: ID3RestoreGame)
      begin
        LPlayer.Weapons.RestoreFrom(ARestore);
      end);
    Assert.Contains(LMessage, 'invalid weapon slot');
  finally
    LGame.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRifiutareZoneDiDannoDiUnAltroNumeroDiGiunti;
const
  MODEL_JOINTS = 3;
  SAVED_JOINTS = 5;
var
  LGroups: TD3ActorDamageGroups;
  LArgs: TIdDict;
  LStream: TMemoryStream;
  LMessage: string;
begin
  LGroups := TD3ActorDamageGroups.Create;
  LArgs := TIdDict.Create;
  LStream := nil;
  try
    LGroups.Setup(LArgs, MODEL_JOINTS,
      function(AName: AnsiString): TArray<Integer>
      begin
        Result := nil;
      end);
    // the zones of a model of five joints: the restore would make the zones of the three of this one five
    LStream := SavePart(
      procedure(ASave: ID3SaveGame)
      var
        LIndex: Integer;
      begin
        ASave.WriteInt(SAVED_JOINTS);
        for LIndex := 1 to SAVED_JOINTS do
          ASave.WriteString('');
        ASave.WriteInt(SAVED_JOINTS);
        for LIndex := 1 to SAVED_JOINTS do
          ASave.WriteFloat(1);
      end);
    LMessage := RestoreError(LStream,
      procedure(ARestore: ID3RestoreGame)
      begin
        LGroups.RestoreFrom(ARestore);
      end);
    Assert.Contains(LMessage, 'damage zones');
    Assert.AreEqual(MODEL_JOINTS, LGroups.NumJoints);
  finally
    LStream.Free;
    LArgs.Free;
    LGroups.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRifiutareUnAnimazioneOltreLUltima;
const
  // the end of the last blend: frame, animNum (shorts), allowMove, allowFrameCommands (bytes)
  ANIM_FROM_END = 4;
var
  LGame: TGame;
  LThing: TD3AnimatedEntity;
  LStream: TMemoryStream;
  LValue: SmallInt;
  LMessage: string;
begin
  LStream := nil;
  LGame := TGame.Create;
  try
    LThing := LGame.Composition.Game.FindEntity('thing1') as TD3AnimatedEntity;
    LStream := SavePart(
      procedure(ASave: ID3SaveGame)
      begin
        TD3AnimatorSave.SaveTo(LThing.Animator, ASave);
      end);
    // NumAnims counts the anim 0: the number NumAnims is one past the last (the check of the original lets it in)
    LValue := SmallInt(LThing.Animator.NumAnims);
    LStream.Position := LStream.Size - ANIM_FROM_END;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LMessage := RestoreError(LStream,
      procedure(ARestore: ID3RestoreGame)
      begin
        TD3AnimatorSave.RestoreFrom(LThing.Animator, ARestore);
      end);
    Assert.Contains(LMessage, 'has no anim');
  finally
    LGame.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRifiutareUnFotogrammaOltreLAnimazione;
const
  FRAME_FROM_END = 6;
  ANIM_FROM_END = 4;
var
  LGame: TGame;
  LThing: TD3AnimatedEntity;
  LStream: TMemoryStream;
  LValue: SmallInt;
  LMessage: string;
begin
  LStream := nil;
  LGame := TGame.Create;
  try
    LThing := LGame.Composition.Game.FindEntity('thing1') as TD3AnimatedEntity;
    LStream := SavePart(
      procedure(ASave: ID3SaveGame)
      begin
        TD3AnimatorSave.SaveTo(LThing.Animator, ASave);
      end);
    // a still frame of the first anim past its last frame: GetSingleFrame( frame - 1 ) would read past the frames
    LValue := SmallInt(LThing.Animator.NumFrames(1) + 1);
    LStream.Position := LStream.Size - FRAME_FROM_END;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LValue := 1;
    LStream.Position := LStream.Size - ANIM_FROM_END;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LMessage := RestoreError(LStream,
      procedure(ARestore: ID3RestoreGame)
      begin
        TD3AnimatorSave.RestoreFrom(LThing.Animator, ARestore);
      end);
    Assert.Contains(LMessage, 'has no frame');
  finally
    LGame.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveGuards.DovrebbeRifiutareUnLivelloDInfluenzaFuoriDaiLimiti(const ALevel: Integer);
var
  LInfluence: TD3PlayerInfluence;
  LStream: TMemoryStream;
  LMessage: string;
begin
  LStream := nil;
  LInfluence := TD3PlayerInfluence.Create(nil);
  try
    // influenceActive first, then the fov, the material, the entity, the radius and the skin
    LStream := SavePart(
      procedure(ASave: ID3SaveGame)
      begin
        ASave.WriteInt(ALevel);
        ASave.WriteFloat(0);
        ASave.WriteMaterial('');
        ASave.WriteInt(0);
        ASave.WriteFloat(0);
        ASave.WriteString('');
      end);
    LMessage := RestoreError(LStream,
      procedure(ARestore: ID3RestoreGame)
      begin
        LInfluence.RestoreFrom(ARestore);
      end);
    Assert.Contains(LMessage, 'invalid influence level');
  finally
    LInfluence.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveGuards);

end.
