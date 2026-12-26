{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the animations and the       }
{  script of the player (TD3PlayerAnimation) in a game of the composition      }
{  root, on the synthetic md5 cube and a small object player                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerAnimationGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   TD3PlayerAnimation with g_playerScript on and off; the script imitates object player of ai_player.script
  ///   (init, Torso_Idle, Legs_Idle, a turn of the legs, the fire of the torso)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerAnimationGame = class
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
    procedure Load(const AScript: Boolean);
    procedure Unload;
    function StateLine: string;
    procedure Frames(const ACount: Integer);
    function LocalPlayer: TD3Player;
    function Printed(const AText: string): Integer;
  public
    /// <summary>The files of a map with a player start, the cube and the script</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaGPlayerScriptIlGiocatoreNonDovrebbeAvereAnimazioni;
    [Test]
    procedure DiDefaultIlGiocatoreDovrebbeAvereLeAnimazioni;
    [Test]
    procedure IlCostruttoreDovrebbeEntrareNegliStatiDiBustoEGambe;
    [Test]
    procedure LoStatoDelBustoDovrebbeSuonareIlCiclo;
    [Test]
    procedure UnaRotazioneDellaVistaDovrebbeGirareLeGambe;
    [Test]
    procedure AiWeaponFiredDovrebbeFarSparareIlBusto;
    [Test]
    procedure IVariabiliDiInitDovrebbeAzzerarleIlCostruttore;
    [Test]
    procedure CamminandoInAvantiDovrebbeAccendereAiForward;
    [Test]
    procedure IlSaltoDovrebbeAccendereAiJumpPerUnFotogramma;
    /// <summary>
    ///   The save of a player with g_playerScript on (the torso firing, the legs turning) restored into the same map
    ///   loaded again: the states, the animations of the channels, the body angles and the flags are the ones of the
    ///   save, and the frames after it go as in the whole run
    /// </summary>
    [Test]
    procedure UnSalvataggioDovrebbeRimettereAnimazioniEScriptDelGiocatore;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Classes, DelphiDoom.Decl.Factory, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Models.Anim.Types, DelphiDoom.D3Game.PlayerAnimation,
  DelphiDoom.D3Game.PlayerAnimation.Intf,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "model" "test_cube" "scriptobject" "player" ' +
    '"bone_hips" "arm" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '  anim fire models/test/cube.md5anim'#10 +
    '}'#10;
  // the shape of object player of ai_player.script, on the one animation of the cube
  SScript: AnsiString =
    'scriptEvent void waitFrame();'#10 +
    'scriptEvent void animState( float channel, string name, float blend );'#10 +
    'scriptEvent float playAnim( float channel, string name );'#10 +
    'scriptEvent float playCycle( float channel, string name );'#10 +
    'scriptEvent float idleAnim( float channel, string name );'#10 +
    'scriptEvent float animDone( float channel, float blend );'#10 +
    'object player {'#10 +
    '  boolean AI_TURN_LEFT; boolean AI_TURN_RIGHT; boolean AI_WEAPON_FIRED; boolean AI_ONGROUND;'#10 +
    '  boolean AI_FORWARD; boolean AI_BACKWARD; boolean AI_JUMP; boolean AI_ONLADDER;'#10 +
    '  void init(); void Torso_Idle(); void Torso_Fire(); void Legs_Idle(); void Legs_Turn();'#10 +
    '};'#10 +
    'void player::init() {'#10 +
    '  if ( !AI_ONGROUND ) { sys.println( "cleared" ); }'#10 +
    '  animState( 1, "Torso_Idle", 0 );'#10 +
    '  animState( 2, "Legs_Idle", 0 );'#10 +
    '}'#10 +
    'void player::Torso_Idle() {'#10 +
    '  playCycle( 1, "idle" );'#10 +
    '  while( 1 ) {'#10 +
    '    if ( AI_WEAPON_FIRED ) { animState( 1, "Torso_Fire", 2 ); }'#10 +
    '    waitFrame();'#10 +
    '  }'#10 +
    '}'#10 +
    'void player::Torso_Fire() {'#10 +
    '  sys.println( "torso fires" );'#10 +
    '  AI_WEAPON_FIRED = 0;'#10 +
    '  playAnim( 1, "fire" );'#10 +
    '  while( !animDone( 1, 0 ) ) { waitFrame(); }'#10 +
    '  animState( 1, "Torso_Idle", 2 );'#10 +
    '}'#10 +
    'void player::Legs_Idle() {'#10 +
    '  idleAnim( 2, "idle" );'#10 +
    '  while( 1 ) {'#10 +
    '    if ( AI_TURN_LEFT || AI_TURN_RIGHT ) { animState( 2, "Legs_Turn", 4 ); }'#10 +
    '    waitFrame();'#10 +
    '  }'#10 +
    '}'#10 +
    'void player::Legs_Turn() {'#10 +
    '  sys.println( "legs turn" );'#10 +
    '  playAnim( 2, "idle" );'#10 +
    '  while( !animDone( 2, 0 ) ) { waitFrame(); }'#10 +
    '  animState( 2, "Legs_Idle", 4 );'#10 +
    '}'#10;
  // ANGLE2SHORT( 90 )
  YAW_90 = 16384;
  // the three frames of the cube are 83 ms: far less than 30 frames of 16 ms
  ANIM_FRAMES = 30;
  // idPhysics_Player: SpawnPlayer puts the box 4 units (plus CM_BOX_EPSILON) above the floor, the player falls for
  // about 6 frames before it has ground contacts
  SETTLE_FRAMES = 20;

procedure TTestD3GamePlayerAnimationGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GamePlayerAnimationGame.Setup;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN + SScript);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FFrame := 0;
end;

