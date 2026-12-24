{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the parametric physics (linear motion)    }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\physics\Physics_Parametric.cpp:  }
{  the extrapolations and interpolations of the position and of the angles,    }
{  the master, the clip model and the push of a pusher (ClipPush through the   }
{  host, isBlocked, GetBlockingEntity), SaveState and RestoreState of the      }
{  position (the curves are only read). No spline. The curves are             }
{  TIdExtrapolate and                                                          }
{  TIdInterpolateAccelDecelLinear of Framework\Matematica\MathCore.            }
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
unit DelphiDoom.D3Game.PhysicsParametric;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Extrapolate,
  DelphiDoom.MathCore.Float.Interpolate.AccelDecelLinear, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.PhysicsClip, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>
  ///   idPhysics_Parametric: the position and the angles follow an extrapolation or an interpolation with acceleration
  ///   and deceleration over time, set by the owner (doors, movers). When the motion is over the body rests: the
  ///   entity stops thinking about physics. A body bound to a master (<c>SetMaster</c>) moves in the master's space:
  ///   the local origin and angles are the ones that the curves give. A pusher (<c>SetPusher</c>) pushes what is in
  ///   its way through the host (<c>ClipPush</c>, idPush); blocked, it stays where it was and says who blocked it
  ///   (<c>ID3PushBlocking</c>). No spline.
  /// </summary>
  TD3PhysicsParametric = class(TInterfacedObject, ID3Physics, ID3PushBlocking, ID3PhysicsState)
  strict private
  type
    // the part of parametricPState_t that Evaluate changes (the curves are only read: they need no copy)
    TSavedState = record
      Time, AtRest: Integer;
      Origin, LocalOrigin: TIdVec3;
      Angles, LocalAngles: TIdAngles;
      Axis: TIdMat3;
    end;
  var
    FHost: TD3PhysicsHost;
    FTime: Integer;
    FAtRest: Integer;
    FOrigin: TIdVec3;
    FAxis: TIdMat3;
    FLocalOrigin: TIdVec3;
    FMins: TIdVec3;
    FMaxs: TIdVec3;
    FClip: TD3PhysicsClip;
    FLinearExtrapolation: TIdExtrapolate<TIdVec3>;
    FLinearInterpolation: TIdInterpolateAccelDecelLinear<TIdVec3>;
    FAngles: TIdAngles;
    FLocalAngles: TIdAngles;
    FAngularExtrapolation: TIdExtrapolate<TIdAngles>;
    FAngularInterpolation: TIdInterpolateAccelDecelLinear<TIdAngles>;
    FHasMaster: Boolean;
    FOrientated: Boolean;
    FIsPusher: Boolean;
    FPushFlags: Integer;
    FBlockingEntityNumber: Integer;
    FSaved: TSavedState;
    function TestIfAtRest: Boolean;
    procedure Rest;
  public
    /// <summary>A body at rest at the origin</summary>
    /// <param name="AMins">the bounds of the body relative to its origin (the clip model's)</param>
    /// <param name="AClip">the game's clip, nil for none (the bounds are then given)</param>
    /// <param name="ASelf">the entity the physics belongs to</param>
    constructor Create(const AHost: TD3PhysicsHost; const AMins, AMaxs: TIdVec3; const AClip: TD3Clip = nil;
      const ASelf: TObject = nil);
    destructor Destroy; override;
    /// <summary>The axis of the body</summary>
    function GetAxis: TIdMat3;
    /// <summary>Moves the body to an axis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>Takes the clip model of the body</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>The clip model of the body</summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>1 with a clip model, 0 without</summary>
    function GetNumClipModels: Integer;
    /// <summary>The contents of the clip model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the clip model</summary>
    function GetContents: Integer;
    /// <summary>Takes the clip model out of the collision tests</summary>
    procedure DisableClip;
    /// <summary>Puts the clip model back in the collision tests</summary>
    procedure EnableClip;
    /// <summary>Takes the clip model out of the clip sectors</summary>
    procedure UnlinkClip;
    /// <summary>Links the clip model at the current position</summary>
    procedure LinkClip;
    /// <summary>The contents met where the body is</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics_Parametric::Activate</summary>
    procedure Activate;
    /// <summary>idPhysics_Parametric::SetLinearExtrapolation (the type is an ID_EXTRAPOLATION_ constant)</summary>
    procedure SetLinearExtrapolation(const AType, ATime, ADuration: Integer; const ABase, ASpeed, ABaseSpeed: TIdVec3);
    /// <summary>idPhysics_Parametric::SetLinearInterpolation</summary>
    procedure SetLinearInterpolation(const ATime, AAccelTime, ADecelTime, ADuration: Integer;
      const AStartPos, AEndPos: TIdVec3);
    /// <summary>The ID_EXTRAPOLATION_ type of the position</summary>
    function GetLinearExtrapolationType: Integer;
    /// <summary>idPhysics_Parametric::GetLinearVelocity: that of the linear extrapolation now, in local space</summary>
    function GetLinearVelocity: TIdVec3;
    /// <summary>idPhysics_Parametric::SetAngularExtrapolation</summary>
    procedure SetAngularExtrapolation(const AType, ATime, ADuration: Integer; const ABase, ASpeed,
      ABaseSpeed: TIdAngles);
    /// <summary>idPhysics_Parametric::SetAngularInterpolation</summary>
    procedure SetAngularInterpolation(const ATime, AAccelTime, ADecelTime, ADuration: Integer;
      const AStartAng, AEndAng: TIdAngles);
    /// <summary>The ID_EXTRAPOLATION_ type of the angles</summary>
    function GetAngularExtrapolationType: Integer;
    /// <summary>idPhysics_Parametric::GetLocalAngles</summary>
    function GetLocalAngles: TIdAngles;
    /// <summary>idPhysics_Parametric::GetAngles: the world angles (those of the axis for a pusher)</summary>
    function GetAngles: TIdAngles;
    /// <summary>idPhysics_Parametric::SetPusher( flags ): the body pushes what is in its way (flags PUSHFL_)</summary>
    procedure SetPusher(const AFlags: Integer = 0);
    /// <summary>idPhysics_Parametric::GetBlockingEntity: the number of the entity, -1 when not blocked</summary>
    function GetBlockingEntityNumber: Integer;
    /// <summary>idPhysics_Parametric::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics_Parametric::RestoreState: the saved position, the clip model linked there</summary>
    procedure RestoreState;
    /// <summary>Binds the body to a master, or unbinds it</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>True: this is a parametric physics</summary>
    function IsParametric: Boolean;
    /// <summary>idPhysics_Parametric::GetLocalOrigin</summary>
    function GetLocalOrigin: TIdVec3;
    /// <summary>The world position</summary>
    function GetOrigin: TIdVec3;
    /// <summary>Moves the body to a position, in the space of the master if it has one</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The lower corner of the bounds in the world</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The upper corner of the bounds in the world</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>idPhysics_Parametric::Evaluate: moves the body to the time; True if it moved</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>idPhysics_Parametric::UpdateTime: shifts the curves to the time</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>The time of the last change or evaluation</summary>
    function GetTime: Integer;
    /// <summary>When the movement ends, 0 for never</summary>
    function GetLinearEndTime: Integer;
    /// <summary>When the rotation ends, 0 for never</summary>
    function GetAngularEndTime: Integer;
    /// <summary>Whether the body rests</summary>
    function IsAtRest: Boolean;
    /// <summary>idPhysics_Parametric::GetRestStartTime</summary>
    function GetRestStartTime: Integer;
    /// <summary>
    ///   The physics a mover makes in its spawn function: <c>physicsObj.SetClipModel( new idClipModel( GetPhysics()->
    ///   GetClipModel() ), 1.0f )</c>. With a clip, the clip model is a copy of the one of the current physics (the
    ///   default clip model of the game if it has none, as the original's <c>GetClipModel</c> gives) and the bounds
    ///   are its own; with no clip the bounds are the given ones. The caller sets the origin next.
    /// </summary>
    class function CreateMoverPhysics(const AHost: TD3PhysicsHost; const ACurrent: ID3Physics; const AMins,
      AMaxs: TIdVec3; const AClip: TD3Clip; const ASelf: TObject): TD3PhysicsParametric; static;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Curve.Arithmetic.Vec3,
  DelphiDoom.MathCore.Float.Curve.Arithmetic.Angles, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.ClipConvert;

