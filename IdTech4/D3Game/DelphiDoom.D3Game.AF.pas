{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the articulated figure controller         }
{                                                                              }
{  Port of Doom 3 (id Software): game\AF.h and AF.cpp (idAF: Load, LoadBody,   }
{  LoadConstraint, AddBody, SetBase, Start, Stop, Rest, GetBounds,             }
{  UpdateAnimation, GetPhysicsToVisualTransform, BodyForClipModelId; the       }
{  limits, frictions and directions of LoadBody and LoadConstraint; SetupPose, }
{  ChangePose, StartFromCurrentPose and TestSolid, the ragdoll of a dead       }
{  actor). Not ported: EntitiesTouchingAF, the bind constraints, the state     }
{  keys (SaveState, LoadState), SetConstraintPosition (Save and Restore: T33); }
{  the slider and the spring constraints are skipped with a warning.           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Models.Md5.JointMat, DelphiDoom.Models.Anim.Animator, DelphiDoom.Models.Anim.Intf,
  DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.Decl.ArticulatedFigure.Types,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Figures.Intf, DelphiDoom.D3Game.AF.Types, DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.Physics.AF,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAF: loads a figure for an entity with an animator, owns its physics and turns the poses of the bodies into
  ///   modifications of the joints.
  /// </summary>
  TD3AF = class
  strict private
    FSelf: TD3Entity;
    FWorld: ID3EntityWorld;
    FGame: ID3EntityGame;
    FClip: TD3Clip;
    FFigures: ID3ArticulatedFigures;
    FHost: TD3PhysicsHost;
    FGravity: TIdVec3;
    FAnimator: TAnimator;
    FName: AnsiString;
    FPhysics: TD3PhysicsAF;
    FPhysicsReference: ID3Physics;
    FModifiedAnim: Integer;
    FBaseOrigin: TIdVec3;
    FBaseAxis: TIdMat3;
    FJointMods: TList<TD3AFJointMod>;
    FJointBody: TArray<Integer>;
    FRestStartTime: Integer;
    FPoseTime: Integer;
    FIsLoaded: Boolean;
    FIsActive: Boolean;
    function IsDrivenByPhysics: Boolean;
    procedure PlaceBody(const AMod: TD3AFJointMod; const AAnimator: TAnimator; const AEntity: TD3Entity;
      const ATime: Integer);
    procedure Warn(const AText: AnsiString);
    procedure FailEntity(const AFormat: string; const AArguments: array of const);
    function OriginText: string;
    procedure AddBody(const ABody: TD3AFBody; const AJoints: TArray<TMd5JointMat>; const AJointName: AnsiString;
      const AMod: TAnimAfJointModType);
    procedure SetBase(const ABody: TD3AFBody; const AJoints: TArray<TMd5JointMat>);
    procedure LoadBody(const ASource: TAfBody; const AJoints: TArray<TMd5JointMat>);
    procedure LoadConstraint(const ASource: TAfConstraint);
    function BodyByName(const AName: AnsiString): TD3AFBody;
    class function PyramidAxis(const ASource: TAfConstraint): TIdMat3; static;
  public
    /// <summary>Creates the controller of the figure of an entity</summary>
    /// <param name="ASelf">the entity that uses the animated model</param>
    /// <param name="AAnimator">the animator of the entity</param>
    /// <param name="AWorld">errors</param>
    /// <param name="AGame">the time, warnings</param>
    /// <param name="AClip">the game's clip</param>
    /// <param name="AFigures">the declarations of the figures</param>
    /// <param name="AHost">what the physics asks of the entity (CreatePhysicsHost)</param>
    /// <param name="AGravity">the gravity vector</param>
    constructor Create(const ASelf: TD3Entity; const AAnimator: TAnimator; const AWorld: ID3EntityWorld;
      const AGame: ID3EntityGame; const AClip: TD3Clip; const AFigures: ID3ArticulatedFigures;
      const AHost: TD3PhysicsHost; const AGravity: TIdVec3);
    destructor Destroy; override;
    /// <summary>
    ///   idAF::Load: false (with a warning) when the file or the model is not good; a joint that does not exist is an
    ///   error of the game
    /// </summary>
    function Load(const AFileName: AnsiString): Boolean;
    /// <summary>idAF::Start: the entity uses the physics of the figure and the animations stop</summary>
    procedure Start;
    /// <summary>idAF::Stop</summary>
    procedure Stop;
    /// <summary>idAF::Rest</summary>
    procedure Rest;
    /// <summary>
    ///   idAF::SetupPose: the bodies take the pose of the animation of the entity at that time, placed where the
    ///   entity is drawn (<c>RenderOrigin</c>, <c>RenderAxis</c>: the caller updates them first). Nothing when the
    ///   figure already drives the entity or the pose of that time is already set.
    /// </summary>
    procedure SetupPose(const ATime: Integer);
    /// <summary>
    ///   idAF::SetupPose( ent, time ): as <c>SetupPose</c> with the animator of another entity and the place where
    ///   that entity is drawn (idAFEntity_Base::DropAFs); nothing without an entity or an animator
    /// </summary>
    procedure SetupPoseFrom(const AEntity: TD3Entity; const AAnimator: TAnimator; const ATime: Integer);
    /// <summary>
    ///   idAF::ChangePose: as <c>SetupPose</c>, and each body gets the velocity from the pose set before to this one
    /// </summary>
    procedure ChangePose(const ATime: Integer);
    /// <summary>
    ///   idAF::TestSolid: a body that starts in solid is pushed out along the normal of the contact (depth plus 8);
    ///   true if one was. Nothing when <c>af_testSolid</c> is off.
    /// </summary>
    function TestSolid: Boolean;
    /// <summary>
    ///   idAF::StartFromCurrentPose: the figure starts from the pose of the animation (with the velocity of the last
    ///   <c>AInheritVelocityTime</c> milliseconds if positive) and drives the entity. The original then updates the
    ///   model of the entity and presents it: the entity does it (they are its protected methods).
    /// </summary>
    procedure StartFromCurrentPose(const AInheritVelocityTime: Integer);
    /// <summary>idAF::GetBounds: the bounds of the pose, relative to the entity</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idAF::UpdateAnimation: the joints take the pose of the bodies; true when the pose changed</summary>
    function UpdateAnimation: Boolean;
    /// <summary>idAF::GetPhysicsToVisualTransform</summary>
    procedure GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3);
    /// <summary>idAF::BodyForClipModelId: the body for a clip model id, -1 if none</summary>
    function BodyForClipModelId(const AId: Integer): Integer;
    /// <summary>idAF::IsLoaded</summary>
    function IsLoaded: Boolean;
    /// <summary>idAF::IsActive</summary>
    function IsActive: Boolean;
    /// <summary>The name of the loaded figure, without the extension</summary>
    property Name: AnsiString read FName;
    /// <summary>idAF::GetPhysics (not owned by the caller)</summary>
    property Physics: TD3PhysicsAF read FPhysics;
    /// <summary>
    ///   idAF::Save (T33): the name, the physics object, the modified anim, the base origin and axis, the pose and rest
    ///   times, isLoaded and isActive. The joint mods and the bodies of the joints are the structure of the file,
    ///   loaded again with the map.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   idAF::Restore over the figure the restored map loaded from the same file: an active figure (the ragdoll of a
    ///   dead actor) drives the entity again (<c>RestorePhysics</c>, <c>EnableClip</c>). The animations, the joints
    ///   and the af pose are the ones of the save of the animator: the original clears them and runs
    ///   UpdateAnimation, which here would change the blends and the next save. Load is not run again: the af_pose
    ///   variant of the map is kept (the original loads again and may draw a number).
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Geometry.TraceModel.Mass, DelphiDoom.Decl.ArticulatedFigure.Intf, DelphiDoom.Decl.Types,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.AF.JointResolver, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.BallAndSocket,
  DelphiDoom.D3Game.AF.Constraint.Universal, DelphiDoom.D3Game.AF.Constraint.Hinge,
  DelphiDoom.D3Game.AF.Constraint.Fixed, DelphiDoom.Collision.Types;

