{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the AIs that fight, in the summary   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.AICombatSummary;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   One line of the summary of <c>Doom3 -headless</c> for every AI that has an enemy at the end: the state of its
  ///   script, the enemy, the move, how far from the enemy it was spawned and is now, the projectiles it launched.
  ///   An AI without an enemy gives no line: the summary of a map where nobody fights does not change.
  /// </summary>
  TD3AICombatSummary = class sealed
  public
    /// <summary>The lines, in the order of the entity numbers</summary>
    class function Lines(const AGame: TD3GameLocal): TArray<string>; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI;

const
  SAiLine = 'ai %s: state %s, enemy %s, move %d, %s from the enemy at the spawn and %s now (origin %s %s %s), ' +
    '%d projectiles launched';
  SOriginKey = 'origin';

// two decimals: x87 and SSE can differ in the last bit of a float
function Round2(const AValue: Single): string;
begin
  Result := FormatFloat('0.00', AValue, TFormatSettings.Invariant);
end;

class function TD3AICombatSummary.Lines(const AGame: TD3GameLocal): TArray<string>;
var
  LNumber, LLaunched: Integer;
  LEntity: TD3Entity;
  LAI: TD3AI;
  LEnemy: TObject;
  LEnemyOrigin, LOrigin, LSpawnOrigin: TIdVec3;
begin
  Result := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AGame.Entities[LNumber];
    if not (LEntity is TD3AI) then
      Continue;
    LAI := TD3AI(LEntity);
    if not Assigned(LAI.Enemy) then
      Continue;
    LEnemy := LAI.Enemy.GetEnemy;
    if not (LEnemy is TD3Entity) then
      Continue;
    LEnemyOrigin := TD3Entity(LEnemy).GetPhysics.GetOrigin;
    LOrigin := LAI.GetPhysics.GetOrigin;
    LSpawnOrigin := LAI.SpawnArgs.GetVector(SOriginKey, '0 0 0');
    LLaunched := 0;
    if Assigned(LAI.Missile) then
      LLaunched := LAI.Missile.Launched;
    Result := Result + [Format(SAiLine, [string(LAI.GetName), string(LAI.ScriptState),
      string(TD3Entity(LEnemy).GetName), Ord(LAI.Movement.State.Command),
      Round2((LEnemyOrigin - LSpawnOrigin).Length), Round2((LEnemyOrigin - LOrigin).Length), Round2(LOrigin.X),
      Round2(LOrigin.Y), Round2(LOrigin.Z), LLaunched])];
  end;
end;

end.