procedure TTestD3GamePlayerAnimationGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GamePlayerAnimationGame.Load(const AScript: Boolean);
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  // the cvar is on by default: only the test without the script touches it
  if not AScript then
    FConsole.CVars.SetCVarString('g_playerScript', '0');
  FComposition.Loader.LoadMap(SMapName);
end;

procedure TTestD3GamePlayerAnimationGame.Unload;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
end;

function TTestD3GamePlayerAnimationGame.StateLine: string;
var
  LAnimation: TD3PlayerAnimation;
begin
  LAnimation := LocalPlayer.Animation as TD3PlayerAnimation;
  Result := Format('torso %s %s, legs %s %s, legs yaw %s, ideal %s, forward %s, fired %s, ground %s',
    [string(LAnimation.Anims.Torso.State), string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_TORSO).AnimName),
    string(LAnimation.Anims.Legs.State), string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_LEGS).AnimName),
    FloatToStr(LAnimation.Body.LegsYaw, TFormatSettings.Invariant),
    FloatToStr(LAnimation.Body.IdealLegsYaw, TFormatSettings.Invariant), BoolToStr(LAnimation.Body.LegsForward, True),
    BoolToStr(LAnimation.GetFlag(SPlayerWeaponFired), True), BoolToStr(LAnimation.GetFlag(SPlayerOnGround), True)]);
end;

procedure TTestD3GamePlayerAnimationGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GamePlayerAnimationGame.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GamePlayerAnimationGame.Printed(const AText: string): Integer;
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

procedure TTestD3GamePlayerAnimationGame.DiDefaultIlGiocatoreDovrebbeAvereLeAnimazioni;
begin
  // nobody sets the cvar here
  Load(True);
  Assert.IsNotNull(LocalPlayer.Animation);
end;

procedure TTestD3GamePlayerAnimationGame.SenzaGPlayerScriptIlGiocatoreNonDovrebbeAvereAnimazioni;
begin
  Load(False);
  Frames(5);
  Assert.IsNull(LocalPlayer.Animation, FLog.Entries.Text);
  Assert.AreEqual(0, Printed('cleared'), 'the script of the player did not run');
end;

procedure TTestD3GamePlayerAnimationGame.IlCostruttoreDovrebbeEntrareNegliStatiDiBustoEGambe;
var
  LAnimation: TD3PlayerAnimation;