const
  ARTICULATED_FIGURE_ANIM: AnsiString = 'af_pose';
  POSE_BOUNDS_EXPANSION: Single = 5.0;
  SOrigin = 'origin';

  SNullAnimator = 'Couldn''t load af ''%s'' for entity ''%s'' at (%s): NULL animator';
  SNoFile = 'Couldn''t load af ''%s'' for entity ''%s'' at (%s)';
  SSaveFigure = 'idAF::Restore: the articulated figure of ''%s'' differs from the save';
  SNoOriginBody = 'idAF::Load: articulated figure ''%s'' for entity ''%s'' at (%s) has no body which modifies the ' +
    'origin joint.';
  SNoModelDef = 'idAF::Load: articulated figure ''%s'' for entity ''%s'' at (%s) has no or defaulted modelDef';
  SNoModel = 'idAF::Load: articulated figure ''%s'' for entity ''%s'' at (%s) has no or defaulted model';
  SNoModifiedAnim = 'idAF::Load: articulated figure ''%s'' for entity ''%s'' at (%s) has no modified animation ''%s''';
  SUnknownJoint = 'idAF for entity ''%s'' at (%s) modifies unknown joint ''%s''';
  SJointNotContained = 'idAF::Load: articulated figure ''%s'' for entity ''%s'' at (%s) joint ''%s'' is not ' +
    'contained by a body';
  SJointContainedTwice = '%s: joint ''%s'' is already contained by body ''%s''';
  SNoBody = 'idAF::LoadConstraint: constraint ''%s'' of ''%s'' uses a body that is not in the figure';
  SConstraintNotPorted = 'idAF::LoadConstraint: the %s constraint ''%s'' of ''%s'' is not simulated, it is skipped';
  SBodyError = 'idAF: %s';

