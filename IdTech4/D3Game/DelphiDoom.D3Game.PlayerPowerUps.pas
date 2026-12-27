{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the powerups of the inventory             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.h, Player.cpp (the powerups and   }
{  powerupEndTime of idInventory, idInventory::GivePowerUp, ClearPowerUps and  }
{  their part of Save and Restore).                                            }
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
unit DelphiDoom.D3Game.PlayerPowerUps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.SaveGame.Intf;

const
  /// <summary>BERSERK of Player.h: the "type" of the item defs</summary>
  D3_POWERUP_BERSERK = 0;
  /// <summary>INVISIBILITY</summary>
  D3_POWERUP_INVISIBILITY = 1;
  /// <summary>MEGAHEALTH</summary>
  D3_POWERUP_MEGAHEALTH = 2;
  /// <summary>ADRENALINE</summary>
  D3_POWERUP_ADRENALINE = 3;
  /// <summary>MAX_POWERUPS</summary>
  D3_MAX_POWERUPS = 4;
  /// <summary>SPEED of Player.h, the first type of idPlayer::PowerUpModifier (the same value as BERSERK)</summary>
  D3_POWERUP_MODIFIER_SPEED = 0;
  /// <summary>PROJECTILE_DAMAGE</summary>
  D3_POWERUP_MODIFIER_PROJECTILE_DAMAGE = 1;
  /// <summary>MELEE_DAMAGE</summary>
  D3_POWERUP_MODIFIER_MELEE_DAMAGE = 2;
  /// <summary>MELEE_DISTANCE</summary>
  D3_POWERUP_MODIFIER_MELEE_DISTANCE = 3;

type
  /// <summary>
  ///   The powerups of idInventory: a bit for each one taken and the game time it ends. The effects belong to the
  ///   player (idPlayer::GivePowerUp, ClearPowerup).
  /// </summary>
  TD3PlayerPowerUps = class
  strict private
    FPowerUps: Integer;
    FEndTime: array[0..D3_MAX_POWERUPS - 1] of Integer;
  public
    /// <summary>
    ///   idInventory::GivePowerUp: the bit is set and the powerup ends <c>AMsec</c> after <c>ATime</c>. A duration of
    ///   0 is the <c>time</c> key of the def of the powerup in seconds (<c>ADefTime</c>, given by the player)
    /// </summary>
    procedure Give(const APowerUp, AMsec, ATime, ADefTime: Integer);
    /// <summary>The bit and the end time of idPlayer::ClearPowerup</summary>
    procedure Clear(const APowerUp: Integer);
    /// <summary>idInventory::ClearPowerUps</summary>
    procedure ClearAll;
    /// <summary>idPlayer::PowerUpActive</summary>
    function Active(const APowerUp: Integer): Boolean;
    /// <summary>powerupEndTime[ APowerUp ]</summary>
    function EndTime(const APowerUp: Integer): Integer;
    /// <summary>
    ///   idPlayer::PowerUpModifier in single player: with the berserk the speed is 1.7 times, the damage of the
    ///   projectiles 2 times, the damage of the melee 30 times and its distance 2 times; 1 otherwise. The type is one
    ///   of the <c>D3_POWERUP_MODIFIER_*</c> constants; idPlayer::DamageFeedback passes BERSERK, which is SPEED (1.7,
    ///   as the original). The healthPool of the megahealth is of the multiplayer and is not ported
    /// </summary>
    function Modifier(const AType: Integer): Single;
    /// <summary>powerups</summary>
    property Bits: Integer read FPowerUps;
    /// <summary>powerups and powerupEndTime of idInventory::Save</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

const
  MILLISECONDS_PER_SECOND = 1000;

procedure TD3PlayerPowerUps.Give(const APowerUp, AMsec, ATime, ADefTime: Integer);
var
  LMsec: Integer;
begin
  LMsec := AMsec;
  // get the duration from the .def files
  if LMsec = 0 then
    LMsec := ADefTime * MILLISECONDS_PER_SECOND;
  FPowerUps := FPowerUps or (1 shl APowerUp);
  FEndTime[APowerUp] := ATime + LMsec;
end;

procedure TD3PlayerPowerUps.Clear(const APowerUp: Integer);
begin
  FPowerUps := FPowerUps and not (1 shl APowerUp);
  FEndTime[APowerUp] := 0;
end;

procedure TD3PlayerPowerUps.ClearAll;
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_MAX_POWERUPS - 1 do
    FEndTime[LIndex] := 0;
  FPowerUps := 0;
end;

function TD3PlayerPowerUps.Active(const APowerUp: Integer): Boolean;
begin
  Result := (FPowerUps and (1 shl APowerUp)) <> 0;
end;

function TD3PlayerPowerUps.EndTime(const APowerUp: Integer): Integer;
begin
  Result := FEndTime[APowerUp];
end;

function TD3PlayerPowerUps.Modifier(const AType: Integer): Single;
const
  SPEED_MODIFIER: Single = 1.7;
  PROJECTILE_DAMAGE_MODIFIER: Single = 2.0;
  MELEE_DAMAGE_MODIFIER: Single = 30.0;
  MELEE_DISTANCE_MODIFIER: Single = 2.0;
begin
  Result := 1.0;
  if not Active(D3_POWERUP_BERSERK) then
    Exit;
  case AType of
    D3_POWERUP_MODIFIER_SPEED:
      Result := SPEED_MODIFIER;
    D3_POWERUP_MODIFIER_PROJECTILE_DAMAGE:
      Result := PROJECTILE_DAMAGE_MODIFIER;
    D3_POWERUP_MODIFIER_MELEE_DAMAGE:
      Result := MELEE_DAMAGE_MODIFIER;
    D3_POWERUP_MODIFIER_MELEE_DISTANCE:
      Result := MELEE_DISTANCE_MODIFIER;
  end;
end;

procedure TD3PlayerPowerUps.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteInt(FPowerUps);
  for LIndex := 0 to D3_MAX_POWERUPS - 1 do
    ASave.WriteInt(FEndTime[LIndex]);
end;

procedure TD3PlayerPowerUps.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  FPowerUps := ARestore.ReadInt;
  for LIndex := 0 to D3_MAX_POWERUPS - 1 do
    FEndTime[LIndex] := ARestore.ReadInt;
end;

end.