begin
  Load(True);
  Assert.IsNotNull(LocalPlayer.Animation, FLog.Entries.Text);
  LAnimation := LocalPlayer.Animation as TD3PlayerAnimation;
  Assert.IsTrue(LAnimation.Active);
  // idPlayer::Init runs the constructor at once: the states are set at the spawn
  Assert.AreEqual('Torso_Idle', string(LAnimation.Anims.Torso.State));
  Assert.AreEqual('Legs_Idle', string(LAnimation.Anims.Legs.State));
  Assert.AreEqual(1, LAnimation.Stats.TorsoStates);
  Assert.AreEqual(1, LAnimation.Stats.LegsStates);
  Assert.IsFalse(LAnimation.Failed, FLog.Entries.Text);
end;

procedure TTestD3GamePlayerAnimationGame.LoStatoDelBustoDovrebbeSuonareIlCiclo;
var
  LAnimation: TD3PlayerAnimation;
begin
  Load(True);
  Frames(2);
  LAnimation := LocalPlayer.Animation as TD3PlayerAnimation;
  Assert.AreEqual('idle', string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_TORSO).AnimName), FLog.Entries.Text);
  // a cycle never ends
  Assert.IsFalse(LAnimation.Anims.Torso.AnimDone(0));
  // the legs are idle: idleAnim plays on the legs and syncs the torso
  Assert.IsTrue(LAnimation.Anims.Legs.IsIdle);
  Assert.AreEqual(1, LAnimation.Stats.TorsoAnims);
  Assert.AreEqual(1, LAnimation.Stats.LegsAnims);
end;

procedure TTestD3GamePlayerAnimationGame.UnaRotazioneDellaVistaDovrebbeGirareLeGambe;
var
  LPlayer: TD3Player;
  LAnimation: TD3PlayerAnimation;
begin
  Load(True);
  // AdjustBodyAngles turns the legs only on the ground
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'on the floor before the turn');
  // the usercmd of every frame comes from the test usercmds of the composition
  FComposition.TestUsercmds.SetYaw(YAW_90);
  Frames(2);
  // AdjustBodyAngles: more than 45 degrees between the view and the legs
  LAnimation := LPlayer.Animation as TD3PlayerAnimation;
  Assert.AreEqual(1, LAnimation.Stats.Turns, FLog.Entries.Text);
  Assert.AreEqual(1, Printed('legs turn'), FLog.Entries.Text);
  Assert.AreEqual('Legs_Turn', string(LAnimation.Anims.Legs.State));
  Frames(ANIM_FRAMES);
  Assert.AreEqual('Legs_Idle', string(LAnimation.Anims.Legs.State), 'back to idle when the turn is done');
  Assert.AreEqual(3, LAnimation.Stats.LegsStates);
end;

procedure TTestD3GamePlayerAnimationGame.AiWeaponFiredDovrebbeFarSparareIlBusto;
var
  LAnimation: TD3PlayerAnimation;
begin
  Load(True);
  Frames(2);
  LAnimation := LocalPlayer.Animation as TD3PlayerAnimation;
  // what idPlayer::WeaponFireFeedback writes
  LAnimation.SetFlag(SPlayerWeaponFired, True);
  // Torso_Idle sees it and enters Torso_Fire, which runs at the next frame
  Frames(2);
  Assert.AreEqual(1, Printed('torso fires'), FLog.Entries.Text);
  Assert.AreEqual('Torso_Fire', string(LAnimation.Anims.Torso.State));
  Assert.IsFalse(LAnimation.GetFlag(SPlayerWeaponFired), 'the script clears it');
  Assert.AreEqual('fire', string(LAnimation.Animator.CurrentAnim(ANIMCHANNEL_TORSO).AnimName));
  Frames(ANIM_FRAMES);
  Assert.AreEqual('Torso_Idle', string(LAnimation.Anims.Torso.State));
end;

procedure TTestD3GamePlayerAnimationGame.IVariabiliDiInitDovrebbeAzzerarleIlCostruttore;
begin
  Load(True);
  // AI_ONGROUND = true of idPlayer::Init is cleared by ConstructScriptObject (idScriptObject::ClearObject)
  Assert.AreEqual(1, Printed('cleared'), FLog.Entries.Text);
  // the flags of Move write it at every think from idPhysics_Player: the player is spawned above the floor and falls
  Frames(1);
  Assert.IsFalse(LocalPlayer.Movement.Physics.HasGroundContacts, 'still falling at the first think');
  Assert.IsFalse(LocalPlayer.Animation.GetFlag(SPlayerOnGround));
  Frames(SETTLE_FRAMES);
  Assert.IsTrue(LocalPlayer.Movement.Physics.HasGroundContacts, 'on the floor');
  Assert.IsTrue(LocalPlayer.Animation.GetFlag(SPlayerOnGround));
