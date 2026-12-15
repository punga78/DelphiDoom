{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the script events of the actors of the Doom 3     }
{  game library and of the commands of the frames of an animation (synthetic   }
{  data: the cube of Tests\Data\Models\md5)                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ActorEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameActorEvents = class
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
    function Printed(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRispondereAgliEventiDiAnimazione;
    [Test]
    procedure DovrebbeRispondereAlleDomandeSuUnaAnimazione;
    [Test]
    procedure DovrebbeRispondereAgliEventiDelDolore;
    [Test]
    procedure DovrebbeRispondereAgliEventiSenzaNemiciNeTesta;
    [Test]
    procedure DovrebbeAvvisareSuiSuoniDeiFotogrammiNonTrovati;
    [Test]
    procedure DovrebbeEseguireLeFunzioniEGliEventiDeiFotogrammi;
    [Test]
    procedure DovrebbeAvvisareSuUnaEntitaDiUnFotogrammoNonTrovata;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  // the events of the actors and the two objects that call them
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent float playCycle( float channel, string name );'#10 +
    'scriptEvent float idleAnim( float channel, string name );'#10 +
    'scriptEvent void stopAnim( float channel, float frames );'#10 +
    'scriptEvent void setSyncedAnimWeight( float channel, float anim, float weight );'#10 +
    'scriptEvent void setBlendFrames( float channel, float frames );'#10 +
    'scriptEvent float getBlendFrames( float channel );'#10 +
    'scriptEvent void setAnimPrefix( string prefix );'#10 +
    'scriptEvent void checkAnim( float channel, string name );'#10 +
    'scriptEvent string chooseAnim( float channel, string name );'#10 +
    'scriptEvent float animLength( float channel, string name );'#10 +
    'scriptEvent float animDistance( float channel, string name );'#10 +
    'scriptEvent float hasAnim( float channel, string name );'#10 +
    'scriptEvent string getAnimState( float channel );'#10 +
    'scriptEvent void finishAction( string name );'#10 +
    'scriptEvent void setNextState( string name );'#10 +
    'scriptEvent string getState();'#10 +
    'scriptEvent entity getHead();'#10 +
    'scriptEvent void stopSound( float channel, float netSync );'#10 +
    'scriptEvent void preventPain( float duration );'#10 +
    'scriptEvent void disablePain();'#10 +
    'scriptEvent void enablePain();'#10 +
    'scriptEvent string getPainAnim();'#10 +
    'scriptEvent void enableEyeFocus();'#10 +
    'scriptEvent void disableEyeFocus();'#10 +
    'scriptEvent float hasEnemies();'#10 +
    'scriptEvent entity nextEnemy( entity ent );'#10 +
    'scriptEvent entity closestEnemyToPoint( vector pos );'#10 +
    'scriptEvent void footstep();'#10 +
    'scriptEvent void leftFoot();'#10 +
    'scriptEvent void rightFoot();'#10 +
    'scriptEvent void EnableWalkIK();'#10 +
    'scriptEvent void DisableWalkIK();'#10 +
    'scriptEvent void EnableLegIK( float num );'#10 +
    'scriptEvent void DisableLegIK( float num );'#10 +
    'void frame_func() { sys.println( "frame function ran" ); }'#10 +
    'object exercise { void init(); void state_Next(); };'#10 +
    'void exercise::state_Next() { sys.println( "next state ran" ); while( 1 ) { waitFrame(); } }'#10 +
    'void exercise::init() {'#10 +
    '  entity head;'#10 +
    '  string text;'#10 +
    '  head = getHead();'#10 +
    '  if ( !head ) { sys.println( "no head" ); }'#10 +
    '  if ( hasAnim( 1, "voices" ) && !hasAnim( 1, "nothing" ) ) { sys.println( "has voices" ); }'#10 +
    '  playCycle( 1, "idle" );'#10 +
    '  idleAnim( 1, "idle" );'#10 +
    '  idleAnim( 2, "nothing" );'#10 +
    '  setSyncedAnimWeight( 1, 0, 0.5 );'#10 +
    '  setBlendFrames( 1, 4 );'#10 +
    '  if ( getBlendFrames( 1 ) == 4 ) { sys.println( "blend ok" ); }'#10 +
    '  stopAnim( 1, 2 );'#10 +
    '  text = getAnimState( 1 );'#10 +
    '  text = chooseAnim( 1, "idle" );'#10 +
    '  if ( text == "idle" ) { sys.println( "idle chosen ok" ); }'#10 +
    '  if ( chooseAnim( 1, "nothing" ) == "" ) { sys.println( "nothing chosen ok" ); }'#10 +
    '  if ( animLength( 1, "idle" ) > 0 && animLength( 1, "nothing" ) == 0 ) { sys.println( "length ok" ); }'#10 +
    '  if ( animDistance( 1, "idle" ) >= 0 && animDistance( 1, "nothing" ) == 0 ) { sys.println( "distance ok" ); }'#10 +
    '  checkAnim( 1, "idle" );'#10 +
    '  finishAction( "other" );'#10 +
    '  setAnimPrefix( "" );'#10 +
    '  stopSound( 1, 0 );'#10 +
    '  preventPain( 1 );'#10 +
    '  disablePain();'#10 +
    '  enablePain();'#10 +
    '  if ( getPainAnim() == "pain" ) { sys.println( "pain ok" ); }'#10 +
    '  enableEyeFocus();'#10 +
    '  disableEyeFocus();'#10 +
    '  if ( !hasEnemies() && !nextEnemy( head ) && !closestEnemyToPoint( ''0 0 0'' ) ) { sys.println( "alone ok" ); }'#10 +
    '  footstep();'#10 +
    '  leftFoot();'#10 +
    '  rightFoot();'#10 +
    '  EnableWalkIK();'#10 +
    '  DisableWalkIK();'#10 +
    '  EnableLegIK( 0 );'#10 +
    '  DisableLegIK( 0 );'#10 +
    '  setNextState( "state_Next" );'#10 +
    '  sys.println( "events done" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'object voice { void init(); };'#10 +
    'void voice::init() {'#10 +
    '  playCycle( 1, "voices" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10;
  SDefinitions =
    'model test_cube2 {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim voices models/test/cube.md5anim {'#10 +
    '    frame 1 sound_voice snd_a'#10 +
    '    frame 1 sound_voice2 snd_b'#10 +
    '    frame 1 sound_body snd_c'#10 +
    '    frame 1 sound_body2 snd_d'#10 +
    '    frame 2 sound_body3 snd_e'#10 +
    '    frame 2 sound_weapon snd_f'#10 +
    '    frame 2 sound_item snd_g'#10 +
    '    frame 2 sound_global snd_h'#10 +
    '    frame 2 sound_chatter snd_i'#10 +
    '    frame 2 sound some_shader'#10 +
    '    frame 3 footstep'#10 +
    '    frame 3 leftfoot'#10 +
    '    frame 3 rightfoot'#10 +
    '    frame 3 trigger nobody'#10 +
    '    frame 3 call frame_func'#10 +
    '    frame 3 event footstep'#10 +
    '  }'#10 +
    '}'#10 +
    'entityDef ai_exercise { "spawnclass" "idAI" "model" "test_cube2" "size" "16 16 64" "health" "20" }'#10;
  SExtraEntities =
    '// entity 3'#10'{'#10'"classname" "ai_exercise"'#10'"name" "exercise1"'#10'"origin" "0 300 40"'#10 +
    '"scriptobject" "exercise"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "ai_exercise"'#10'"name" "voice1"'#10'"origin" "0 600 40"'#10 +
    '"scriptobject" "voice"'#10'"snd_a" "shader_a"'#10'}'#10;
  // at 16 ms a frame: far more than the 83 ms of the three frames of the cube
  ANIM_FRAMES = 40;

procedure TTestD3GameActorEvents.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameActorEvents.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SExtraEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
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
  FFrame := 0;
end;

procedure TTestD3GameActorEvents.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameActorEvents.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameActorEvents.Printed(const AText: string): Integer;
var
  LAll: string;
  LPosition: Integer;
begin
  LAll := FLog.Entries.Text;
  Result := 0;
  LPosition := Pos(AText, LAll);
  while LPosition > 0 do
  begin
    Inc(Result);
    LPosition := Pos(AText, LAll, LPosition + Length(AText));
  end;
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAgliEventiDiAnimazione;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('has voices'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('blend ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('events done'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAlleDomandeSuUnaAnimazione;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('idle chosen ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('nothing chosen ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('length ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('distance ok'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAgliEventiDelDolore;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('pain ok'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAgliEventiSenzaNemiciNeTesta;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('no head'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('alone ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('next state ran'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeAvvisareSuiSuoniDeiFotogrammiNonTrovati;
begin
  Frames(ANIM_FRAMES);
  // snd_a exists in the keys of voice1: the other eight keys do not, for each of the two actors that play it
  Assert.IsTrue(Printed('Could not find sound ''snd_b''') >= 1, FLog.Entries.Text);
  Assert.IsTrue(Printed('Could not find sound ''snd_i''') >= 1, FLog.Entries.Text);
  Assert.AreEqual(0, Printed('Could not find sound ''snd_a'''), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeEseguireLeFunzioniEGliEventiDeiFotogrammi;
begin
  Frames(ANIM_FRAMES);
  Assert.IsTrue(Printed('frame function ran') >= 1, FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeAvvisareSuUnaEntitaDiUnFotogrammoNonTrovata;
begin
  Frames(ANIM_FRAMES);
  Assert.IsTrue(Printed('Could not find entity ''nobody''') >= 1, FLog.Entries.Text);
end;

end.
