{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the obstacle avoidance of the AIs of Doom 3       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIAvoidance;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Aas.D3.Avoid.Types, DelphiDoom.Aas.D3.Avoid.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.AI.Movement, DelphiDoom.D3Game.AI.Avoidance,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A body of 32 x 32 x 72 standing at a point, with no obstacle of its own</summary>
  // stile-ok: S05 il finto sta con la sola fixture che lo usa
  TD3FakeAvoidBody = class(TInterfacedObject, IAvoidBody)
  strict private
    FOrigin: TGeoVec3;
  public
    /// <summary>A body at a point</summary>
    constructor Create(const AOrigin: TGeoVec3);
    /// <summary>idPhysics::GetBounds of the fake</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idPhysics::GetAbsBounds of the fake</summary>
    function GetAbsBounds: TGeoBounds;
    /// <summary>idPhysics::GetGravityNormal of the fake</summary>
    function GetGravityNormal: TGeoVec3;
    /// <summary>idPhysics::GetOrigin of the fake</summary>
    function GetOrigin: TGeoVec3;
    /// <summary>idPhysics::GetLinearVelocity of the fake</summary>
    function GetLinearVelocity: TGeoVec3;
    /// <summary>idPhysics::ObstaclesTouchingBounds of the fake</summary>
    function ObstaclesTouchingBounds(const ABounds: TGeoBounds): TArray<TAvoidClipModel>;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 il finto sta con la sola fixture che lo usa
  TTestD3GameAIAvoidance = class
  strict private
    FRig: TD3MapRig;
    FFlags: TDictionary<AnsiString, Boolean>;
    FPhysics: ID3Physics;
    FMovement: TD3AIMovement;
    FAvoidance: TD3AIAvoidance;
    FBox: TD3Entity;
    function Path(const ASeekX: Single): TAvoidPath;
    function Body(const AX: Single): IAvoidBody;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAndareAlPuntoTrovatoSenzaOstacoli;
    [Test]
    procedure DovrebbeDirsiBloccataDaUnMuroSenzaPercorsoNeOstacolo;
    [Test]
    procedure DovrebbeDirsiBloccataDallOggettoCheTocca;
    [Test]
    procedure NonDovrebbeBloccarsiPerUnOstacoloLontano;
    [Test]
    procedure DovrebbeBloccarsiSoloOltreIlPuntoSpostatoFuoriDallOstacolo;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PhysicsStatic, DelphiDoom.D3Game.AI.Move.Types,
  DelphiDoom.D3Game.AI.AvoidBody;

const
  SMapName = 'av';
  SNoScript = 'void main() {}'#10;
  SBox = '{'#10'"classname" "func_static"'#10'"name" "box"'#10'"origin" "0 200 0"'#10'"size" "32 32 32"'#10'}'#10;
  SGoal = 100;

constructor TD3FakeAvoidBody.Create(const AOrigin: TGeoVec3);
begin
  inherited Create;
  FOrigin := AOrigin;
end;

function TD3FakeAvoidBody.GetBounds: TGeoBounds;
begin
  Result := TGeoBounds.Make(TGeoVec3.Make(-16, -16, 0), TGeoVec3.Make(16, 16, 72));
end;

function TD3FakeAvoidBody.GetAbsBounds: TGeoBounds;
begin
  Result.Mins := FOrigin + TGeoVec3.Make(-16, -16, 0);
  Result.Maxs := FOrigin + TGeoVec3.Make(16, 16, 72);
end;

function TD3FakeAvoidBody.GetGravityNormal: TGeoVec3;
begin
  Result := TGeoVec3.Make(0, 0, -1);
end;

function TD3FakeAvoidBody.GetOrigin: TGeoVec3;
begin
  Result := FOrigin;
end;

function TD3FakeAvoidBody.GetLinearVelocity: TGeoVec3;
begin
  Result := TGeoVec3.Make(0, 0, 0);
end;

function TD3FakeAvoidBody.ObstaclesTouchingBounds(const ABounds: TGeoBounds): TArray<TAvoidClipModel>;
begin
  Result := nil;
end;

procedure TTestD3GameAIAvoidance.Setup;
var
  LMoveBody: TD3MoveBody;
  LFlags: TDictionary<AnsiString, Boolean>;
  LPhysics: ID3Physics;
  LSetFlag: TProc<AnsiString, Boolean>;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SBox);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FBox := FRig.Game.FindEntity('box');
  Assert.IsNotNull(FBox, 'box');

  FFlags := TDictionary<AnsiString, Boolean>.Create;
  FPhysics := TD3PhysicsStatic.Create(TIdVec3.Create(0, 0, 0), TIdVec3.Create(-16, -16, 0),
    TIdVec3.Create(16, 16, 72));
  LFlags := FFlags;
  LPhysics := FPhysics;
  LSetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LFlags.AddOrSetValue(AName, AValue);
    end;
  LMoveBody := Default(TD3MoveBody);
  LMoveBody.GetPhysics :=
    function: ID3Physics
    begin
      Result := LPhysics;
    end;
  LMoveBody.SetFlag := LSetFlag;
  FMovement := TD3AIMovement.Create(FRig.Game, LMoveBody);
  FAvoidance := TD3AIAvoidance.Create(FRig.Game, FMovement, LSetFlag, nil);
