{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the dead AI in the summary            }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.DeadActorsSummary;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   One line of the summary of <c>Doom3 -headless</c> for every AI that is dead at the end: its health, the state of
  ///   its script, whether it still thinks, whether its figure (ragdoll) runs and is at rest, where it is. No dead AI
  ///   gives no line: the summary of a map where nobody dies does not change.
  /// </summary>
  TD3DeadActorsSummary = class sealed
  public
    /// <summary>The lines, in the order of the entity numbers</summary>
    class function Lines(const AGame: TD3GameLocal): TArray<string>; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.AF;

const
  SDeadLine = 'dead ai %s: health %d, state %s, thinking %d, ragdoll %s (origin %s %s %s)';
  SNoRagdoll = 'none';
  SRagdollAtRest = 'at rest';
  SRagdollMoving = 'moving';
  SRagdollStopped = 'not running';

// two decimals: x87 and SSE can differ in the last bit of a float
function Round2(const AValue: Single): string;
begin
  Result := FormatFloat('0.00', AValue, TFormatSettings.Invariant);
end;

function RagdollText(const AAI: TD3AI): string;
var
  LRagdoll: TD3AF;
begin
  LRagdoll := AAI.Ragdoll;
  if not Assigned(LRagdoll) then
    Result := SNoRagdoll
  else if not LRagdoll.IsActive then
    Result := SRagdollStopped
  else if LRagdoll.Physics.IsAtRest then
    Result := SRagdollAtRest
  else
    Result := SRagdollMoving;
end;

class function TD3DeadActorsSummary.Lines(const AGame: TD3GameLocal): TArray<string>;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LAI: TD3AI;
  LOrigin: TIdVec3;
begin
  Result := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AGame.Entities[LNumber];
    if not (LEntity is TD3AI) then
      Continue;
    LAI := TD3AI(LEntity);
    if LAI.Health > 0 then
      Continue;
    LOrigin := LAI.GetPhysics.GetOrigin;
    Result := Result + [Format(SDeadLine, [string(LAI.GetName), LAI.Health, string(LAI.ScriptState),
      Ord((LAI.ThinkFlags and D3_TH_THINK) <> 0), RagdollText(LAI), Round2(LOrigin.X), Round2(LOrigin.Y),
      Round2(LOrigin.Z)])];
  end;
end;

end.
