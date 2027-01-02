{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the movement state of idAI                }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h (moveCommand_t, moveStatus_t    }
{  and idMoveState).                                                           }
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
unit DelphiDoom.D3Game.AI.Move.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity;

type
  /// <summary>moveCommand_t; the commands before <c>ToEnemy</c> do not change the position</summary>
  TD3MoveCommand = (None, FaceEnemy, FaceEntity, ToEnemy, ToEnemyHeight, ToEntity, OutOfRange, ToAttackPosition,
    ToCover, ToPosition, ToPositionDirect, SlideToPosition, Wander);

  /// <summary>moveStatus_t, with the values the scripts read from <c>moveStatus</c></summary>
  TD3MoveStatus = (Done, Moving, Waiting, DestinationNotFound, DestinationUnreachable, BlockedByWall,
    BlockedByObject, BlockedByEnemy, BlockedByMonster);

  /// <summary>moveType_t, with the values the scripts give to <c>setMoveType</c></summary>
  TD3MoveType = (Dead, Anim, Slide, Fly, Static);

  /// <summary>idMoveState, the fields the ported commands use</summary>
  TD3MoveState = record
    Command: TD3MoveCommand;
    Status: TD3MoveStatus;
    Destination: TIdVec3;
    GoalEntity: TD3EntityPtr;
    GoalEntityOrigin: TIdVec3;
    ToAreaNum: Integer;
    StartTime: Integer;
    /// <summary>idMoveState::duration: how long the slide of MOVE_SLIDE_TO_POSITION takes, in milliseconds</summary>
    Duration: Integer;
    Speed: Single;
    /// <summary>idMoveState::range: how far from the entity MOVE_OUT_OF_RANGE goes</summary>
    Range: Single;
    BlockTime: Integer;
    MoveType: TD3MoveType;
    /// <summary>What the avoidance found in the way in this frame</summary>
    Obstacle: TD3EntityPtr;
    /// <summary>idMoveState::wanderYaw: the direction in degrees the AI wanders in</summary>
    WanderYaw: Single;
    /// <summary>idMoveState::nextWanderTime: when to pick a new direction</summary>
    NextWanderTime: Integer;
    /// <summary>idMoveState::moveDir: the unit direction of the wandering</summary>
    MoveDir: TIdVec3;
    /// <summary>idMoveState::anim: the attack animation of MOVE_TO_ATTACK_POSITION</summary>
    Anim: Integer;
  end;

implementation

end.