constructor TD3AF.Create(const ASelf: TD3Entity; const AAnimator: TAnimator; const AWorld: ID3EntityWorld;
  const AGame: ID3EntityGame; const AClip: TD3Clip; const AFigures: ID3ArticulatedFigures;
  const AHost: TD3PhysicsHost; const AGravity: TIdVec3);
begin
  inherited Create;
  FSelf := ASelf;
  FAnimator := AAnimator;
  FWorld := AWorld;
  FGame := AGame;
  FClip := AClip;
  FFigures := AFigures;
  FHost := AHost;
  FGravity := AGravity;
  FBaseOrigin.Zero;
  FBaseAxis := TIdMat3.Identity;
  FJointMods := TList<TD3AFJointMod>.Create;
  FRestStartTime := -1;
  FPoseTime := -1;
end;

destructor TD3AF.Destroy;
begin
  // the entity points to the physics through an interface: it lets go of it before it frees the figure
  FPhysicsReference := nil;
  FPhysics := nil;
  FJointMods.Free;
  inherited Destroy;
end;

procedure TD3AF.Warn(const AText: AnsiString);
begin
  if Assigned(FGame) then
    FGame.Warning(AText);
end;

procedure TD3AF.FailEntity(const AFormat: string; const AArguments: array of const);
begin
  FWorld.Error(AnsiString(Format(AFormat, AArguments)));
end;

function TD3AF.OriginText: string;
begin
  Result := string(FSelf.GetPhysics.GetOrigin.ToString(0));
end;

function TD3AF.IsLoaded: Boolean;
begin
  Result := FIsLoaded and Assigned(FSelf);
end;

function TD3AF.IsActive: Boolean;
begin
  Result := FIsActive;
end;

function TD3AF.BodyByName(const AName: AnsiString): TD3AFBody;
begin
  Result := FPhysics.FindBody(AName);
end;

procedure TD3AF.AddBody(const ABody: TD3AFBody; const AJoints: TArray<TMd5JointMat>; const AJointName: AnsiString;
  const AMod: TAnimAfJointModType);
var
  LHandle: Integer;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LMod: TD3AFJointMod;
begin
  LHandle := FAnimator.GetJointHandle(AJointName);
  if (LHandle < 0) or (LHandle >= Length(AJoints)) then
    FailEntity(SUnknownJoint, [string(FSelf.GetName), OriginText, string(AJointName)]);
  LOrigin := AJoints[LHandle].ToVec3;
  LAxis := AJoints[LHandle].ToMat3;
  LMod.BodyId := FPhysics.GetBodyId(ABody);
  LMod.JointHandle := LHandle;
  LMod.JointMod := AMod;
  LMod.JointBodyOrigin := (ABody.WorldOrigin - LOrigin) * LAxis.Transpose;
  LMod.JointBodyAxis := ABody.WorldAxis * LAxis.Transpose;
  FJointMods.Add(LMod);
end;

procedure TD3AF.SetBase(const ABody: TD3AFBody; const AJoints: TArray<TMd5JointMat>);
begin
  FPhysics.ForceBodyId(ABody, 0);
  FBaseOrigin := ABody.WorldOrigin;
  FBaseAxis := ABody.WorldAxis;
  AddBody(ABody, AJoints, FAnimator.GetJointName(FAnimator.GetFirstChild(AnsiString(SOrigin))), afAxis);
end;

procedure TD3AF.LoadBody(const ASource: TAfBody; const AJoints: TArray<TMd5JointMat>);
var
  LTraceModel: TTraceModel;
  LBounds: TGeoBounds;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LDirection: TIdVec3;
  LLength: Single;
  LLeft: TIdVec3;
  LDown: TIdVec3;
  LProperties: TTraceModelMassProperties;
  LCenter: TIdVec3;
  LClipModel: TD3ClipModel;
  LBody: TD3AFBody;
  LWarning: AnsiString;
  LError: AnsiString;
  LId: Integer;
  LJointList: TArray<Integer>;
  LJoint: Integer;
  LMod: TAnimAfJointModType;