constructor TD3PhysicsParametric.Create(const AHost: TD3PhysicsHost; const AMins, AMaxs: TIdVec3;
  const AClip: TD3Clip; const ASelf: TObject);
begin
  inherited Create;
  FClip := TD3PhysicsClip.Create(AClip, ASelf);
  FAxis := TIdMat3.Identity;
  FHost := AHost;
  FMins := AMins;
  FMaxs := AMaxs;
  FTime := FHost.GetTime();
  FAtRest := -1;
  FBlockingEntityNumber := -1;
  FOrigin.Zero;
  FLocalOrigin.Zero;
  FLinearExtrapolation := TIdExtrapolate<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create);
  FLinearExtrapolation.Init(0, 0, TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 0),
    ID_EXTRAPOLATION_NONE);
  FLinearInterpolation := TIdInterpolateAccelDecelLinear<TIdVec3>.Create(TIdCurveVec3Arithmetic.Create);
  FLinearInterpolation.Init(0, 0, 0, 0, TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, 0));
  FAngles.Zero;
  FLocalAngles.Zero;
  FAngularExtrapolation := TIdExtrapolate<TIdAngles>.Create(TIdCurveAnglesArithmetic.Create);
  FAngularExtrapolation.Init(0, 0, TIdAngles.Create(0, 0, 0), TIdAngles.Create(0, 0, 0), TIdAngles.Create(0, 0, 0),
    ID_EXTRAPOLATION_NONE);
  FAngularInterpolation := TIdInterpolateAccelDecelLinear<TIdAngles>.Create(TIdCurveAnglesArithmetic.Create);
  FAngularInterpolation.Init(0, 0, 0, 0, TIdAngles.Create(0, 0, 0), TIdAngles.Create(0, 0, 0));
