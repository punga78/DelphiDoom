{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of a figure that is bound and of a steered hinge     }
{                                                                              }
{  The crane of alphalabs3: its body is fixed to the master body, its fingers  }
{  are hinges with a steering. Expected values worked out by hand, no oracle.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysicsAFMaster;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Physics.AF, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint.Hinge, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>idPhysics_AF::SetMaster with its master body and idAFConstraint_HingeSteering on boxes</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhysicsAFMaster = class
  strict private
    FRig: TD3MapRig;
    FPhysics: TD3PhysicsAF;
    FReference: ID3Physics;
    FMasterOrigin: TIdVec3;
    FMasterYaw: Single;
    FTime: Integer;
    FBase: TD3AFBody;
    function AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
    function AddFinger: TD3AFConstraintHinge;
    procedure Frames(const ACount: Integer);
    procedure AssertAt(const AExpected, AActual: TIdVec3; const AMessage: string);
  public
    /// <summary>Loads the room; a box fixed to the world at (0 200 100), a master at the origin</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the physics, then the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The body fixed to the world follows the master it is bound to, in place and in rotation</summary>
    [Test]
    procedure DovrebbeSeguireIlPadroneACuiELegata;
    /// <summary>A figure at rest wakes when its master moves</summary>
    [Test]
    procedure DovrebbeSvegliarsiSeIlPadroneSiMuove;
    /// <summary>Once unbound the body stays where the master left it</summary>
    [Test]
    procedure DovrebbeRestareDoveLoLasciaIlPadrone;
    /// <summary>The steering turns the hinge to its angle, half a degree a step, and holds it</summary>
    [Test]
    procedure DovrebbePortareLaCernieraAllAngoloDiSterzo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AF.Constraint.Fixed;

const
  SMapName = 'mn';
  SNoScript = 'void main() {}'#10;
  MSEC = 16;
  HALF = 8.0;
  DENSITY = 0.005;
  STEER_ANGLE = 20.0;
  STEER_SPEED = 0.5;

procedure TTestD3GamePhysicsAFMaster.Setup;
var
  LHost: TD3PhysicsHost;
  LFigure: TD3Entity;
  LFixed: TD3AFConstraintFixed;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "figure"'#10'"origin" "0 200 40"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  LFigure := FRig.Game.FindEntity('figure');

  FTime := 0;
  FMasterOrigin := TIdVec3.Create(0, 0, 0);
  FMasterYaw := 0;
  LHost := Default(TD3PhysicsHost);
  LHost.GetTime :=
    function: Integer
    begin
      Result := FTime;
    end;
  LHost.GetMasterPosition :=
    function(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean
    begin
      AOrigin := FMasterOrigin;
      AAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, FMasterYaw, 0));
      Result := True;
    end;
  FPhysics := TD3PhysicsAF.Create(LHost, FRig.Game, FRig.Game.GetClip, LFigure);
  FReference := FPhysics;
  FPhysics.SetGravity(TIdVec3.Create(0, 0, -1066));
  FPhysics.SetClipMask(CONTENTS_SOLID);

  FBase := AddBox('base', TIdVec3.Create(0, 200, 100));
  LFixed := TD3AFConstraintFixed.Create('hold', FBase, nil);
  FPhysics.AddConstraint(LFixed);
  FPhysics.UpdateClipModels;
  FPhysics.PutToRest;
  FPhysics.Activate;
end;

procedure TTestD3GamePhysicsAFMaster.TearDown;
begin
  FReference := nil;
  FPhysics := nil;
  FreeAndNil(FRig);
end;

function TTestD3GamePhysicsAFMaster.AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
var
  LTraceModel: TTraceModel;
  LError: AnsiString;
begin
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TIdVec3.Create(-HALF, -HALF, -HALF),
    TIdVec3.Create(HALF, HALF, HALF)));
  try
    Result := TD3AFBody.Create(AName, TD3ClipModel.Create(FRig.Collision, LTraceModel), DENSITY);
  finally
    LTraceModel.Free;
  end;
  Result.WorldOrigin := AOrigin;
  Assert.IsTrue(FPhysics.AddBody(Result, LError) >= 0, string(LError));
end;

function TTestD3GamePhysicsAFMaster.AddFinger: TD3AFConstraintHinge;
var
  LFinger: TD3AFBody;
