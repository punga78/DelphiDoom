{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the fixed constraint of an articulated figure     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AFConstraintFixed;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Physics.AF, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint.Fixed, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   idAFConstraint_Fixed on boxes in the room of the map rig (the floor is at 0): the expected values are worked
  ///   out by hand (the original has no oracle here)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAFConstraintFixed = class
  strict private
    FRig: TD3MapRig;
    FPhysics: TD3PhysicsAF;
    FReference: ID3Physics;
    function AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
    procedure Frames(const ACount: Integer);
    procedure StartFigure;
    procedure AssertAt(const AExpected, AActual: TIdVec3; const ATolerance: Double; const AMessage: string);
  public
    /// <summary>Loads the room and creates the physics, with gravity</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the physics, then the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A box fixed to the world does not fall</summary>
    [Test]
    procedure DovrebbeTenereSospesoUnCorpoFissatoAlMondo;
    /// <summary>Two boxes fixed together keep their relative place while the free one falls</summary>
    [Test]
    procedure DovrebbeTenereLaDistanzaTraDueCorpiCheCadono;
    /// <summary>Translating the figure moves the anchor of the world</summary>
    [Test]
    procedure DovrebbeSpostareLAncoraDelMondoConLaTraslazione;
    /// <summary>Rotating the figure turns the anchor of the world</summary>
    [Test]
    procedure DovrebbeRuotareLAncoraDelMondoConLaRotazione;
    /// <summary>Changing the second body takes the placement of the two bodies at that moment</summary>
    [Test]
    procedure DovrebbeRicordareIlPostoQuandoCambiaIlSecondoCorpo;
    /// <summary>Changing the first body holds the new one and lets the old one fall</summary>
    [Test]
    procedure DovrebbeTenereIlNuovoPrimoCorpo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Entity;

const
  SMapName = 'mn';
  SNoScript = 'void main() {}'#10;
  MSEC = 16;
  HALF = 8.0;

procedure TTestD3GameAFConstraintFixed.Setup;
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

procedure TTestD3GameAFConstraintFixed.TearDown;
begin
  FReference := nil;
  FPhysics := nil;
  FreeAndNil(FRig);
end;

function TTestD3GameAFConstraintFixed.AddBox(const AName: AnsiString; const AOrigin: TIdVec3): TD3AFBody;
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

procedure TTestD3GameAFConstraintFixed.StartFigure;
begin
  FPhysics.UpdateClipModels;
  FPhysics.PutToRest;
  FPhysics.Activate;
end;

procedure TTestD3GameAFConstraintFixed.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FPhysics.Evaluate(MSEC, LIndex * MSEC);
end;

procedure TTestD3GameAFConstraintFixed.AssertAt(const AExpected, AActual: TIdVec3; const ATolerance: Double;
  const AMessage: string);
begin
  Assert.AreEqual(Double(AExpected.X), Double(AActual.X), ATolerance, AMessage + ' X');
  Assert.AreEqual(Double(AExpected.Y), Double(AActual.Y), ATolerance, AMessage + ' Y');
  Assert.AreEqual(Double(AExpected.Z), Double(AActual.Z), ATolerance, AMessage + ' Z');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeTenereSospesoUnCorpoFissatoAlMondo;
var
  LBody: TD3AFBody;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 80));
  FPhysics.AddConstraint(TD3AFConstraintFixed.Create('fixed', LBody, nil));
  StartFigure;
  Frames(60);
  AssertAt(TIdVec3.Create(0, 200, 80), LBody.WorldOrigin, 1.0, 'held');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeTenereLaDistanzaTraDueCorpiCheCadono;
var
  LLower: TD3AFBody;
  LUpper: TD3AFBody;
begin
  LLower := AddBox('lower', TIdVec3.Create(0, 200, 90));
  LUpper := AddBox('upper', TIdVec3.Create(0, 200, 110));
  FPhysics.AddConstraint(TD3AFConstraintFixed.Create('fixed', LUpper, LLower));
  StartFigure;
  Frames(20);
  Assert.IsTrue(LLower.WorldOrigin.Z < 80, 'fell');
  Assert.AreEqual(20.0, Double((LUpper.WorldOrigin - LLower.WorldOrigin).Length), 1.0, 'distance');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeSpostareLAncoraDelMondoConLaTraslazione;
var
  LBody: TD3AFBody;
begin
  LBody := AddBox('box', TIdVec3.Create(0, 200, 80));
  FPhysics.AddConstraint(TD3AFConstraintFixed.Create('fixed', LBody, nil));
  FPhysics.Translate(TIdVec3.Create(30, 0, 10));
  StartFigure;
  Frames(60);
  AssertAt(TIdVec3.Create(30, 200, 90), LBody.WorldOrigin, 1.0, 'moved');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeRuotareLAncoraDelMondoConLaRotazione;
var
  LBody: TD3AFBody;
  LStart: TIdVec3;
  LRotated: TIdVec3;
begin
  LBody := AddBox('box', TIdVec3.Create(40, 200, 80));
  FPhysics.AddConstraint(TD3AFConstraintFixed.Create('fixed', LBody, nil));
  LStart := LBody.WorldOrigin;
  FPhysics.Rotate(TIdRotation.Create(TIdVec3.Create(0, 200, 80), TIdVec3.Create(0, 0, 1), 90));
  LRotated := LBody.WorldOrigin;
  Assert.IsTrue((LRotated - LStart).Length > 40, 'turned');
  StartFigure;
  Frames(60);
  AssertAt(LRotated, LBody.WorldOrigin, 1.5, 'held at the turned place');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeRicordareIlPostoQuandoCambiaIlSecondoCorpo;
var
  LAnchor: TD3AFBody;
  LBody: TD3AFBody;
  LFixed: TD3AFConstraintFixed;
begin
  LAnchor := AddBox('anchor', TIdVec3.Create(-60, 200, 80));
  LBody := AddBox('box', TIdVec3.Create(20, 200, 80));
  LFixed := TD3AFConstraintFixed.Create('fixed', LBody, nil);
  FPhysics.AddConstraint(LFixed);
  LFixed.SetBody2(LAnchor);
  StartFigure;
  Frames(20);
  // the two fall together: the distance is the one of the moment of SetBody2
  Assert.IsTrue(LBody.WorldOrigin.Z < 70, 'fell');
  Assert.AreEqual(80.0, Double((LBody.WorldOrigin - LAnchor.WorldOrigin).Length), 1.0, 'distance');
end;

procedure TTestD3GameAFConstraintFixed.DovrebbeTenereIlNuovoPrimoCorpo;
var
  LFirst: TD3AFBody;
  LSecond: TD3AFBody;
  LFixed: TD3AFConstraintFixed;
begin
  LFirst := AddBox('first', TIdVec3.Create(-60, 200, 80));
  LSecond := AddBox('second', TIdVec3.Create(20, 200, 80));
  LFixed := TD3AFConstraintFixed.Create('fixed', LFirst, nil);
  FPhysics.AddConstraint(LFixed);
  LFixed.SetBody1(LSecond);
  StartFigure;
  Frames(20);
  AssertAt(TIdVec3.Create(20, 200, 80), LSecond.WorldOrigin, 1.0, 'held');
  Assert.IsTrue(LFirst.WorldOrigin.Z < 70, 'the old one fell');
end;

end.