end;

destructor TD3PhysicsParametric.Destroy;
begin
  FAngularInterpolation.Free;
  FAngularExtrapolation.Free;
  FClip.Free;
  FLinearInterpolation.Free;
  FLinearExtrapolation.Free;
  inherited Destroy;
end;

procedure TD3PhysicsParametric.Activate;
begin
  FAtRest := -1;
  FHost.BecomeActive(D3_TH_PHYSICS);
end;

function TD3PhysicsParametric.TestIfAtRest: Boolean;
begin
  if ((FLinearExtrapolation.GetExtrapolationType and not ID_EXTRAPOLATION_NOSTOP) = ID_EXTRAPOLATION_NONE) and
    ((FAngularExtrapolation.GetExtrapolationType and not ID_EXTRAPOLATION_NOSTOP) = ID_EXTRAPOLATION_NONE) and
    (FLinearInterpolation.GetDuration = 0) and (FAngularInterpolation.GetDuration = 0) then
    Exit(True);
  if not FLinearExtrapolation.IsDone(FTime) then
    Exit(False);
  if not FAngularExtrapolation.IsDone(FTime) then
    Exit(False);
  if not FLinearInterpolation.IsDone(FTime) then
    Exit(False);
  if not FAngularInterpolation.IsDone(FTime) then
    Exit(False);
  Result := True;
end;

procedure TD3PhysicsParametric.Rest;
begin
  FAtRest := FHost.GetTime();
  FHost.BecomeInactive(D3_TH_PHYSICS);
end;

procedure TD3PhysicsParametric.SetLinearExtrapolation(const AType, ATime, ADuration: Integer; const ABase, ASpeed,
  ABaseSpeed: TIdVec3);
begin
  FTime := FHost.GetTime();
  FLinearExtrapolation.Init(ATime, ADuration, ABase, ABaseSpeed, ASpeed, AType);
  FLocalOrigin := ABase;
  Activate;
end;

procedure TD3PhysicsParametric.SetLinearInterpolation(const ATime, AAccelTime, ADecelTime, ADuration: Integer;
  const AStartPos, AEndPos: TIdVec3);
begin
  FTime := FHost.GetTime();
  FLinearInterpolation.Init(ATime, AAccelTime, ADecelTime, ADuration, AStartPos, AEndPos);
  FLocalOrigin := AStartPos;
  Activate;
end;

function TD3PhysicsParametric.GetLinearExtrapolationType: Integer;
begin
  Result := FLinearExtrapolation.GetExtrapolationType;
end;

function TD3PhysicsParametric.GetLinearVelocity: TIdVec3;
begin
  Result := FLinearExtrapolation.GetCurrentSpeed(FHost.GetTime());
end;

