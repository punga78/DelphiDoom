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
    function AddBox(const AName: AnsiString; const AOrigin: TIdVec3; const ADensity: Single = 0.5): TD3AFBody;
    procedure Frames(const ACount: Integer);
    procedure StartFigure;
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
    /// <summary>A box on the floor ends with velocities exactly zero, held by the contacts, and stays at rest</summary>
    [Test]
    procedure DovrebbeFermarsiConVelocitaNulle;
    /// <summary>A box dropped on an edge tips over and comes to rest on a face</summary>
    [Test]
    procedure DovrebbeCadereSulloSpigoloERiposare;
    /// <summary>The contact friction stops a box that slides on the floor</summary>
    [Test]
    procedure DovrebbeFermareLoScivolamentoConLAttrito;
    /// <summary>A cone limit keeps the axis of the body within its angle</summary>
    [Test]
    procedure DovrebbeTenereLAsseNelConoDelLimite;
    /// <summary>A pyramid limit keeps the axis of the body within its angles</summary>
    [Test]
    procedure DovrebbeTenereLAsseNellaPiramideDelLimite;
    /// <summary>The limit of a hinge stops the swing</summary>
    [Test]
    procedure DovrebbeFermareLaCernieraAlLimite;
    /// <summary>Three bodies in a loop: two primary constraints in one tree, the third is auxiliary</summary>
    [Test]
    procedure DovrebbeMettereUnAnelloTraIVincoliAusiliari;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.BallAndSocket,
  DelphiDoom.D3Game.AF.Constraint.Hinge, DelphiDoom.D3Game.AF.Constraint.Universal;

const
  SMapName = 'mn';
  SNoScript = 'void main() {}'#10;
  MSEC = 16;
  HALF = 8.0;
  // a light body: the softness of a limit row (LIMIT_LCP_EPSILON * invTimeStep = 1e-4 * 62.5 = 0.00625 on the
  // diagonal) is larger than J M^-1 J' of a 16 unit box at density 0.5 (mass 2048: about 0.004), so the limit gives a
  // third of the impulse; at density 0.005 the diagonal is about 0.4 and the limit is stiff, as in the original
  LIGHT = 0.005;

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

function TTestD3GamePhysicsAF.AddBox(const AName: AnsiString; const AOrigin: TIdVec3;
  const ADensity: Single): TD3AFBody;
var
  LTraceModel: TTraceModel;
  LError: AnsiString;
begin
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TGeoVec3.Make(-HALF, -HALF, -HALF),
    TGeoVec3.Make(HALF, HALF, HALF)));
  try
    Result := TD3AFBody.Create(AName, TD3ClipModel.Create(FRig.Collision, LTraceModel), ADensity);
  finally
    LTraceModel.Free;
  end;
  Result.WorldOrigin := AOrigin;
  Assert.IsTrue(FPhysics.AddBody(Result, LError) >= 0, string(LError));
end;

procedure TTestD3GamePhysicsAF.StartFigure;
begin
  // as idAFEntity_Generic::Spawn: put to rest, then Activate adds the gravity of the first step
  FPhysics.UpdateClipModels;
  FPhysics.PutToRest;
  FPhysics.Activate;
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
  StartFigure;
  Frames(300);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  // the floor at 0 plus the half height: the contacts are searched 2 units ahead (idPhysics_AF::EvaluateContacts),
  // so the box stops anywhere from the floor to 2 units above it, as in the original
  Assert.AreEqual(HALF + 1.0, Double(LBody.WorldOrigin.Z), 1.5);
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
  StartFigure;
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
  StartFigure;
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
  StartFigure;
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
  StartFigure;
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
  StartFigure;
  FPhysics.PutToRest;
  Assert.IsTrue(FPhysics.IsAtRest);
  Assert.IsFalse(FPhysics.Evaluate(MSEC, MSEC), 'nothing moves');
  // below IMPULSE_THRESHOLD (500) an impulse does not wake the figure
  FPhysics.ApplyImpulse(0, LBody.WorldOrigin, TIdVec3.Create(0, 0, 100));
  Assert.IsTrue(FPhysics.IsAtRest, 'small impulse');
  FPhysics.ApplyImpulse(0, LBody.WorldOrigin, TIdVec3.Create(0, 0, 1000));
  Assert.IsFalse(FPhysics.IsAtRest);
  Assert.IsTrue(FPhysics.Evaluate(MSEC, 2 * MSEC));
