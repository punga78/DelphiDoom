{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the physics of the monsters of Doom 3             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysicsMonster;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Physics.Monster, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A box of a monster in the room of the map rig, above its floor</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhysicsMonster = class
  strict private
    FRig: TD3MapRig;
    FBody: TD3PhysicsMonster;
    FBodyReference: ID3Physics;
    procedure Frames(const ACount: Integer);
  public
    /// <summary>Loads the room and puts the box above the floor</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the box, then the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>With no delta the body falls and ends on the floor</summary>
    [Test]
    procedure DovrebbeCadereSulPavimento;
    /// <summary>On the floor the body moves as the delta says</summary>
    [Test]
    procedure DovrebbeSpostarsiDelDeltaSulPavimento;
    /// <summary>With nothing to move the body rests; a delta wakes it</summary>
    [Test]
    procedure DovrebbeFermarsiERisvegliarsiConUnDelta;
    /// <summary>GetImpactInfo and ApplyImpulse use the mass</summary>
    [Test]
    procedure DovrebbeUsareLaMassaNegliUrti;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Physics.Impact.Intf,
  DelphiDoom.D3Game.Entity;

const
  SMapName = 'mn';
  SNoScript = 'void main() {}'#10;
  MSEC = 16;
  FRAMES_TO_FALL = 120;

procedure TTestD3GamePhysicsMonster.Setup;
var
  LHost: TD3PhysicsHost;
  LRig: TD3MapRig;
  LTraceModel: TTraceModel;
  LSelf: TD3Entity;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "walker"'#10'"origin" "0 200 40"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  LSelf := FRig.Game.FindEntity('walker');
  Assert.IsNotNull(LSelf, 'walker');

  LRig := FRig;
  LHost := Default(TD3PhysicsHost);
  LHost.GetTime :=
    function: Integer
    begin
      Result := LRig.Game.GetTime;
    end;
  FBody := TD3PhysicsMonster.Create(LHost, FRig.Game, FRig.Game.GetClip, LSelf);
  FBodyReference := FBody;
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TGeoVec3.Make(-16, -16, 0), TGeoVec3.Make(16, 16, 72)));
  try
    FBody.SetClipModel(TD3ClipModel.Create(FRig.Collision, LTraceModel));
  finally
    LTraceModel.Free;
  end;
  FBody.SetClipMask(-1);
  FBody.SetOrigin(TIdVec3.Create(0, 200, 40));
  FBody.SetGravity(TIdVec3.Create(0, 0, -1066));
end;

procedure TTestD3GamePhysicsMonster.TearDown;
begin
  FBodyReference := nil;
  FBody := nil;
  FreeAndNil(FRig);
end;

procedure TTestD3GamePhysicsMonster.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FBody.Evaluate(MSEC, LIndex * MSEC);
end;

procedure TTestD3GamePhysicsMonster.DovrebbeCadereSulPavimento;
begin
  Frames(FRAMES_TO_FALL);
  Assert.IsTrue(FBody.OnGround);
  // the floor at 0 plus the clip epsilon
  Assert.AreEqual(0.25, Double(FBody.GetOrigin.Z), 0.3);
end;

procedure TTestD3GamePhysicsMonster.DovrebbeSpostarsiDelDeltaSulPavimento;
var
  LStart: TIdVec3;
begin
  Frames(FRAMES_TO_FALL);
  LStart := FBody.GetOrigin;
  FBody.SetDelta(TIdVec3.Create(4, 0, 0));
  FBody.Evaluate(MSEC, MSEC);
  Assert.AreEqual(Double(LStart.X) + 4, Double(FBody.GetOrigin.X), 0.1);
  Assert.AreEqual(Double(LStart.Y), Double(FBody.GetOrigin.Y), 0.1);
end;

procedure TTestD3GamePhysicsMonster.DovrebbeFermarsiERisvegliarsiConUnDelta;
begin
  Frames(FRAMES_TO_FALL);
  Assert.IsTrue(FBody.IsAtRest);
  FBody.SetDelta(TIdVec3.Create(1, 0, 0));
  Assert.IsFalse(FBody.IsAtRest);
end;

procedure TTestD3GamePhysicsMonster.DovrebbeUsareLaMassaNegliUrti;
var
  LInfo: TD3ImpactInfo;
  LPoint: TIdVec3;
begin
  LPoint := TIdVec3.Create(0, 200, 40);
  FBody.SetMass(50);
  FBody.ApplyImpulse(0, LPoint, TIdVec3.Create(100, 0, 0));
  LInfo := FBody.GetImpactInfo(0, LPoint);
  Assert.AreEqual(0.02, Double(LInfo.InvMass), 0.0001);
  Assert.AreEqual(2.0, Double(LInfo.Velocity.X), 0.0001);
end;

end.
