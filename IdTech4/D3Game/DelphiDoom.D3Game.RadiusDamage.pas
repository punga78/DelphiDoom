{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the splash damage                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (RadiusDamage,            }
{  RadiusPush, RadiusPushClipModel, GetTraceEntity) and game\Entity.cpp        }
{  (idEntity::CanDamage). The push of the "quake" kind (RadiusPush with quake  }
{  set, the shake of idEntityFx) is not ported.                                }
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
unit DelphiDoom.D3Game.RadiusDamage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.RadiusDamage.Intf;

type
  /// <summary>
  ///   idGameLocal::RadiusDamage over the clip of a game: the entities whose clip models touch the box of the radius,
  ///   in the order of the clip, are damaged if they take damage, are not the inflictor nor the ignored one (or an
  ///   attachment of them), the edge of their box is within the radius and <c>CanDamage</c> reaches them; then the
  ///   clip models in the box are pushed (not render models, projectiles, players nor the ignored one).
  ///   <para>Differences: without a strategy for idRenderWorld::FastWorldTrace (nil) nothing blocks the push, as with
  ///   a render world that finds nothing; a game with no clip damages nothing; the dead players of the
  ///   multiplayer game are not skipped (no multiplayer).</para>
  /// </summary>
  TD3RadiusDamage = class(TInterfacedObject, ID3RadiusDamage)
  strict private
    FGame: ID3EntityGame;
    FWorld: ID3EntityWorld;
    FWorldTrace: ID3FastWorldTrace;
    class function BodyOf(const AEntity: TD3Entity): TD3Entity; static;
    class function IsEntityOrItsAttachment(const AEntity, AOther: TD3Entity): Boolean; static;
    function TraceEntity(const ANumber: Integer): TD3Entity;
    procedure RadiusPush(const AOrigin: TIdVec3; const ARadius, APush: Single; const AInflictor, AIgnore: TD3Entity;
      const AInflictorScale: Single);
    procedure RadiusPushClipModel(const AOrigin: TIdVec3; const APush: Single; const AModel: TObject);
  public
    /// <summary>The splash damage of a game; the game and the world must be given, the trace may be nil</summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
      const AWorldTrace: ID3FastWorldTrace = nil);
    /// <inheritdoc/>
    procedure RadiusDamage(const AOrigin: TIdVec3; const AInflictor, AAttacker, AIgnoreDamage, AIgnorePush: TObject;
      const ADamageDefName: AnsiString; const ADamagePower: Single);
    /// <summary>
    ///   idEntity::CanDamage: true if a point trace against the solid world from the origin reaches the middle of
    ///   the box of the entity (or one of six points 15 units around it), or the first thing it hits is the entity;
    ///   the point is where the trace ended. False for an object that is not an entity.
    /// </summary>
    function CanDamage(const AEntity: TObject; const AOrigin: TIdVec3; out ADamagePoint: TIdVec3): Boolean;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.DamageStats.Intf, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Player;

const
  SUnknownDamageDef = 'Unknown damageDef ''%s''';
  // MASK_SOLID
  MASK_SOLID = CONTENTS_SOLID;
  CAN_DAMAGE_OFFSET: Single = 15.0;
  HALF: Single = 0.5;
  // push the center of mass higher than the origin so players get knocked into the air more
  KNOCK_UP: Single = 24.0;

constructor TD3RadiusDamage.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
  const AWorldTrace: ID3FastWorldTrace);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FGame := AGame;
  FWorld := AWorld;
  FWorldTrace := AWorldTrace;
end;

class function TD3RadiusDamage.BodyOf(const AEntity: TD3Entity): TD3Entity;
begin
  if AEntity is TD3AFAttachment then
    Result := TD3AFAttachment(AEntity).GetBody
  else
    Result := AEntity;
end;

class function TD3RadiusDamage.IsEntityOrItsAttachment(const AEntity, AOther: TD3Entity): Boolean;
begin
  Result := (AEntity = AOther) or ((AEntity is TD3AFAttachment) and (TD3AFAttachment(AEntity).GetBody = AOther));
end;

// idGameLocal::GetTraceEntity
function TD3RadiusDamage.TraceEntity(const ANumber: Integer): TD3Entity;
var
  LMaster: TD3Entity;
begin
  Result := FGame.GetEntityByNumber(ANumber);
  if not Assigned(Result) then
    Exit;
  LMaster := Result.GetBindMaster;
  if Assigned(LMaster) then
    Result := LMaster;
end;

function TD3RadiusDamage.CanDamage(const AEntity: TObject; const AOrigin: TIdVec3;
  out ADamagePoint: TIdVec3): Boolean;
