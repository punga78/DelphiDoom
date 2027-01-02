{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the movement state of the AIs of Doom 3           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIMovement;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.AI.Movement, DelphiDoom.Aas.D3.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIMovement = class
  strict private
    FFlags: TDictionary<AnsiString, Boolean>;
    FPhysics: ID3Physics;
    FMovement: TD3AIMovement;
    FTime: Integer;
    function Flag(const AName: AnsiString): Boolean;
    function UseNavigator: IAasNavigator;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFinireIlMovimentoConLoStatoDato;
    [Test]
    procedure DovrebbeNonTrovareUnBersaglioNullo;
    [Test]
    procedure DovrebbeConsiderareRaggiuntoUnPuntoNelRiquadroDeiPiedi;
    [Test]
    procedure NonDovrebbeAndareDaNessunaParteSenzaUnComando;
    [Test]
    procedure NonDovrebbeTrovareAreeSenzaNavigazione;
    [Test]
    procedure NonDovrebbeAndareAUnaPosizioneSenzaNavigazione;
    [Test]
    procedure DovrebbeAndareAUnaPosizioneERipeterloDopoLoStop;
    [Test]
    procedure DovrebbeCercareUnPercorsoDiVoloPerUnVolante;
    [Test]
    procedure DovrebbeUsareIlRiquadroStrettoPerChiScivola;
    /// <summary>The way still to go is that of the time left; at the end the rest of it, and the move is done</summary>
    [Test]
    procedure LoScivolamentoDovrebbeSeguireIlTempo;
    /// <summary>Only a flying AI aims at another height, and SlideDelta is flat for all</summary>
    [Test]
    procedure LoScivolamentoDovrebbeAlzareSoloLaDirezioneDiChiVola;
    /// <summary>A time of zero: nothing to divide by, there at the first frame</summary>
    [Test]
    procedure LoScivolamentoSenzaTempoDovrebbeArrivareSubito;
    /// <summary>
    ///   Event_RestoreMove gives the milliseconds of the duration as seconds, a defect of the original that is kept
    /// </summary>
    [Test]
    procedure RestoreMoveDovrebbeRidareLoScivolamentoLentissimo;
    /// <summary>A slide saved half way goes on from there after the restore (idMoveState::duration)</summary>
    [Test]
    procedure IlSalvataggioDovrebbeTenereLaDurata;
    /// <summary>fly_speed and fly_offset with the move: the straight move has the speed of the flight</summary>
    [Test]
    procedure IlSalvataggioDovrebbeTenereVelocitaEQuotaDelVolo;
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.FakeSaveClasses,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PhysicsStatic, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.MapFile.Aas.Types, DelphiDoom.Tests.D3Game.FakeNavigator;

procedure TTestD3GameAIMovement.Setup;
var
  LBody: TD3MoveBody;
  LFlags: TDictionary<AnsiString, Boolean>;
  LPhysics: ID3Physics;
begin
  FFlags := TDictionary<AnsiString, Boolean>.Create;
  FPhysics := TD3PhysicsStatic.Create(TIdVec3.Create(100, 200, 0), TIdVec3.Create(-16, -16, 0),
    TIdVec3.Create(16, 16, 72));
  LFlags := FFlags;
  LPhysics := FPhysics;
  LBody := Default(TD3MoveBody);
  LBody.GetPhysics :=
    function: ID3Physics
    begin
      Result := LPhysics;
    end;
  LBody.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LFlags.AddOrSetValue(AName, AValue);
    end;
  FTime := 1000;
  LBody.GetTime :=
    function: Integer
    begin
      Result := Self.FTime;
    end;
  FMovement := TD3AIMovement.Create(nil, LBody);
end;

procedure TTestD3GameAIMovement.TearDown;
begin
  FMovement.Free;
  FPhysics := nil;
  FFlags.Free;
end;

function TTestD3GameAIMovement.Flag(const AName: AnsiString): Boolean;
begin
  Result := FFlags[AName];
end;

procedure TTestD3GameAIMovement.DovrebbeFinireIlMovimentoConLoStatoDato;
begin
  FMovement.StopMove(TD3MoveStatus.BlockedByWall);
  Assert.AreEqual(Ord(TD3MoveStatus.BlockedByWall), Ord(FMovement.State.Status));
  Assert.AreEqual(Ord(TD3MoveCommand.None), Ord(FMovement.State.Command));
  Assert.IsTrue(Flag('AI_MOVE_DONE'));
  Assert.IsFalse(Flag('AI_FORWARD'));
  Assert.IsFalse(Flag('AI_DEST_UNREACHABLE'));
  Assert.AreEqual(Double(100), Double(FMovement.State.Destination.X), 0.001);
end;

procedure TTestD3GameAIMovement.DovrebbeNonTrovareUnBersaglioNullo;
begin
  Assert.IsFalse(FMovement.MoveToEntity(nil));
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationNotFound), Ord(FMovement.State.Status));
end;

