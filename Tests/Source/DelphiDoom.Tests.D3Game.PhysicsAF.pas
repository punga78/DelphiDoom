{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the physics of an articulated figure              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysicsAF;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Physics.AF, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   Boxes in the room of the map rig (the floor is at 0): the bodies fall, the constraints hold them together, the
  ///   figure comes to rest. The expected values are worked out by hand (the original has no oracle here).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhysicsAF = class
  strict private
    FRig: TD3MapRig;
    FPhysics: TD3PhysicsAF;
    FReference: ID3Physics;
    function AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
    procedure Frames(const ACount: Integer);
  public
    /// <summary>Loads the room and creates the physics, with gravity</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the physics, then the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A free body falls on the floor and the figure comes to rest</summary>
    [Test]
    procedure DovrebbeCadereEFermarsiSulPavimento;
    /// <summary>Two bodies tied by a ball joint stay together while they fall</summary>
    [Test]
    procedure DovrebbeTenereUnitiICorpiDiUnGiunto;
    /// <summary>A body tied to the world by a ball joint swings at the same distance from the anchor</summary>
    [Test]
    procedure DovrebbeFarOscillareUnCorpoAppesoAlMondo;
    /// <summary>A hinge to the world does not let the body turn about another axis</summary>
    [Test]
    procedure DovrebbeTenereLAsseDiUnaCerniera;
    /// <summary>A universal joint to the world does not let the body twist about the shaft</summary>
    [Test]
    procedure DovrebbeImpedireLaTorsioneDiUnGiuntoUniversale;
    /// <summary>A figure put to rest stays still until an impulse wakes it</summary>
    [Test]
    procedure DovrebbeRisvegliarsiConUnImpulso;
    /// <summary>Translate moves the bodies and what is fixed to the world</summary>
    [Test]
    procedure DovrebbeSpostareIVincoliDelMondo;
    /// <summary>Body ids: forcing one swaps the places; the names are found ignoring case</summary>
    [Test]
    procedure DovrebbeCambiareLIdDiUnCorpo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.BallAndSocket,
  DelphiDoom.D3Game.AF.Constraint.Hinge, DelphiDoom.D3Game.AF.Constraint.Universal;

const
  SMapName = 'mn';
  SNoScript = 'void main() {}'#10;
  MSEC = 16;
  HALF = 8.0;

procedure TTestD3GamePhysicsAF.Setup;
var
  LHost: TD3PhysicsHost;
  LRig: TD3MapRig;
  LSelf: TD3Entity;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "figure"'#10'"origin" "0 200 40"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  LSelf := FRig.Game.FindEntity('figure');
  Assert.IsNotNull(LSelf, 'figure');

  LRig := FRig;
  LHost := Default(TD3PhysicsHost);
  LHost.GetTime :=
    function: Integer
    begin
      Result := LRig.Game.GetTime;
    end;
  FPhysics := TD3PhysicsAF.Create(LHost, FRig.Game, FRig.Game.GetClip, LSelf);
  FReference := FPhysics;
  FPhysics.SetGravity(TIdVec3.Create(0, 0, -1066));
  FPhysics.SetClipMask(CONTENTS_SOLID);
end;

procedure TTestD3GamePhysicsAF.TearDown;
begin
  FReference := nil;
  FPhysics := nil;
  FreeAndNil(FRig);
end;

function TTestD3GamePhysicsAF.AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
var
  LTraceModel: TTraceModel;
  LError: AnsiString;
begin
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TGeoVec3.Make(-HALF, -HALF, -HALF),
    TGeoVec3.Make(HALF, HALF, HALF)));
  try
    Result := TD3AFBody.Create(AName, TD3ClipModel.Create(FRig.Collision, LTraceModel), 0.5);
  finally
    LTraceModel.Free;
  end;
  Result.WorldOrigin := AOrigin;
  Assert.IsTrue(FPhysics.AddBody(Result, LError) >= 0, string(LError));
end;

procedure TTestD3GamePhysicsAF.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
end;

procedure TTestD3GamePhysicsAF.DovrebbeCadereEFermarsiSulPavimento;
var
  LBody: TD3AFBody;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 60));
  FPhysics.UpdateClipModels;
  Frames(300);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  // the floor at 0 plus the half height and the clip epsilon
  Assert.AreEqual(HALF, Double(LBody.WorldOrigin.Z), 1.5);
  // the first impact is fast: it can turn the box and slide it a little
  Assert.AreEqual(200.0, Double(LBody.WorldOrigin.Y), 15.0);
end;

procedure TTestD3GamePhysicsAF.DovrebbeTenereUnitiICorpiDiUnGiunto;
var
  LLower: TD3AFBody;
  LUpper: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
begin
  LLower := AddBox('lower', TIdVec3.Create(0, 200, 90));
  LUpper := AddBox('upper', TIdVec3.Create(0, 200, 106));
  LJoint := TD3AFConstraintBallAndSocket.Create('joint', LUpper, LLower);
  LJoint.SetAnchor(TIdVec3.Create(0, 200, 98));
  FPhysics.AddConstraint(LJoint);
  FPhysics.UpdateClipModels;
  Frames(300);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  // the anchor is within the diagonal of a box from the center of each body (they do not collide with each other)
  Assert.IsTrue((LUpper.WorldOrigin - LLower.WorldOrigin).Length < 2 * HALF * 1.8, 'together');
  Assert.IsTrue(LLower.WorldOrigin.Z < 20, 'fell');
  Assert.IsTrue(LUpper.WorldOrigin.Z < 25, 'fell too');
end;