begin
  LOrigin := ASource.Origin.Vec;
  LAxis := TIdRotationConversions.AnglesToMat(ASource.Angles);
  LBounds.Mins := TD3ClipConvert.ToGeo(ASource.V1.Vec);
  LBounds.Maxs := TD3ClipConvert.ToGeo(ASource.V2.Vec);

  LTraceModel := TTraceModel.Create;
  try
    case ASource.ModelType of
      abmBox:
        LTraceModel.SetupBox(LBounds);
      abmOctahedron:
        LTraceModel.SetupOctahedron(LBounds);
      abmDodecahedron:
        LTraceModel.SetupDodecahedron(LBounds);
      abmCylinder:
        LTraceModel.SetupCylinder(LBounds, ASource.NumSides);
      abmCone:
        begin
          // place the apex at the origin
          LBounds.Mins[2] := LBounds.Mins[2] - LBounds.Maxs[2];
          LBounds.Maxs[2] := 0.0;
          LTraceModel.SetupCone(LBounds, ASource.NumSides);
        end;
      abmBone:
        begin
          // the direction of the bone
          LDirection := ASource.V2.Vec - ASource.V1.Vec;
          LLength := LDirection.Normalize;
          LAxis.Rows[2] := LDirection;
          // the axis of the trace model of the bone
          LDirection.NormalVectors(LLeft, LDown);
          LAxis.Rows[0] := LLeft;
          LAxis.Rows[1] := -LDown;
          LTraceModel.SetupBone(LLength, ASource.Width);
        end;
    else
      FailEntity(SBodyError, ['unknown trace model of body ' + string(ASource.Name)]);
    end;
    LProperties := TTraceModelMass.Compute(LTraceModel, 1.0);
    LCenter := TD3ClipConvert.ToId(LProperties.CenterOfMass);
    LTraceModel.Translate(TD3ClipConvert.ToGeo(-LCenter));
    LOrigin := LOrigin + LCenter * LAxis;
    LClipModel := TD3ClipModel.Create(FClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  LClipModel.Contents := ASource.Contents;

  LBody := TD3AFBody.Create(ASource.Name, LClipModel, ASource.Density);
  if LBody.DensityWarning <> '' then
    Warn(LBody.DensityWarning);
  if ASource.InertiaScale <> TIdMat3.Identity then
    if not LBody.SetDensity(ASource.Density, ASource.InertiaScale, LWarning) then
      Warn(LWarning);
  LBody.WorldOrigin := LOrigin;
  LBody.WorldAxis := LAxis;
  LId := FPhysics.AddBody(LBody, LError);
  if LId < 0 then
  begin
    LBody.Free;
    FailEntity(SBodyError, [string(LError)]);
  end;
  if ASource.LinearFriction <> -1.0 then
    if not LBody.SetFriction(ASource.LinearFriction, ASource.AngularFriction, ASource.ContactFriction) then
      Warn(AnsiString(Format('idAFBody::SetFriction: friction out of range, linear = %.1f, angular = %.1f, ' +
        'contact = %.1f', [ASource.LinearFriction, ASource.AngularFriction, ASource.ContactFriction])));
  LBody.SetClipMask(ASource.ClipMask);
  LBody.SelfCollision := ASource.SelfCollision;

  if SameText(string(ASource.JointName), SOrigin) then
    SetBase(LBody, AJoints)
  else
  begin
    case ASource.JointMod of
      ajmOrigin:
        LMod := afOrigin;
      ajmBoth:
        LMod := afBoth;
    else
      LMod := afAxis;
    end;
    AddBody(LBody, AJoints, ASource.JointName, LMod);
  end;

  if ASource.FrictionDirection.Vec <> TIdVec3.Create(0.0, 0.0, 0.0) then
    LBody.SetFrictionDirection(ASource.FrictionDirection.Vec);
  if ASource.ContactMotorDirection.Vec <> TIdVec3.Create(0.0, 0.0, 0.0) then
    LBody.SetContactMotorDirection(ASource.ContactMotorDirection.Vec);

  // the table to find the nearest body of a joint of the skeletal model
  LJointList := FAnimator.GetJointList(ASource.ContainedJoints);
  LId := FPhysics.GetBodyId(LBody);
  for LJoint in LJointList do
  begin
    if (LJoint >= 0) and (LJoint < Length(FJointBody)) then
    begin
      if FJointBody[LJoint] <> -1 then
        Warn(AnsiString(Format(SJointContainedTwice, [string(FName), string(FAnimator.GetJointName(LJoint)),
          string(FPhysics.GetBody(FJointBody[LJoint]).Name)])));
      FJointBody[LJoint] := LId;
    end;
  end;
end;

procedure TD3AF.LoadConstraint(const ASource: TAfConstraint);
var
  LBody1: TD3AFBody;
  LBody2: TD3AFBody;
  LBall: TD3AFConstraintBallAndSocket;
  LUniversal: TD3AFConstraintUniversal;
  LHinge: TD3AFConstraintHinge;
  LFixed: TD3AFConstraintFixed;
  LAxis: TIdMat3;
  LLeft: TIdVec3;
  LUp: TIdVec3;
  LLimitAxis: TIdVec3;
  LShaft: TIdVec3;
begin
  LBody1 := BodyByName(ASource.Body1);
  LBody2 := BodyByName(ASource.Body2);
  if not Assigned(LBody1) then
  begin
    // the original dereferences the body: a constraint of the world with itself is not a constraint
    Warn(AnsiString(Format(SNoBody, [string(ASource.Name), string(FName)])));
    Exit;
  end;
  case ASource.ConstraintType of
    actFixed:
      begin
        LFixed := TD3AFConstraintFixed.Create(ASource.Name, LBody1, LBody2);
        FPhysics.AddConstraint(LFixed);
      end;
    actBallAndSocketJoint:
      begin
        LBall := TD3AFConstraintBallAndSocket.Create(ASource.Name, LBody1, LBody2);
        FPhysics.AddConstraint(LBall);
        LBall.SetAnchor(ASource.Anchor.Vec);
        LBall.SetFriction(ASource.Friction);
        case ASource.Limit of
          AF_LIMIT_CONE:
            LBall.SetConeLimit(ASource.LimitAxis.Vec, ASource.LimitAngles[0], ASource.Shaft[0].Vec);
          AF_LIMIT_PYRAMID:
            begin
              LAxis := PyramidAxis(ASource);
              LBall.SetPyramidLimit(LAxis.Rows[0], LAxis.Rows[1], ASource.LimitAngles[0], ASource.LimitAngles[1],
                ASource.Shaft[0].Vec);
            end;
        else
          LBall.SetNoLimit;
        end;
      end;
    actUniversalJoint:
      begin
        LUniversal := TD3AFConstraintUniversal.Create(ASource.Name, LBody1, LBody2);
        FPhysics.AddConstraint(LUniversal);
        LUniversal.SetAnchor(ASource.Anchor.Vec);
        LUniversal.SetShafts(ASource.Shaft[0].Vec, ASource.Shaft[1].Vec);
        LUniversal.SetFriction(ASource.Friction);
        case ASource.Limit of
          AF_LIMIT_CONE:
            LUniversal.SetConeLimit(ASource.LimitAxis.Vec, ASource.LimitAngles[0]);
          AF_LIMIT_PYRAMID:
            begin
              LAxis := PyramidAxis(ASource);
              LUniversal.SetPyramidLimit(LAxis.Rows[0], LAxis.Rows[1], ASource.LimitAngles[0], ASource.LimitAngles[1]);
            end;
        else
          LUniversal.SetNoLimit;
        end;
      end;
    actHinge:
      begin
        LHinge := TD3AFConstraintHinge.Create(ASource.Name, LBody1, LBody2);
        FPhysics.AddConstraint(LHinge);
        LHinge.SetAnchor(ASource.Anchor.Vec);
        LHinge.SetAxis(ASource.Axis.Vec);
        LHinge.SetFriction(ASource.Friction);
        if ASource.Limit = AF_LIMIT_CONE then
        begin
          ASource.Axis.Vec.OrthogonalBasis(LLeft, LUp);
          LLimitAxis := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), ASource.Axis.Vec, ASource.LimitAngles[0]) *
            LLeft;
          LShaft := TIdRotation.Create(TIdVec3.Create(0.0, 0.0, 0.0), ASource.Axis.Vec, ASource.LimitAngles[2]) *
            LLeft;
          LHinge.SetLimit(LLimitAxis, ASource.LimitAngles[1], LShaft);
        end
        else
          LHinge.SetNoLimit;
      end;
    actSlider:
      Warn(AnsiString(Format(SConstraintNotPorted, ['slider', string(ASource.Name), string(FName)])));
    actSpring:
      Warn(AnsiString(Format(SConstraintNotPorted, ['spring', string(ASource.Name), string(FName)])));
  end;
