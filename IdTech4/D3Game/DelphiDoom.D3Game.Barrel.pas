{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBarrel                                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Moveable.h, Moveable.cpp (idBarrel:      }
{  Spawn, Save, Restore, BarrelThink, Think, GetPhysicsToVisualTransform).     }
{  The initial spline path and the snapshots are not ported.                   }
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
unit DelphiDoom.D3Game.Barrel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.Moveable,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idBarrel: a moveable whose model turns about the axis of the barrel while it moves on the ground, so that it
  ///   looks like it rolls instead of sliding. Only the model turns (<c>GetPhysicsToVisualTransform</c>): the rigid
  ///   body is the one of idMoveable.
  /// </summary>
  TD3Barrel = class(TD3Moveable)
  strict private
    FRadius: Single;
    FBarrelAxis: Integer;
    FLastOrigin: TIdVec3;
    FLastAxis: TIdMat3;
    FAdditionalRotation: Single;
    FAdditionalAxis: TIdMat3;
    procedure SpawnBarrel;
    procedure UpdateRoll;
  protected
    /// <summary>idBarrel::GetPhysicsToVisualTransform: no offset, the additional rotation of the roll</summary>
    function GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean; override;
  public
    /// <summary>A barrel of the world; the arguments are those of <c>TD3Moveable</c></summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
    /// <summary>idBarrel::Spawn (the spawn of idMoveable runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idBarrel</c> (superclass <c>idMoveable</c>); call it after <c>TD3Moveable.Declare</c> and before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels); static;
    /// <summary>
    ///   idBarrel::BarrelThink: runs the physics and, if the body was not at rest and touches the ground, adds to the
    ///   model the turn of the distance it slid more than it rolled
    /// </summary>
    procedure BarrelThink;
    /// <summary>idBarrel::Think: there is no initial spline to follow</summary>
    procedure Think; override;
    /// <summary>idBarrel::Save: the radius, the axis, the last position and the additional rotation</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idBarrel::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   False: a barrel born after the map (nothing in the game spawns one) is not spawned again by the restore, as
    ///   no case proves it (the barrels of the maps are not born after them)
    /// </summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>radius: half the width of the bounds of the body</summary>
    property Radius: Single read FRadius;
    /// <summary>additionalRotation, in degrees</summary>
    property AdditionalRotation: Single read FAdditionalRotation;
    /// <summary>additionalAxis</summary>
    property AdditionalAxis: TIdMat3 read FAdditionalAxis;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Types;

const
  SBarrelClass = 'idBarrel';
  SMoveableClass = 'idMoveable';
  // the barrel is vertical: the cylinder is parallel to the z axis
  D3_BARREL_AXIS = 2;
  D3_BARREL_ALIGNED: Single = 0.7;
  D3_HALF_TURN: Single = 180.0;

constructor TD3Barrel.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
begin
  inherited Create(AGame, ARegistry, AGravity, ACollisionModels);
  FLastAxis := TIdMat3.Identity;
  FAdditionalAxis := TIdMat3.Identity;
end;

class procedure TD3Barrel.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  AClasses.Declare(SBarrelClass, SMoveableClass,
    function: TD3Class
    begin
      Result := TD3Barrel.Create(LGame, LRegistry, LGravity, LCollisionModels);
    end, TD3Barrel.SpawnClass);
end;

class procedure TD3Barrel.SpawnClass(const AInstance: TD3Class);
begin
  TD3Barrel(AInstance).SpawnBarrel;
end;

procedure TD3Barrel.SpawnBarrel;
var
  LBounds: TGeoBounds;
begin
  // radius of the barrel cylinder (a barrel with no body has the bounds of nothing)
  LBounds.Zero;
  if Assigned(Body) then
    LBounds := Body.GetBounds;
  FRadius := (LBounds.Maxs.X - LBounds.Mins.X) * 0.5;

  // always a vertical barrel with cylinder axis parallel to the z-axis
  FBarrelAxis := D3_BARREL_AXIS;

  FLastOrigin := GetPhysics.GetOrigin;
  FLastAxis := GetPhysics.GetAxis;

  FAdditionalRotation := 0.0;
  FAdditionalAxis := TIdMat3.Identity;
end;

procedure TD3Barrel.BarrelThink;
var
  LWasAtRest: Boolean;
