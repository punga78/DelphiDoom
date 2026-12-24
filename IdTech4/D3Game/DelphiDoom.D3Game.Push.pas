{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the geometric push of the physics         }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Push.cpp without NEW_PUSH (the   }
{  build of the game: Push.h leaves it commented out): ClipPush,               }
{  ClipTranslationalPush, ClipRotationalPush, TryTranslatePushEntity,          }
{  TryRotatePushEntity, ClipEntityTranslation, ClipEntityRotation,             }
{  DiscardEntities, RotateEntityToAxial, SaveEntityPosition,                   }
{  InitSavingPushedEntityPositions, RestorePushedEntityPositions. The lines    }
{  under ROTATIONAL_PUSH_DEBUG and TRANSLATIONAL_PUSH_DEBUG (startsolid,       }
{  ClipContents, "bah" and two links of the pusher) are not ported: the game   }
{  defines neither.                                                            }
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
unit DelphiDoom.D3Game.Push;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>
  ///   idPush: tries to push the entities in the way of an entity that moves (a mover, or the player walking into a
  ///   moveable) and remembers the ones it moved, so that a blocked team can put them back. One for the game
  ///   (<c>gameLocal.push</c>).
  /// </summary>
  TD3Push = class
  strict private
  type
    TPushed = record
      Entity: TObject;
      DeltaViewAngles: TIdAngles;
    end;
  var
    FWorld: ID3PushWorld;
    FPushed: TList<TPushed>;
    procedure SaveEntityPosition(const AEntity: TObject);
    function RotateEntityToAxial(const AEntity: TObject; ARotationPoint: TIdVec3): Boolean;
    procedure ClipEntityRotation(var ATrace: TCollisionTrace; const AEntity: TObject;
      const AModel, ASkip: ID3PushClipModel; const ARotation: TIdRotation);
    procedure ClipEntityTranslation(var ATrace: TCollisionTrace; const AEntity: TObject;
      const AModel, ASkip: ID3PushClipModel; const ATranslation: TIdVec3);
    function TryTranslatePushEntity(var AResults: TCollisionTrace; const ACheck: TObject;
      const AModel: ID3PushClipModel; const ANewOrigin, AMove: TIdVec3): Integer;
    function TryRotatePushEntity(var AResults: TCollisionTrace; const ACheck: TObject;
      const AModel: ID3PushClipModel; const ANewAxis: TIdMat3; const ARotation: TIdRotation): Integer;
    function DiscardEntities(const AEntities: TArray<TObject>; const AFlags: Integer;
      const APusher: TD3Pusher): TArray<TObject>;
    procedure Blocked(var AResults: TCollisionTrace; const APushResults: TCollisionTrace; const ACheck: TObject;
      const AModel: ID3PushClipModel);
  public
    /// <summary>A push in the game; the world must be given</summary>
    constructor Create(const AWorld: ID3PushWorld);
    destructor Destroy; override;
    /// <summary>
    ///   idPush::ClipTranslationalPush: tries to push the other entities by moving the pusher along the translation to
    ///   the new origin. If <c>Fraction</c> &lt; 1 the move was blocked by <c>C.EntityNum</c>. Returns the total mass
    ///   of the entities pushed.
    /// </summary>
    function ClipTranslationalPush(var AResults: TCollisionTrace; const APusher: TD3Pusher; const AFlags: Integer;
      const ANewOrigin, ATranslation: TIdVec3): Single;
    /// <summary>idPush::ClipRotationalPush: the same for a rotation of the pusher to the new axis</summary>
    function ClipRotationalPush(var AResults: TCollisionTrace; const APusher: TD3Pusher; const AFlags: Integer;
      const ANewAxis: TIdMat3; const ARotation: TIdRotation): Single;
    /// <summary>
    ///   idPush::ClipPush: the translation, then the rotation, from the old position to the new one; blocked, the new
    ///   position is the old one
    /// </summary>
    function ClipPush(var AResults: TCollisionTrace; const APusher: TD3Pusher; const AFlags: Integer;
      const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;
    /// <summary>idPush::InitSavingPushedEntityPositions</summary>
    procedure InitSavingPushedEntityPositions;
    /// <summary>idPush::RestorePushedEntityPositions: every pushed entity back to its previous position</summary>
    procedure RestorePushedEntityPositions;
    /// <summary>idPush::GetNumPushedEntities</summary>
    function GetNumPushedEntities: Integer;
    /// <summary>idPush::GetPushedEntity</summary>
    function GetPushedEntity(const AIndex: Integer): TObject;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.MathCore.Float.BoundsRotation, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert;

const
  // not pushed
  PUSH_NO = 0;
  // pushed ok
  PUSH_OK = 1;
  // blocked
  PUSH_BLOCKED = 2;
  SMorePushedEntities = 'more than MAX_GENTITIES pushed entities';
  // dir.z += 1.0f; dir *= 10.0f of the impulse
  IMPULSE_LIFT: Single = 1.0;
  IMPULSE_SCALE: Single = 10.0;

// results.fraction = 1.0f; endpos; endAxis; memset( &results.c, 0, sizeof( results.c ) )
procedure ClearTrace(var ATrace: TCollisionTrace; const AEndPos: TIdVec3; const AEndAxis: TIdMat3);
begin
  ATrace.Fraction := 1.0;
  ATrace.EndPos := TD3ClipConvert.ToGeo(AEndPos);
  ATrace.EndAxis := TD3ClipConvert.ToGeo(AEndAxis);
  ATrace.C := Default(TContactInfo);
end;

// results.c.normal = -results.c.normal; results.c.dist = -results.c.dist
procedure NegateContact(var ATrace: TCollisionTrace);
begin
  ATrace.C.Normal := TGeoVec3.Make(-ATrace.C.Normal.X, -ATrace.C.Normal.Y, -ATrace.C.Normal.Z);
  ATrace.C.Dist := -ATrace.C.Dist;
end;

constructor TD3Push.Create(const AWorld: ID3PushWorld);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FWorld := AWorld;
  FPushed := TList<TPushed>.Create;
end;

destructor TD3Push.Destroy;
begin
  FPushed.Free;
  inherited Destroy;
end;

procedure TD3Push.InitSavingPushedEntityPositions;
begin
  FPushed.Clear;
end;

function TD3Push.GetNumPushedEntities: Integer;
begin
  Result := FPushed.Count;
end;

function TD3Push.GetPushedEntity(const AIndex: Integer): TObject;
begin
  Result := FPushed[AIndex].Entity;
end;

procedure TD3Push.SaveEntityPosition(const AEntity: TObject);
var
  LIndex: Integer;
  LPushed: TPushed;
begin
  // if already saved the physics state for this entity
  for LIndex := 0 to FPushed.Count - 1 do
    if FPushed[LIndex].Entity = AEntity then
      Exit;
  // don't overflow
  if FPushed.Count >= D3_MAX_GENTITIES then
  begin
    FWorld.Error(SMorePushedEntities);
    Exit;
  end;
  LPushed.Entity := AEntity;
  LPushed.DeltaViewAngles.Zero;
  // if the entity is an actor save the delta view angles
  if FWorld.IsActor(AEntity) then
    LPushed.DeltaViewAngles := FWorld.GetDeltaViewAngles(AEntity);
  // save the physics state
  FWorld.GetBody(AEntity).SaveState;
  FPushed.Add(LPushed);
end;

procedure TD3Push.RestorePushedEntityPositions;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FPushed.Count - 1 do
  begin
    // if the entity is an actor set back the delta view angles
    if FWorld.IsActor(FPushed[LIndex].Entity) then
      FWorld.SetDeltaViewAngles(FPushed[LIndex].Entity, FPushed[LIndex].DeltaViewAngles);
    // restore the physics state
    FWorld.GetBody(FPushed[LIndex].Entity).RestoreState;
  end;
end;

function TD3Push.RotateEntityToAxial(const AEntity: TObject; ARotationPoint: TIdVec3): Boolean;
var
  LIndex: Integer;
  LTrace: TCollisionTrace;
  LRotation: TIdRotation;
  LAxis: TIdMat3;
  LBody: ID3PushBody;
begin
  LBody := FWorld.GetBody(AEntity);
  LAxis := LBody.GetAxis;
  if not LAxis.IsRotated then
    Exit(True);
  // try to rotate the bbox back to axial with at most four rotations
  for LIndex := 0 to 3 do
  begin
    LAxis := LBody.GetAxis;
    LRotation := TIdRotationConversions.MatToRotation(LAxis);
    LRotation.Scale(-1);
    LRotation.SetOrigin(ARotationPoint);
    // tiny float numbers in the clip axis, this can get the entity stuck
    if LRotation.Angle = 0.0 then
    begin
      LBody.SetAxis(TIdMat3.Identity);
      Exit(True);
    end;
    LTrace := Default(TCollisionTrace);
    LBody.ClipRotation(LTrace, LRotation, nil);
    // if the full rotation is possible
    if LTrace.Fraction >= 1.0 then
    begin
      // set bbox in final axial position
      LBody.SetOrigin(TD3ClipConvert.ToId(LTrace.EndPos));
      LBody.SetAxis(TIdMat3.Identity);
      Exit(True);
    end
    // if partial rotation was possible
    else if LTrace.Fraction > 0.0 then
    begin
      LBody.SetOrigin(TD3ClipConvert.ToId(LTrace.EndPos));
      LBody.SetAxis(TD3ClipConvert.ToId(LTrace.EndAxis));
    end;
    // next rotate around collision point
    ARotationPoint := TD3ClipConvert.ToId(LTrace.C.Point);
  end;
  Result := False;
end;

procedure TD3Push.ClipEntityRotation(var ATrace: TCollisionTrace; const AEntity: TObject;
  const AModel, ASkip: ID3PushClipModel; const ARotation: TIdRotation);
begin
  if Assigned(ASkip) then
    ASkip.Disable;
  FWorld.GetBody(AEntity).ClipRotation(ATrace, ARotation, AModel);
  if Assigned(ASkip) then
    ASkip.Enable;
end;

procedure TD3Push.ClipEntityTranslation(var ATrace: TCollisionTrace; const AEntity: TObject;
  const AModel, ASkip: ID3PushClipModel; const ATranslation: TIdVec3);
begin
  if Assigned(ASkip) then
    ASkip.Disable;
  FWorld.GetBody(AEntity).ClipTranslation(ATrace, ATranslation, AModel);
  if Assigned(ASkip) then
    ASkip.Enable;
end;

function TD3Push.TryRotatePushEntity(var AResults: TCollisionTrace; const ACheck: TObject;
  const AModel: ID3PushClipModel; const ANewAxis: TIdMat3; const ARotation: TIdRotation): Integer;
var
  LTrace: TCollisionTrace;
  LRotationPoint: TIdVec3;
  LNewRotation: TIdRotation;
  LCheckAngle: Single;
  LBody: ID3PushBody;
  LDelta: TIdAngles;
begin
  LBody := FWorld.GetBody(ACheck);
  ClearTrace(AResults, AModel.GetOrigin, ANewAxis);
  LTrace := Default(TCollisionTrace);

  // always pushed when standing on the pusher
  if LBody.IsGroundClipModel(AModel.GetEntityNumber, AModel.GetId) then
  begin
    // rotate the entity colliding with all other entities except the pusher itself
    ClipEntityRotation(LTrace, ACheck, nil, AModel, ARotation);
    // if there is a collision
    if LTrace.Fraction < 1.0 then
    begin
      // angle along which the entity is pushed
      LCheckAngle := ARotation.Angle * LTrace.Fraction;
      // test if the entity can stay at it's partly pushed position by rotating the entity in reverse only colliding
      // with pusher
      LNewRotation.SetValues(ARotation.Origin, ARotation.Vector, -(ARotation.Angle - LCheckAngle));
      ClipEntityRotation(AResults, ACheck, AModel, nil, LNewRotation);
      // if there is a collision
      if AResults.Fraction < 1.0 then
      begin
        // the entity will be crushed between the pusher and some other entity
        NegateContact(AResults);
        Exit(PUSH_BLOCKED);
      end;
    end
    else
      // angle along which the entity is pushed
      LCheckAngle := ARotation.Angle;
    // point to rotate entity bbox around back to axial
    LRotationPoint := LBody.GetOrigin;
  end
  else
  begin
    // rotate entity in reverse only colliding with pusher
    LNewRotation := ARotation;
    LNewRotation.Scale(-1);
    ClipEntityRotation(AResults, ACheck, AModel, nil, LNewRotation);
    // if no collision with the pusher then the entity is not pushed by the pusher (the link of the pusher in its final
    // position is under ROTATIONAL_PUSH_DEBUG)
    if AResults.Fraction >= 1.0 then
      Exit(PUSH_NO);
    // get point to rotate bbox around back to axial
    LRotationPoint := TD3ClipConvert.ToId(AResults.C.Point);
    // angle along which the entity will be pushed
    LCheckAngle := ARotation.Angle * (1.0 - AResults.Fraction);
    // rotate the entity colliding with all other entities except the pusher itself
    LNewRotation.SetValues(ARotation.Origin, ARotation.Vector, LCheckAngle);
    ClipEntityRotation(LTrace, ACheck, nil, AModel, LNewRotation);
    // if there is a collision
    if LTrace.Fraction < 1.0 then
    begin
      // the entity will be crushed between the pusher and some other entity
      NegateContact(AResults);
      Exit(PUSH_BLOCKED);
    end;
  end;

  SaveEntityPosition(ACheck);

  LNewRotation.SetValues(ARotation.Origin, ARotation.Vector, LCheckAngle);
  LNewRotation.RotatePoint(LRotationPoint);
  // rotate the entity
  LBody.Rotate(LNewRotation);
  // set pusher into final position
  AModel.Link(AModel.GetOrigin, ANewAxis);

  // if the entity uses actor physics
  if LBody.IsActorPhysics then
  begin
    // rotate the collision model back to axial; don't allow rotation if the bbox is no longer axial
    if not RotateEntityToAxial(ACheck, LRotationPoint) then
      Exit(PUSH_BLOCKED);
  end;

  // if the entity is an actor using actor physics standing ontop of the pusher
  if FWorld.IsActor(ACheck) and LBody.IsActorPhysics and
    LBody.IsGroundClipModel(AModel.GetEntityNumber, AModel.GetId) then
  begin
    // rotate actor view
    LDelta := FWorld.GetDeltaViewAngles(ACheck);
    LDelta.Yaw := LDelta.Yaw + LNewRotation.ToMat3.Rows[0].ToYaw;
    FWorld.SetDeltaViewAngles(ACheck, LDelta);
  end;
  Result := PUSH_OK;
end;

function TD3Push.TryTranslatePushEntity(var AResults: TCollisionTrace; const ACheck: TObject;
  const AModel: ID3PushClipModel; const ANewOrigin, AMove: TIdVec3): Integer;
var
  LTrace: TCollisionTrace;
  LCheckMove: TIdVec3;
  LBody: ID3PushBody;
begin
  LBody := FWorld.GetBody(ACheck);
  ClearTrace(AResults, ANewOrigin, AModel.GetAxis);
  LTrace := Default(TCollisionTrace);

  // always pushed when standing on the pusher
  if LBody.IsGroundClipModel(AModel.GetEntityNumber, AModel.GetId) then
  begin
    // move the entity colliding with all other entities except the pusher itself
    ClipEntityTranslation(LTrace, ACheck, nil, AModel, AMove);
    // if there is a collision
    if LTrace.Fraction < 1.0 then
    begin
      // vector along which the entity is pushed
      LCheckMove := AMove * LTrace.Fraction;
      // test if the entity can stay at it's partly pushed position by moving the entity in reverse only colliding
      // with pusher
      ClipEntityTranslation(AResults, ACheck, AModel, nil, -(AMove - LCheckMove));
      // if there is a collision
      if AResults.Fraction < 1.0 then
      begin
        // the entity will be crushed between the pusher and some other entity
        NegateContact(AResults);
        Exit(PUSH_BLOCKED);
      end;
    end
    else
      // vector along which the entity is pushed
      LCheckMove := AMove;
  end
  else
  begin
    // move entity in reverse only colliding with pusher
    ClipEntityTranslation(AResults, ACheck, AModel, nil, -AMove);
    // if no collision with the pusher then the entity is not pushed by the pusher
    if AResults.Fraction >= 1.0 then
      Exit(PUSH_NO);
    // vector along which the entity is pushed
    LCheckMove := AMove * (1.0 - AResults.Fraction);
    // move the entity colliding with all other entities except the pusher itself
    ClipEntityTranslation(LTrace, ACheck, nil, AModel, LCheckMove);
    // if there is a collision (the original leaves the slide along the plane commented out)
    if LTrace.Fraction < 1.0 then
    begin
      NegateContact(AResults);
      Exit(PUSH_BLOCKED);
    end;
  end;

  SaveEntityPosition(ACheck);
  // translate the entity (the link of the pusher in the translated position is under TRANSLATIONAL_PUSH_DEBUG)
  LBody.Translate(LCheckMove);
  Result := PUSH_OK;
end;

function TD3Push.DiscardEntities(const AEntities: TArray<TObject>; const AFlags: Integer;
  const APusher: TD3Pusher): TArray<TObject>;
var
  LCheck: TObject;
  LBody: ID3PushBody;
  LCount: Integer;
begin
  // remove all entities we cannot or should not push from the list
  SetLength(Result, Length(AEntities));
  LCount := 0;
  for LCheck in AEntities do
  begin
    LBody := FWorld.GetBody(LCheck);
    // if the physics object is not pushable
    if not LBody.IsPushable then
      Continue;
    // if the entity doesn't clip with this pusher
    if (LBody.GetClipMask and APusher.Body.GetContents) = 0 then
      Continue;
    // don't push players in noclip mode
    if FWorld.IsNoclipPlayer(LCheck) then
      Continue;
    // if we should only push idMoveable entities
    if ((AFlags and D3_PUSHFL_ONLYMOVEABLE) <> 0) and not FWorld.IsMoveable(LCheck) then
      Continue;
    // if we shouldn't push entities the clip model rests upon
    if ((AFlags and D3_PUSHFL_NOGROUNDENTITIES) <> 0) and
      APusher.Body.IsGroundEntity(FWorld.GetEntityNumber(LCheck)) then
      Continue;
    // keep entity in list
    Result[LCount] := LCheck;
    Inc(LCount);
  end;
  SetLength(Result, LCount);
end;

procedure TD3Push.Blocked(var AResults: TCollisionTrace; const APushResults: TCollisionTrace; const ACheck: TObject;
  const AModel: ID3PushClipModel);
begin
  AResults := APushResults;
  AResults.Fraction := 0.0;
  AResults.EndAxis := TD3ClipConvert.ToGeo(AModel.GetAxis);
  AResults.EndPos := TD3ClipConvert.ToGeo(AModel.GetOrigin);
  AResults.C.EntityNum := FWorld.GetEntityNumber(ACheck);
  AResults.C.Id := 0;
end;

function TD3Push.ClipTranslationalPush(var AResults: TCollisionTrace; const APusher: TD3Pusher;
  const AFlags: Integer; const ANewOrigin, ATranslation: TIdVec3): Single;
var
  LModel: ID3PushClipModel;
  LEntities: TArray<TObject>;
  LCheck: TObject;
  LBody: ID3PushBody;
  LBounds, LPushBounds: TGeoBounds;
  LClipMove, LClipOrigin, LOldOrigin, LDir, LImpulse, LZero: TIdVec3;
  LPushResults: TCollisionTrace;
  LWasEnabled: Boolean;
  LResult: Integer;
begin
  LModel := APusher.Model;
  Result := 0.0;
  ClearTrace(AResults, ANewOrigin, LModel.GetAxis);
  LZero.Zero;
  if ATranslation = LZero then
    Exit;

  LDir := ATranslation;
  LDir.Normalize;
  LDir.Z := LDir.Z + IMPULSE_LIFT;
  LDir := LDir * IMPULSE_SCALE;

  // get bounds for the whole movement
  LBounds := LModel.GetBounds;
  if LBounds.Mins.X >= LBounds.Maxs.X then
    Exit;
  LPushBounds.FromBoundsTranslation(LBounds, TD3ClipConvert.ToGeo(LModel.GetOrigin),
    TD3ClipConvert.ToGeo(LModel.GetAxis), TD3ClipConvert.ToGeo(ATranslation));

  LWasEnabled := LModel.IsEnabled;
  // make sure we don't get the pushing clip model in the list
  LModel.Disable;
  LEntities := FWorld.EntitiesTouchingBounds(LPushBounds);
  // discard entities we cannot or should not push
  LEntities := DiscardEntities(LEntities, AFlags, APusher);

  if (AFlags and D3_PUSHFL_CLIP) <> 0 then
  begin
    // disable to be pushed entities for collision detection
    for LCheck in LEntities do
      FWorld.GetBody(LCheck).DisableClip;
    FWorld.ClipTranslation(AResults, LModel, LModel.GetOrigin, LModel.GetOrigin + ATranslation, LModel.GetAxis,
      APusher.Body.GetClipMask);
    // enable to be pushed entities for collision detection
    for LCheck in LEntities do
      FWorld.GetBody(LCheck).EnableClip;
    if AResults.Fraction = 0.0 then
    begin
      if LWasEnabled then
        LModel.Enable;
      Exit;
    end;
    LClipMove := TD3ClipConvert.ToId(AResults.EndPos) - LModel.GetOrigin;
    LClipOrigin := TD3ClipConvert.ToId(AResults.EndPos);
  end
  else
  begin
    LClipMove := ATranslation;
    LClipOrigin := ANewOrigin;
  end;

  // we have to enable the clip model because we use it during pushing
  LModel.Enable;
  // save pusher old position
  LOldOrigin := LModel.GetOrigin;

  // try to push the entities
  for LCheck in LEntities do
  begin
    LBody := FWorld.GetBody(LCheck);
    // disable the entity for collision detection
    LBody.DisableClip;
    LPushResults := Default(TCollisionTrace);
    LResult := TryTranslatePushEntity(LPushResults, LCheck, LModel, LClipOrigin, LClipMove);
    // enable the entity for collision detection
    LBody.EnableClip;

    // if the entity is pushed
    if LResult = PUSH_OK then
    begin
      // set the pusher in the translated position
      LModel.Link(ANewOrigin, LModel.GetAxis);
      // the entity might be pushed off the ground
      LBody.EvaluateContacts;
      // put pusher back in old position
      LModel.Link(LOldOrigin, LModel.GetAxis);
      // wake up this object
      if (AFlags and D3_PUSHFL_APPLYIMPULSE) <> 0 then
        LImpulse := LBody.GetMass * LDir
      else
        LImpulse.Zero;
      FWorld.ApplyImpulse(LCheck, APusher.Entity, LModel.GetId, LModel.GetOrigin, LImpulse);
      // add mass of pushed entity
      Result := Result + LBody.GetMass;
    end;

    // if the entity is not blocking
    if LResult <> PUSH_BLOCKED then
      Continue;
    // if the blocking entity is a projectile
    if FWorld.IsProjectile(LCheck) then
    begin
      FWorld.Explode(LCheck);
      Continue;
    end;
    // if blocking entities should be crushed
    if (AFlags and D3_PUSHFL_CRUSH) <> 0 then
    begin
      FWorld.Crush(LCheck, APusher.Entity, LPushResults.C.Id);
      Continue;
    end;
    // if the entity is an active articulated figure and gibs
    if FWorld.IsActiveGibbingFigure(LCheck) then
      FWorld.Gib(LCheck);
    // if the entity is a moveable item and gibs
    if FWorld.IsGibbingMoveableItem(LCheck) then
      FWorld.Gib(LCheck);
    // blocked
    Blocked(AResults, LPushResults, LCheck, LModel);
    if not LWasEnabled then
      LModel.Disable;
    Exit;
  end;

  if not LWasEnabled then
    LModel.Disable;
end;

function TD3Push.ClipRotationalPush(var AResults: TCollisionTrace; const APusher: TD3Pusher; const AFlags: Integer;
  const ANewAxis: TIdMat3; const ARotation: TIdRotation): Single;
var
  LModel: ID3PushClipModel;
  LEntities: TArray<TObject>;
  LCheck: TObject;
  LBody: ID3PushBody;
  LBounds, LPushBounds: TGeoBounds;
  LRotation, LClipRotation: TIdRotation;
  LClipAxis, LOldAxis: TIdMat3;
  LPushResults: TCollisionTrace;
  LWasEnabled: Boolean;
  LResult: Integer;
  LZero: TIdVec3;
begin
  LModel := APusher.Model;
  Result := 0.0;
  ClearTrace(AResults, LModel.GetOrigin, ANewAxis);
  if ARotation.Angle = 0.0 then
    Exit;

  // get bounds for the whole movement
  LBounds := LModel.GetBounds;
  if LBounds.Mins.X >= LBounds.Maxs.X then
    Exit;
  LRotation := ARotation;
  LPushBounds := TIdBoundsRotation.FromBoundsRotation(LBounds, TD3ClipConvert.ToGeo(LModel.GetOrigin),
    TD3ClipConvert.ToGeo(LModel.GetAxis), LRotation);

  LWasEnabled := LModel.IsEnabled;
  // make sure we don't get the pushing clip model in the list
  LModel.Disable;
  LEntities := FWorld.EntitiesTouchingBounds(LPushBounds);
  // discard entities we cannot or should not push
  LEntities := DiscardEntities(LEntities, AFlags, APusher);

  if (AFlags and D3_PUSHFL_CLIP) <> 0 then
  begin
    // disable to be pushed entities for collision detection
    for LCheck in LEntities do
      FWorld.GetBody(LCheck).DisableClip;
    FWorld.ClipRotation(AResults, LModel, LModel.GetOrigin, LRotation, LModel.GetAxis, APusher.Body.GetClipMask);
    // enable to be pushed entities for collision detection
    for LCheck in LEntities do
      FWorld.GetBody(LCheck).EnableClip;
    if AResults.Fraction = 0.0 then
    begin
      if LWasEnabled then
        LModel.Enable;
      Exit;
    end;
    LClipRotation := LRotation * AResults.Fraction;
    LClipAxis := TD3ClipConvert.ToId(AResults.EndAxis);
  end
  else
  begin
    LClipRotation := LRotation;
    LClipAxis := ANewAxis;
  end;

  // we have to enable the clip model because we use it during pushing
  LModel.Enable;
  // save pusher old position
  LOldAxis := LModel.GetAxis;
  LZero.Zero;

  // try to push all the entities
  for LCheck in LEntities do
  begin
    LBody := FWorld.GetBody(LCheck);
    // disable the entity for collision detection
    LBody.DisableClip;
    LPushResults := Default(TCollisionTrace);
    LResult := TryRotatePushEntity(LPushResults, LCheck, LModel, LClipAxis, LClipRotation);
    // enable the entity for collision detection
    LBody.EnableClip;

    // if the entity is pushed
    if LResult = PUSH_OK then
    begin
      // set the pusher in the rotated position
      LModel.Link(LModel.GetOrigin, ANewAxis);
      // the entity might be pushed off the ground
      LBody.EvaluateContacts;
      // put pusher back in old position
      LModel.Link(LModel.GetOrigin, LOldAxis);
      // wake up this object
      FWorld.ApplyImpulse(LCheck, APusher.Entity, LModel.GetId, LModel.GetOrigin, LZero);
      // add mass of pushed entity
      Result := Result + LBody.GetMass;
    end;

    // if the entity is not blocking
    if LResult <> PUSH_BLOCKED then
      Continue;
    // if the blocking entity is a projectile
    if FWorld.IsProjectile(LCheck) then
    begin
      FWorld.Explode(LCheck);
      Continue;
    end;
    // if blocking entities should be crushed
    if (AFlags and D3_PUSHFL_CRUSH) <> 0 then
    begin
      FWorld.Crush(LCheck, APusher.Entity, LPushResults.C.Id);
      Continue;
    end;
    // if the entity is an active articulated figure and gibs
    if FWorld.IsActiveGibbingFigure(LCheck) then
      FWorld.Gib(LCheck);
    // blocked
    Blocked(AResults, LPushResults, LCheck, LModel);
    if not LWasEnabled then
      LModel.Disable;
    Exit;
  end;

  if not LWasEnabled then
    LModel.Disable;
end;

function TD3Push.ClipPush(var AResults: TCollisionTrace; const APusher: TD3Pusher; const AFlags: Integer;
  const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;
var
  LTranslation, LZero: TIdVec3;
  LRotation: TIdRotation;
begin
  Result := 0.0;
  ClearTrace(AResults, ANewOrigin, ANewAxis);

  // translational push
  LTranslation := ANewOrigin - AOldOrigin;
  LZero.Zero;
  // if the pusher translates
  if LTranslation <> LZero then
  begin
    Result := Result + ClipTranslationalPush(AResults, APusher, AFlags, ANewOrigin, LTranslation);
    if AResults.Fraction < 1.0 then
    begin
      ANewOrigin := AOldOrigin;
      ANewAxis := AOldAxis;
      Exit;
    end;
  end
  else
    ANewOrigin := AOldOrigin;

  // rotational push
  LRotation := TIdRotationConversions.MatToRotation(AOldAxis.Transpose * ANewAxis);
  LRotation.SetOrigin(ANewOrigin);
  LRotation.Normalize180;
  // recalculate the rotation matrix to avoid accumulating rounding errors
  LRotation.ReCalculateMatrix;

  // if the pusher rotates
  if LRotation.Angle <> 0.0 then
  begin
    // recalculate new axis to avoid floating point rounding problems
    ANewAxis := AOldAxis * LRotation.ToMat3;
    ANewAxis.OrthoNormalizeSelf;
    ANewAxis.FixDenormals;
    ANewAxis.FixDegeneracies;
    APusher.Model.SetPosition(ANewOrigin, AOldAxis);
    Result := Result + ClipRotationalPush(AResults, APusher, AFlags, ANewAxis, LRotation);
    if AResults.Fraction < 1.0 then
    begin
      ANewOrigin := AOldOrigin;
      ANewAxis := AOldAxis;
      Exit;
    end;
  end
  else
    ANewAxis := AOldAxis;
end;

end.
