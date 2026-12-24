{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the cinematics of idAI of the Doom 3 game library }
{  (idAI::PlayCinematic, the cinematic branches of idAI::Activate and         }
{  idAI::Think; synthetic data, no renderer)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AICinematicPlay;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   idAI with <c>num_cinematics</c> on the cube model: hidden until it is activated, then the animations
  ///   <c>anim1</c>, <c>anim2</c> on the torso one after the other, and at the end hidden again with the targets
  ///   activated. The expected values are worked out by hand from the source (no oracle of the original).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAICinematicPlay = class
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
    procedure Frames(const ACount: Integer);
    function AI(const AName: AnsiString): TD3AI;
    procedure Activate(const AName: AnsiString);
    function FramesUntilCinematic(const AName: AnsiString; const ACinematic: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRestareNascostaFinoAllAttivazione;
    [Test]
    procedure DovrebbeMostrarsiEGiocareLaPrimaAnimazione;
    [Test]
    procedure DovrebbePassareAllaSecondaQuandoLaPrimaFinisce;
    [Test]
    procedure DovrebbeNascondersiEAttivareIBersagliAllaFine;
    [Test]
    procedure DovrebbeRestareVisibileConCinematicNoHide;
    [Test]
    procedure DovrebbeRicominciareSeRiattivata;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  // the animation of the cube is 3 frames at 24 a second (83 ms), about 6 frames of the game: 60 frames are plenty
  WAIT_FRAMES = 60;
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim talk models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_plain { "spawnclass" "idAI" "model" "test_cube" "health" "100" }'#10 +
    'entityDef ai_cinematic { "inherit" "ai_plain" "num_cinematics" "2" "anim1" "idle" "anim2" "talk" }'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_cinematic"'#10 +
    '"name" "cin1"'#10 +
    '"origin" "0 200 40"'#10 +
    '"target" "plain1"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "ai_plain"'#10 +
    '"name" "plain1"'#10 +
    '"origin" "0 120 40"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "ai_cinematic"'#10 +
    '"name" "cin2"'#10 +
    '"origin" "200 200 40"'#10 +
    '"num_cinematics" "1"'#10 +
    '"cinematic_no_hide" "1"'#10 +
    '}'#10;

procedure TTestD3GameAICinematicPlay.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAICinematicPlay.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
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
  FFrame := 0;
  Frames(3);
end;

procedure TTestD3GameAICinematicPlay.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAICinematicPlay.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAICinematicPlay.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameAICinematicPlay.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(AI(AName).ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

function TTestD3GameAICinematicPlay.FramesUntilCinematic(const AName: AnsiString;
  const ACinematic: Integer): Integer;
begin
  Result := 0;
  while (AI(AName).CurrentCinematic <> ACinematic) and (Result < WAIT_FRAMES) do
  begin
    Frames(1);
    Inc(Result);
  end;
  Assert.AreEqual(ACinematic, AI(AName).CurrentCinematic, FLog.Entries.Text);
end;

procedure TTestD3GameAICinematicPlay.DovrebbeRestareNascostaFinoAllAttivazione;
begin
  Frames(WAIT_FRAMES);
  Assert.IsTrue(AI('cin1').IsHidden);
  Assert.AreEqual(0, AI('cin1').CurrentCinematic);
  Assert.IsFalse(AI('cin1').TakeDamage);
end;

procedure TTestD3GameAICinematicPlay.DovrebbeMostrarsiEGiocareLaPrimaAnimazione;
var
  LCinematic: TD3AI;
begin
  Activate('cin1');
  LCinematic := AI('cin1');
  Assert.IsFalse(LCinematic.IsHidden, 'mostrata');
  Assert.AreEqual(1, LCinematic.CurrentCinematic);
  Assert.IsTrue(LCinematic.NeverDormant, 'mai dormiente durante la cinematica');
  Assert.IsFalse(LCinematic.AllowJointMod);
  Assert.IsFalse(LCinematic.Anims.Torso.AnimDone(0), 'l''animazione del busto e'' partita');
  Assert.IsFalse(LCinematic.Activated, 'una IA delle cinematiche non e'' attivata');
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
end;

procedure TTestD3GameAICinematicPlay.DovrebbePassareAllaSecondaQuandoLaPrimaFinisce;
var
  LFrames: Integer;
begin
  Activate('cin1');
  LFrames := FramesUntilCinematic('cin1', 2);
  // 83 ms of animation at 16 ms a frame: the next one starts in the sixth frame
  Assert.IsTrue((LFrames >= 5) and (LFrames <= 7), LFrames.ToString + ' fotogrammi');
  Assert.IsFalse(AI('cin1').IsHidden);
  Assert.IsFalse(AI('plain1').Activated, 'i bersagli non sono ancora attivati');
end;

procedure TTestD3GameAICinematicPlay.DovrebbeNascondersiEAttivareIBersagliAllaFine;
var
  LCinematic: TD3AI;
begin
  Activate('cin1');
  FramesUntilCinematic('cin1', 2);
  FramesUntilCinematic('cin1', 0);
  LCinematic := AI('cin1');
  Assert.IsTrue(LCinematic.IsHidden, 'nascosta di nuovo');
  Assert.IsFalse(LCinematic.NeverDormant);
  Assert.IsTrue(AI('plain1').Activated, 'il bersaglio e'' attivato');
  // hidden, it stays at the end of the sequence
  Frames(WAIT_FRAMES);
  Assert.AreEqual(0, LCinematic.CurrentCinematic);
  Assert.IsFalse(FLog.Entries.Text.Contains('WARNING'), FLog.Entries.Text);
end;

procedure TTestD3GameAICinematicPlay.DovrebbeRestareVisibileConCinematicNoHide;
begin
  Activate('cin2');
  Assert.AreEqual(1, AI('cin2').CurrentCinematic);
  FramesUntilCinematic('cin2', 0);
  Assert.IsFalse(AI('cin2').IsHidden, 'cinematic_no_hide');
  // visible and done, the next frame starts the sequence again (as idAI::Think)
  Frames(1);
  Assert.AreEqual(1, AI('cin2').CurrentCinematic);
end;

procedure TTestD3GameAICinematicPlay.DovrebbeRicominciareSeRiattivata;
begin
  Activate('cin1');
  FramesUntilCinematic('cin1', 2);
  FramesUntilCinematic('cin1', 0);
  Activate('cin1');
  Assert.AreEqual(1, AI('cin1').CurrentCinematic);
  Assert.IsFalse(AI('cin1').IsHidden);
end;

end.