procedure TTestD3GameAIMovement.DovrebbeConsiderareRaggiuntoUnPuntoNelRiquadroDeiPiedi;
begin
  Assert.IsTrue(FMovement.ReachedPos(TIdVec3.Create(116, 184, 64), TD3MoveCommand.ToPosition));
  Assert.IsFalse(FMovement.ReachedPos(TIdVec3.Create(117, 200, 0), TD3MoveCommand.ToPosition));
  Assert.IsFalse(FMovement.ReachedPos(TIdVec3.Create(100, 200, -9), TD3MoveCommand.ToPosition));
end;

procedure TTestD3GameAIMovement.NonDovrebbeAndareDaNessunaParteSenzaUnComando;
var
  LSeek: TIdVec3;
begin
  FMovement.StopMove(TD3MoveStatus.Done);
  Assert.IsFalse(FMovement.GetMovePos(LSeek));
  Assert.AreEqual(Double(200), Double(LSeek.Y), 0.001);
  Assert.AreEqual(Ord(TD3MoveStatus.Done), Ord(FMovement.State.Status));
end;

procedure TTestD3GameAIMovement.NonDovrebbeTrovareAreeSenzaNavigazione;
begin
  Assert.AreEqual(0, FMovement.PointReachableAreaNum(TIdVec3.Create(100, 200, 0)));
end;

function TTestD3GameAIMovement.UseNavigator: IAasNavigator;
begin
  Result := TD3FakeNavigator.Create;
  FMovement.Aas := Result;
  FMovement.StopMove(TD3MoveStatus.Done);
end;

procedure TTestD3GameAIMovement.NonDovrebbeAndareAUnaPosizioneSenzaNavigazione;
begin
  Assert.IsFalse(FMovement.MoveToPosition(TIdVec3.Create(500, 200, 0)));
  Assert.AreEqual(Ord(TD3MoveStatus.DestinationUnreachable), Ord(FMovement.State.Status));
  Assert.IsTrue(Flag('AI_DEST_UNREACHABLE'));
  Assert.IsTrue(FMovement.MoveDone);
end;

procedure TTestD3GameAIMovement.DovrebbeAndareAUnaPosizioneERipeterloDopoLoStop;
begin
  UseNavigator;
  Assert.IsTrue(FMovement.MoveToPosition(TIdVec3.Create(500, 200, 0)));
  Assert.IsFalse(FMovement.MoveDone);
  Assert.IsTrue(Flag('AI_FORWARD'));
  Assert.AreEqual(Double(500), Double(FMovement.State.Destination.X), 0.001);

  FMovement.SaveMove;
  FMovement.StopMove(TD3MoveStatus.Done);
  Assert.IsTrue(FMovement.MoveDone);
  FMovement.RestoreMove;
  Assert.AreEqual(Ord(TD3MoveCommand.ToPosition), Ord(FMovement.State.Command));
  Assert.AreEqual(Double(500), Double(FMovement.State.Destination.X), 0.001);
end;

procedure TTestD3GameAIMovement.DovrebbeCercareUnPercorsoDiVoloPerUnVolante;
var
  LNavigator: IAasNavigator;
begin
  LNavigator := UseNavigator;
  Assert.AreEqual(Ord(TD3MoveType.Anim), Ord(FMovement.State.MoveType), 'il tipo di partenza');
  FMovement.MoveToPosition(TIdVec3.Create(500, 200, 0));
  Assert.IsFalse((LNavigator as TD3FakeNavigator).Flew);
  Assert.AreEqual(TFL_WALK or TFL_AIR, (LNavigator as TD3FakeNavigator).TravelFlags);

  FMovement.StopMove(TD3MoveStatus.Done);
  FMovement.SetMoveType(TD3MoveType.Fly);
  FMovement.MoveToPosition(TIdVec3.Create(500, 200, 0));
  Assert.IsTrue((LNavigator as TD3FakeNavigator).Flew);
  Assert.AreEqual(TFL_WALK or TFL_AIR or TFL_FLY, (LNavigator as TD3FakeNavigator).TravelFlags);
end;

procedure TTestD3GameAIMovement.DovrebbeUsareIlRiquadroStrettoPerChiScivola;
begin
  FMovement.SetMoveType(TD3MoveType.Slide);
  Assert.IsTrue(FMovement.ReachedPos(TIdVec3.Create(104, 196, 0), TD3MoveCommand.ToEntity));
  Assert.IsFalse(FMovement.ReachedPos(TIdVec3.Create(105, 200, 0), TD3MoveCommand.ToPosition));
end;

procedure TTestD3GameAIMovement.LoScivolamentoDovrebbeSeguireIlTempo;
var
  LDelta: TIdVec3;
