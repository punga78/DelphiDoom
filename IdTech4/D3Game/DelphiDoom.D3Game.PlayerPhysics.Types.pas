{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the types of the physics of the player    }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_Player.h (pmtype_t,       }
{  waterLevel_t, playerPState_t) and the movement flags of                     }
{  game\physics\Physics_Player.cpp.                                            }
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
unit DelphiDoom.D3Game.PlayerPhysics.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

const
  /// <summary>PM_NORMAL: normal physics</summary>
  D3_PM_NORMAL = 0;
  /// <summary>PM_DEAD: no acceleration or turning, but free falling</summary>
  D3_PM_DEAD = 1;
  /// <summary>PM_SPECTATOR: flying without gravity but with collision detection</summary>
  D3_PM_SPECTATOR = 2;
  /// <summary>PM_FREEZE: stuck in place without control</summary>
  D3_PM_FREEZE = 3;
  /// <summary>PM_NOCLIP: flying without collision detection nor gravity</summary>
  D3_PM_NOCLIP = 4;

  /// <summary>WATERLEVEL_NONE</summary>
  D3_WATERLEVEL_NONE = 0;
  /// <summary>WATERLEVEL_FEET</summary>
  D3_WATERLEVEL_FEET = 1;
  /// <summary>WATERLEVEL_WAIST</summary>
  D3_WATERLEVEL_WAIST = 2;
  /// <summary>WATERLEVEL_HEAD</summary>
  D3_WATERLEVEL_HEAD = 3;

  /// <summary>PMF_DUCKED: set when ducking</summary>
  D3_PMF_DUCKED = 1;
  /// <summary>PMF_JUMPED: set when the player jumped this frame</summary>
  D3_PMF_JUMPED = 2;
  /// <summary>PMF_STEPPED_UP: set when the player stepped up this frame</summary>
  D3_PMF_STEPPED_UP = 4;
  /// <summary>PMF_STEPPED_DOWN: set when the player stepped down this frame</summary>
  D3_PMF_STEPPED_DOWN = 8;
  /// <summary>PMF_JUMP_HELD: set when jump button is held down</summary>
  D3_PMF_JUMP_HELD = 16;
  /// <summary>PMF_TIME_LAND: movementTime is time before rejump</summary>
  D3_PMF_TIME_LAND = 32;
  /// <summary>PMF_TIME_KNOCKBACK: movementTime is an air-accelerate only time</summary>
  D3_PMF_TIME_KNOCKBACK = 64;
  /// <summary>PMF_TIME_WATERJUMP: movementTime is waterjump</summary>
  D3_PMF_TIME_WATERJUMP = 128;
  /// <summary>PMF_ALL_TIMES</summary>
  D3_PMF_ALL_TIMES = D3_PMF_TIME_WATERJUMP or D3_PMF_TIME_LAND or D3_PMF_TIME_KNOCKBACK;

type
  /// <summary>playerPState_t: the state of the player physics that a savegame keeps</summary>
  TD3PlayerPState = record
    Origin: TIdVec3;
    Velocity: TIdVec3;
    LocalOrigin: TIdVec3;
    PushVelocity: TIdVec3;
    StepUp: Single;
    MovementType: Integer;
    MovementFlags: Integer;
    MovementTime: Integer;
  end;

  /// <summary>The moves of usercmd_t that the physics of the player reads (signed chars of -127..127)</summary>
  TD3PlayerMoveCmd = record
    ForwardMove: Integer;
    RightMove: Integer;
    UpMove: Integer;
  end;

  /// <summary>
  ///   The cvars of the box of the player (game\gamesys\SysCvar.cpp) with their defaults: the cvars are not
  ///   registered (a <c>set</c> of the console changes nothing); <c>pm_usecylinder</c> is always 0 (a box)
  /// </summary>
  TD3PlayerPhysicsSettings = record
    /// <summary>pm_normalheight, pm_crouchheight, pm_deadheight</summary>
    NormalHeight, CrouchHeight, DeadHeight: Single;
    /// <summary>pm_bboxwidth, pm_spectatebbox</summary>
    BoxWidth, SpectateBox: Single;
    /// <summary>pm_stepsize, pm_jumpheight</summary>
    StepSize, JumpHeight: Single;
    /// <summary>pm_walkspeed, pm_runspeed, pm_crouchspeed, pm_noclipspeed, pm_spectatespeed</summary>
    WalkSpeed, RunSpeed, CrouchSpeed, NoclipSpeed, SpectateSpeed: Single;
    /// <summary>pm_stamina, pm_staminathreshold, pm_staminarate</summary>
    Stamina, StaminaThreshold, StaminaRate: Single;
    /// <summary>The defaults of SysCvar.cpp</summary>
    class function Defaults: TD3PlayerPhysicsSettings; static;
  end;

implementation

class function TD3PlayerPhysicsSettings.Defaults: TD3PlayerPhysicsSettings;
begin
  Result.NormalHeight := 74;
  Result.CrouchHeight := 38;
  Result.DeadHeight := 20;
  Result.BoxWidth := 32;
  Result.SpectateBox := 32;
  Result.StepSize := 16;
  Result.JumpHeight := 48;
  Result.WalkSpeed := 140;
  Result.RunSpeed := 220;
  Result.CrouchSpeed := 80;
  Result.NoclipSpeed := 200;
  Result.SpectateSpeed := 450;
  Result.Stamina := 24;
  Result.StaminaThreshold := 45;
  Result.StaminaRate := 0.75;
end;

end.
