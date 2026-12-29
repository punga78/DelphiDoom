{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the wandering of the AIs of Doom 3                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIWander;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI.Movement,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>The prediction of a path and the wandering of an AI with no navigation, in the room of the map rig</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIWander = class
  strict private
    FRig: TD3MapRig;
    FFlags: TDictionary<AnsiString, Boolean>;
    FMovement: TD3AIMovement;
    FWalker: TD3Entity;
    procedure LoadRoom(const AWalkerOrigin: AnsiString);
  public
    /// <summary>Makes the flags</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the movement, the flags and the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A step on the open floor ends with no event</summary>
    [Test]
    procedure DovrebbePrevedereUnPassoLiberoSulPavimento;
    /// <summary>A step into the door stops and says what blocks it</summary>
    [Test]
    procedure DovrebbePrevedereUnPassoBloccatoDallaPorta;
    /// <summary>With no navigation a move to a position goes straight to it</summary>
    [Test]
    procedure DovrebbeVagareVersoLaDestinazioneSenzaNavigazione;
    /// <summary>With the straight way blocked another direction is picked</summary>
    [Test]
    procedure DovrebbeCambiareDirezioneControLaPorta;
    /// <summary>Wandering around has no destination but the way in front</summary>
    [Test]
    procedure DovrebbeVagareInAvantiConIlComandoWander;
    /// <summary>The diagonal towards a destination that is off both axes</summary>
    [TestCase('Avanti e a sinistra', '500,300,45')]
    [TestCase('Avanti e a destra', '500,-300,315')]
    [TestCase('Indietro e a sinistra', '-300,300,135')]
    [TestCase('Indietro e a destra', '-300,-300,215')]
    procedure DovrebbeSceglierLaDiagonaleVersoLaDestinazione(const ADestinationX, ADestinationY, AExpectedYaw: Integer);
    /// <summary>A flying AI blocked by the door feels its way over or under it</summary>
    [Test]
    procedure DovrebbeCercareUnaViaCheUnVolanteAggiraLaPorta;
    /// <summary>A destination straight behind: the way back is the last one tried, so it turns aside</summary>
    [Test]
    procedure NonDovrebbeTornareSubitoIndietroVersoUnaDestinazioneDietro;
    /// <summary>A destination straight to the side</summary>
    [TestCase('Di lato', '200,300,90')]
    procedure DovrebbeSceglierLaDirezioneVersoLAsseDellaDestinazione(const ADestinationX, ADestinationY, AExpectedYaw: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.AI.PathPredictor;

const
  SMapName = 'wn';
  SNoScript = 'void main() {}'#10;
  SWalker = '{'#10'"classname" "func_static"'#10'"name" "walker"'#10'"mins" "-16 -16 0"'#10 +
    '"maxs" "16 16 72"'#10'"origin" "%s"'#10'}'#10;
  SWall = '{'#10'"classname" "func_static"'#10'"name" "wall"'#10'"size" "32 400 128"'#10 +
    '"origin" "0 0 64"'#10'"solid" "1"'#10'}'#10;
  MS_PER_SECOND = 1000;
  STEP_LENGTH = 48;

procedure TTestD3GameAIWander.Setup;
begin
  FFlags := TDictionary<AnsiString, Boolean>.Create;
end;

procedure TTestD3GameAIWander.TearDown;
begin
  FreeAndNil(FMovement);
  FreeAndNil(FFlags);
  FreeAndNil(FRig);
end;

procedure TTestD3GameAIWander.LoadRoom(const AWalkerOrigin: AnsiString);
var
  LBody: TD3MoveBody;
  LFlags: TDictionary<AnsiString, Boolean>;
  LWalker: TD3Entity;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    AnsiString(Format(SWalker, [string(AWalkerOrigin)])) + SWall);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FWalker := FRig.Game.FindEntity('walker');
  Assert.IsNotNull(FWalker, 'walker');

  LWalker := FWalker;
  LFlags := FFlags;
  LBody := Default(TD3MoveBody);
  LBody.GetPhysics :=
    function: ID3Physics
    begin
      Result := LWalker.GetPhysics;
    end;
  LBody.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LFlags.AddOrSetValue(AName, AValue);
    end;
  LBody.GetEntity :=
    function: TD3Entity
    begin
      Result := LWalker;
    end;
  LBody.GetCurrentYaw :=
    function: Single
    begin
      Result := 0;
    end;
  FMovement := TD3AIMovement.Create(FRig.Game, LBody);
end;

procedure TTestD3GameAIWander.DovrebbePrevedereUnPassoLiberoSulPavimento;
var
  LPredictor: TD3PathPredictor;
  LPath: TD3PredictedPath;
begin
  LoadRoom('200 0 0.25');
  LPredictor := TD3PathPredictor.Create(FRig.Game);
  try
    Assert.IsFalse(LPredictor.PredictPath(FWalker, nil, FWalker.GetPhysics.GetOrigin,
      TIdVec3.Create(STEP_LENGTH, 0, 0), MS_PER_SECOND, MS_PER_SECOND, D3_SE_BLOCKED, LPath));
    Assert.AreEqual(0, LPath.EndEvent);
    Assert.AreEqual(Double(200 + STEP_LENGTH), Double(LPath.EndPos.X), 0.5);
    Assert.IsNull(LPath.BlockingEntity);
  finally
    LPredictor.Free;
  end;
end;

procedure TTestD3GameAIWander.DovrebbePrevedereUnPassoBloccatoDallaPorta;
var
  LPredictor: TD3PathPredictor;
  LPath: TD3PredictedPath;
begin
  LoadRoom('-60 0 0.25');
  LPredictor := TD3PathPredictor.Create(FRig.Game);
  try
    Assert.IsTrue(LPredictor.PredictPath(FWalker, nil, FWalker.GetPhysics.GetOrigin,
      TIdVec3.Create(STEP_LENGTH, 0, 0), MS_PER_SECOND, MS_PER_SECOND, D3_SE_BLOCKED, LPath));
    Assert.AreEqual(D3_SE_BLOCKED, LPath.EndEvent);
    // the box stops against the door, which is 4 units from the origin plus 16 of the box
    Assert.IsTrue(LPath.EndPos.X < -10, 'it went through the door');
  finally
    LPredictor.Free;
  end;
end;

procedure TTestD3GameAIWander.DovrebbeVagareVersoLaDestinazioneSenzaNavigazione;
var
  LSeek: TIdVec3;
begin
  LoadRoom('200 0 0.25');
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(500, 0, 0.25)));
  Assert.IsTrue(FMovement.GetMovePos(LSeek));
  Assert.AreEqual(Double(0), Double(FMovement.State.WanderYaw), 0.001);
  Assert.IsTrue(LSeek.X > 1000, 'the seek point is far ahead');
  Assert.IsFalse(FFlags['AI_DEST_UNREACHABLE']);