begin
  // 0.512 seconds are 32 frames of 16 ms: 100 units, 195.3125 a second
  FMovement.SlideToPosition(TIdVec3.Create(200, 200, 50), 0.512);
  Assert.AreEqual(Ord(TD3MoveCommand.SlideToPosition), Ord(FMovement.State.Command));
  Assert.AreEqual(512, FMovement.State.Duration);
  Assert.AreEqual(Double(195.3125), Double(FMovement.State.MoveDir.X), 0.001);
  Assert.IsFalse(FMovement.MoveDone);
  Assert.IsFalse(Flag('AI_FORWARD'));

  FTime := 1000 + 128;
  LDelta := FMovement.SlideDelta(TIdVec3.Create(100, 200, 0));
  Assert.AreEqual(Double(25), Double(LDelta.X), 0.001, 'a quarter of the time, a quarter of the way');
  Assert.AreEqual(Double(0), Double(LDelta.Z), 0.0);
  Assert.IsFalse(FMovement.MoveDone);

  FTime := 1000 + 512;
  LDelta := FMovement.SlideDelta(TIdVec3.Create(190, 203, 0));
  Assert.AreEqual(Double(10), Double(LDelta.X), 0.001, 'the rest of the way');
  Assert.AreEqual(Double(-3), Double(LDelta.Y), 0.001);
  Assert.IsTrue(FMovement.MoveDone);
end;

procedure TTestD3GameAIMovement.LoScivolamentoDovrebbeAlzareSoloLaDirezioneDiChiVola;
begin
  FMovement.SlideToPosition(TIdVec3.Create(200, 200, 50), 0.512);
  Assert.AreEqual(Double(0), Double(FMovement.State.MoveDir.Z), 0.0);
  FMovement.SetMoveType(TD3MoveType.Fly);
  FMovement.SlideToPosition(TIdVec3.Create(200, 200, 50), 0.512);
  Assert.AreEqual(Double(97.65625), Double(FMovement.State.MoveDir.Z), 0.001);
  FTime := 1000 + 256;
  Assert.AreEqual(Double(0), Double(FMovement.SlideDelta(TIdVec3.Create(100, 200, 0)).Z), 0.0);
end;

procedure TTestD3GameAIMovement.LoScivolamentoSenzaTempoDovrebbeArrivareSubito;
begin
  FMovement.SlideToPosition(TIdVec3.Create(130, 200, 0), 0);
  Assert.AreEqual(0, FMovement.State.Duration);
  Assert.AreEqual(Double(30), Double(FMovement.SlideDelta(TIdVec3.Create(100, 200, 0)).X), 0.001);
  Assert.IsTrue(FMovement.MoveDone);
end;

procedure TTestD3GameAIMovement.RestoreMoveDovrebbeRidareLoScivolamentoLentissimo;
begin
  FMovement.SlideToPosition(TIdVec3.Create(200, 200, 0), 0.512);
  FMovement.SaveMove;
  FMovement.StopMove(TD3MoveStatus.Done);
  FMovement.RestoreMove;
  Assert.AreEqual(Ord(TD3MoveCommand.SlideToPosition), Ord(FMovement.State.Command));
  Assert.AreEqual(512000, FMovement.State.Duration);
end;

procedure TTestD3GameAIMovement.IlSalvataggioDovrebbeTenereLaDurata;
var
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
begin
  FMovement.SlideToPosition(TIdVec3.Create(200, 200, 0), 0.512);
  LStream := TMemoryStream.Create;
  try
    LSave := TD3FakeSaveClasses.CreateSave(LStream);
    FMovement.SaveTo(LSave);
    LSave := nil;
    FMovement.StopMove(TD3MoveStatus.Done);
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    FMovement.RestoreFrom(LRestore);
    Assert.AreEqual(LStream.Size, LStream.Position, 'all of it read');
    LRestore := nil;
  finally
    LStream.Free;
  end;
  Assert.AreEqual(512, FMovement.State.Duration);
  FTime := 1000 + 256;
  Assert.AreEqual(Double(50), Double(FMovement.SlideDelta(TIdVec3.Create(100, 200, 0)).X), 0.001);
end;

procedure TTestD3GameAIMovement.IlSalvataggioDovrebbeTenereVelocitaEQuotaDelVolo;
var
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
begin
  Assert.AreEqual(Double(100), Double(FMovement.FlySpeed), 0.0, 'the default of the key');
  FMovement.FlySpeed := 440;
  FMovement.FlyOffset := -20;
  FMovement.DirectMoveToPosition(TIdVec3.Create(200, 200, 50));
  LStream := TMemoryStream.Create;
  try
    LSave := TD3FakeSaveClasses.CreateSave(LStream);
    FMovement.SaveTo(LSave);
    LSave := nil;
    FMovement.StopMove(TD3MoveStatus.Done);
    FMovement.FlySpeed := 1;
    FMovement.FlyOffset := 0;
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    FMovement.RestoreFrom(LRestore);
    Assert.AreEqual(LStream.Size, LStream.Position, 'all of it read');
    LRestore := nil;
  finally
    LStream.Free;
  end;
  Assert.AreEqual(Double(440), Double(FMovement.FlySpeed), 0.0);
  Assert.AreEqual(-20, FMovement.FlyOffset);
  Assert.AreEqual(Ord(TD3MoveCommand.ToPositionDirect), Ord(FMovement.State.Command));
  Assert.AreEqual(Double(440), Double(FMovement.State.Speed), 0.0);
end;

end.
