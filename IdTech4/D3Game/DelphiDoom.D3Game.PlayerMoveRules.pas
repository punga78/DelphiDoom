{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - how idPlayer::Move sets up its physics    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the block of idPlayer::Move  }
{  from "set physics variables" to SetPlayerInput: the heights of the step     }
{  and of the jump, the contents, the movement type and the clip mask).        }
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
unit DelphiDoom.D3Game.PlayerMoveRules;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.PlayerPhysics.Types;

type
  /// <summary>What the block of idPlayer::Move reads of the player and of the game</summary>
  TD3PlayerMoveState = record
    Noclip: Boolean;
    Spectating: Boolean;
    Health: Integer;
    /// <summary>
    ///   gameLocal.inCinematic, gameLocal.GetCamera(), privateCameraView or an influence of level 2: the player is
    ///   frozen
    /// </summary>
    Frozen: Boolean;
  end;

  /// <summary>The block of idPlayer::Move that sets up idPhysics_Player before RunPhysics</summary>
  // stile-ok: S05 il record e' l'ingresso della classe
  TD3PlayerMoveRules = class sealed
  public
    /// <summary>
    ///   The heights of <c>pm_stepsize</c> and <c>pm_jumpheight</c>, then the contents and the movement type
    ///   (noclip, spectator, dead, frozen, normal) and the clip mask
    /// </summary>
    class procedure Apply(const APhysics: TD3PhysicsPlayer; const ASettings: TD3PlayerPhysicsSettings;
      const AState: TD3PlayerMoveState); static;
  end;

implementation

uses
  DelphiDoom.Collision.Types;

const
  MASK_PLAYERSOLID = CONTENTS_SOLID or CONTENTS_PLAYERCLIP or CONTENTS_BODY;
  MASK_DEADSOLID = CONTENTS_SOLID or CONTENTS_PLAYERCLIP;

class procedure TD3PlayerMoveRules.Apply(const APhysics: TD3PhysicsPlayer; const ASettings: TD3PlayerPhysicsSettings;
  const AState: TD3PlayerMoveState);
begin
  // set physics variables
  APhysics.SetMaxStepHeight(ASettings.StepSize);
  APhysics.SetMaxJumpHeight(ASettings.JumpHeight);

  if AState.Noclip then
  begin
    APhysics.SetContents(0);
    APhysics.SetMovementType(D3_PM_NOCLIP);
  end
  else if AState.Spectating then
  begin
    APhysics.SetContents(0);
    APhysics.SetMovementType(D3_PM_SPECTATOR);
  end
  else if AState.Health <= 0 then
  begin
    APhysics.SetContents(CONTENTS_CORPSE or CONTENTS_MONSTERCLIP);
    APhysics.SetMovementType(D3_PM_DEAD);
  end
  else if AState.Frozen then
  begin
    APhysics.SetContents(CONTENTS_BODY);
    APhysics.SetMovementType(D3_PM_FREEZE);
  end
  else
  begin
    APhysics.SetContents(CONTENTS_BODY);
    APhysics.SetMovementType(D3_PM_NORMAL);
  end;

  if AState.Spectating or (AState.Health <= 0) then
    APhysics.SetClipMask(MASK_DEADSOLID)
  else
    APhysics.SetClipMask(MASK_PLAYERSOLID);
  // g_debugMove (SetDebugLevel) is not ported
end;

end.