procedure TD3PhysicsParametric.SetAngularExtrapolation(const AType, ATime, ADuration: Integer; const ABase, ASpeed,
  ABaseSpeed: TIdAngles);
begin
  FTime := FHost.GetTime();
  FAngularExtrapolation.Init(ATime, ADuration, ABase, ABaseSpeed, ASpeed, AType);
  FLocalAngles := ABase;
  Activate;
end;

procedure TD3PhysicsParametric.SetAngularInterpolation(const ATime, AAccelTime, ADecelTime, ADuration: Integer;
  const AStartAng, AEndAng: TIdAngles);
begin
  FTime := FHost.GetTime();
  FAngularInterpolation.Init(ATime, AAccelTime, ADecelTime, ADuration, AStartAng, AEndAng);
  FLocalAngles := AStartAng;
  Activate;
end;

function TD3PhysicsParametric.GetAngularExtrapolationType: Integer;
begin
  Result := FAngularExtrapolation.GetExtrapolationType;
end;

function TD3PhysicsParametric.GetLocalAngles: TIdAngles;
begin
  Result := FLocalAngles;
end;

function TD3PhysicsParametric.GetAngles: TIdAngles;
begin
  Result := FAngles;
end;

procedure TD3PhysicsParametric.SetPusher(const AFlags: Integer);
begin
  FIsPusher := True;
  FPushFlags := AFlags;
end;

function TD3PhysicsParametric.GetBlockingEntityNumber: Integer;
begin
  Result := FBlockingEntityNumber;
end;

procedure TD3PhysicsParametric.SaveState;
begin
  FSaved.Time := FTime;
  FSaved.AtRest := FAtRest;
  FSaved.Origin := FOrigin;
  FSaved.LocalOrigin := FLocalOrigin;
  FSaved.Angles := FAngles;
  FSaved.LocalAngles := FLocalAngles;
  FSaved.Axis := FAxis;
end;

procedure TD3PhysicsParametric.RestoreState;
begin
  FTime := FSaved.Time;
  FAtRest := FSaved.AtRest;
  FOrigin := FSaved.Origin;
  FLocalOrigin := FSaved.LocalOrigin;
  FAngles := FSaved.Angles;
  FLocalAngles := FSaved.LocalAngles;
  FAxis := FSaved.Axis;
  FClip.LinkClip(FOrigin, FAxis);
end;

function TD3PhysicsParametric.IsParametric: Boolean;
begin
  Result := True;
end;

procedure TD3PhysicsParametric.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LZero: TIdVec3;
  LZeroAngles: TIdAngles;
begin
  if AHasMaster then
  begin
    if not FHasMaster then
    begin
      // transform from world space to master space
      FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
      FLocalOrigin := (FOrigin - LMasterOrigin) * LMasterAxis.Transpose;
      if AOrientated then
        FLocalAngles := TIdRotationConversions.MatToAngles(FAxis * LMasterAxis.Transpose)
      else
        FLocalAngles := TIdRotationConversions.MatToAngles(FAxis);
      FLinearExtrapolation.SetStartValue(FLocalOrigin);
      FAngularExtrapolation.SetStartValue(FLocalAngles);
      FHasMaster := True;
      FOrientated := AOrientated;
    end;
  end
  else if FHasMaster then
  begin
    // transform from master space to world space
    FLocalOrigin := FOrigin;
    FLocalAngles := FAngles;
    LZero.Zero;
    LZeroAngles.Zero;
    SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FOrigin, LZero, LZero);
    SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FAngles, LZeroAngles, LZeroAngles);
    FHasMaster := False;
  end;
end;

function TD3PhysicsParametric.GetLocalOrigin: TIdVec3;
begin
  Result := FLocalOrigin;
end;

function TD3PhysicsParametric.GetOrigin: TIdVec3;
begin
  Result := FOrigin;
end;