end;

procedure TTestD3GamePlayerAnimationGame.CamminandoInAvantiDovrebbeAccendereAiForward;
var
  LPlayer: TD3Player;
begin
  Load(True);
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  Assert.IsFalse(LPlayer.Animation.GetFlag(SPlayerForward), 'standing');
  // idPhysics_Player moves the player: UpdateConditions sees the velocity along the view
  FComposition.TestUsercmds.SetMoves(127, 0, 0);
  Frames(10);
  Assert.IsTrue(LPlayer.Movement.Physics.GetLinearVelocity.Length > 20.01, 'walking');
  Assert.IsTrue(LPlayer.Animation.GetFlag(SPlayerForward), FLog.Entries.Text);
  Assert.IsFalse(LPlayer.Animation.GetFlag(SPlayerBackward));
end;

procedure TTestD3GamePlayerAnimationGame.IlSaltoDovrebbeAccendereAiJumpPerUnFotogramma;
var
  LPlayer: TD3Player;
  LIndex, LJumpFrames: Integer;
begin
  Load(True);
  Frames(SETTLE_FRAMES);
  LPlayer := LocalPlayer;
  Assert.IsFalse(LPlayer.Animation.GetFlag(SPlayerJump), 'standing');
  // up 127 jumps: AI_JUMP is idPhysics_Player::HasJumped of the frame of the jump
  FComposition.TestUsercmds.SetMoves(0, 0, 127);
  LJumpFrames := 0;
  for LIndex := 1 to 5 do
  begin
    Frames(1);
    if LPlayer.Animation.GetFlag(SPlayerJump) then
      Inc(LJumpFrames);
  end;
  Assert.AreEqual(1, LJumpFrames, FLog.Entries.Text);
  Assert.IsFalse(LPlayer.Animation.GetFlag(SPlayerOnLadder), 'no ladder in the rig');
end;

procedure TTestD3GamePlayerAnimationGame.UnSalvataggioDovrebbeRimettereAnimazioniEScriptDelGiocatore;
var
  LSave: TMemoryStream;
  LSaver: TD3GameSaveGame;
  LAtSave, LAfter, LTurns: string;
  LFrame: Integer;
begin
  LSave := TMemoryStream.Create;
  try
    Load(True);
    Frames(SETTLE_FRAMES);
    FComposition.TestUsercmds.SetYaw(YAW_90);
    Frames(2);
    (LocalPlayer.Animation as TD3PlayerAnimation).SetFlag(SPlayerWeaponFired, True);
    Frames(2);
    LAtSave := StateLine;
    Assert.IsTrue(LAtSave.StartsWith('torso Torso_Fire fire, legs Legs_Turn'), LAtSave);
    LSaver := FComposition.CreateSaveGame;
    try
      LSaver.Save(LSave);
    finally
      LSaver.Free;
    end;
    LFrame := FFrame;
    Frames(ANIM_FRAMES);
    LAfter := StateLine;
    LTurns := IntToStr(Printed('legs turn'));
    Unload;
    // the same map again, its player spawned, then the save; the frames go on from the one of the save
    FLog.Entries.Clear;
    Load(True);
    FComposition.TestUsercmds.SetYaw(YAW_90);
    LSave.Position := 0;
    LSaver := FComposition.CreateSaveGame;
    try
      LSaver.Restore(LSave);
    finally
      LSaver.Free;
    end;
    FFrame := LFrame;
    Assert.AreEqual(LAtSave, StateLine, 'restored');
    Frames(ANIM_FRAMES);
    Assert.AreEqual(LAfter, StateLine, 'the frames after the restore');
    // the turn of the legs was under way at the save: it is not started again
    Assert.AreEqual(0, Printed('legs turn'), FLog.Entries.Text);
    Assert.AreEqual('1', LTurns);
  finally
    LSave.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerAnimationGame);

end.