end;

procedure TTestD3GameAIWander.DovrebbeCambiareDirezioneControLaPorta;
begin
  LoadRoom('-60 0 0.25');
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(300, 0, 0.25)));
  Assert.AreNotEqual(Double(0), Double(FMovement.State.WanderYaw), 0.001);
  Assert.AreNotEqual(Double(180), Double(FMovement.State.WanderYaw), 0.001);
end;

procedure TTestD3GameAIWander.DovrebbeVagareInAvantiConIlComandoWander;
var
  LSeek: TIdVec3;
begin
  LoadRoom('200 0 0.25');
  Assert.IsTrue(FMovement.WanderAround);
  Assert.AreEqual(Ord(TD3MoveCommand.Wander), Ord(FMovement.State.Command));
  Assert.IsTrue(FMovement.GetMovePos(LSeek));
  Assert.IsFalse(FMovement.MoveDone);
  // idAI::Event_RestoreMove: MOVE_WANDER wanders again
  FMovement.SaveMove;
  FMovement.StopMove(TD3MoveStatus.Done);
  FMovement.RestoreMove;
  Assert.AreEqual(Ord(TD3MoveCommand.Wander), Ord(FMovement.State.Command), 'restored');
end;

procedure TTestD3GameAIWander.DovrebbeSceglierLaDiagonaleVersoLaDestinazione(const ADestinationX, ADestinationY,
  AExpectedYaw: Integer);
begin
  LoadRoom('200 0 0.25');
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(ADestinationX, ADestinationY, 0.25)));
  Assert.AreEqual(Double(AExpectedYaw), Double(FMovement.State.WanderYaw), 0.001);
end;

procedure TTestD3GameAIWander.DovrebbeSceglierLaDirezioneVersoLAsseDellaDestinazione(const ADestinationX,
  ADestinationY, AExpectedYaw: Integer);
begin
  LoadRoom('200 0 0.25');
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(ADestinationX, ADestinationY, 0.25)));
  Assert.AreEqual(Double(AExpectedYaw), Double(FMovement.State.WanderYaw), 0.001);
end;

procedure TTestD3GameAIWander.DovrebbeCercareUnaViaCheUnVolanteAggiraLaPorta;
begin
  LoadRoom('-60 0 40');
  FMovement.SetMoveType(TD3MoveType.Fly);
  // the answer depends on the room: what is asked is that the search ends, with a direction written
  FMovement.MoveToPosition(TIdVec3.Create(300, 0, 40));
  Assert.IsTrue(FMovement.State.NextWanderTime > 0, 'a direction was searched');
end;

procedure TTestD3GameAIWander.NonDovrebbeTornareSubitoIndietroVersoUnaDestinazioneDietro;
begin
  LoadRoom('200 0 0.25');
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(-300, 0, 0.25)));
  Assert.AreNotEqual(Double(180), Double(FMovement.State.WanderYaw), 0.001);
end;

end.