begin
  LFinger := AddBox('finger', TIdVec3.Create(0, 230, 100));
  Result := TD3AFConstraintHinge.Create('claw1', LFinger, FBase);
  Result.SetAnchor(TIdVec3.Create(0, 210, 100));
  Result.SetAxis(TIdVec3.Create(1, 0, 0));
  FPhysics.AddConstraint(Result);
end;

procedure TTestD3GamePhysicsAFMaster.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FTime, MSEC);
    FPhysics.Evaluate(MSEC, FTime);
  end;
end;

procedure TTestD3GamePhysicsAFMaster.AssertAt(const AExpected, AActual: TIdVec3; const AMessage: string);
begin
  Assert.IsTrue((AExpected - AActual).Length < 2.0, Format('%s: (%.1f %.1f %.1f) instead of (%.1f %.1f %.1f)',
    [AMessage, AActual.X, AActual.Y, AActual.Z, AExpected.X, AExpected.Y, AExpected.Z]));
end;

procedure TTestD3GamePhysicsAFMaster.DovrebbeSeguireIlPadroneACuiELegata;
var
  LIndex: Integer;
begin
  // bound to a master that is not at the origin: nothing moves
  FMasterOrigin := TIdVec3.Create(50, 200, 100);
  FMasterYaw := 90;
  FPhysics.SetMaster(True, True);
  Assert.IsNotNull(FPhysics.GetMasterBody, 'master body');
  Frames(10);
  AssertAt(TIdVec3.Create(0, 200, 100), FBase.WorldOrigin, 'bound');
  // 40 units up and then half a turn about the vertical axis of the master: the box goes to its other side
  for LIndex := 1 to 80 do
  begin
    FMasterOrigin.Z := FMasterOrigin.Z + 0.5;
    Frames(1);
  end;
  Frames(20);
  AssertAt(TIdVec3.Create(0, 200, 140), FBase.WorldOrigin, 'risen');
  for LIndex := 1 to 180 do
  begin
    FMasterYaw := FMasterYaw + 1;
    Frames(1);
  end;
  Frames(20);
  AssertAt(TIdVec3.Create(100, 200, 140), FBase.WorldOrigin, 'turned');
end;

procedure TTestD3GamePhysicsAFMaster.DovrebbeSvegliarsiSeIlPadroneSiMuove;
begin
  FPhysics.SetMaster(True, True);
  FPhysics.PutToRest;
  Frames(1);
  Assert.IsTrue(FPhysics.IsAtRest, 'the master stands');
  FMasterOrigin.Z := 1;
  Frames(1);
  Assert.IsFalse(FPhysics.IsAtRest, 'the master moved');
end;

procedure TTestD3GamePhysicsAFMaster.DovrebbeRestareDoveLoLasciaIlPadrone;
var
  LIndex: Integer;
begin
  FPhysics.SetMaster(True, True);
  for LIndex := 1 to 60 do
  begin
    FMasterOrigin.X := FMasterOrigin.X + 0.5;
    Frames(1);
  end;
  Frames(20);
  FPhysics.SetMaster(False, True);
  Assert.IsNull(FPhysics.GetMasterBody, 'no master body');
  // the old master goes away: it does not hold the figure any more
  FMasterOrigin := TIdVec3.Create(0, 0, 0);
  Frames(30);
  AssertAt(TIdVec3.Create(30, 200, 100), FBase.WorldOrigin, 'left there');
end;

procedure TTestD3GamePhysicsAFMaster.DovrebbePortareLaCernieraAllAngoloDiSterzo;
var
  LFinger: TD3AFConstraintHinge;
  LStart: Single;
begin
  LFinger := AddFinger;
  FPhysics.UpdateClipModels;
  // a speed without an angle steers nothing
  LFinger.SetSteerSpeed(STEER_SPEED);
  Assert.IsNull(LFinger.Steering, 'no steering yet');
  LFinger.SetSteerAngle(0);
  LFinger.SetSteerSpeed(STEER_SPEED);
  FPhysics.Activate;
  Frames(30);
  LStart := LFinger.GetAngle;
  Assert.AreEqual(0.0, Double(LStart), 2.0, 'held against the gravity');
  LFinger.SetSteerAngle(STEER_ANGLE);
  FPhysics.Activate;
  Frames(20);
  Assert.IsTrue(Abs(LFinger.GetAngle) < STEER_ANGLE * 0.75, Format('half way: %.2f', [LFinger.GetAngle]));
  Frames(100);
  Assert.AreEqual(STEER_ANGLE, Double(LFinger.GetAngle), 2.0, 'arrived');
end;

end.