procedure TD3PhysicsParametric.SetOrigin(const AOrigin: TIdVec3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FLinearExtrapolation.SetStartValue(AOrigin);
  FLinearInterpolation.SetStartValue(AOrigin);
  FLocalOrigin := FLinearExtrapolation.GetCurrentValue(FTime);
  if FHasMaster then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FOrigin := LMasterOrigin + FLocalOrigin * LMasterAxis;
  end
  else
    FOrigin := FLocalOrigin;
  FClip.LinkClip(FOrigin, FAxis);
  Activate;
end;

function TD3PhysicsParametric.GetAbsBoundsMin: TIdVec3;
var
  LMins: TIdVec3;
  LMaxs: TIdVec3;
begin
  if FClip.GetAbsBounds(LMins, LMaxs) then
    Result := LMins
  else
    Result := FMins + FOrigin;
end;

function TD3PhysicsParametric.GetAbsBoundsMax: TIdVec3;
var
  LMins: TIdVec3;
  LMaxs: TIdVec3;
begin
  if FClip.GetAbsBounds(LMins, LMaxs) then
    Result := LMaxs
  else
    Result := FMaxs + FOrigin;
end;

function TD3PhysicsParametric.GetAxis: TIdMat3;
begin
  Result := FAxis;
end;

procedure TD3PhysicsParametric.SetAxis(const AAxis: TIdMat3);
var
  LMasterAxis: TIdMat3;
  LMasterOrigin: TIdVec3;
begin
  FLocalAngles := TIdRotationConversions.MatToAngles(AAxis);
  FAngularExtrapolation.SetStartValue(FLocalAngles);
  FAngularInterpolation.SetStartValue(FLocalAngles);
  FLocalAngles := FAngularExtrapolation.GetCurrentValue(FTime);
  if FHasMaster and FOrientated then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    FAxis := TIdRotationConversions.AnglesToMat(FLocalAngles) * LMasterAxis;
    FAngles := TIdRotationConversions.MatToAngles(FAxis);
  end
  else
  begin
    FAxis := TIdRotationConversions.AnglesToMat(FLocalAngles);
    FAngles := FLocalAngles;
  end;
  FClip.LinkClip(FOrigin, FAxis);
  Activate;
end;

procedure TD3PhysicsParametric.SetClipModel(const AModel: TD3ClipModel);
begin
  FClip.SetClipModel(AModel, FOrigin, FAxis);
end;

function TD3PhysicsParametric.GetClipModel: TD3ClipModel;
begin
  Result := FClip.GetClipModel;
end;

function TD3PhysicsParametric.GetNumClipModels: Integer;
begin
  Result := FClip.GetNumClipModels;
end;

procedure TD3PhysicsParametric.SetContents(const AContents: Integer);
begin
  FClip.SetContents(AContents);
end;

function TD3PhysicsParametric.GetContents: Integer;
begin
  Result := FClip.GetContents;
end;

procedure TD3PhysicsParametric.DisableClip;
begin
  FClip.DisableClip;
end;

procedure TD3PhysicsParametric.EnableClip;
begin
  FClip.EnableClip;
end;

procedure TD3PhysicsParametric.UnlinkClip;
begin
  FClip.UnlinkClip;
end;

procedure TD3PhysicsParametric.LinkClip;
begin
  FClip.LinkClip(FOrigin, FAxis);
end;

function TD3PhysicsParametric.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  Result := FClip.ClipContents(AModel);
end;

class function TD3PhysicsParametric.CreateMoverPhysics(const AHost: TD3PhysicsHost; const ACurrent: ID3Physics;
  const AMins, AMaxs: TIdVec3; const AClip: TD3Clip; const ASelf: TObject): TD3PhysicsParametric;
var
  LSource: TD3ClipModel;
  LMins: TIdVec3;
  LMaxs: TIdVec3;
begin
  LMins := AMins;
  LMaxs := AMaxs;
  LSource := nil;
  if Assigned(AClip) then
  begin
    if ACurrent.GetNumClipModels > 0 then
      LSource := ACurrent.GetClipModel
    else
      LSource := AClip.DefaultClipModel;
    LMins := TD3ClipConvert.ToId(LSource.Bounds.Mins);
    LMaxs := TD3ClipConvert.ToId(LSource.Bounds.Maxs);
  end;
  Result := TD3PhysicsParametric.Create(AHost, LMins, LMaxs, AClip, ASelf);
  if Assigned(LSource) then
    Result.SetClipModel(TD3ClipModel.Create(LSource));
end;

function TD3PhysicsParametric.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LOldOrigin: TIdVec3;
  LOldAxis: TIdMat3;
  LOldLocalOrigin: TIdVec3;
  LOldLocalAngles: TIdAngles;
  LOldAngles: TIdAngles;
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LPushResults: TCollisionTrace;
begin
  FBlockingEntityNumber := -1;
  LOldLocalOrigin := FLocalOrigin;
  LOldOrigin := FOrigin;
  LOldLocalAngles := FLocalAngles;
  LOldAngles := FAngles;
  LOldAxis := FAxis;
  FLocalOrigin.Zero;
  FLocalAngles.Zero;
  if FLinearInterpolation.GetDuration <> 0 then
    FLocalOrigin := FLocalOrigin + FLinearInterpolation.GetCurrentValue(AEndTimeMSec)
  else
    FLocalOrigin := FLocalOrigin + FLinearExtrapolation.GetCurrentValue(AEndTimeMSec);
  if FAngularInterpolation.GetDuration <> 0 then
    FLocalAngles := FLocalAngles + FAngularInterpolation.GetCurrentValue(AEndTimeMSec)
  else
    FLocalAngles := FLocalAngles + FAngularExtrapolation.GetCurrentValue(AEndTimeMSec);
  FLocalAngles.Normalize360;
  FOrigin := FLocalOrigin;
  FAngles := FLocalAngles;
  FAxis := TIdRotationConversions.AnglesToMat(FLocalAngles);
  if FHasMaster then
  begin
    FHost.GetMasterPosition(LMasterOrigin, LMasterAxis);
    if LMasterAxis.IsRotated then
    begin
      FOrigin := FOrigin * LMasterAxis + LMasterOrigin;
      if FOrientated then
      begin
        FAxis := FAxis * LMasterAxis;
        FAngles := TIdRotationConversions.MatToAngles(FAxis);
      end;
    end
    else
      FOrigin := FOrigin + LMasterOrigin;
  end;
  if FIsPusher then
  begin
    if Assigned(FHost.ClipPush) then
    begin
      LPushResults := Default(TCollisionTrace);
      FHost.ClipPush(LPushResults, FPushFlags, LOldOrigin, LOldAxis, FOrigin, FAxis);
      if LPushResults.Fraction < 1.0 then
      begin
        FClip.LinkClip(LOldOrigin, LOldAxis);
        FLocalOrigin := LOldLocalOrigin;
        FOrigin := LOldOrigin;
        FLocalAngles := LOldLocalAngles;
        FAngles := LOldAngles;
        FAxis := LOldAxis;
        FBlockingEntityNumber := LPushResults.C.EntityNum;
        Exit(False);
      end;
    end;
    FAngles := TIdRotationConversions.MatToAngles(FAxis);
  end;
  FClip.LinkClip(FOrigin, FAxis);
  FTime := AEndTimeMSec;
  if TestIfAtRest then
    Rest;
  Result := (FOrigin <> LOldOrigin) or (FAxis <> LOldAxis);
end;

procedure TD3PhysicsParametric.UpdateTime(const AEndTimeMSec: Integer);
var
  LLeap: Integer;
begin
  LLeap := AEndTimeMSec - FTime;
  FTime := AEndTimeMSec;
  // move the trajectory start times to sync the trajectory with the current endTime
  FLinearExtrapolation.SetStartTime(FLinearExtrapolation.GetStartTime + LLeap);
  FLinearInterpolation.SetStartTime(FLinearInterpolation.GetStartTime + LLeap);
  FAngularExtrapolation.SetStartTime(FAngularExtrapolation.GetStartTime + LLeap);
  FAngularInterpolation.SetStartTime(FAngularInterpolation.GetStartTime + LLeap);
end;

function TD3PhysicsParametric.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3PhysicsParametric.GetLinearEndTime: Integer;
begin
  if FLinearInterpolation.GetDuration <> 0 then
    Result := Trunc(FLinearInterpolation.GetEndTime)
  else
    Result := Trunc(FLinearExtrapolation.GetEndTime);
end;

function TD3PhysicsParametric.GetAngularEndTime: Integer;
begin
  if FAngularInterpolation.GetDuration <> 0 then
    Result := Trunc(FAngularInterpolation.GetEndTime)
  else
    Result := Trunc(FAngularExtrapolation.GetEndTime);
end;

function TD3PhysicsParametric.IsAtRest: Boolean;
begin
  Result := FAtRest >= 0;
end;

function TD3PhysicsParametric.GetRestStartTime: Integer;
begin
  Result := FAtRest;
end;

end.