end;

class function TD3AF.PyramidAxis(const ASource: TAfConstraint): TIdMat3;
var
  LAngles: TIdAngles;
begin
  // angles = limitAxis.ToAngles(); angles.roll = limitAngles[2]; axis = angles.ToMat3()
  ASource.LimitAxis.Vec.ToAngles(LAngles.Pitch, LAngles.Yaw, LAngles.Roll);
  LAngles.Roll := ASource.LimitAngles[2];
  Result := TIdRotationConversions.AnglesToMat(LAngles);
end;

function TD3AF.Load(const AFileName: AnsiString): Boolean;
var
  LFile: IDeclArticulatedFigure;
  LSettings: TAfSettings;
  LAnim: Integer;
  LModelDef: IModelDef;
  LJoints: TArray<TMd5JointMat>;
  LIndex: Integer;
  LGame: ID3EntityGame;
begin
  Result := False;
  LGame := FGame;
  FName := AFileName;
  // StripFileExtension
  if SameText(Copy(string(FName), Length(FName) - 2, 3), '.af') then
    SetLength(FName, Length(FName) - 3);

  if not Assigned(FAnimator) then
  begin
    Warn(AnsiString(Format(SNullAnimator, [string(FName), string(FSelf.GetName), OriginText])));
    Exit;
  end;

  LFile := FFigures.FindFigure(FName);
  if not Assigned(LFile) then
  begin
    Warn(AnsiString(Format(SNoFile, [string(FName), string(FSelf.GetName), OriginText])));
    Exit;
  end;

  if (LFile.GetNumBodies = 0) or (not SameText(string(LFile.GetBody(0).JointName), SOrigin)) then
  begin
    Warn(AnsiString(Format(SNoOriginBody, [string(FName), string(FSelf.GetName), OriginText])));
    Exit;
  end;

  LModelDef := FAnimator.ModelDef;
  if (not Assigned(LModelDef)) or LModelDef.Defaulted then
  begin
    Warn(AnsiString(Format(SNoModelDef, [string(FName), string(FSelf.GetName), OriginText])));
    Exit;
  end;
  if not Assigned(LModelDef.Model) then
  begin
    Warn(AnsiString(Format(SNoModel, [string(FName), string(FSelf.GetName), OriginText])));
    Exit;
  end;

  // get the modified animation
  LAnim := FAnimator.GetAnim(ARTICULATED_FIGURE_ANIM,
    function(const AMax: Integer): Integer
    begin
      if Assigned(LGame) then
        Result := LGame.RandomInt(AMax)
      else
        Result := 0;
    end);
  if LAnim = 0 then
  begin
    Warn(AnsiString(Format(SNoModifiedAnim, [string(FName), string(FSelf.GetName), OriginText,
      string(ARTICULATED_FIGURE_ANIM)])));
    Exit;
  end;
  FModifiedAnim := LAnim;

  // create the animation frame used to setup the articulated figure, and set all vector positions from its joints
  FAnimator.CreateAnimFrame(LAnim, 0);
  LJoints := Copy(FAnimator.Joints);
  LFile.Finish(TD3AFJointResolver.Create(FAnimator, LJoints));
  LSettings := LFile.GetSettings;

  // initialize the articulated figure physics
  FPhysics := TD3PhysicsAF.Create(FHost, FGame, FClip, FSelf);
  FPhysicsReference := FPhysics;
  FPhysics.SetGravity(FGravity);
  FPhysics.SetClipMask(LSettings.ClipMask);
  FPhysics.SetDefaultFriction(LSettings.DefaultLinearFriction, LSettings.DefaultAngularFriction,
    LSettings.DefaultContactFriction);
  FPhysics.SetSuspendSpeed(LSettings.SuspendVelocity, LSettings.SuspendAcceleration);
  FPhysics.SetSuspendTolerance(LSettings.NoMoveTime, LSettings.NoMoveTranslation, LSettings.NoMoveRotation);
  FPhysics.SetSuspendTime(LSettings.MinMoveTime, LSettings.MaxMoveTime);
  FPhysics.SetSelfCollision(LSettings.SelfCollision);

  // clear the list with transforms from joints to bodies and the joint to body conversion list
  FJointMods.Clear;
  SetLength(FJointBody, FAnimator.NumJoints);
  for LIndex := 0 to High(FJointBody) do
    FJointBody[LIndex] := -1;

  for LIndex := 0 to LFile.GetNumBodies - 1 do
    LoadBody(LFile.GetBody(LIndex), LJoints);
  for LIndex := 0 to LFile.GetNumConstraints - 1 do
    LoadConstraint(LFile.GetConstraint(LIndex));

  FPhysics.UpdateClipModels;

  // check if each joint is contained by a body
  for LIndex := 0 to High(FJointBody) do
    if FJointBody[LIndex] = -1 then
      Warn(AnsiString(Format(SJointNotContained, [string(FName), string(FSelf.GetName), OriginText,
        string(FAnimator.GetJointName(LIndex))])));

  FPhysics.SetMass(LSettings.TotalMass);

  // disable the articulated figure for collision detection until activated
  FPhysics.DisableClip;
  FIsLoaded := True;
  Result := True;
