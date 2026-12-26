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
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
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
    [Test]
    procedure DovrebbeSincronizzareLeAnimazioniConLaTesta;
    [Test]
    procedure DovrebbeRispondereAgliEventiDeiGiuntiEDellaLuce;
    [Test]
    procedure DovrebbeRispondereAgliEventiDellEntita;
    [Test]
    procedure DovrebbeSpingereUnOggettoMobileConKickObstacles;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.AseCube;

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
    'scriptEvent float playAnim( float channel, string name );'#10 +
    'scriptEvent void overrideAnim( float channel );'#10 +
    'scriptEvent float getJointHandle( string joint );'#10 +
    'scriptEvent void clearAllJoints();'#10 +
    'scriptEvent void clearJoint( float joint );'#10 +
    'scriptEvent void setJointPos( float joint, float transform, vector pos );'#10 +
    'scriptEvent void setJointAngle( float joint, float transform, vector angles );'#10 +
    'scriptEvent vector getJointPos( float joint );'#10 +
    'scriptEvent vector getJointAngle( float joint );'#10 +
    'scriptEvent entity getEntityKey( string key );'#10 +
    'scriptEvent void On();'#10 +
    'scriptEvent void Off();'#10 +
    'scriptEvent void fadeOutLight( float time );'#10 +
    'scriptEvent void fadeInLight( float time );'#10 +
    'scriptEvent void setShader( string name );'#10 +
    'scriptEvent float getLightParm( float index );'#10 +
    'scriptEvent void setLightParm( float index, float value );'#10 +
    'scriptEvent void setLightParms( float a, float b, float c, float d );'#10 +
    'scriptEvent void setRadiusXYZ( float x, float y, float z );'#10 +
    'scriptEvent void setRadius( float radius );'#10 +
    'scriptEvent void hide();'#10 +
    'scriptEvent void show();'#10 +    'scriptEvent float getShaderParm( float parm );'#10 +
    'scriptEvent void setShaderParm( float parm, float value );'#10 +
    'scriptEvent void setShaderParms( float a, float b, float c, float d );'#10 +
    'scriptEvent void setColor( float red, float green, float blue );'#10 +
    'scriptEvent vector getColor();'#10 +
    'scriptEvent float numTargets();'#10 +
    'scriptEvent entity getTarget( float index );'#10 +
    'scriptEvent void activateTargets( entity activator );'#10 +
    'scriptEvent void setName( string name );'#10 +
    'scriptEvent float isHidden();'#10 +
    'scriptEvent void bind( entity master );'#10 +
    'scriptEvent void bindPosition( entity master );'#10 +
    'scriptEvent void bindToJoint( entity master, string joint, float rotate );'#10 +
    'scriptEvent void unbind();'#10 +
    'scriptEvent void removeBinds();'#10 +
    'scriptEvent void cacheSoundShader( string name );'#10 +
    'scriptEvent float startSoundShader( string name, float channel );'#10 +
    'scriptEvent float startSound( string key, float channel, float broadcast );'#10 +
    'scriptEvent void fadeSound( float channel, float level, float time );'#10 +    'scriptEvent void kickObstacles( entity ent, float force );'#10 +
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
    '  entity lamp;'#10 +
    '  float handle;'#10 +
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
    '  handle = getJointHandle( "arm" );'#10 +
    '  setJointPos( handle, 1, ''1 2 3'' );'#10 +
    '  setJointAngle( handle, 1, ''0 90 0'' );'#10 +
    '  setJointPos( handle, 99, ''1 2 3'' );'#10 +
    '  setJointAngle( handle, 99, ''0 90 0'' );'#10 +
    '  if ( getJointPos( handle ) != ''0 0 0'' || getJointAngle( handle ) != ''0 0 0'' ) { sys.println( "joints ok" ); }'#10 +
    '  getJointPos( 99 );'#10 +
    '  clearJoint( handle );'#10 +
    '  clearAllJoints();'#10 +
    '  lamp = getEntityKey( "lamp" );'#10 +
    '  lamp.Off();'#10 +
    '  lamp.On();'#10 +
    '  lamp.fadeOutLight( 0.05 );'#10 +
    '  lamp.fadeInLight( 0.05 );'#10 +
    '  lamp.setShader( "lights/other" );'#10 +
    '  lamp.setLightParm( 0, 0.5 );'#10 +
    '  if ( lamp.getLightParm( 0 ) == 0.5 ) { sys.println( "light parm ok" ); }'#10 +
    '  lamp.setLightParms( 1, 0.5, 0.25, 1 );'#10 +
    '  lamp.setRadiusXYZ( 10, 20, 30 );'#10 +
    '  lamp.setRadius( 40 );'#10 +
    '  lamp.hide();'#10 +
    '  lamp.show();'#10 +    '  setShaderParm( 4, 0.5 );'#10 +
    '  if ( getShaderParm( 4 ) == 0.5 ) { sys.println( "shader parm ok" ); }'#10 +
    '  setShaderParm( 99, 1 );'#10 +
    '  setShaderParms( 1, 0.5, 0.25, 1 );'#10 +
    '  setColor( 0.1, 0.2, 0.3 );'#10 +
    '  if ( getColor() != ''0 0 0'' ) { sys.println( "color ok" ); }'#10 +
    '  if ( numTargets() == 0 && !getTarget( 0 ) ) { sys.println( "no targets ok" ); }'#10 +
    '  activateTargets( lamp );'#10 +
    '  setName( "exercise1" );'#10 +
    '  hide();'#10 +
    '  if ( isHidden() ) { sys.println( "hidden ok" ); }'#10 +
    '  show();'#10 +
    '  bind( lamp );'#10 +
    '  bindPosition( lamp );'#10 +
    '  unbind();'#10 +
    '  bindToJoint( lamp, "arm", 0 );'#10 +
    '  removeBinds();'#10 +
    '  cacheSoundShader( "shader_a" );'#10 +
    '  startSoundShader( "shader_a", 2 );'#10 +
    '  startSound( "snd_a", 2, 0 );'#10 +
    '  fadeSound( 2, -10, 0.1 );'#10 +    '  kickObstacles( getEntityKey( "box" ), 50 );'#10 +
    '  kickObstacles( head, 50 );'#10 +
    '  setNextState( "state_Next" );'#10 +
    '  sys.println( "events done" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'object headed { void init(); };'#10 +
    'void headed::init() {'#10 +
    '  entity head;'#10 +
    '  head = getHead();'#10 +
    '  if ( head ) { sys.println( "has head" ); }'#10 +
    '  idleAnim( 3, "idle" );'#10 +
    '  playCycle( 1, "idle" );'#10 +
    '  idleAnim( 3, "idle" );'#10 +
    '  idleAnim( 2, "idle" );'#10 +
    '  idleAnim( 1, "idle" );'#10 +
    '  playAnim( 3, "idle" );'#10 +
    '  playCycle( 3, "idle" );'#10 +
    '  playAnim( 2, "idle" );'#10 +
    '  playCycle( 2, "idle" );'#10 +
    '  playAnim( 1, "idle" );'#10 +
    '  overrideAnim( 3 );'#10 +
    '  overrideAnim( 1 );'#10 +
    '  overrideAnim( 2 );'#10 +
    '  idleAnim( 2, "idle" );'#10 +
    '  idleAnim( 1, "idle" );'#10 +
    '  idleAnim( 3, "idle" );'#10 +
    '  setSyncedAnimWeight( 3, 0, 0.5 );'#10 +
    '  setSyncedAnimWeight( 1, 0, 0.5 );'#10 +
    '  setSyncedAnimWeight( 2, 0, 0.5 );'#10 +
    '  playCycle( 2, "idle" );'#10 +
    '  idleAnim( 3, "idle" );'#10 +
    '  setSyncedAnimWeight( 3, 0, 0.5 );'#10 +
    '  setSyncedAnimWeight( 2, 0, 0.5 );'#10 +
    '  if ( animLength( 3, "idle" ) > 0 && chooseAnim( 3, "idle" ) == "idle" ) { sys.println( "head anim ok" ); }'#10 +
    '  if ( animDistance( 3, "idle" ) >= 0 ) { sys.println( "head walks ok" ); }'#10 +
    '  stopSound( 1, 0 );'#10 +
    '  sys.println( "head done" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +    'object voice { void init(); void frame_method(); };'#10 +
    'void voice::frame_method() { sys.println( "object frame function ran" ); }'#10 +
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
    '    frame 3 object_call frame_method'#10 +
    '    frame 3 event footstep'#10 +
    '  }'#10 +
    '}'#10 +
    'model test_head2 {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_headed { "spawnclass" "idAI" "model" "test_cube2" "def_head" "test_head2" "head_joint" "arm"' +
    ' "size" "16 16 64" "health" "20" }'#10 +
    'entityDef moveable_ex { "spawnclass" "idMoveable" }'#10 +
    'entityDef light_ex { "spawnclass" "idLight" "light" "100" }'#10 +
    'entityDef ai_exercise { "spawnclass" "idAI" "model" "test_cube2" "size" "16 16 64" "health" "20" }'#10;
  SExtraEntities =
    '// entity 3'#10'{'#10'"classname" "ai_exercise"'#10'"name" "exercise1"'#10'"origin" "0 300 40"'#10 +
    '"scriptobject" "exercise"'#10'"lamp" "lamp1"'#10'"box" "box1"'#10'}'#10 +
    '// entity 7'#10'{'#10'"classname" "moveable_ex"'#10'"name" "box1"'#10'"model" "models/cube.ase"'#10 +
    '"origin" "0 330 60"'#10'"density" "0.5"'#10'}'#10 +
    '// entity 6'#10'{'#10'"classname" "light_ex"'#10'"name" "lamp1"'#10'"origin" "100 300 40"'#10'}'#10 +
    '// entity 4'#10'{'#10'"classname" "ai_exercise"'#10'"name" "voice1"'#10'"origin" "0 600 40"'#10 +
    '"scriptobject" "voice"'#10'"snd_a" "shader_a"'#10'}'#10 +
    '// entity 5'#10'{'#10'"classname" "ai_headed"'#10'"name" "headed1"'#10'"origin" "0 900 40"'#10 +
    '"scriptobject" "headed"'#10'}'#10;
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
  FFiles.SetFile('models/cube.ase', TD3AseCube.Text);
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
  // object_call: the function of the script object of the entity (before 2026-12-26 nothing ran)
  Assert.IsTrue(Printed('object frame function ran') >= 1, FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeAvvisareSuUnaEntitaDiUnFotogrammoNonTrovata;
begin
  Frames(ANIM_FRAMES);
  Assert.IsTrue(Printed('Could not find entity ''nobody''') >= 1, FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeSincronizzareLeAnimazioniConLaTesta;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('has head'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('head anim ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('head walks ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('head done'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAgliEventiDeiGiuntiEDellaLuce;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('joints ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('light parm ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('Joint # 99 out of range on entity ''exercise1'''), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeRispondereAgliEventiDellEntita;
begin
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('shader parm ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('color ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('no targets ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('hidden ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('events done'), FLog.Entries.Text);
end;

procedure TTestD3GameActorEvents.DovrebbeSpingereUnOggettoMobileConKickObstacles;
var
  LBox: TD3Entity;
  LAI: TD3AI;
  LBefore: Single;
begin
  // the box falls and rests first; the script has kicked it before, with nothing to move yet
  Frames(ANIM_FRAMES * 3);
  LBox := FComposition.Game.FindEntity('box1');
  Assert.IsNotNull(LBox, FLog.Entries.Text);
  LAI := FComposition.Game.FindEntity('exercise1') as TD3AI;
  LBefore := LBox.GetPhysics.GetOrigin.Y;
  LAI.KickObstacles(LBox, 50);
  Frames(5);
  // away from the AI, which stands at y = 300
  Assert.IsTrue(LBox.GetPhysics.GetOrigin.Y > LBefore + 1, string(LBox.GetPhysics.GetOrigin.ToString));
end;

end.