end;

procedure TTestD3GameAIAvoidance.TearDown;
begin
  FreeAndNil(FAvoidance);
  FreeAndNil(FMovement);
  FPhysics := nil;
  FreeAndNil(FFlags);
  FreeAndNil(FRig);
end;

function TTestD3GameAIAvoidance.Path(const ASeekX: Single): TAvoidPath;
begin
  Result := Default(TAvoidPath);
  Result.SeekPos := TGeoVec3.Make(ASeekX, 0, 0);
end;

function TTestD3GameAIAvoidance.Body(const AX: Single): IAvoidBody;
begin
  // the box of the map is at 0 200 0
  Result := TD3FakeAvoidBody.Create(TGeoVec3.Make(AX, 200, 0));
end;

procedure TTestD3GameAIAvoidance.DovrebbeAndareAlPuntoTrovatoSenzaOstacoli;
var
  LResult: TIdVec3;
begin
  LResult := FAvoidance.Check(Body(0), TIdVec3.Create(SGoal, 200, 0));
  Assert.AreEqual(Double(SGoal), Double(LResult.X), 0.001);
  Assert.IsFalse(FFlags['AI_OBSTACLE_IN_PATH']);
  Assert.IsNull(FMovement.State.Obstacle.GetEntity(FRig.Game));
end;

procedure TTestD3GameAIAvoidance.DovrebbeDirsiBloccataDaUnMuroSenzaPercorsoNeOstacolo;
begin
  FAvoidance.Apply(Body(0), False, Path(5), TIdVec3.Create(SGoal, 200, 0));
  Assert.AreEqual(Ord(TD3MoveStatus.BlockedByWall), Ord(FMovement.State.Status));
end;

procedure TTestD3GameAIAvoidance.DovrebbeDirsiBloccataDallOggettoCheTocca;
var
  LPath: TAvoidPath;
  LResult: TIdVec3;
begin
  LPath := Path(5);
  LPath.FirstObstacle := TD3AvoidBody.ObstacleId(FBox.EntityNumber);
  // the bounds of the two boxes are 33 - 16 - 17 = 0 apart, within the 2 units of the original
  LResult := FAvoidance.Apply(Body(33), False, LPath, TIdVec3.Create(SGoal, 200, 0));
  Assert.AreEqual(Ord(TD3MoveStatus.BlockedByObject), Ord(FMovement.State.Status));
  Assert.IsTrue(FMovement.State.Obstacle.GetEntity(FRig.Game) = FBox);
  Assert.IsTrue(FFlags['AI_OBSTACLE_IN_PATH']);
  Assert.AreEqual(Double(0), Double(LResult.X), 0.001, 'turns to the obstacle');
end;

procedure TTestD3GameAIAvoidance.NonDovrebbeBloccarsiPerUnOstacoloLontano;
var
  LPath: TAvoidPath;
  LResult: TIdVec3;
begin
  LPath := Path(5);
  LPath.StartPosObstacle := TD3AvoidBody.ObstacleId(FBox.EntityNumber);
  LResult := FAvoidance.Apply(Body(100), False, LPath, TIdVec3.Create(SGoal, 200, 0));
  Assert.IsNull(FMovement.State.Obstacle.GetEntity(FRig.Game));
  Assert.IsTrue(FFlags['AI_OBSTACLE_IN_PATH']);
  Assert.AreEqual(Double(5), Double(LResult.X), 0.001);
end;

procedure TTestD3GameAIAvoidance.DovrebbeBloccarsiSoloOltreIlPuntoSpostatoFuoriDallOstacolo;
var
  LPath: TAvoidPath;
begin
  // a body at x = 0 heading to x = 100: the point found is 5 units ahead
  LPath := Path(5);
  LPath.SeekPos.Y := 200;
  LPath.SeekPosObstacle := TD3AvoidBody.ObstacleId(FBox.EntityNumber);
  FAvoidance.Apply(Body(0), True, LPath, TIdVec3.Create(SGoal, 200, 0));
  Assert.IsNull(FMovement.State.Obstacle.GetEntity(FRig.Game), 'the point is still ahead');
  LPath.SeekPos.X := 0.5;
  FAvoidance.Apply(Body(0), True, LPath, TIdVec3.Create(SGoal, 200, 0));
  Assert.IsTrue(FMovement.State.Obstacle.GetEntity(FRig.Game) = FBox);
  Assert.AreEqual(Ord(TD3MoveStatus.BlockedByObject), Ord(FMovement.State.Status));
end;

end.
