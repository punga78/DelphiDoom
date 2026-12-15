{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - types of the articulated figures          }
{                                                                              }
{  Port of Doom 3 (id Software): game\AF.h (jointConversion_t),                }
{  game\physics\Physics_AF.h and Physics_AF.cpp (constraintType_t,             }
{  AFBodyPState_t, the constants at the top of Physics_AF.cpp) and the af_*    }
{  cvars of game\gamesys\SysCvar.cpp that idPhysics_AF reads.                  }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt). The repository as a whole is    }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Vec6,
  DelphiDoom.Models.Anim.Blend.Types;

const
  /// <summary>ERROR_REDUCTION: the part of the position error of a joint removed per second</summary>
  D3_AF_ERROR_REDUCTION: Single = 0.5;
  /// <summary>ERROR_REDUCTION_MAX: the largest correction of a joint</summary>
  D3_AF_ERROR_REDUCTION_MAX: Single = 256.0;
  /// <summary>LIMIT_ERROR_REDUCTION: the same for the limits</summary>
  D3_AF_LIMIT_ERROR_REDUCTION: Single = 0.3;
  /// <summary>LCP_EPSILON: the default softness of a row</summary>
  D3_AF_LCP_EPSILON: Single = 1E-7;
  /// <summary>LIMIT_LCP_EPSILON: the softness of a limit</summary>
  D3_AF_LIMIT_LCP_EPSILON: Single = 1E-4;
  /// <summary>CONTACT_LCP_EPSILON: the softness of a contact</summary>
  D3_AF_CONTACT_LCP_EPSILON: Single = 1E-6;
  /// <summary>CENTER_OF_MASS_EPSILON</summary>
  D3_AF_CENTER_OF_MASS_EPSILON: Single = 1E-4;
  /// <summary>NO_MOVE_TIME</summary>
  D3_AF_NO_MOVE_TIME: Single = 1.0;
  /// <summary>NO_MOVE_TRANSLATION_TOLERANCE</summary>
  D3_AF_NO_MOVE_TRANSLATION_TOLERANCE: Single = 10.0;
  /// <summary>NO_MOVE_ROTATION_TOLERANCE</summary>
  D3_AF_NO_MOVE_ROTATION_TOLERANCE: Single = 10.0;
  /// <summary>MIN_MOVE_TIME</summary>
  D3_AF_MIN_MOVE_TIME: Single = -1.0;
  /// <summary>MAX_MOVE_TIME</summary>
  D3_AF_MAX_MOVE_TIME: Single = -1.0;
  /// <summary>IMPULSE_THRESHOLD: a smaller impulse does not move the figure</summary>
  D3_AF_IMPULSE_THRESHOLD: Single = 500.0;
  /// <summary>SUSPEND_LINEAR_VELOCITY</summary>
  D3_AF_SUSPEND_LINEAR_VELOCITY: Single = 10.0;
  /// <summary>SUSPEND_ANGULAR_VELOCITY</summary>
  D3_AF_SUSPEND_ANGULAR_VELOCITY: Single = 15.0;
  /// <summary>SUSPEND_LINEAR_ACCELERATION (the original uses it for the angular acceleration too)</summary>
  D3_AF_SUSPEND_LINEAR_ACCELERATION: Single = 20.0;
  /// <summary>The distance at which the contacts of a body are searched (idPhysics_AF::EvaluateContacts)</summary>
  D3_AF_CONTACT_DEPTH: Single = 2.0;
  /// <summary>The most contacts of a body per step</summary>
  D3_AF_MAX_BODY_CONTACTS = 10;