begin
  LWasAtRest := IsAtRest;

  // run physics
  RunPhysics;

  // only need to give the visual model an additional rotation if the physics were run
  if not LWasAtRest then
    UpdateRoll;

  // Present: the render entity takes the roll of this frame
  UpdateModelTransform;
end;

procedure TD3Barrel.UpdateRoll;
var
  LMovedDistance, LRotatedDistance, LAngle: Single;
  LCurOrigin, LGravityNormal, LDir: TIdVec3;
  LCurAxis: TIdMat3;
  LNextAxis: Integer;
begin
  LCurOrigin := GetPhysics.GetOrigin;
  LCurAxis := GetPhysics.GetAxis;

  // if the barrel is on the ground (a barrel with no body never moves)
  if Assigned(Body) and Body.HasGroundContacts then
  begin
    LGravityNormal := Body.GetGravityNormal;

    LDir := LCurOrigin - FLastOrigin;
    LDir := LDir - LGravityNormal * (LDir * LGravityNormal);
    LMovedDistance := LDir.LengthSqr;

    // if the barrel moved and the barrel is not aligned with the gravity direction
    if (LMovedDistance > 0.0) and
      (TIdMath.Fabs(LGravityNormal * LCurAxis.Rows[FBarrelAxis]) < D3_BARREL_ALIGNED) then
    begin
      // barrel movement since last think frame orthogonal to the barrel axis
      LMovedDistance := TIdMath.Sqrt(LMovedDistance);
      LDir := LDir * (1.0 / LMovedDistance);
      LMovedDistance := (1.0 - TIdMath.Fabs(LDir * LCurAxis.Rows[FBarrelAxis])) * LMovedDistance;

      // get rotation about barrel axis since last think frame
      LNextAxis := (FBarrelAxis + 1) mod 3;
      LAngle := FLastAxis.Rows[LNextAxis] * LCurAxis.Rows[LNextAxis];
      LAngle := TIdMath.ACos(LAngle);
      // distance along cylinder hull
      LRotatedDistance := LAngle * FRadius;

      // if the barrel moved further than it rotated about it's axis
      if LMovedDistance > LRotatedDistance then
      begin
        // additional rotation of the visual model to make it look like the barrel rolls instead of slides
        LAngle := D3_HALF_TURN * (LMovedDistance - LRotatedDistance) / (FRadius * ID_PI);
        if LGravityNormal.Cross(LCurAxis.Rows[FBarrelAxis]) * LDir < 0.0 then
          FAdditionalRotation := FAdditionalRotation + LAngle
        else
          FAdditionalRotation := FAdditionalRotation - LAngle;
        LDir.Zero;
        LDir[FBarrelAxis] := 1.0;
        FAdditionalAxis := TIdRotation.Create(TIdVec3.Create(0, 0, 0), LDir, FAdditionalRotation).ToMat3;
      end;
    end;
  end;

  // save state for next think
  FLastOrigin := LCurOrigin;
  FLastAxis := LCurAxis;
end;

procedure TD3Barrel.Think;
begin
  // idBarrel::Think: FollowInitialSplinePath is not ported (no spline), so TH_THINK goes at once
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    BecomeInactive(D3_TH_THINK);
  BarrelThink;
end;

function TD3Barrel.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  AOrigin.Zero;
  AAxis := FAdditionalAxis;
  Result := True;
end;

class procedure TD3Barrel.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LBarrel: TD3Barrel;
begin
  LBarrel := TD3Barrel(AInstance);
  ASave.WriteFloat(LBarrel.FRadius);
  ASave.WriteInt(LBarrel.FBarrelAxis);
  ASave.WriteVec3(LBarrel.FLastOrigin);
  ASave.WriteMat3(LBarrel.FLastAxis);
  ASave.WriteFloat(LBarrel.FAdditionalRotation);
  ASave.WriteMat3(LBarrel.FAdditionalAxis);
end;

class procedure TD3Barrel.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LBarrel: TD3Barrel;
begin
  LBarrel := TD3Barrel(AInstance);
  LBarrel.FRadius := ARestore.ReadFloat;
  LBarrel.FBarrelAxis := ARestore.ReadInt;
  LBarrel.FLastOrigin := ARestore.ReadVec3;
  LBarrel.FLastAxis := ARestore.ReadMat3;
  LBarrel.FAdditionalRotation := ARestore.ReadFloat;
  LBarrel.FAdditionalAxis := ARestore.ReadMat3;
end;

function TD3Barrel.RespawnsForRestore: Boolean;
begin
  Result := False;
end;

end.