end;

procedure TTestD3GamePhysicsAF.DovrebbeFermarsiConVelocitaNulle;
var
  LBody: TD3AFBody;
  LIndex: Integer;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 30));
  StartFigure;
  Frames(300);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  Assert.AreEqual(0.0, Double(LBody.LinearVelocity.Length), 0.0, 'linear');
  Assert.AreEqual(0.0, Double(LBody.AngularVelocity.Length), 0.0, 'angular');
  // a figure at rest does not move again by itself
  for LIndex := 301 to 360 do
    Assert.IsFalse(FPhysics.Evaluate(MSEC, LIndex * MSEC), 'still at rest');
  Assert.IsTrue(FPhysics.GetNumContacts >= 3, 'contacts with the floor');
end;

procedure TTestD3GamePhysicsAF.DovrebbeCadereSulloSpigoloERiposare;
var
  LBody: TD3AFBody;
  LAxis: TIdMat3;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 40));
  // turned 30 degrees about x and 20 about y: it lands on an edge
  LAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(20, 0, 30));
  LBody.WorldAxis := LAxis;
  StartFigure;
  Frames(600);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  // it lies on a face: the center is half a box above the floor (up to the 2 units of the contacts)
  Assert.AreEqual(HALF + 1.0, Double(LBody.WorldOrigin.Z), 1.5);
end;

procedure TTestD3GamePhysicsAF.DovrebbeFermareLoScivolamentoConLAttrito;
var
  LBody: TD3AFBody;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, HALF + 0.5));
  StartFigure;
  // a slide along x: the contact friction (0.8) stops it
  FPhysics.SetLinearVelocity(TIdVec3.Create(100, 0, 0));
  Frames(300);
  Assert.IsTrue(FPhysics.IsAtRest, 'rest');
  Assert.IsTrue(LBody.WorldOrigin.X > 1.0, 'it slid');
  Assert.IsTrue(LBody.WorldOrigin.X < 40.0, 'friction stopped it');
  Assert.AreEqual(HALF + 1.0, Double(LBody.WorldOrigin.Z), 1.5);
end;

procedure TTestD3GamePhysicsAF.DovrebbeTenereLAsseNelConoDelLimite;
var
  LBody: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
  LAnchor: TIdVec3;
  LDown: TIdVec3;
  LIndex: Integer;
  LCos: Single;
  LMinCos: Single;
begin
  LAnchor := TIdVec3.Create(0, 200, 110);
  LBody := AddBox('pendulum', TIdVec3.Create(0, 200, 80), LIGHT);
  LJoint := TD3AFConstraintBallAndSocket.Create('joint', LBody, nil);
  FPhysics.AddConstraint(LJoint);
  LJoint.SetAnchor(LAnchor);
  // the axis of the body (down) stays within 30 degrees of the vertical (a cone of 60)
  LJoint.SetConeLimit(TIdVec3.Create(0, 0, -1), 60, TIdVec3.Create(0, 0, -1));
  StartFigure;
  // a strong push sideways
  FPhysics.SetLinearVelocity(TIdVec3.Create(400, 0, 0));
  LMinCos := 1.0;
  for LIndex := 1 to 120 do
  begin
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
    LDown := TIdVec3.Create(0, 0, -1) * LBody.WorldAxis;
    LCos := LDown.Z * -1.0;
    if LCos < LMinCos then
      LMinCos := LCos;
  end;
  // cos 30 = 0.866; the limit lets a little through (error reduction)
  Assert.IsTrue(LMinCos > 0.80, Format('cone %.3f', [LMinCos]));
  Assert.AreEqual(30.0, Double((LBody.WorldOrigin - LAnchor).Length), 3.0, 'held');
end;

procedure TTestD3GamePhysicsAF.DovrebbeTenereLAsseNellaPiramideDelLimite;
var
  LBody: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
  LDown: TIdVec3;
  LIndex: Integer;
  LMinCos: Single;
