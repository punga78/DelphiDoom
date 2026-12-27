{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTarget_CallObjectFunction  }
{  on the script objects of a game of the composition root (synthetic data).   }
{  Expected values worked out by hand from Target.cpp: no C++ parity.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TargetCallObjectFunction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   An AI with the script object <c>watcher</c> (the method <c>follow</c> writes a key and waits a frame), a
  ///   func_static without an object, and the targets that call a function on them
  ///   (target_ai_followalternatepath1 of mars_city1 is one)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTargetCallObjectFunction = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    procedure SetDataFile(const AName, AFile: string);
    procedure Compose(const ACall: AnsiString);
    function Entity(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The method of the object runs on a thread of its own at once, waits and goes on in the next frame; the
    ///   target without a script object is skipped
    /// </summary>
    [Test]
    procedure DovrebbeEseguireLaFunzioneDellOggettoDiScriptDelBersaglio;
    /// <summary>A function the object has not is an error of the game (gameLocal.Error)</summary>
    [Test]
    procedure DovrebbeDareErroreSeLOggettoNonHaLaFunzione;
    /// <summary>A method with another parameter than self is an error of the game</summary>
    [Test]
    procedure DovrebbeDareErroreSeLaFunzioneHaAltriParametri;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.D3Game.Types, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'object watcher { void init(); void follow(); void twice( float count ); };'#10 +
    'void watcher::init() { while( 1 ) { sys.waitFrame(); } }'#10 +
    'void watcher::follow() { setKey( "followed", "started" ); sys.waitFrame(); setKey( "followed", "done" ); }'#10 +
    'void watcher::twice( float count ) { setKey( "followed", "twice" ); }'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" "team" "1" }'#10 +
    'entityDef call_function { "spawnclass" "idTarget_CallObjectFunction" }'#10 +
    'entityDef plain_thing { "spawnclass" "idStaticEntity" }'#10;
  SEntities =
    '// entity 3'#10'{'#10'"classname" "ai_thing"'#10'"name" "watcher1"'#10'"origin" "-400 400 40"'#10 +
    '"scriptobject" "watcher"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "plain_thing"'#10'"name" "plain1"'#10'"origin" "-400 -400 40"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "call_function"'#10'"name" "caller1"'#10'"origin" "0 0 40"'#10 +
    '"target" "plain1"'#10'"target1" "watcher1"'#10'"call" "%s"'#10'}'#10;

procedure TTestD3GameTargetCallObjectFunction.Setup;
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

procedure TTestD3GameTargetCallObjectFunction.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameTargetCallObjectFunction.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameTargetCallObjectFunction.Compose(const ACall: AnsiString);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + AnsiString(Format(string(SEntities), [string(ACall)])));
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

function TTestD3GameTargetCallObjectFunction.Entity(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

procedure TTestD3GameTargetCallObjectFunction.Activate(const AName: AnsiString);
begin
  Entity(AName).ProcessEntityEvent(FComposition.Game.GetEvents.Activate, FComposition.Game.GetLocalPlayer);
end;

procedure TTestD3GameTargetCallObjectFunction.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameTargetCallObjectFunction.DovrebbeEseguireLaFunzioneDellOggettoDiScriptDelBersaglio;
begin
  Compose('follow');
  Frames(2);
  Assert.AreEqual('', string(Entity('watcher1').SpawnArgs.GetString('followed')), 'nothing before the activation');
  Activate('caller1');
  // thread->Start(): the function runs before activate returns, up to its first wait
  Assert.AreEqual('started', string(Entity('watcher1').SpawnArgs.GetString('followed')), FLog.Entries.Text);
  Frames(2);
  Assert.AreEqual('done', string(Entity('watcher1').SpawnArgs.GetString('followed')), FLog.Entries.Text);
  Assert.AreEqual('', string(Entity('plain1').SpawnArgs.GetString('followed')), 'no script object, nothing runs');
end;

procedure TTestD3GameTargetCallObjectFunction.DovrebbeDareErroreSeLOggettoNonHaLaFunzione;
begin
  Compose('missing');
  Frames(2);
  Assert.WillRaiseWithMessage(
    procedure
    begin
      Activate('caller1');
    end, ED3GameException,
    'Function ''missing'' not found on entity ''watcher1'' for function call from ''caller1''');
end;

procedure TTestD3GameTargetCallObjectFunction.DovrebbeDareErroreSeLaFunzioneHaAltriParametri;
begin
  Compose('twice');
  Frames(2);
  Assert.WillRaiseWithMessage(
    procedure
    begin
      Activate('caller1');
    end, ED3GameException,
    'Function ''twice'' on entity ''watcher1'' has the wrong number of parameters for function call from ''caller1''');
  Assert.AreEqual('', string(Entity('watcher1').SpawnArgs.GetString('followed')), 'nothing ran');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTargetCallObjectFunction);

end.
