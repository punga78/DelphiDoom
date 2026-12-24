{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the speed and the stamina of the player   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (idPlayer::AdjustSpeed: the   }
{  run with the stamina, bobFrac, the speeds given to idPhysics_Player). The   }
{  influence of level 3 slows it; the powerups (adrenaline, speed) are not     }
{  ported: never on.                                                           }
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
unit DelphiDoom.D3Game.PlayerSpeed;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerPhysics.Types;

type
  /// <summary>What idPlayer::AdjustSpeed reads of the player and of its usercmd</summary>
  TD3PlayerSpeedInput = record
    Spectating: Boolean;
    Noclip: Boolean;
    Multiplayer: Boolean;
    /// <summary>physicsObj.OnLadder</summary>
    OnLadder: Boolean;
    /// <summary>physicsObj.IsCrouching</summary>
    Crouching: Boolean;
    /// <summary>usercmd.buttons</summary>
    Buttons: Integer;
    /// <summary>usercmd.forwardmove, rightmove, upmove</summary>
    ForwardMove, RightMove, UpMove: Integer;
    /// <summary>gameLocal.msec</summary>
    Msec: Integer;
    /// <summary>influenceActive == INFLUENCE_LEVEL3: the speed is a third</summary>
    Slowed: Boolean;
  end;

  /// <summary>
  ///   The stamina of idPlayer and idPlayer::AdjustSpeed: running uses the stamina, standing still or walking gives
  ///   it back; <c>bobFrac</c> goes from 0 (walk) to 1 (run) and the speed of the physics follows
  /// </summary>
  // stile-ok: S05 il record e' l'ingresso della classe
  TD3PlayerSpeed = class
  strict private
    FSettings: TD3PlayerPhysicsSettings;
    FStamina: Single;
    FBobFrac: Single;
    FSpeed: Single;
  public
    /// <summary>The stamina at its maximum (idPlayer::Init)</summary>
    constructor Create(const ASettings: TD3PlayerPhysicsSettings);
    /// <summary>idPlayer::AdjustSpeed: the speed of the walk (the one of the crouch is <c>pm_crouchspeed</c>)</summary>
    procedure Adjust(const AInput: TD3PlayerSpeedInput);
    /// <summary>The stamina always starts at its maximum (idPlayer::Init, SpawnToPoint)</summary>
    procedure ResetStamina;
    /// <summary>pm_stamina: the maximum of the stamina (0 on a map with <c>no_stamina</c>: always running)</summary>
    procedure SetStaminaLimit(const AStamina: Single);
    /// <summary>stamina</summary>
    property Stamina: Single read FStamina write FStamina;
    /// <summary>bobFrac</summary>
    property BobFrac: Single read FBobFrac;
    /// <summary>The walk speed of the last <c>Adjust</c></summary>
    property Speed: Single read FSpeed;
    /// <summary>pm_crouchspeed</summary>
    function CrouchSpeed: Single;
    /// <summary>The part of idPlayer::Save: stamina and bobFrac, then the limit of the stamina and the speed</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

const
  // BUTTON_RUN of UsercmdGen.h
  D3_BUTTON_RUN = 1 shl 1;
  // idMath::M_MS2SEC
  D3_MS2SEC: Single = 0.001;
  D3_STAMINA_EPSILON: Single = 0.0001;
  D3_RATE_STILL: Single = 1.25;
  // the speed under an influence of level 3
  INFLUENCE_SLOW: Single = 0.33;

constructor TD3PlayerSpeed.Create(const ASettings: TD3PlayerPhysicsSettings);
begin
  inherited Create;
  FSettings := ASettings;
  FStamina := ASettings.Stamina;
end;

procedure TD3PlayerSpeed.ResetStamina;
begin
  FStamina := FSettings.Stamina;
end;

procedure TD3PlayerSpeed.SetStaminaLimit(const AStamina: Single);
begin
  FSettings.Stamina := AStamina;
end;

function TD3PlayerSpeed.CrouchSpeed: Single;
begin
  Result := FSettings.CrouchSpeed;
end;

procedure TD3PlayerSpeed.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FStamina);
  ASave.WriteFloat(FBobFrac);
  ASave.WriteFloat(FSettings.Stamina);
  ASave.WriteFloat(FSpeed);
end;

procedure TD3PlayerSpeed.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FStamina := ARestore.ReadFloat;
  FBobFrac := ARestore.ReadFloat;
  FSettings.Stamina := ARestore.ReadFloat;
  FSpeed := ARestore.ReadFloat;
end;

procedure TD3PlayerSpeed.Adjust(const AInput: TD3PlayerSpeedInput);
var
  LRate: Single;
  LPartial: Single;
begin
  if AInput.Spectating then
  begin
    FSpeed := FSettings.SpectateSpeed;
    FBobFrac := 0.0;
  end
  else if AInput.Noclip then
  begin
    FSpeed := FSettings.NoclipSpeed;
    FBobFrac := 0.0;
  end
  else if (not AInput.OnLadder) and ((AInput.Buttons and D3_BUTTON_RUN) <> 0) and
    ((AInput.ForwardMove <> 0) or (AInput.RightMove <> 0)) and (AInput.UpMove >= 0) then
  begin
    // the adrenaline is not ported
    if (not AInput.Multiplayer) and not AInput.Crouching then
      FStamina := FStamina - AInput.Msec * D3_MS2SEC;
    if FStamina < 0 then
      FStamina := 0;
    if (FSettings.Stamina = 0) or (FStamina > FSettings.StaminaThreshold) then
      FBobFrac := 1.0
    else if FSettings.StaminaThreshold <= D3_STAMINA_EPSILON then
      FBobFrac := 0.0
    else
      FBobFrac := FStamina / FSettings.StaminaThreshold;
    // the first product is kept in a float while the second cvar is read
    LPartial := FSettings.WalkSpeed * (1.0 - FBobFrac);
    FSpeed := LPartial + FSettings.RunSpeed * FBobFrac;
  end
  else
  begin
    LRate := FSettings.StaminaRate;

    // increase 25% faster when not moving
    if (AInput.ForwardMove = 0) and (AInput.RightMove = 0) and ((not AInput.OnLadder) or (AInput.UpMove = 0)) then
      LRate := LRate * D3_RATE_STILL;

    FStamina := FStamina + LRate * (AInput.Msec * D3_MS2SEC);
    if FStamina > FSettings.Stamina then
      FStamina := FSettings.Stamina;
    FSpeed := FSettings.WalkSpeed;
    FBobFrac := 0.0;
  end;
  // the speed powerup is not ported
  if AInput.Slowed then
    FSpeed := FSpeed * INFLUENCE_SLOW;
end;

end.