begin
  LBody := AddBox('pendulum', TIdVec3.Create(0, 200, 80), LIGHT);
  LJoint := TD3AFConstraintBallAndSocket.Create('joint', LBody, nil);
  FPhysics.AddConstraint(LJoint);
  LJoint.SetAnchor(TIdVec3.Create(0, 200, 110));
  // 40 degrees about the base x axis, 40 about y
  LJoint.SetPyramidLimit(TIdVec3.Create(0, 0, -1), TIdVec3.Create(1, 0, 0), 40, 40, TIdVec3.Create(0, 0, -1));
  StartFigure;
  FPhysics.SetLinearVelocity(TIdVec3.Create(0, 400, 0));
  LMinCos := 1.0;
  for LIndex := 1 to 120 do
  begin
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
    LDown := TIdVec3.Create(0, 0, -1) * LBody.WorldAxis;
    if -LDown.Z < LMinCos then
      LMinCos := -LDown.Z;
  end;
  // a half angle of 20 degrees: cos 20 = 0.94
  Assert.IsTrue(LMinCos > 0.90, Format('pyramid %.3f', [LMinCos]));
end;

procedure TTestD3GamePhysicsAF.DovrebbeFermareLaCernieraAlLimite;
var
  LBody: TD3AFBody;
  LHinge: TD3AFConstraintHinge;
  LDown: TIdVec3;
  LIndex: Integer;
  LMinCos: Single;
begin
  LBody := AddBox('door', TIdVec3.Create(0, 200, 80), LIGHT);
  LHinge := TD3AFConstraintHinge.Create('hinge', LBody, nil);
  FPhysics.AddConstraint(LHinge);
  LHinge.SetAnchor(TIdVec3.Create(0, 200, 110));
  LHinge.SetAxis(TIdVec3.Create(1, 0, 0));
  // the down axis of the body stays within 20 degrees of the vertical
  LHinge.SetLimit(TIdVec3.Create(0, 0, -1), 40, TIdVec3.Create(0, 0, -1));
  StartFigure;
  FPhysics.SetLinearVelocity(TIdVec3.Create(0, 400, 0));
  LMinCos := 1.0;
  for LIndex := 1 to 120 do
  begin
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
    LDown := TIdVec3.Create(0, 0, -1) * LBody.WorldAxis;
    if -LDown.Z < LMinCos then
      LMinCos := -LDown.Z;
  end;
  Assert.IsTrue(LMinCos > 0.90, Format('hinge %.3f', [LMinCos]));
  Assert.AreEqual(0.0, Double(LBody.WorldOrigin.X), 1.0, 'the swing stays in a plane');
end;

procedure TTestD3GamePhysicsAF.DovrebbeMettereUnAnelloTraIVincoliAusiliari;
var
  LFirst: TD3AFBody;
  LSecond: TD3AFBody;
  LThird: TD3AFBody;
  LJoint: TD3AFConstraintBallAndSocket;
begin
  LFirst := AddBox('first', TIdVec3.Create(0, 200, 90));
  LSecond := AddBox('second', TIdVec3.Create(0, 216, 90));
  LThird := AddBox('third', TIdVec3.Create(0, 208, 106));
  LJoint := TD3AFConstraintBallAndSocket.Create('a', LSecond, LFirst);
  FPhysics.AddConstraint(LJoint);
  LJoint.SetAnchor(TIdVec3.Create(0, 208, 90));
  LJoint := TD3AFConstraintBallAndSocket.Create('b', LThird, LSecond);
  FPhysics.AddConstraint(LJoint);
  LJoint.SetAnchor(TIdVec3.Create(0, 212, 98));
  // closes the loop: an auxiliary constraint, the tree stays one
  LJoint := TD3AFConstraintBallAndSocket.Create('c', LFirst, LThird);
  FPhysics.AddConstraint(LJoint);
  LJoint.SetAnchor(TIdVec3.Create(0, 204, 98));
  StartFigure;
  Frames(1);
  Assert.AreEqual(1, FPhysics.GetNumTrees, 'trees');
  Assert.AreEqual(2, FPhysics.GetNumPrimaryConstraints, 'primary');
  Frames(300);
  // the joints hold: two centers are never farther apart than the sum of their distances from the anchor
  Assert.IsTrue((LFirst.WorldOrigin - LSecond.WorldOrigin).Length < 17.0, 'a');
  Assert.IsTrue((LSecond.WorldOrigin - LThird.WorldOrigin).Length < 2 * TIdVec3.Create(0, 4, 8).Length + 1.0, 'b');
  Assert.IsTrue((LThird.WorldOrigin - LFirst.WorldOrigin).Length < 2 * TIdVec3.Create(0, 4, 8).Length + 1.0, 'c');
  Assert.IsTrue(LThird.WorldOrigin.Z < 40.0, 'fell');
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
