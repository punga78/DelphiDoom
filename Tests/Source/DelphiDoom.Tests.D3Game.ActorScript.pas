{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the scripts of the actors of the Doom 3 game      }
{  library: constructor, states, animation states and events (synthetic data)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ActorScript;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameActorScript = class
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
    function Printed(const AText: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure NonDovrebbeEseguireIlCostruttoreAlloSpawn;
    [Test]
    procedure DovrebbeEntrareNelloStatoAlPrimoPensiero;
    [Test]
    procedure DovrebbeSvegliarsiQuandoAttivata;
    [Test]
    procedure DovrebbeFinireLAnimazioneERiavviareLoStatoRiabilitato;
    [Test]
    procedure DovrebbeFermarsiConUnAvvisoDopoVentiCambiDiStato;
    [Test]
    procedure DovrebbeFermareGliScriptDiUnAttoreConUnErrore;
    [Test]
    procedure DovrebbeAvvisareUnaVoltaPerUnEventoNonSupportato;
    [Test]
    procedure DovrebbeAspettareEChiamareFunzioniDagliEventiDellEntita;
    [Test]
    procedure DovrebbeEseguireDestroyAllaRimozione;
    [Test]
    procedure NonDovrebbeEseguireDestroyAllaChiusuraDellaMappa;
    [Test]
    procedure DovrebbeAspettareCheIlPostoSiLiberiPrimaDiDiventareSolido;
    [Test]
    procedure DovrebbeLeggereEScrivereLeChiaviConGliEventiDellEntita;
    [Test]
    procedure DovrebbeRispondereAgliEventiDelDialogoEDellaTorcia;
    [Test]
    procedure DovrebbeRispondereAgliEventiDellaAI;
    [Test]
    procedure DovrebbeRuotareFinoAllImbardataIdealeConGliEventiDellaAI;
    [Test]
    procedure DovrebbeImpostareLoStatoDelDialogo;
    [Test]
    procedure DovrebbeAspettareConWaitMoveCheIlMovimentoFinisca;
    [Test]
    procedure DovrebbeVedereComeOstacoliGliAltriAttoriVivi;
    /// <summary>
    ///   idAI::TalkTo only with the talk state TALK_OK; the character of UpdateFocus is an AI with TALK_OK or
    ///   TALK_BUSY, not a hidden one; idAI::TouchedByFlashlight activates an AI with wakeOnFlashlight
    /// </summary>
    [Test]
    procedure DovrebbeParlareSoloConTalkOkESvegliarsiConLaTorcia;
    /// <summary>
    ///   idAI::Event_AllowHiddenMovement (the invisible wraith of enpro): a hidden AI runs only its script, then with
    ///   the event also the states of its animation, its movement and the clip of its animation
    /// </summary>
    [Test]
    procedure DovrebbeAnimarsiNascostaSoloConAllowHiddenMovement;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory, DelphiDoom.DoomScript.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Types, DelphiDoom.Collision.Types, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.FakeNavigator, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Avoid.Types, DelphiDoom.Aas.D3.Avoid.Intf,
  DelphiDoom.D3Game.AI.AvoidBody, DelphiDoom.D3Game.Physics.Monster,
  DelphiDoom.Tests.D3Game.SyntheticData;

type
  // stile-ok: S05 solo per arrivare ai membri protetti
  TD3EntityAccess = class(TD3Entity);

const
  SScript =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void wait( float time );'#10 +
    'scriptEvent float hasFunction( string name );'#10 +
    'scriptEvent void callFunction( string name );'#10 +
    'scriptEvent void animState( float channel, string name, float blend );'#10 +
    'scriptEvent float playAnim( float channel, string name );'#10 +
    'scriptEvent float playCycle( float channel, string name );'#10 +
    'scriptEvent float animDone( float channel, float blend );'#10 +
    'scriptEvent float hasAnim( float channel, string name );'#10 +
    'scriptEvent float inAnimState( float channel, string name );'#10 +
    'scriptEvent void overrideAnim( float channel );'#10 +
    'scriptEvent void enableAnim( float channel, float blend );'#10 +
    'scriptEvent void setState( string name );'#10 +
    'scriptEvent string getState();'#10 +
    'scriptEvent void throwAF();'#10 +
    'object monster {'#10 +
    '  boolean AI_ACTIVATED;'#10 +
    '  void init();'#10 +
    '  void destroy();'#10 +
    '  void state_Begin();'#10 +
    '  void state_Active();'#10 +
    '  void Torso_Idle();'#10 +
    '};'#10 +
    'void monster::init() {'#10 +
    '  sys.println( "init ran" );'#10 +
    '  animState( 1, "Torso_Idle", 0 );'#10 +
    '  setState( "state_Begin" );'#10 +
    '}'#10 +
    'void monster::destroy() { sys.println( "destroy ran" ); }'#10 +
    'void monster::Torso_Idle() {'#10 +
    '  sys.println( "torso idle" );'#10 +
    '  playCycle( 1, "idle" );'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10 +
    'void monster::state_Begin() {'#10 +
    '  sys.println( "monster begins" );'#10 +
    '  while( !AI_ACTIVATED ) { sys.waitFrame(); }'#10 +
    '  setState( "state_Active" );'#10 +
    '}'#10 +
    'void monster::state_Active() {'#10 +
    '  if ( !hasAnim( 1, "nothing" ) && inAnimState( 1, "Torso_Idle" ) ) { sys.println( "queries ok" ); }'#10 +
    '  if ( playAnim( 1, "idle" ) ) { sys.println( "playing" ); }'#10 +
    '  while( !animDone( 1, 0 ) ) { sys.waitFrame(); }'#10 +
    '  sys.println( "anim done" );'#10 +
    '  overrideAnim( 1 );'#10 +
    '  enableAnim( 1, 0 );'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10 +
    'object pingpong { void init(); void state_Ping(); void state_Pong(); };'#10 +
    'void pingpong::init() { setState( "state_Ping" ); }'#10 +
    'void pingpong::state_Ping() { setState( "state_Pong" ); }'#10 +
    'void pingpong::state_Pong() { setState( "state_Ping" ); }'#10 +
    'object walker { void init(); void hello(); };'#10 +
    'void walker::hello() { sys.println( "hello called" ); }'#10 +
    'void walker::init() {'#10 +
    '  if ( hasFunction( "hello" ) && !hasFunction( "nothing" ) ) { callFunction( "hello" ); }'#10 +
    '  wait( 0.05 );'#10 +
    '  sys.println( "waited" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'object broken { void init(); };'#10 +
    'void broken::init() { setState( "state_Nothing" ); }'#10 +
    'object curious { void init(); };'#10 +
    'void curious::init() {'#10 +
    '  throwAF();'#10 +
    '  throwAF();'#10 +
    '  while( 1 ) { sys.waitFrame(); }'#10 +
    '}'#10 +
    'scriptEvent float canBecomeSolid();'#10 +
    'scriptEvent void becomeSolid();'#10 +
    'scriptEvent void stopMove();'#10 +
    'scriptEvent void allowMovement( float flag );'#10 +
    'scriptEvent void setBoneMod( float allow );'#10 +
    'scriptEvent entity heardSound( float ignoreTeam );'#10 +
    'scriptEvent entity randomPath();'#10 +
    'scriptEvent void setKey( string key, string value );'#10 +
    'scriptEvent string getKey( string key );'#10 +
    'scriptEvent float getIntKey( string key );'#10 +
    'scriptEvent float getFloatKey( string key );'#10 +
    'scriptEvent vector getVectorKey( string key );'#10 +
    'scriptEvent entity getEntityKey( string key );'#10 +
    'scriptEvent string getName();'#10 +
    'scriptEvent string getNextKey( string prefix, string lastMatch );'#10 +
    'scriptEvent void setTalkTarget( entity target );'#10 +
    'scriptEvent entity getTalkTarget();'#10 +
    'scriptEvent void wakeOnFlashlight( float enable );'#10 +
    'scriptEvent vector getReachableEntityPosition( entity ent );'#10 +
    'object shy { void init(); };'#10 +
    'void shy::init() {'#10 +
    '  while( !canBecomeSolid() ) { waitFrame(); }'#10 +
    '  becomeSolid();'#10 +
    '  sys.println( "solid now" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'object keeper { boolean AI_MOVE_DONE; boolean AI_TALK; void init(); };'#10 +
    'void keeper::init() {'#10 +
    '  entity found;'#10 +
    '  entity nobody;'#10 +
    '  setKey( "greeting", "ciao" );'#10 +
    '  setKey( "count", "7.5" );'#10 +
    '  setKey( "friend", "walker1" );'#10 +
    '  if ( getKey( "greeting" ) == "ciao" && getKey( "missing" ) == "" ) { sys.println( "key ok" ); }'#10 +
    '  if ( getIntKey( "count" ) == 7 && getFloatKey( "count" ) == 7.5 ) { sys.println( "number ok" ); }'#10 +
    '  if ( getVectorKey( "origin" ) == ''0 900 40'' ) { sys.println( "vector ok" ); }'#10 +
    '  found = getEntityKey( "friend" );'#10 +
    '  if ( found.getName() == "walker1" && !getEntityKey( "missing" ) ) { sys.println( "entity ok" ); }'#10 +
    '  setKey( "say1", "a" );'#10 +
    '  setKey( "say2", "b" );'#10 +
    '  if ( getNextKey( "say", "" ) == "say1" && getNextKey( "say", "say1" ) == "say2" ) {'#10 +
    '    sys.println( "next ok" );'#10 +
    '  }'#10 +
    '  if ( getNextKey( "say", "say2" ) == "" && getNextKey( "say", "unknown" ) == "say1" ) {'#10 +
    '    sys.println( "last ok" );'#10 +
    '  }'#10 +
    '  setTalkTarget( found );'#10 +
    '  if ( getTalkTarget() == found && AI_TALK ) { sys.println( "talk ok" ); }'#10 +
    '  setTalkTarget( nobody );'#10 +
    '  if ( !getTalkTarget() && !AI_TALK ) { sys.println( "talk off ok" ); }'#10 +
    '  wakeOnFlashlight( 1 );'#10 +
    '  if ( getReachableEntityPosition( found ) == ''0 0 0'' ) { sys.println( "no floor ok" ); }'#10 +
    '  found = randomPath();'#10 +
    '  if ( found.getName() == "corner1" ) { sys.println( "path ok" ); }'#10 +
    '  if ( !heardSound( 1 ) ) { sys.println( "silence ok" ); }'#10 +
    '  stopMove();'#10 +
    '  if ( AI_MOVE_DONE ) { sys.println( "stop ok" ); }'#10 +
    '  allowMovement( 0 );'#10 +
    '  setBoneMod( 0 );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'scriptEvent void turnTo( float yaw );'#10 +
    'scriptEvent void turnToPos( vector pos );'#10 +
    'scriptEvent void turnToEntity( entity ent );'#10 +
    'scriptEvent float facingIdeal();'#10 +
    'scriptEvent float getTurnDelta();'#10 +
    'scriptEvent float getCurrentYaw();'#10 +
    'scriptEvent float getTurnRate();'#10 +
    'scriptEvent void setTurnRate( float rate );'#10 +
    'scriptEvent void animTurn( float angles );'#10 +
    'scriptEvent void setTalkState( float state );'#10 +
    'scriptEvent void moveToPosition( vector pos );'#10 +
    'scriptEvent void waitMove();'#10 +
    'scriptEvent float getMoveType();'#10 +
    'scriptEvent void setMoveType( float moveType );'#10 +
    'scriptEvent entity getObstacle();'#10 +
    'object goer { void init(); };'#10 +
    'void goer::init() {'#10 +
    '  setMoveType( 3 );'#10 +
    '  if ( getMoveType() == 3 && !getObstacle() ) { sys.println( "type ok" ); }'#10 +
    '  setMoveType( 1 );'#10 +
    '  moveToPosition( ''400 1800 40'' );'#10 +
    '  sys.println( "going" );'#10 +
    '  waitMove();'#10 +
    '  sys.println( "arrived" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'scriptEvent void allowHiddenMovement( float enable );'#10 +
    'object shade { void init(); void Torso_Shade(); };'#10 +
    'void shade::Torso_Shade() {'#10 +
    '  sys.println( "shade torso" );'#10 +
    '  playAnim( 1, "idle" );'#10 +
    '  while( !animDone( 1, 0 ) ) { waitFrame(); }'#10 +
    '  sys.println( "shade done" );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'void shade::init() {'#10 +
    '  animState( 1, "Torso_Shade", 0 );'#10 +
    '  sys.wait( 0.5 );'#10 +
    '  sys.println( "shade allowed" );'#10 +
    '  allowHiddenMovement( 1 );'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10 +
    'object turner { void init(); };'#10 +
    'void turner::init() {'#10 +
    '  setTalkState( 3 );'#10 +
    '  animTurn( 0 );'#10 +
    '  turnTo( 90 );'#10 +
    '  if ( !facingIdeal() && getTurnDelta() == 90 ) { sys.println( "turning ok" ); }'#10 +
    '  while( !facingIdeal() ) { waitFrame(); }'#10 +
    '  if ( getCurrentYaw() == 90 && getTurnDelta() == 0 ) { sys.println( "faced ok" ); }'#10 +
    '  turnToPos( ''100 1500 0'' );'#10 +
    '  if ( getTurnDelta() == -90 ) { sys.println( "position ok" ); }'#10 +
    '  while( !facingIdeal() ) { waitFrame(); }'#10 +
    '  turnToEntity( getEntityKey( "friend" ) );'#10 +
    '  if ( getTurnDelta() < -89 && getTurnDelta() > -91 ) { sys.println( "entity yaw ok" ); }'#10 +
    '  while( !facingIdeal() ) { waitFrame(); }'#10 +
    '  setTurnRate( 0 );'#10 +
    '  turnTo( 10 );'#10 +
    '  if ( facingIdeal() && getTurnDelta() == 0 && getTurnRate() == 0 ) { sys.println( "still ok" ); }'#10 +
    '  while( 1 ) { waitFrame(); }'#10 +
    '}'#10;
  SDefinitions =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_thing { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "20" }'#10 +
    'entityDef corner { "spawnclass" "idPathCorner" }'#10;
  // shy1 is hidden where ai1 stands; corner1 is the only target of keeper1
  SExtraEntities =
    '// entity 8'#10'{'#10'"classname" "ai_thing"'#10'"name" "shy1"'#10'"origin" "0 300 40"'#10 +
    '"hide" "1"'#10'"scriptobject" "shy"'#10'}'#10 +
    '// entity 9'#10'{'#10'"classname" "ai_thing"'#10'"name" "keeper1"'#10'"origin" "0 900 40"'#10 +
    '"target" "corner1"'#10'"scriptobject" "keeper"'#10'}'#10 +
    '// entity 10'#10'{'#10'"classname" "corner"'#10'"name" "corner1"'#10'"origin" "0 1200 40"'#10'}'#10 +
    '// entity 11'#10'{'#10'"classname" "ai_thing"'#10'"name" "turner1"'#10'"origin" "0 1500 40"'#10 +
    '"npc_name" ""'#10'"talks" "1"'#10'"friend" "walker1"'#10'"scriptobject" "turner"'#10'}'#10 +
    '// entity 12'#10'{'#10'"classname" "ai_thing"'#10'"name" "goer1"'#10'"origin" "0 1800 40"'#10 +
    '"scriptobject" "goer"'#10'}'#10 +
    '// entity 13'#10'{'#10'"classname" "ai_thing"'#10'"name" "shade1"'#10'"origin" "300 300 40"'#10 +
    '"hide" "1"'#10'"scriptobject" "shade"'#10'}'#10;
  // at 16 ms a frame: far more than the 83 ms of the three frames of the cube
  ANIM_FRAMES = 30;

function MonsterText(const ANumber: Integer; const AName, AObject: AnsiString): AnsiString;
begin
  Result := AnsiString(Format(
    '// entity %d'#10'{'#10'"classname" "ai_thing"'#10'"name" "%s"'#10'"origin" "0 %d 40"'#10 +
    '"scriptobject" "%s"'#10'}'#10, [ANumber, string(AName), ANumber * 100, string(AObject)]));
end;

procedure TTestD3GameActorScript.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameActorScript.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + MonsterText(3, 'ai1', 'monster') +
    MonsterText(4, 'ping1', 'pingpong') + MonsterText(5, 'broken1', 'broken') +
    MonsterText(6, 'curious1', 'curious') + MonsterText(7, 'walker1', 'walker') + SExtraEntities);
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

procedure TTestD3GameActorScript.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameActorScript.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameActorScript.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameActorScript.Activate(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
  LEntity: TD3AI;
begin
  LEntity := AI(AName);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(nil);
  Assert.IsTrue(LEntity.ProcessEvent(FComposition.Game.GetEvents.Activate, LArgs), 'activate');
end;

function TTestD3GameActorScript.Printed(const AText: string): Integer;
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

procedure TTestD3GameActorScript.NonDovrebbeEseguireIlCostruttoreAlloSpawn;
begin
  Assert.AreEqual(0, Printed('init ran'), FLog.Entries.Text);
  Assert.AreEqual('', string(AI('ai1').ScriptState));
end;

procedure TTestD3GameActorScript.DovrebbeEntrareNelloStatoAlPrimoPensiero;
begin
  Frames(3);
  Assert.AreEqual(1, Printed('init ran'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('monster begins'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('torso idle'), FLog.Entries.Text);
  Assert.AreEqual('state_Begin', string(AI('ai1').ScriptState));
  Assert.AreEqual('Torso_Idle', string(AI('ai1').Anims.Torso.State));
  Assert.IsFalse(AI('ai1').Anims.Torso.Disabled);
  Assert.IsFalse(AI('ai1').ScriptFailed, FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeSvegliarsiQuandoAttivata;
begin
  Frames(3);
  Activate('ai1');
  Frames(2);
  Assert.AreEqual('state_Active', string(AI('ai1').ScriptState), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('queries ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('playing'), FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeFinireLAnimazioneERiavviareLoStatoRiabilitato;
begin
  Frames(3);
  Activate('ai1');
  Frames(ANIM_FRAMES);
  Assert.AreEqual(1, Printed('anim done'), FLog.Entries.Text);
  Assert.AreEqual(2, Printed('torso idle'), 'enableAnim riavvia la funzione dello stato');
  Assert.IsFalse(AI('ai1').Anims.Torso.Disabled);
end;

procedure TTestD3GameActorScript.DovrebbeFermarsiConUnAvvisoDopoVentiCambiDiStato;
begin
  Frames(2);
  Assert.IsTrue(Printed('exited loop to prevent lockup') > 0, FLog.Entries.Text);
  Assert.IsFalse(AI('ping1').ScriptFailed);
end;

procedure TTestD3GameActorScript.DovrebbeFermareGliScriptDiUnAttoreConUnErrore;
begin
  Frames(5);
  Assert.IsTrue(AI('broken1').ScriptFailed, FLog.Entries.Text);
  Assert.AreEqual(1, Printed('the scripts of ''broken1'' are stopped by an error'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('init ran'), 'gli altri attori continuano');
end;

procedure TTestD3GameActorScript.DovrebbeAvvisareUnaVoltaPerUnEventoNonSupportato;
begin
  Frames(3);
  // throwAF (the original throws the articulated figure of a monster) is not ported
  Assert.AreEqual(1, Printed('script event ''throwAF'' is not supported'), FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeAspettareEChiamareFunzioniDagliEventiDellEntita;
begin
  Frames(2);
  Assert.AreEqual(1, Printed('hello called'), FLog.Entries.Text);
  Assert.AreEqual(0, Printed('waited'), 'wait ferma il thread');
  // 50 ms a 16 ms per fotogramma
  Frames(5);
  Assert.AreEqual(1, Printed('waited'), FLog.Entries.Text);
  Assert.IsFalse(AI('walker1').ScriptFailed, FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeEseguireDestroyAllaRimozione;
begin
  Frames(3);
  AI('ai1').PostEventMS(FComposition.Game.GetEvents.Remove, 0);
  Frames(2);
  Assert.IsNull(FComposition.Game.FindEntity('ai1'));
  Assert.AreEqual(1, Printed('destroy ran'), FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.NonDovrebbeEseguireDestroyAllaChiusuraDellaMappa;
begin
  Frames(3);
  FComposition.Loader.UnloadMap;
  Assert.AreEqual(0, Printed('destroy ran'), FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeAspettareCheIlPostoSiLiberiPrimaDiDiventareSolido;
begin
  Frames(5);
  Assert.AreEqual(0, Printed('solid now'), 'ai1 occupa il posto');
  AI('ai1').PostEventMS(FComposition.Game.GetEvents.Remove, 0);
  Frames(3);
  Assert.AreEqual(1, Printed('solid now'), FLog.Entries.Text);
  Assert.AreEqual(CONTENTS_BODY, AI('shy1').GetPhysics.GetContents);
  Assert.IsFalse(AI('shy1').ScriptFailed, FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeLeggereEScrivereLeChiaviConGliEventiDellEntita;
begin
  Frames(3);
  Assert.AreEqual(1, Printed('key ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('number ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('vector ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('entity ok'), FLog.Entries.Text);
  Assert.AreEqual('ciao', string(AI('keeper1').SpawnArgs.GetString('greeting')));
end;

procedure TTestD3GameActorScript.DovrebbeRispondereAgliEventiDelDialogoEDellaTorcia;
begin
  Frames(3);
  Assert.AreEqual(1, Printed('next ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('last ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('talk ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('talk off ok'), FLog.Entries.Text);
  // walker1 stands outside the world of the rig: no floor within 64 units, the original answers the zero vector
  Assert.AreEqual(1, Printed('no floor ok'), FLog.Entries.Text);
  Assert.IsTrue(AI('keeper1').WakeOnFlashlight);
  Assert.IsNull(AI('keeper1').GetTalkTarget);
end;

procedure TTestD3GameActorScript.DovrebbeRispondereAgliEventiDellaAI;
begin
  Frames(3);
  Assert.AreEqual(1, Printed('path ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('silence ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('stop ok'), FLog.Entries.Text);
  Assert.IsFalse(AI('keeper1').AllowMovement);
  Assert.IsFalse(AI('keeper1').AllowJointMod);
  Assert.AreEqual(1, Printed('is not supported'), 'solo throwAF: ' + FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeRuotareFinoAllImbardataIdealeConGliEventiDellaAI;
begin
  Frames(200);
  Assert.AreEqual(1, Printed('turning ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('faced ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('position ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('entity yaw ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('still ok'), FLog.Entries.Text);
  Assert.AreEqual(Single(-90), AI('turner1').Turning.CurrentYaw, Single(0.001));
  // the view axis follows the yaw: facing -90 degrees it looks along -Y
  Assert.AreEqual(Single(-1), AI('turner1').ViewAxis.Rows[0].Y, Single(0.001));
  Assert.IsFalse(AI('turner1').ScriptFailed, FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeImpostareLoStatoDelDialogo;
begin
  Assert.IsTrue(AI('ai1').GetTalkState = TD3TalkState.Never, 'senza npc_name');
  Assert.IsTrue(AI('turner1').GetTalkState = TD3TalkState.Ok, 'npc_name vuoto e talks');
  Frames(3);
  Assert.IsTrue(AI('turner1').GetTalkState = TD3TalkState.Busy, FLog.Entries.Text);
  Assert.WillRaise(
    procedure
    begin
      AI('turner1').SetTalkState(4);
    end, ED3GameException);
  AI('turner1').Hide;
  Assert.IsTrue(AI('turner1').GetTalkState = TD3TalkState.Never, 'nascosta');
end;

procedure TTestD3GameActorScript.DovrebbeAspettareConWaitMoveCheIlMovimentoFinisca;
begin
  AI('goer1').Movement.Aas := TD3FakeNavigator.Create;
  Frames(5);
  Assert.AreEqual(1, Printed('type ok'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('going'), FLog.Entries.Text);
  Assert.AreEqual(0, Printed('arrived'), 'waits while the AI moves');
  AI('goer1').StopMove;
  Frames(3);
  Assert.AreEqual(1, Printed('arrived'), FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeParlareSoloConTalkOkESvegliarsiConLaTorcia;
var
  LKeeper: TD3AI;
  LFriend: TD3Entity;
  LTrace: TCollisionTrace;
begin
  Frames(3);
  LKeeper := AI('keeper1');
  LFriend := FComposition.Game.FindEntity('walker1');
  // TALK_OK (2): the talk target and AI_TALK
  LKeeper.SetTalkState(Ord(TD3TalkState.Ok));
  Assert.IsTrue(LKeeper.TalkingCharacter = LKeeper, 'an AI that can talk is the character of the focus');
  LKeeper.TalkTo(LFriend);
  Assert.IsTrue(LKeeper.GetTalkTarget = LFriend, 'TalkTo with TALK_OK');
  // TALK_BUSY (3): still a character of the focus (GetTalkState() >= TALK_OK), but the talk is ignored
  LKeeper.SetTalkState(Ord(TD3TalkState.Busy));
  Assert.IsTrue(LKeeper.TalkingCharacter = LKeeper, 'a busy AI is a character of the focus, as the original');
  LKeeper.TalkTo(nil);
  Assert.IsTrue(LKeeper.GetTalkTarget = LFriend, 'TalkTo of a busy AI does nothing');
  LKeeper.SetTalkState(Ord(TD3TalkState.Ok));
  LKeeper.TalkTo(nil);
  Assert.IsNull(LKeeper.GetTalkTarget, 'TalkTo( NULL ) clears the target');
  // a hidden AI is TALK_NEVER
  LKeeper.Hide;
  Assert.IsNull(LKeeper.TalkingCharacter, 'a hidden AI cannot talk');
  LKeeper.Show;
  // the script of keeper1 asked wakeOnFlashlight( 1 )
  Assert.IsFalse(LKeeper.Activated, 'not active before the light');
  LTrace := Default(TCollisionTrace);
  LKeeper.TouchedByFlashlight(LFriend, LTrace);
  Assert.IsTrue(LKeeper.Activated, 'woken by the flashlight');
end;

procedure TTestD3GameActorScript.DovrebbeAnimarsiNascostaSoloConAllowHiddenMovement;
begin
  Frames(ANIM_FRAMES - 5);
  Assert.AreEqual(0, Printed('shade torso'), 'hidden: only the script');
  Frames(ANIM_FRAMES);
  Assert.IsTrue(AI('shade1').IsHidden, 'still hidden');
  Assert.AreEqual(1, Printed('shade allowed'), FLog.Entries.Text);
  Assert.AreEqual(1, Printed('shade torso'), 'the state of the torso runs');
  Assert.AreEqual(1, Printed('shade done'), 'and its animation ends');
  Assert.IsFalse(AI('shade1').ScriptFailed, FLog.Entries.Text);
end;

procedure TTestD3GameActorScript.DovrebbeVedereComeOstacoliGliAltriAttoriVivi;
var
  LBody: IAvoidBody;
  LBounds: TGeoBounds;
  LWalker: TD3AI;

  function Lists(const AEntity: TD3Entity): Boolean;
  var
    LObstacle: TAvoidClipModel;
  begin
    Result := False;
    for LObstacle in LBody.ObstaclesTouchingBounds(LBounds) do
      if LObstacle.EntityId = TD3AvoidBody.ObstacleId(AEntity.EntityNumber) then
        Exit(True);
  end;

begin
  LBody := TD3AvoidBody.Create(FComposition.Game.GetClip, AI('ai1'),
    AI('ai1').GetPhysics as TD3PhysicsMonster);
  LBounds := TGeoBounds.Make(TIdVec3.Create(-500, 0, -100), TIdVec3.Create(500, 2000, 200));
  LWalker := AI('walker1');
  Assert.IsTrue(Lists(LWalker), 'a living actor');
  Assert.IsFalse(Lists(AI('ai1')), 'itself');
  Assert.IsFalse(Lists(AI('shy1')), 'hidden: its clip model is not in the world');
  Assert.IsFalse(Lists(FComposition.Game.FindEntity('door1')), 'neither an actor nor a moveable');
  // ChangeHealth is protected
  TD3EntityAccess(LWalker).ChangeHealth(0);
  Assert.IsFalse(Lists(LWalker), 'a dead actor');
end;

end.
