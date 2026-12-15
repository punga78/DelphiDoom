{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - an AI pushes what is in its way           }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::KickObstacles).         }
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
unit DelphiDoom.D3Game.AI.Kick;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Physics.Monster;

type
  /// <summary>
  ///   idAI::KickObstacles: gives a push to the pushable moveables around an AI in the direction it goes, and a
  ///   push of its own to the entity that is known to be in the way.
  /// </summary>
  TD3AIKick = class
  strict private
    FGame: ID3EntityGame;
    FSelf: TD3Entity;
    FPhysics: TD3PhysicsMonster;
    FModels: TList<TD3ClipModel>;
    procedure Push(const AEntity: TD3Entity; const AForce: Single);
  public
    /// <summary>An idMoveable whose physics can be pushed</summary>
    class function IsPushable(const AEntity: TD3Entity): Boolean; static;
    /// <summary>The kicks of one AI; nothing is owned</summary>
    /// <param name="AGame">the game, for the clip and the random numbers</param>
    /// <param name="ASelf">the AI, which does not kick itself</param>
    /// <param name="APhysics">the monster physics of the AI</param>
    constructor Create(const AGame: ID3EntityGame; const ASelf: TD3Entity; const APhysics: TD3PhysicsMonster);
    /// <summary>Frees the list of the queries</summary>
    destructor Destroy; override;
    /// <summary>idAI::KickObstacles</summary>
    /// <param name="ADirection">where the AI goes</param>
    /// <param name="AForce">the force, multiplied by the mass of what is pushed</param>
    /// <param name="AAlwaysKick">the entity that is pushed whatever the clip says; nil for none</param>
    procedure KickObstacles(const ADirection: TIdVec3; const AForce: Single; const AAlwaysKick: TD3Entity);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.PhysicsRigidBody,
  DelphiDoom.D3Game.Physics.Impact.Intf;

const
  // the box of the search is moved this far along the direction and grown by the margin
  D3_KICK_REACH: Single = 32.0;
  D3_KICK_MARGIN: Single = 8.0;
  D3_KICK_LIFT: Single = 0.5;
  D3_KICK_SIDE: Single = 0.5;

constructor TD3AIKick.Create(const AGame: ID3EntityGame; const ASelf: TD3Entity;
  const APhysics: TD3PhysicsMonster);
begin
  inherited Create;
  FGame := AGame;
  FSelf := ASelf;
  FPhysics := APhysics;
  FModels := TList<TD3ClipModel>.Create;
end;

destructor TD3AIKick.Destroy;
begin
  FreeAndNil(FModels);
  inherited Destroy;
end;

class function TD3AIKick.IsPushable(const AEntity: TD3Entity): Boolean;
begin
  Result := (AEntity is TD3Moveable) and (AEntity.GetPhysics is TD3PhysicsRigidBody) and
    (AEntity.GetPhysics as TD3PhysicsRigidBody).IsPushable;
end;

// the impulse of the original: away from the AI, a little up and a little to the side
procedure TD3AIKick.Push(const AEntity: TD3Entity; const AForce: Single);
var
  LDelta, LImpulse, LOrigin: TIdVec3;
  LImpact: ID3ImpactPhysics;
  LMass, LPerpendicularX, LPerpendicularY, LSide: Single;
begin
  LOrigin := AEntity.GetPhysics.GetOrigin;
  LDelta := LOrigin - FPhysics.GetOrigin;
  LDelta.NormalizeFast;
  LPerpendicularX := -LDelta.Y;
  LPerpendicularY := LDelta.X;
  LDelta.Z := LDelta.Z + D3_KICK_LIFT;
  LSide := FGame.CRandomFloat * D3_KICK_SIDE;
  LDelta.X := LDelta.X + LPerpendicularX * LSide;
  LDelta.Y := LDelta.Y + LPerpendicularY * LSide;
  LMass := 0;
  if Supports(AEntity.GetPhysics, ID3ImpactPhysics, LImpact) then
    if LImpact.GetImpactInfo(0, LOrigin).InvMass > 0 then
      LMass := 1.0 / LImpact.GetImpactInfo(0, LOrigin).InvMass;
  LImpulse := LDelta * (AForce * LMass);
  AEntity.ApplyImpulse(0, LOrigin, LImpulse);
end;

procedure TD3AIKick.KickObstacles(const ADirection: TIdVec3; const AForce: Single; const AAlwaysKick: TD3Entity);
var
  LBounds: TGeoBounds;
  LModel: TD3ClipModel;
  LEntity: TD3Entity;
begin
  if not (Assigned(FGame) and Assigned(FGame.GetClip)) then
    Exit;
  // find all possible obstacles
  LBounds := FPhysics.GetClipModel.AbsBounds;
  LBounds.TranslateSelf(TD3ClipConvert.ToGeo(ADirection * D3_KICK_REACH));
  LBounds.ExpandSelf(D3_KICK_MARGIN);
  LBounds.AddPoint(TD3ClipConvert.ToGeo(FPhysics.GetOrigin));
  FGame.GetClip.ClipModelsTouchingBounds(LBounds, FPhysics.GetClipMask, FModels, D3_MAX_GENTITIES);
  for LModel in FModels do
  begin
    if not (LModel.Entity is TD3Entity) then
      Continue;
    LEntity := TD3Entity(LModel.Entity);
    // we'll kick the one that is always kicked outside the loop
    if (LEntity = AAlwaysKick) or not LModel.IsTraceModel then
      Continue;
    if IsPushable(LEntity) then
      Push(LEntity, AForce);
  end;
  if Assigned(AAlwaysKick) then
    Push(AAlwaysKick, AForce);
end;

end.