end;

procedure TD3AF.Start;
begin
  if not IsLoaded then
    Exit;
  // clear all animations
  FAnimator.ClearAllAnims(FGame.GetTime, 0);
  FAnimator.ClearAllJoints;
  // switch to articulated figure physics
  FSelf.SetPhysics(FPhysicsReference);
  // start the articulated figure physics simulation
  FPhysics.EnableClip;
  FPhysics.Activate;
  FIsActive := True;
end;

procedure TD3AF.Stop;
begin
  // disable the articulated figure for collision detection
  if Assigned(FPhysics) then
    FPhysics.UnlinkClip;
  FIsActive := False;
end;

procedure TD3AF.Rest;
begin
  if Assigned(FPhysics) then
    FPhysics.PutToRest;
end;

function TD3AF.IsDrivenByPhysics: Boolean;
begin
  Result := FSelf.GetPhysics = FPhysicsReference;
end;

procedure TD3AF.PlaceBody(const AMod: TD3AFJointMod; const AAnimator: TAnimator; const AEntity: TD3Entity;
  const ATime: Integer);
var
  LBody: TD3AFBody;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRenderAxis: TIdMat3;
begin
  LBody := FPhysics.GetBody(AMod.BodyId);
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  AAnimator.GetJointTransform(AMod.JointHandle, ATime, LOrigin, LAxis);
  LRenderAxis := AEntity.RenderAxis;
  LBody.WorldOrigin := AEntity.RenderOrigin + (LOrigin + AMod.JointBodyOrigin * LAxis) * LRenderAxis;
  LBody.WorldAxis := AMod.JointBodyAxis * LAxis * LRenderAxis;