type
  /// <summary>jointConversion_t: the body that modifies a joint of the skeleton and the transform between them</summary>
  TD3AFJointMod = record
    /// <summary>The id of the body</summary>
    BodyId: Integer;
    /// <summary>The joint this body modifies</summary>
    JointHandle: Integer;
    /// <summary>Modify the axis, the origin or both</summary>
    JointMod: TAnimAfJointModType;
    /// <summary>The origin of the body relative to the joint</summary>
    JointBodyOrigin: TIdVec3;
    /// <summary>The axis of the body relative to the joint</summary>
    JointBodyAxis: TIdMat3;
  end;

  /// <summary>constraintType_t</summary>
  TD3AFConstraintKind = (afcInvalid, afcFixed, afcBallAndSocketJoint, afcUniversalJoint, afcHinge, afcHingeSteering,
    afcSlider, afcCylindricalJoint, afcLine, afcPlane, afcSpring, afcContact, afcFriction, afcConeLimit,
    afcPyramidLimit, afcSuspension);

  /// <summary>AFBodyPState_t: the physics state of a body</summary>
  TD3AFBodyState = record
    /// <summary>The position in the world</summary>
    WorldOrigin: TIdVec3;
    /// <summary>The axis at the origin</summary>
    WorldAxis: TIdMat3;
    /// <summary>The linear (0..2) and angular (3..5) velocity</summary>
    SpatialVelocity: TIdVec6;
    /// <summary>The external force (0..2) and torque (3..5)</summary>
    ExternalForce: TIdVec6;
  end;

  /// <summary>A state of a body that can be changed in place</summary>
  PD3AFBodyState = ^TD3AFBodyState;

  /// <summary>The af_* cvars that the simulation reads (game\gamesys\SysCvar.cpp)</summary>
  TD3AFSettings = record
    /// <summary>af_useLinearTime: trees of primary constraints</summary>
    UseLinearTime: Boolean;
    /// <summary>af_useImpulseFriction: contact friction by impulses</summary>
    UseImpulseFriction: Boolean;
    /// <summary>af_useJointImpulseFriction: joint friction by impulses</summary>
    UseJointImpulseFriction: Boolean;
    /// <summary>af_useSymmetry: the matrix of the auxiliary constraints is symmetric</summary>
    UseSymmetry: Boolean;
    /// <summary>af_skipSelfCollision</summary>
    SkipSelfCollision: Boolean;
    /// <summary>af_skipLimits</summary>
    SkipLimits: Boolean;
    /// <summary>af_skipFriction</summary>
    SkipFriction: Boolean;
    /// <summary>af_forceFriction: a positive value replaces the friction of the joints</summary>
    ForceFriction: Single;
    /// <summary>af_maxLinearVelocity (per step)</summary>
    MaxLinearVelocity: Single;
    /// <summary>af_maxAngularVelocity (per step)</summary>
    MaxAngularVelocity: Single;
    /// <summary>af_timeScale</summary>
    TimeScale: Single;
    /// <summary>af_jointFrictionScale (0: the scale of the figure)</summary>
    JointFrictionScale: Single;
    /// <summary>af_contactFrictionScale (0: the scale of the figure)</summary>
    ContactFrictionScale: Single;
    /// <summary>af_testSolid: the bodies of a ragdoll that start in solid are pushed out</summary>
    TestSolid: Boolean;
    /// <summary>The defaults of SysCvar.cpp</summary>
    class function Defaults: TD3AFSettings; static;
  end;

implementation

{ TD3AFSettings }

class function TD3AFSettings.Defaults: TD3AFSettings;
begin
  Result.UseLinearTime := True;
  Result.UseImpulseFriction := False;
  Result.UseJointImpulseFriction := False;
  Result.UseSymmetry := True;
  Result.SkipSelfCollision := False;
  Result.SkipLimits := False;
  Result.SkipFriction := False;
  Result.ForceFriction := -1.0;
  Result.MaxLinearVelocity := 128.0;
  Result.MaxAngularVelocity := 1.57;
  Result.TimeScale := 1.0;
  Result.JointFrictionScale := 0.0;
  Result.ContactFrictionScale := 0.0;
  Result.TestSolid := True;
end;

end.