const
  // the seven points of the original, in its order: the middle, four corners in x and y, up and down
  OFFSETS: array[0..6, 0..2] of Single = ((0, 0, 0), (15, 15, 0), (15, -15, 0), (-15, 15, 0), (-15, -15, 0),
    (0, 0, 15), (0, 0, -15));
var
  LClip: TD3Clip;
  LEntity: TD3Entity;
  LMidpoint, LDest: TIdVec3;
  LTrace: TCollisionTrace;
  LIndex: Integer;
begin
  Result := False;
  ADamagePoint.Zero;
  LClip := FGame.GetClip;
  if not Assigned(LClip) or not (AEntity is TD3Entity) then
    Exit;
  LEntity := TD3Entity(AEntity);

  // use the midpoint of the bounds instead of the origin, because bmodels may have their origin at 0,0,0
  LMidpoint := (LEntity.GetPhysics.GetAbsBoundsMin + LEntity.GetPhysics.GetAbsBoundsMax) * HALF;

  for LIndex := Low(OFFSETS) to High(OFFSETS) do
  begin
    // the original adds 15.0 to the coordinates it moves and leaves the others
    LDest := LMidpoint;
    if OFFSETS[LIndex, 0] <> 0 then
      LDest.X := LDest.X + OFFSETS[LIndex, 0];
    if OFFSETS[LIndex, 1] <> 0 then
      LDest.Y := LDest.Y + OFFSETS[LIndex, 1];
    if OFFSETS[LIndex, 2] <> 0 then
      LDest.Z := LDest.Z + OFFSETS[LIndex, 2];
    LTrace := Default(TCollisionTrace);
    LClip.TracePoint(LTrace, TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(LDest), MASK_SOLID, nil);
    if (LTrace.Fraction = 1.0) or (TraceEntity(LTrace.C.EntityNum) = LEntity) then
    begin
      ADamagePoint := TD3ClipConvert.ToId(LTrace.EndPos);
      Exit(True);
    end;
  end;
end;

procedure TD3RadiusDamage.RadiusDamage(const AOrigin: TIdVec3; const AInflictor, AAttacker, AIgnoreDamage,
  AIgnorePush: TObject; const ADamageDefName: AnsiString; const ADamagePower: Single);
var
  LDef: ID3EntityDef;
  LClip: TD3Clip;
  LStats: ID3DamageStats;
  LInflictor, LAttacker, LIgnoreDamage, LEntity: TD3Entity;
  LDamage, LRadius, LPush, LIndex, LAxis: Integer;
  LAttackerDamageScale, LAttackerPushScale, LDistance, LDamageScale, LPushPower: Single;
  LScaleRatio: Double;
  LBounds: TGeoBounds;
  LList: TList<TObject>;
  LMins, LMaxs, LDistanceVector, LDamagePoint, LDir: TIdVec3;
