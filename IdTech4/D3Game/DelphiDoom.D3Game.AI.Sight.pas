{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the sight of the AIs                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor::CheckFOV,            }
{  idActor::CanSee) and game\ai\AI.cpp (idAI::ReactionTo).                     }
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
unit DelphiDoom.D3Game.AI.Sight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AI.Sight.Intf;

type
  /// <summary>
  ///   What an actor sees: the field of view (infinite in height), the line of sight from its eyes that only opaque
  ///   things block, and how an AI reacts to another actor
  /// </summary>
  TD3AISight = class sealed
  public
    /// <summary>
    ///   idActor::CheckFOV: the point is in the field of view, measured on the plane across the gravity (a field of
    ///   view of 360 degrees sees everything)
    /// </summary>
    class function CheckFov(const AEye: TD3SightEye; const APosition: TIdVec3): Boolean; static;
    /// <summary>
    ///   idActor::CanSee: not hidden, in the field of view if asked, and the trace from the eyes to its eyes (its
    ///   origin if it is not an actor) is free or ends on it
    /// </summary>
    class function CanSee(const AWorld: ID3SightWorld; const AEye: TD3SightEye; const ATarget: TD3SightActor;
      const AUseFov: Boolean): Boolean; static;
    /// <summary>
    ///   idAI::ReactionTo: the <c>D3_ATTACK_*</c> flags; actors of another team are fought, a team mate of a
    ///   lower rank only when it hurts
    /// </summary>
    class function ReactionTo(const AEye: TD3SightEye; const ATarget: TD3SightActor): Integer; static;
  end;

implementation

uses
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Missile.Intf;

const
  // MASK_OPAQUE of Game_local.h
  MASK_OPAQUE = CONTENTS_OPAQUE;

class function TD3AISight.CheckFov(const AEye: TD3SightEye; const APosition: TIdVec3): Boolean;
var
  LDelta: TIdVec3;
  LDot: Single;
begin
  if AEye.FovDot = 1.0 then
    Exit(True);
  LDelta := APosition - AEye.EyePosition;
  // infinite vertical vision, so project it onto our orientation plane
  LDelta := LDelta - AEye.GravityNormal * (AEye.GravityNormal * LDelta);
  LDelta.Normalize;
  LDot := AEye.Forward * LDelta;
  Result := LDot >= AEye.FovDot;
end;

class function TD3AISight.CanSee(const AWorld: ID3SightWorld; const AEye: TD3SightEye;
  const ATarget: TD3SightActor; const AUseFov: Boolean): Boolean;
var
  LToPosition: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  if ATarget.Hidden then
    Exit(False);
  if ATarget.IsActor then
    LToPosition := ATarget.EyePosition
  else
    LToPosition := ATarget.Origin;
  if AUseFov and not CheckFov(AEye, LToPosition) then
    Exit(False);
  LTrace := AWorld.TracePoint(AEye.EyePosition, LToPosition, MASK_OPAQUE, AEye.Entity);
  Result := (LTrace.Fraction >= 1.0) or (Assigned(LTrace.Entity) and (LTrace.Entity = ATarget.Entity));
end;

class function TD3AISight.ReactionTo(const AEye: TD3SightEye; const ATarget: TD3SightActor): Integer;
begin
  // ignore hidden entities
  if ATarget.Hidden then
    Exit(D3_ATTACK_IGNORE);
  if not ATarget.IsActor then
    Exit(D3_ATTACK_IGNORE);
  // ignore players in noclip mode
  if ATarget.IsPlayer and ATarget.NoClip then
    Exit(D3_ATTACK_IGNORE);
  // actors on different teams will always fight each other
  if ATarget.Team <> AEye.Team then
  begin
    // don't attack on sight when attacker is notargeted
    if ATarget.NoTarget then
      Exit(D3_ATTACK_ON_DAMAGE or D3_ATTACK_ON_ACTIVATE);
    Exit(D3_ATTACK_ON_SIGHT or D3_ATTACK_ON_DAMAGE or D3_ATTACK_ON_ACTIVATE);
  end;
  // monsters will fight when attacked by lower ranked monsters; rank 0 never fights back
  if (AEye.Rank <> 0) and (ATarget.Rank < AEye.Rank) then
    Exit(D3_ATTACK_ON_DAMAGE);
  // don't fight back
  Result := D3_ATTACK_IGNORE;
end;

end.
