{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the areas an AI can attack from          }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAASFindAttackPosition: the  }
{  constructor, the destructor and TestArea).                                  }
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
unit DelphiDoom.D3Game.AI.AttackPosition;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.D3Game.AI.AttackPosition.Intf;

type
  /// <summary>
  ///   idAASFindAttackPosition: an area is a place to attack from when its centre (one unit up) is not next to the
  ///   AI, is in the PVS of the target and a projectile from the launch position of the attack animation, turned
  ///   toward the target, reaches it. Without a PVS (nil) every area is in it.
  /// </summary>
  TD3AIAttackPosition = class(TInterfacedObject, IAasAreaCallback)
  strict private
    FGravityAxis: TIdMat3;
    FTargetPosition: TIdVec3;
    FFireOffset: TIdVec3;
    FExcludeBounds: TGeoBounds;
    FAim: TD3AttackAimFunc;
    FPvs: ID3AttackPositionPvs;
  public
    /// <summary>The search of an AI at that origin; the PVS of the target is set up here</summary>
    /// <param name="AOrigin">the origin of the AI</param>
    /// <param name="AGravityAxis">its gravity axis</param>
    /// <param name="ATargetPosition">where the target is aimed at</param>
    /// <param name="AFireOffset">missileLaunchOffset of the attack animation</param>
    /// <param name="AAim">the aim of the AI; must be given</param>
    /// <param name="APvs">the PVS of the target; nil: every area is in it</param>
    constructor Create(const AOrigin: TIdVec3; const AGravityAxis: TIdMat3; const ATargetPosition,
      AFireOffset: TIdVec3; const AAim: TD3AttackAimFunc; const APvs: ID3AttackPositionPvs);
    /// <summary>The PVS of the target is given back</summary>
    destructor Destroy; override;
    /// <summary>idAASFindAttackPosition::TestArea</summary>
    function TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.AI.Missile;

const
  // excludeBounds: too close to where the AI already is
  EXCLUDE_SIDE: Single = 64.0;
  EXCLUDE_BELOW: Single = 8.0;
  EXCLUDE_ABOVE: Single = 64.0;
  // the box of the PVS of the target and of an area
  PVS_SIDE: Single = 16.0;
  PVS_HEIGHT: Single = 64.0;
  AREA_LIFT: Single = 1.0;

constructor TD3AIAttackPosition.Create(const AOrigin: TIdVec3; const AGravityAxis: TIdMat3; const ATargetPosition,
  AFireOffset: TIdVec3; const AAim: TD3AttackAimFunc; const APvs: ID3AttackPositionPvs);
begin
  inherited Create;
  if not Assigned(AAim) then
    raise EArgumentNilException.Create('AAim');
  FGravityAxis := AGravityAxis;
  FTargetPosition := ATargetPosition;
  FFireOffset := AFireOffset;
  FAim := AAim;
  FPvs := APvs;
  FExcludeBounds := TGeoBounds.Make(TGeoVec3.Make(-EXCLUDE_SIDE, -EXCLUDE_SIDE, -EXCLUDE_BELOW),
    TGeoVec3.Make(EXCLUDE_SIDE, EXCLUDE_SIDE, EXCLUDE_ABOVE));
  FExcludeBounds := TGeoBounds.Make(FExcludeBounds.Mins + TD3ClipConvert.ToGeo(AOrigin),
    FExcludeBounds.Maxs + TD3ClipConvert.ToGeo(AOrigin));
  // setup PVS
  if Assigned(FPvs) then
    FPvs.Setup(ATargetPosition - TIdVec3.Create(PVS_SIDE, PVS_SIDE, 0),
      ATargetPosition + TIdVec3.Create(PVS_SIDE, PVS_SIDE, PVS_HEIGHT));
end;

destructor TD3AIAttackPosition.Destroy;
begin
  if Assigned(FPvs) then
    FPvs.FreeTarget;
  FPvs := nil;
  inherited Destroy;
end;

function TD3AIAttackPosition.TestArea(const ANavigator: IAasNavigator; const AAreaNum: Integer): Boolean;
var
  LAreaCenter: TIdVec3;
  LSide: TIdVec3;
begin
  LAreaCenter := TD3ClipConvert.ToId(ANavigator.AreaCenter(AAreaNum));
  LAreaCenter.Z := LAreaCenter.Z + AREA_LIFT;
  // too close to where we already are
  if FExcludeBounds.ContainsPoint(TD3ClipConvert.ToGeo(LAreaCenter)) then
    Exit(False);
  LSide := TIdVec3.Create(PVS_SIDE, PVS_SIDE, PVS_SIDE);
  if Assigned(FPvs) and not FPvs.Contains(LAreaCenter - LSide, LAreaCenter + LSide) then
    Exit(False);
  // calculate the world transform of the launch position
  Result := FAim(TD3AIMissile.LaunchPosition(LAreaCenter, FTargetPosition, FGravityAxis, FFireOffset));
end;

end.