end;

procedure TD3AF.SetupPose(const ATime: Integer);
var
  LMod: TD3AFJointMod;
begin
  if (not IsLoaded) or (not Assigned(FAnimator)) then
    Exit;
  // if the animation is driven by the physics
  if IsDrivenByPhysics then
    Exit;
  // if the pose was already updated this frame
  if FPoseTime = ATime then
    Exit;
  FPoseTime := ATime;
  for LMod in FJointMods do
    PlaceBody(LMod, FAnimator, FSelf, ATime);
  if FIsActive then
    FPhysics.UpdateClipModels;
end;

procedure TD3AF.SetupPoseFrom(const AEntity: TD3Entity; const AAnimator: TAnimator; const ATime: Integer);
var
  LMod: TD3AFJointMod;
begin
  if (not IsLoaded) or (not Assigned(AEntity)) or (not Assigned(AAnimator)) then
    Exit;
  // if the animation is driven by the physics
  if IsDrivenByPhysics then
    Exit;
  // if the pose was already updated this frame
  if FPoseTime = ATime then
    Exit;
  FPoseTime := ATime;
  for LMod in FJointMods do
    PlaceBody(LMod, AAnimator, AEntity, ATime);
  if FIsActive then
    FPhysics.UpdateClipModels;
end;

procedure TD3AF.ChangePose(const ATime: Integer);
var
  LInvDelta: Single;
  LMod: TD3AFJointMod;
  LBody: TD3AFBody;
  LLastOrigin: TIdVec3;
begin
  if (not IsLoaded) or (not Assigned(FAnimator)) then
    Exit;
  if IsDrivenByPhysics then
    Exit;
  if FPoseTime = ATime then
    Exit;
  // 1.0f / MS2SEC( time - poseTime )
  LInvDelta := 1.0 / Single((ATime - FPoseTime) * D3_MS2SEC);
  FPoseTime := ATime;
  for LMod in FJointMods do
  begin
    LBody := FPhysics.GetBody(LMod.BodyId);
    LLastOrigin := LBody.WorldOrigin;
    PlaceBody(LMod, FAnimator, FSelf, ATime);
    LBody.LinearVelocity := (LBody.WorldOrigin - LLastOrigin) * LInvDelta;
  end;
  FPhysics.UpdateClipModels;
end;

function TD3AF.TestSolid: Boolean;
var
  LIndex: Integer;
  LBody: TD3AFBody;
  LTrace: TCollisionTrace;
  LOrigin: TGeoVec3;
  LNormal: TIdVec3;
  LDepth: Single;
begin
  Result := False;
  if (not IsLoaded) or (not FPhysics.Settings.TestSolid) then
    Exit;
  for LIndex := 0 to FPhysics.GetNumBodies - 1 do
  begin
    LBody := FPhysics.GetBody(LIndex);
    LOrigin := TD3ClipConvert.ToGeo(LBody.WorldOrigin);
    if FClip.Translation(LTrace, LOrigin, LOrigin, LBody.ClipModel, TD3ClipConvert.ToGeo(LBody.WorldAxis),
      LBody.ClipMask, FSelf) then
    begin
      LNormal := TD3ClipConvert.ToId(LTrace.C.Normal);
      LDepth := Abs(TD3ClipConvert.ToId(LTrace.C.Point) * LNormal - LTrace.C.Dist);
      LBody.WorldOrigin := LBody.WorldOrigin + LNormal * (LDepth + 8.0);
      // the original tells it with gameLocal.DWarning, which prints only in developer mode
      Result := True;
    end;
  end;
end;

procedure TD3AF.StartFromCurrentPose(const AInheritVelocityTime: Integer);
var
  LTime: Integer;
begin
  if not IsLoaded then
    Exit;
  LTime := FGame.GetTime;
  // if the ragdoll should inherit velocity from the animation
  if AInheritVelocityTime > 0 then
  begin
    // make sure the ragdoll is at rest
    FPhysics.PutToRest;
    // set the pose for some time back
    SetupPose(LTime - AInheritVelocityTime);
    // change the pose for the current time and set velocities
    ChangePose(LTime);
  end
  else
    // transform the articulated figure to reflect the current animation pose
    SetupPose(LTime);
  FPhysics.UpdateClipModels;
  TestSolid;
  Start;
  UpdateAnimation;
end;

