{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the health pool of the player             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the members healthPool,      }
{  nextHealthPulse and healthPulse of idPlayer, GiveHealthPool, the health     }
{  pulse of UpdatePowerUps and their part of Save and Restore).                }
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
unit DelphiDoom.D3Game.PlayerHealthPool;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The health that the player gets over time (the kill of the soul cube): <c>Give</c> adds to the pool, at most
  ///   what is missing to the maximum health; <c>Pulse</c> moves up to 5 points a pulse from the pool to the health,
  ///   one pulse every 333 ms; a pulse is shown by the hud at its next update (<c>TakePulse</c>).
  /// </summary>
  TD3PlayerHealthPool = class
  strict private
    FHealthPool: Single;
    FNextHealthPulse: Integer;
    FHealthPulse: Boolean;
  public
    /// <summary>
    ///   idPlayer::GiveHealthPool: nothing for a dead player; with health above 0 the pool grows by <c>AAmount</c>, up
    ///   to <c>AMaxHealth - AHealth</c>, and the next pulse is now
    /// </summary>
    procedure Give(const AAmount: Single; const ADead: Boolean; const AHealth, AMaxHealth, ATime: Integer);
    /// <summary>
    ///   The pulse of idPlayer::UpdatePowerUps: with a pool, after the time of the pulse, alive and with health, up to
    ///   5 points go into <c>AHealth</c> (not over the maximum, which empties the pool); true when it pulsed
    /// </summary>
    function Pulse(var AHealth: Integer; const ADead: Boolean; const AMaxHealth, ATime: Integer): Boolean;
    /// <summary>healthPulse for the hud: true once after a pulse</summary>
    function TakePulse: Boolean;
    /// <summary>Spawn and the respawn: no pool</summary>
    procedure Clear;
    /// <summary>idPlayer::Save for this part: healthPool, nextHealthPulse, healthPulse</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>healthPool</summary>
    property HealthPool: Single read FHealthPool;
    /// <summary>nextHealthPulse</summary>
    property NextHealthPulse: Integer read FNextHealthPulse;
    /// <summary>healthPulse: a pulse that the hud has not shown yet</summary>
    property HealthPulse: Boolean read FHealthPulse;
  end;

implementation

const
  // HEALTHPULSE_TIME
  HEALTH_PULSE_TIME = 333;
  // the most health a pulse gives
  PULSE_AMOUNT = 5;

procedure TD3PlayerHealthPool.Give(const AAmount: Single; const ADead: Boolean; const AHealth, AMaxHealth,
  ATime: Integer);
begin
  if ADead then
    Exit;
  if AHealth > 0 then
  begin
    FHealthPool := FHealthPool + AAmount;
    if FHealthPool > AMaxHealth - AHealth then
      FHealthPool := AMaxHealth - AHealth;
    FNextHealthPulse := ATime;
  end;
end;

function TD3PlayerHealthPool.Pulse(var AHealth: Integer; const ADead: Boolean; const AMaxHealth,
  ATime: Integer): Boolean;
var
  LAmount: Integer;
begin
  Result := False;
  if (FHealthPool = 0) or (ATime <= FNextHealthPulse) or ADead or (AHealth <= 0) then
    Exit;
  // int amt = ( healthPool > 5 ) ? 5 : healthPool: the float is truncated
  if FHealthPool > PULSE_AMOUNT then
    LAmount := PULSE_AMOUNT
  else
    LAmount := Trunc(FHealthPool);
  AHealth := AHealth + LAmount;
  if AHealth > AMaxHealth then
  begin
    AHealth := AMaxHealth;
    FHealthPool := 0;
  end
  else
    FHealthPool := FHealthPool - LAmount;
  FNextHealthPulse := ATime + HEALTH_PULSE_TIME;
  FHealthPulse := True;
  Result := True;
end;

function TD3PlayerHealthPool.TakePulse: Boolean;
begin
  Result := FHealthPulse;
  FHealthPulse := False;
end;

procedure TD3PlayerHealthPool.Clear;
begin
  FHealthPool := 0.0;
  FNextHealthPulse := 0;
  FHealthPulse := False;
end;

procedure TD3PlayerHealthPool.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FHealthPool);
  ASave.WriteInt(FNextHealthPulse);
  ASave.WriteBool(FHealthPulse);
end;

procedure TD3PlayerHealthPool.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FHealthPool := ARestore.ReadFloat;
  FNextHealthPulse := ARestore.ReadInt;
  FHealthPulse := ARestore.ReadBool;
end;

end.