procedure TTestD3GamePhysicsAF.DovrebbeFarOscillareUnCorpoAppesoAlMondo;
var
  LBody: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
  LAnchor: TIdVec3;
  LDistance: Single;
  LLowest: Single;
  LIndex: Integer;
begin
  LAnchor := TIdVec3.Create(0, 200, 110);
  LBody := AddBox('pendulum', TIdVec3.Create(40, 200, 110));
  LJoint := TD3AFConstraintBallAndSocket.Create('joint', LBody, nil);
  LJoint.SetAnchor(LAnchor);
  FPhysics.AddConstraint(LJoint);
  FPhysics.UpdateClipModels;
  LLowest := 1000;
  for LIndex := 1 to 120 do
  begin
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
    if LBody.WorldOrigin.Z < LLowest then
      LLowest := LBody.WorldOrigin.Z;
  end;
  LDistance := (LBody.WorldOrigin - LAnchor).Length;
  Assert.AreEqual(40.0, Double(LDistance), 4.0);
  // it swung down and it did not fall to the floor
  Assert.IsTrue(LLowest < 90, 'swung');
  Assert.IsTrue(LLowest > 40, 'held');
  Assert.IsFalse(FPhysics.IsAtRest, 'swinging');
end;

procedure TTestD3GamePhysicsAF.DovrebbeTenereLAsseDiUnaCerniera;
var
  LBody: TD3AFBody;
  LHinge: TD3AFConstraintHinge;
  LIndex: Integer;
begin
  LBody := AddBox('door', TIdVec3.Create(0, 240, 110));
  LHinge := TD3AFConstraintHinge.Create('hinge', LBody, nil);
  LHinge.SetAnchor(TIdVec3.Create(0, 200, 110));
  LHinge.SetAxis(TIdVec3.Create(1, 0, 0));
  FPhysics.AddConstraint(LHinge);
  FPhysics.UpdateClipModels;
  // pushed about the vertical axis and about the hinge axis
  LBody.AngularVelocity := TIdVec3.Create(2, 0, 6);
  for LIndex := 1 to 30 do
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
  Assert.AreEqual(0.0, Double(LBody.WorldOrigin.X), 1.0, 'the swing stays in a plane');
  Assert.AreEqual(0.0, Double(LBody.AngularVelocity.Z), 0.5, 'no turn about the vertical axis');
end;

procedure TTestD3GamePhysicsAF.DovrebbeImpedireLaTorsioneDiUnGiuntoUniversale;
var
  LBody: TD3AFBody;
  LJoint: TD3AFConstraintUniversal;
  LIndex: Integer;
begin
  LBody := AddBox('twist', TIdVec3.Create(0, 200, 90));
  LJoint := TD3AFConstraintUniversal.Create('universal', LBody, nil);
  LJoint.SetAnchor(TIdVec3.Create(0, 200, 110));
  LJoint.SetShafts(TIdVec3.Create(0, 0, -1), TIdVec3.Create(0, 0, 1));
  FPhysics.AddConstraint(LJoint);
  FPhysics.UpdateClipModels;
  LBody.AngularVelocity := TIdVec3.Create(0, 0, 5);
  for LIndex := 1 to 10 do
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
  Assert.AreEqual(0.0, Double(LBody.AngularVelocity.Z), 0.5);
end;

procedure TTestD3GamePhysicsAF.DovrebbeRisvegliarsiConUnImpulso;
var
  LBody: TD3AFBody;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 8.25));
  FPhysics.UpdateClipModels;
  FPhysics.PutToRest;
  Assert.IsTrue(FPhysics.IsAtRest);
  Assert.IsFalse(FPhysics.Evaluate(MSEC, MSEC), 'nothing moves');
  FPhysics.ApplyImpulse(0, LBody.WorldOrigin, TIdVec3.Create(0, 0, 100));
  Assert.IsFalse(FPhysics.IsAtRest);
  Assert.IsTrue(FPhysics.Evaluate(MSEC, 2 * MSEC));
end;

procedure TTestD3GamePhysicsAF.DovrebbeSpostareIVincoliDelMondo;
var
  LBody: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
  LIndex: Integer;
begin
  LBody := AddBox('pendulum', TIdVec3.Create(0, 200, 70));
  LJoint := TD3AFConstraintBallAndSocket.Create('joint', LBody, nil);
  LJoint.SetAnchor(TIdVec3.Create(0, 200, 110));
  FPhysics.AddConstraint(LJoint);
  FPhysics.Translate(TIdVec3.Create(100, 0, 0));
  Assert.AreEqual(100.0, Double(LBody.WorldOrigin.X), 0.001);
  for LIndex := 1 to 60 do
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
  // still hung from the moved anchor
  Assert.AreEqual(100.0, Double(LBody.WorldOrigin.X), 4.0);
  Assert.AreEqual(40.0, Double((LBody.WorldOrigin - TIdVec3.Create(100, 200, 110)).Length), 4.0);
end;

procedure TTestD3GamePhysicsAF.DovrebbeCambiareLIdDiUnCorpo;
var
  LFirst: TD3AFBody;
  LSecond: TD3AFBody;
begin
  LFirst := AddBox('Base', TIdVec3.Create(0, 200, 90));
  LSecond := AddBox('arm', TIdVec3.Create(0, 200, 106));
  Assert.AreSame(LSecond, FPhysics.FindBody('ARM'));
  FPhysics.ForceBodyId(LSecond, 0);
  Assert.AreEqual(0, FPhysics.GetBodyId(LSecond));
  Assert.AreEqual(1, FPhysics.GetBodyId(LFirst));
  Assert.AreEqual(0, LSecond.ClipModel.Id);
  Assert.AreEqual(2, FPhysics.GetNumBodies);
  Assert.IsNull(FPhysics.FindBody('none'));
end;

end.