function TD3AF.GetBounds: TGeoBounds;
var
  LEntityOrigin: TIdVec3;
  LEntityAxis: TIdMat3;
  LMod: TD3AFJointMod;
  LBody: TD3AFBody;
  LBounds: TGeoBounds;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  Result.Clear;
  // the base transform of the model
  LEntityAxis := FBaseAxis.Transpose * FPhysics.GetAxis;
  LEntityOrigin := FPhysics.GetOrigin - FBaseOrigin * LEntityAxis;
  // the bounds relative to the base
  for LMod in FJointMods do
  begin
    LBody := FPhysics.GetBody(LMod.BodyId);
    LOrigin := (LBody.WorldOrigin - LEntityOrigin) * LEntityAxis.Transpose;
    LAxis := LBody.WorldAxis * LEntityAxis.Transpose;
    LBounds.FromTransformedBounds(LBody.ClipModel.Bounds, TD3ClipConvert.ToGeo(LOrigin), TD3ClipConvert.ToGeo(LAxis));
    Result.AddBounds(LBounds);
  end;
end;

function TD3AF.UpdateAnimation: Boolean;
var
  LMod: TD3AFJointMod;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRenderOrigin: TIdVec3;
  LRenderAxis: TIdMat3;
  LBodyOrigin: TIdVec3;
  LBodyAxis: TIdMat3;
  LBody: TD3AFBody;
begin
  Result := False;
  if (not IsLoaded) or (not FIsActive) then
    Exit;
  if FPhysics.IsAtRest then
  begin
    if FRestStartTime = FPhysics.GetRestStartTime then
      Exit;
    FRestStartTime := FPhysics.GetRestStartTime;
  end;

  // get the render position
  LOrigin := FPhysics.GetOrigin;
  LAxis := FPhysics.GetAxis;
  LRenderAxis := FBaseAxis.Transpose * LAxis;
  LRenderOrigin := LOrigin - FBaseOrigin * LRenderAxis;

  // create an animation frame which reflects the current pose of the articulated figure
  FAnimator.InitAfPose;
  for LMod in FJointMods do
  begin
    // check for the origin joint
    if LMod.JointHandle = 0 then
      Continue;
    LBody := FPhysics.GetBody(LMod.BodyId);
    LBodyOrigin := LBody.WorldOrigin;
    LBodyAxis := LBody.WorldAxis;
    LAxis := LMod.JointBodyAxis.Transpose * (LBodyAxis * LRenderAxis.Transpose);
    LOrigin := (LBodyOrigin - LMod.JointBodyOrigin * LAxis - LRenderOrigin) * LRenderAxis.Transpose;
    FAnimator.SetAfPoseJointMod(LMod.JointHandle, LMod.JointMod, LAxis, LOrigin);
  end;
  FAnimator.FinishAfPose(FModifiedAnim, GetBounds.Expand(POSE_BOUNDS_EXPANSION), FGame.GetTime);
  FAnimator.SetAfPoseBlendWeight(1.0);
  Result := True;
end;

procedure TD3AF.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3);
begin
  AOrigin := -FBaseOrigin;
  AAxis := FBaseAxis.Transpose;
end;

function TD3AF.BodyForClipModelId(const AId: Integer): Integer;
begin
  if (AId >= 0) and (AId < FPhysics.GetNumBodies) then
    Result := AId
  else
    Result := -1;
end;

procedure TD3AF.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteString(FName);
  ASave.WriteBool(Assigned(FPhysics));
  if Assigned(FPhysics) then
    FPhysics.SaveTo(ASave);
  ASave.WriteInt(FModifiedAnim);
  ASave.WriteVec3(FBaseOrigin);
  ASave.WriteMat3(FBaseAxis);
  ASave.WriteInt(FPoseTime);
  ASave.WriteInt(FRestStartTime);
  ASave.WriteBool(FIsLoaded);
  ASave.WriteBool(FIsActive);
end;

procedure TD3AF.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if (ARestore.ReadString <> FName) or (ARestore.ReadBool <> Assigned(FPhysics)) then
    ARestore.Error(AnsiString(Format(SSaveFigure, [string(FSelf.GetName)])));
  if Assigned(FPhysics) then
    FPhysics.RestoreFrom(ARestore);
  FModifiedAnim := ARestore.ReadInt;
  FBaseOrigin := ARestore.ReadVec3;
  FBaseAxis := ARestore.ReadMat3;
  FPoseTime := ARestore.ReadInt;
  FRestStartTime := ARestore.ReadInt;
  FIsLoaded := ARestore.ReadBool;
  FIsActive := ARestore.ReadBool;
  if not Assigned(FSelf) then
    Exit;
  // an active figure (a ragdoll started after the spawn) drives the entity again
  if FIsActive and Assigned(FPhysics) then
  begin
    // the original clears all animations and joints here: the save of the animator (read before) already has them
    // as Start cleared them, and clearing them again at the time of the restore would change the blends of the save
    // switch to articulated figure physics: the pointer only, the state is the one of the save
    FSelf.RestorePhysics(FPhysicsReference);
    FPhysics.EnableClip;
  end;
  // the original ends with UpdateAnimation: the af pose of the animator is in its save, made by the last frame;
  // made again here at the time of the restore it changes the bytes of the next save
end;

end.