begin
  LDef := FWorld.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
  begin
    FGame.Warning(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));
    Exit;
  end;

  LDef.GetDict.GetInt('damage', '20', LDamage);
  LDef.GetDict.GetInt('radius', '50', LRadius);
  LDef.GetDict.GetInt('push', AnsiString(IntToStr(LDamage * 100)), LPush);
  LDef.GetDict.GetFloat('attackerDamageScale', '0.5', LAttackerDamageScale);
  LDef.GetDict.GetFloat('attackerPushScale', '0', LAttackerPushScale);

  LStats := FGame.GetDamageStats;
  if Assigned(LStats) then
    LStats.NoteRadiusDamage;

  if LRadius < 1 then
    LRadius := 1;

  LBounds.Mins := TD3ClipConvert.ToGeo(AOrigin);
  LBounds.Maxs := LBounds.Mins;
  LBounds := LBounds.Expand(LRadius);

  LInflictor := BodyOf(TD3Entity(AInflictor));
  LAttacker := BodyOf(TD3Entity(AAttacker));
  LIgnoreDamage := BodyOf(TD3Entity(AIgnoreDamage));

  LClip := FGame.GetClip;
  if Assigned(LClip) then
  begin
    LList := TList<TObject>.Create;
    try
      // get all entities touching the bounds
      LClip.EntitiesTouchingBounds(LBounds, -1, LList, D3_MAX_GENTITIES);

      // apply damage to the entities
      for LIndex := 0 to LList.Count - 1 do
      begin
        LEntity := TD3Entity(LList[LIndex]);
        if not LEntity.TakeDamage then
          Continue;
        if IsEntityOrItsAttachment(LEntity, LInflictor) or IsEntityOrItsAttachment(LEntity, LIgnoreDamage) then
          Continue;

        // find the distance from the edge of the bounding box
        LMins := LEntity.GetPhysics.GetAbsBoundsMin;
        LMaxs := LEntity.GetPhysics.GetAbsBoundsMax;
        for LAxis := 0 to 2 do
          if AOrigin[LAxis] < LMins[LAxis] then
            LDistanceVector[LAxis] := LMins[LAxis] - AOrigin[LAxis]
          else if AOrigin[LAxis] > LMaxs[LAxis] then
            LDistanceVector[LAxis] := AOrigin[LAxis] - LMaxs[LAxis]
          else
            LDistanceVector[LAxis] := 0;

        LDistance := LDistanceVector.Length;
        if LDistance >= LRadius then
          Continue;

        if CanDamage(LEntity, AOrigin, LDamagePoint) then
        begin
          LDir := LEntity.GetPhysics.GetOrigin - AOrigin;
          LDir.Z := LDir.Z + KNOCK_UP;

          // get the damage scale: the original keeps the expression in the x87 registers and rounds it to a float
          // once; Double steps give its bits (parity), the same at Win32 and Win64
          LScaleRatio := LDistance;
          LScaleRatio := LScaleRatio / LRadius;
          LScaleRatio := 1.0 - LScaleRatio;
          LScaleRatio := ADamagePower * LScaleRatio;
          LDamageScale := LScaleRatio;
          if IsEntityOrItsAttachment(LEntity, LAttacker) then
            LDamageScale := LDamageScale * LAttackerDamageScale;

          if Assigned(LStats) then
            LStats.NoteRadiusVictim;
          LEntity.Damage(LInflictor, LAttacker, LDir, ADamageDefName, LDamageScale, D3_INVALID_JOINT);
        end;
      end;
    finally
      LList.Free;
    end;
  end;

  // push physics objects
  if LPush <> 0 then
  begin
    LPushPower := LPush * ADamagePower;
    RadiusPush(AOrigin, LRadius, LPushPower, LAttacker, TD3Entity(AIgnorePush), LAttackerPushScale);
  end;
end;

procedure TD3RadiusDamage.RadiusPush(const AOrigin: TIdVec3; const ARadius, APush: Single; const AInflictor,
  AIgnore: TD3Entity; const AInflictorScale: Single);
var
  LClip: TD3Clip;
  LBounds: TGeoBounds;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LEntity, LInflictor, LIgnore: TD3Entity;
  LIndex: Integer;
  LScale: Single;
begin
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit;

  LBounds.Mins := TD3ClipConvert.ToGeo(AOrigin);
  LBounds.Maxs := LBounds.Mins;
  LBounds := LBounds.Expand(ARadius);

  LInflictor := BodyOf(AInflictor);
  LIgnore := BodyOf(AIgnore);

  LModels := TList<TD3ClipModel>.Create;
  try
    // get all clip models touching the bounds
    LClip.ClipModelsTouchingBounds(LBounds, -1, LModels, D3_MAX_GENTITIES);

    // apply impact to all the clip models through their associated physics objects
    for LIndex := 0 to LModels.Count - 1 do
    begin
      LModel := LModels[LIndex];
      // never push render models
      if LModel.IsRenderModel then
        Continue;
      LEntity := TD3Entity(LModel.Entity);
      // never push projectiles
      if LEntity is TD3Projectile then
        Continue;
      // players use "knockback" in idPlayer::Damage
      if LEntity is TD3Player then
        Continue;
      // don't push the ignore entity
      if IsEntityOrItsAttachment(LEntity, LIgnore) then
        Continue;

      if Assigned(FWorldTrace) and FWorldTrace.Blocked(AOrigin, TD3ClipConvert.ToId(LModel.Origin)) then
        Continue;

      // scale the push for the inflictor
      if IsEntityOrItsAttachment(LEntity, LInflictor) then
        LScale := AInflictorScale
      else
        LScale := 1.0;

      LScale := LScale * APush;
      RadiusPushClipModel(AOrigin, LScale, LModel);
    end;
  finally
    LModels.Free;
  end;
end;

procedure TD3RadiusDamage.RadiusPushClipModel(const AOrigin: TIdVec3; const APush: Single; const AModel: TObject);
var
  LModel: TD3ClipModel;
  LImpulse: TIdVec3;
begin
  // the original never takes the branch of the polygons of the trace model ( !trm || 1 )
  LModel := TD3ClipModel(AModel);
  LImpulse := TD3ClipConvert.ToId(LModel.AbsBounds.GetCenter) - AOrigin;
  LImpulse.Normalize;
  LImpulse.Z := LImpulse.Z + 1.0;
  TD3Entity(LModel.Entity).ApplyImpulse(LModel.Id, TD3ClipConvert.ToId(LModel.Origin), LImpulse * APush);
end;

end.
