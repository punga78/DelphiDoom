{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the conditions of the player script       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (idPlayer::UpdateConditions). }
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
unit DelphiDoom.D3Game.PlayerConditions;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.PlayerAnimation.Types;

type
  /// <summary>idPlayer::UpdateConditions: where the legs go, run and dead, from the velocity and the usercmd</summary>
  TD3PlayerConditionRules = class sealed
  public
    /// <summary>The flags of the script object after idPlayer::UpdateConditions</summary>
    class function Evaluate(const AInput: TD3PlayerConditionInput): TD3PlayerConditions; static;
  end;

implementation

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.PlayerView.Types;

const
  // the float literals of the original
  WALK_SPEED_LIMIT: Single = 20.01;
  // gameLocal.time - lastDmgTime < 500: the legs follow the velocity of a push
  DAMAGE_PUSH_TIME = 500;

class function TD3PlayerConditionRules.Evaluate(const AInput: TD3PlayerConditionInput): TD3PlayerConditions;
var
  LForwardSpeed, LSideSpeed: Single;
begin
  // under an influence the four directions stay false
  Result := Default(TD3PlayerConditions);
  if (not AInput.InfluenceActive) and (AInput.Time - AInput.LastDamageTime < DAMAGE_PUSH_TIME) then
  begin
    LForwardSpeed := AInput.Velocity * AInput.ViewAxis.Rows[0];
    LSideSpeed := AInput.Velocity * AInput.ViewAxis.Rows[1];
    Result.Forward := AInput.OnGround and (LForwardSpeed > WALK_SPEED_LIMIT);
    Result.Backward := AInput.OnGround and (LForwardSpeed < -WALK_SPEED_LIMIT);
    Result.StrafeLeft := AInput.OnGround and (LSideSpeed > WALK_SPEED_LIMIT);
    Result.StrafeRight := AInput.OnGround and (LSideSpeed < -WALK_SPEED_LIMIT);
  end
  else if (not AInput.InfluenceActive) and (AInput.XySpeed > D3_MIN_BOB_SPEED) then
  begin
    Result.Forward := AInput.OnGround and (AInput.ForwardMove > 0);
    Result.Backward := AInput.OnGround and (AInput.ForwardMove < 0);
    Result.StrafeLeft := AInput.OnGround and (AInput.RightMove < 0);
    Result.StrafeRight := AInput.OnGround and (AInput.RightMove > 0);
  end;
  Result.Run := ((AInput.Buttons and BUTTON_RUN) <> 0) and
    ((AInput.StaminaCVar = 0) or (AInput.Stamina > AInput.StaminaThreshold));
  Result.Dead := AInput.Health <= 0;
end;

end.
