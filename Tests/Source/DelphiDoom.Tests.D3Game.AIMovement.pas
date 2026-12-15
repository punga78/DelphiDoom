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
  end;

implementation

uses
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

end.
