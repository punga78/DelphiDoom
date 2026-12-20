{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the animations of the player read    }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerAnimation.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles;

type
  /// <summary>What idPlayer::AdjustBodyAngles reads of the player, its physics and its usercmd</summary>
  TD3PlayerBodyInput = record
    /// <summary>health</summary>
    Health: Integer;
    /// <summary>physicsObj.HasGroundContacts</summary>
    HasGroundContacts: Boolean;
    /// <summary>physicsObj.IsCrouching</summary>
    IsCrouching: Boolean;
    /// <summary>usercmd.forwardmove</summary>
    ForwardMove: Integer;
    /// <summary>usercmd.rightmove</summary>
    RightMove: Integer;
    /// <summary>viewAngles</summary>
    ViewAngles: TIdAngles;
  end;

  /// <summary>What idPlayer::AdjustBodyAngles writes: the turn flags, the legs and the blends of the pitch</summary>
  TD3PlayerBodyPose = record
    /// <summary>False when the player is dead (health below 0): nothing else is written</summary>
    Adjusted: Boolean;
    /// <summary>AI_TURN_LEFT</summary>
    TurnLeft: Boolean;
    /// <summary>AI_TURN_RIGHT</summary>
    TurnRight: Boolean;
    /// <summary>legsYaw, the axis of the hip joint (JOINTMOD_WORLD)</summary>
    LegsYaw: Single;
    /// <summary>The weights of the synced anims 0, 1 and 2 of the torso and the legs</summary>
    DownBlend, ForwardBlend, UpBlend: Single;
  end;

  /// <summary>What idPlayer::UpdateConditions reads</summary>
  TD3PlayerConditionInput = record
    /// <summary>physicsObj.GetLinearVelocity() - physicsObj.GetPushedLinearVelocity()</summary>
    Velocity: TIdVec3;
    /// <summary>viewAxis</summary>
    ViewAxis: TIdMat3;
    /// <summary>xyspeed (of idPlayer::BobCycle)</summary>
    XySpeed: Single;
    /// <summary>usercmd.forwardmove, rightmove, buttons</summary>
    ForwardMove, RightMove, Buttons: Integer;
    /// <summary>AI_ONGROUND as the script object has it</summary>
    OnGround: Boolean;
    /// <summary>health</summary>
    Health: Integer;
    /// <summary>gameLocal.time and lastDmgTime</summary>
    Time, LastDamageTime: Integer;
    /// <summary>influenceActive (the influences are not ported: false)</summary>
    InfluenceActive: Boolean;
    /// <summary>pm_stamina, pm_staminathreshold, stamina</summary>
    StaminaCVar, StaminaThreshold, Stamina: Single;
  end;

  /// <summary>What idPlayer::UpdateConditions writes in the script object</summary>
  TD3PlayerConditions = record
    /// <summary>AI_FORWARD, AI_BACKWARD, AI_STRAFE_LEFT, AI_STRAFE_RIGHT, AI_RUN, AI_DEAD</summary>
    Forward, Backward, StrafeLeft, StrafeRight, Run, Dead: Boolean;
  end;

  /// <summary>The counts of the animations of the player (the summary of Doom3 -headless; not of the original)
  /// </summary>
  TD3PlayerAnimationStats = record
    /// <summary>animState on the torso and on the legs that found their function</summary>
    TorsoStates, LegsStates: Integer;
    /// <summary>playAnim, playCycle and idleAnim with an animation, on the torso and on the legs</summary>
    TorsoAnims, LegsAnims: Integer;
    /// <summary>The frames whose turn flags were set by AdjustBodyAngles</summary>
    Turns: Integer;
  end;

implementation

end.
