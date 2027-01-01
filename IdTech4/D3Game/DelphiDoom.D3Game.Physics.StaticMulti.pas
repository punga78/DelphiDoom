{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - static physics with several clip models   }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_StaticMulti.cpp          }
{  (idPhysics_StaticMulti).                                                    }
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
unit DelphiDoom.D3Game.Physics.StaticMulti;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPhysics_StaticMulti: a body that does not move by itself, made of parts with a clip model, an origin and an
  ///   axis each. The id of the clip model of a part is the index of the part. The body as a whole is where its first
  ///   part is: moving it moves every part.
  /// </summary>
  TD3PhysicsStaticMulti = class(TInterfacedObject, ID3Physics)
  strict private
    type
      /// <summary>staticPState_t and the clip model of a part</summary>
      TPart = record
        Model: TD3ClipModel;
        Origin: TIdVec3;
        Axis: TIdMat3;
        LocalOrigin: TIdVec3;
        LocalAxis: TIdMat3;
      end;
  strict private
    FClip: TD3Clip;
    // the entity the parts belong to; not owned
    FSelf: TObject;
    FMasterPosition: TD3MasterPositionFunc;
    FParts: TArray<TPart>;
    FHasMaster: Boolean;
    FOrientated: Boolean;
    FTime: Integer;
    class function DefaultPart: TPart; static;
    procedure Link(const AIndex: Integer);
    procedure StorePosition(const AIndex: Integer);
    procedure FollowMaster(const AIndex: Integer; const AMasterOrigin: TIdVec3; const AMasterAxis: TIdMat3);
    procedure GetMaster(out AOrigin: TIdVec3; out AAxis: TIdMat3);
    function AbsBounds: TGeoBounds;
    function HasPart(const AId: Integer): Boolean;
  public
    /// <summary>
    ///   A body with one part at the origin and no clip model, for an entity; the clip links the models, the master
    ///   position function is needed only for a bound body
    /// </summary>
    constructor Create(const AClip: TD3Clip; const ASelf: TObject; const AMasterPosition: TD3MasterPositionFunc);
    /// <summary>Frees the clip models of the parts</summary>
    destructor Destroy; override;
    /// <summary>
    ///   idPhysics_StaticMulti::SetClipModel: gives a part its clip model (nil: none) and links it where the part is;
    ///   the list grows as needed and loses the parts without a model at its end (one always stays). The old model is
    ///   freed only when asked
    /// </summary>
    procedure SetPart(const AModel: TD3ClipModel; const AId: Integer; const AFreeOld: Boolean);
    /// <summary>idPhysics_StaticMulti::RemoveIndex: the part goes with its model, the following ones move down</summary>
    procedure RemovePart(const AId: Integer);
    /// <summary>SetOrigin( origin, id ); nothing for an id that is not there</summary>
    procedure SetPartOrigin(const AId: Integer; const AOrigin: TIdVec3);
    /// <summary>SetAxis( axis, id ); nothing for an id that is not there</summary>
    procedure SetPartAxis(const AId: Integer; const AAxis: TIdMat3);
    /// <summary>GetClipModel( id ): nil if there is none</summary>
    function GetPart(const AId: Integer): TD3ClipModel;
    /// <summary>Nothing: a static body is never woken up</summary>
    procedure Activate;
    /// <summary>Every part follows (or stops following) the master of the entity</summary>
    procedure SetMaster(const AHasMaster, AOrientated: Boolean);
    /// <summary>False</summary>
    function IsParametric: Boolean;
    /// <summary>The origin of the first part</summary>
    function GetOrigin: TIdVec3;
    /// <summary>SetOrigin( origin, -1 ): moves every part so that the first one is there</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>The axis of the first part</summary>
    function GetAxis: TIdMat3;
    /// <summary>SetAxis( axis, -1 ): turns every part about the origin of the first one</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>The lower corner of the bounds of every part; the origin without clip models</summary>
    function GetAbsBoundsMin: TIdVec3;
    /// <summary>The upper corner of the bounds of every part; the origin without clip models</summary>
    function GetAbsBoundsMax: TIdVec3;
    /// <summary>Follows the master; true only with one</summary>
    function Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
    /// <summary>Sets the time of the physics</summary>
    procedure UpdateTime(const AEndTimeMSec: Integer);
    /// <summary>The time of the last evaluation</summary>
    function GetTime: Integer;
    /// <summary>0: no motion to end</summary>
    function GetLinearEndTime: Integer;
    /// <summary>0: no motion to end</summary>
    function GetAngularEndTime: Integer;
    /// <summary>True</summary>
    function IsAtRest: Boolean;
    /// <summary>The model of the first part (the one before is freed)</summary>
    procedure SetClipModel(const AModel: TD3ClipModel);
    /// <summary>The model of the first part, nil if it has none</summary>
    function GetClipModel: TD3ClipModel;
    /// <summary>The number of parts</summary>
    function GetNumClipModels: Integer;
    /// <summary>The contents of every model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the models together</summary>
    function GetContents: Integer;
    /// <summary>Disables every model</summary>
    procedure DisableClip;
    /// <summary>Enables every model</summary>
    procedure EnableClip;
    /// <summary>Takes every model out of the clip</summary>
    procedure UnlinkClip;
    /// <summary>Links every model where its part is</summary>
    procedure LinkClip;
    /// <summary>The contents of every model in a clip model, or in the world when it is nil</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>idPhysics_StaticMulti::Save without the self object: the parts, the master and the time</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   idPhysics_StaticMulti::Restore: the positions of the parts. The models are given afterwards by who restores
    ///   the entity (<c>RestorePart</c>), which makes them again
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>Gives a part its model after <c>RestoreFrom</c>, without changing the list</summary>
    procedure RestorePart(const AId: Integer; const AModel: TD3ClipModel);
  end;

implementation

uses
  System.SysUtils;

const
  SClip = 'AClip';

constructor TD3PhysicsStaticMulti.Create(const AClip: TD3Clip; const ASelf: TObject;
  const AMasterPosition: TD3MasterPositionFunc);
begin
  inherited Create;
  if not Assigned(AClip) then
    raise EArgumentNilException.Create(SClip);
  FClip := AClip;
  FSelf := ASelf;
  FMasterPosition := AMasterPosition;
  FParts := [DefaultPart];
end;

destructor TD3PhysicsStaticMulti.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    FParts[LIndex].Model.Free;
  inherited Destroy;
end;

class function TD3PhysicsStaticMulti.DefaultPart: TPart;
begin
  Result.Model := nil;
  Result.Origin.Zero;
  Result.Axis := TIdMat3.Identity;
  Result.LocalOrigin.Zero;
  Result.LocalAxis := TIdMat3.Identity;
end;

procedure TD3PhysicsStaticMulti.Link(const AIndex: Integer);
begin
  if Assigned(FParts[AIndex].Model) then
    FClip.Link(FParts[AIndex].Model, FSelf, AIndex, FParts[AIndex].Origin, FParts[AIndex].Axis);
end;

procedure TD3PhysicsStaticMulti.GetMaster(out AOrigin: TIdVec3; out AAxis: TIdMat3);
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  if Assigned(FMasterPosition) then
    FMasterPosition(AOrigin, AAxis);
end;

function TD3PhysicsStaticMulti.HasPart(const AId: Integer): Boolean;
begin
  Result := (AId >= 0) and (AId < Length(FParts));
end;

// the local position of a part from the one in the world
procedure TD3PhysicsStaticMulti.StorePosition(const AIndex: Integer);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  FParts[AIndex].LocalOrigin := FParts[AIndex].Origin;
  FParts[AIndex].LocalAxis := FParts[AIndex].Axis;
  if not FHasMaster then
    Exit;
  GetMaster(LMasterOrigin, LMasterAxis);
  FParts[AIndex].LocalOrigin := (FParts[AIndex].Origin - LMasterOrigin) * LMasterAxis.Transpose;
  if FOrientated then
    FParts[AIndex].LocalAxis := FParts[AIndex].Axis * LMasterAxis.Transpose;
end;

// the position of a part in the world from the local one
procedure TD3PhysicsStaticMulti.FollowMaster(const AIndex: Integer; const AMasterOrigin: TIdVec3;
  const AMasterAxis: TIdMat3);
begin
  FParts[AIndex].Origin := AMasterOrigin + FParts[AIndex].LocalOrigin * AMasterAxis;
  if FOrientated then
    FParts[AIndex].Axis := FParts[AIndex].LocalAxis * AMasterAxis
  else
    FParts[AIndex].Axis := FParts[AIndex].LocalAxis;
end;

procedure TD3PhysicsStaticMulti.SetPart(const AModel: TD3ClipModel; const AId: Integer; const AFreeOld: Boolean);
var
  LIndex, LCount: Integer;
begin
  LCount := Length(FParts);
  if AId >= LCount then
  begin
    SetLength(FParts, AId + 1);
    for LIndex := LCount to AId do
      FParts[LIndex] := DefaultPart;
  end;
  if AFreeOld and (FParts[AId].Model <> AModel) then
    FParts[AId].Model.Free;
  FParts[AId].Model := AModel;
  Link(AId);
  // the parts without a model at the end go, but the first
  LCount := Length(FParts);
  while (LCount > 1) and not Assigned(FParts[LCount - 1].Model) do
    Dec(LCount);
  SetLength(FParts, LCount);
end;

procedure TD3PhysicsStaticMulti.RemovePart(const AId: Integer);
begin
  if not HasPart(AId) then
    Exit;
  FParts[AId].Model.Free;
  FParts[AId].Model := nil;
  // the last part stays without its model: the entity still asks where the body is
  if Length(FParts) > 1 then
    Delete(FParts, AId, 1);
end;

procedure TD3PhysicsStaticMulti.SetPartOrigin(const AId: Integer; const AOrigin: TIdVec3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not HasPart(AId) then
    Exit;
  FParts[AId].LocalOrigin := AOrigin;
  FParts[AId].Origin := AOrigin;
  if FHasMaster then
  begin
    GetMaster(LMasterOrigin, LMasterAxis);
    FParts[AId].Origin := LMasterOrigin + AOrigin * LMasterAxis;
  end;
  Link(AId);
end;

procedure TD3PhysicsStaticMulti.SetPartAxis(const AId: Integer; const AAxis: TIdMat3);
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  if not HasPart(AId) then
    Exit;
  FParts[AId].LocalAxis := AAxis;
  FParts[AId].Axis := AAxis;
  if FHasMaster and FOrientated then
  begin
    GetMaster(LMasterOrigin, LMasterAxis);
    FParts[AId].Axis := AAxis * LMasterAxis;
  end;
  Link(AId);
end;

function TD3PhysicsStaticMulti.GetPart(const AId: Integer): TD3ClipModel;
begin
  Result := nil;
  if HasPart(AId) then
    Result := FParts[AId].Model;
end;

procedure TD3PhysicsStaticMulti.Activate;
begin
end;

procedure TD3PhysicsStaticMulti.SetMaster(const AHasMaster, AOrientated: Boolean);
var
  LIndex: Integer;
begin
  if not AHasMaster then
  begin
    FHasMaster := False;
    Exit;
  end;
  if FHasMaster then
    Exit;
  FHasMaster := True;
  FOrientated := AOrientated;
  // transform from world space to master space
  for LIndex := 0 to High(FParts) do
    StorePosition(LIndex);
end;

function TD3PhysicsStaticMulti.IsParametric: Boolean;
begin
  Result := False;
end;

function TD3PhysicsStaticMulti.GetOrigin: TIdVec3;
begin
  Result := FParts[0].Origin;
end;

procedure TD3PhysicsStaticMulti.SetOrigin(const AOrigin: TIdVec3);
var
  LMasterOrigin, LTranslation: TIdVec3;
  LMasterAxis: TIdMat3;
  LIndex: Integer;
begin
  LTranslation := AOrigin - FParts[0].Origin;
  if FHasMaster then
  begin
    GetMaster(LMasterOrigin, LMasterAxis);
    LTranslation := LMasterOrigin + AOrigin * LMasterAxis - FParts[0].Origin;
  end;
  for LIndex := 0 to High(FParts) do
  begin
    FParts[LIndex].Origin := FParts[LIndex].Origin + LTranslation;
    StorePosition(LIndex);
    Link(LIndex);
  end;
end;

function TD3PhysicsStaticMulti.GetAxis: TIdMat3;
begin
  Result := FParts[0].Axis;
end;

procedure TD3PhysicsStaticMulti.SetAxis(const AAxis: TIdMat3);
var
  LMasterOrigin, LCenter: TIdVec3;
  LMasterAxis, LRotation: TIdMat3;
  LIndex: Integer;
begin
  LRotation := FParts[0].Axis.Transpose * AAxis;
  if FHasMaster and FOrientated then
  begin
    GetMaster(LMasterOrigin, LMasterAxis);
    LRotation := FParts[0].Axis.Transpose * (AAxis * LMasterAxis);
  end;
  LCenter := FParts[0].Origin;
  for LIndex := 0 to High(FParts) do
  begin
    FParts[LIndex].Origin := LCenter + (FParts[LIndex].Origin - LCenter) * LRotation;
    FParts[LIndex].Axis := FParts[LIndex].Axis * LRotation;
    StorePosition(LIndex);
    Link(LIndex);
  end;
end;

function TD3PhysicsStaticMulti.AbsBounds: TGeoBounds;
var
  LIndex: Integer;
begin
  Result.Clear;
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      Result.AddBounds(FParts[LIndex].Model.AbsBounds);
  if Result.IsCleared then
  begin
    Result.Mins := FParts[0].Origin;
    Result.Maxs := FParts[0].Origin;
  end;
end;

function TD3PhysicsStaticMulti.GetAbsBoundsMin: TIdVec3;
begin
  Result := AbsBounds.Mins;
end;

function TD3PhysicsStaticMulti.GetAbsBoundsMax: TIdVec3;
begin
  Result := AbsBounds.Maxs;
end;

function TD3PhysicsStaticMulti.Evaluate(const ATimeStepMSec, AEndTimeMSec: Integer): Boolean;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
  LIndex: Integer;
begin
  FTime := AEndTimeMSec;
  Result := FHasMaster;
  if not Result then
    Exit;
  GetMaster(LMasterOrigin, LMasterAxis);
  for LIndex := 0 to High(FParts) do
  begin
    FollowMaster(LIndex, LMasterOrigin, LMasterAxis);
    Link(LIndex);
  end;
end;

procedure TD3PhysicsStaticMulti.UpdateTime(const AEndTimeMSec: Integer);
begin
  FTime := AEndTimeMSec;
end;

function TD3PhysicsStaticMulti.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3PhysicsStaticMulti.GetLinearEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsStaticMulti.GetAngularEndTime: Integer;
begin
  Result := 0;
end;

function TD3PhysicsStaticMulti.IsAtRest: Boolean;
begin
  Result := True;
end;

procedure TD3PhysicsStaticMulti.SetClipModel(const AModel: TD3ClipModel);
begin
  SetPart(AModel, 0, True);
end;

function TD3PhysicsStaticMulti.GetClipModel: TD3ClipModel;
begin
  Result := GetPart(0);
  // a part that left: who asks for the owner or the bounds of the model of the entity still finds one
  if not Assigned(Result) then
    Result := FClip.DefaultClipModel;
end;

function TD3PhysicsStaticMulti.GetNumClipModels: Integer;
begin
  Result := Length(FParts);
end;

procedure TD3PhysicsStaticMulti.SetContents(const AContents: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      FParts[LIndex].Model.Contents := AContents;
end;

function TD3PhysicsStaticMulti.GetContents: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      Result := Result or FParts[LIndex].Model.Contents;
end;

procedure TD3PhysicsStaticMulti.DisableClip;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      FParts[LIndex].Model.Disable;
end;

procedure TD3PhysicsStaticMulti.EnableClip;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      FParts[LIndex].Model.Enable;
end;

procedure TD3PhysicsStaticMulti.UnlinkClip;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    if Assigned(FParts[LIndex].Model) then
      FParts[LIndex].Model.Unlink;
end;

procedure TD3PhysicsStaticMulti.LinkClip;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    Link(LIndex);
end;

function TD3PhysicsStaticMulti.ClipContents(const AModel: TD3ClipModel): Integer;
var
  LIndex: Integer;
  LModel: TD3ClipModel;
begin
  Result := 0;
  for LIndex := 0 to High(FParts) do
  begin
    LModel := FParts[LIndex].Model;
    if not Assigned(LModel) then
      Continue;
    if Assigned(AModel) then
      Result := Result or FClip.ContentsModel(LModel.Origin, LModel, LModel.Axis, -1, AModel.Handle, AModel.Origin,
        AModel.Axis)
    else
      Result := Result or FClip.Contents(LModel.Origin, LModel, LModel.Axis, -1, nil);
  end;
end;

procedure TD3PhysicsStaticMulti.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteInt(Length(FParts));
  for LIndex := 0 to High(FParts) do
  begin
    ASave.WriteVec3(FParts[LIndex].Origin);
    ASave.WriteMat3(FParts[LIndex].Axis);
    ASave.WriteVec3(FParts[LIndex].LocalOrigin);
    ASave.WriteMat3(FParts[LIndex].LocalAxis);
  end;
  ASave.WriteBool(FHasMaster);
  ASave.WriteBool(FOrientated);
  ASave.WriteInt(FTime);
end;

procedure TD3PhysicsStaticMulti.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FParts) do
    FParts[LIndex].Model.Free;
  FParts := nil;
  SetLength(FParts, ARestore.ReadInt);
  for LIndex := 0 to High(FParts) do
  begin
    FParts[LIndex].Model := nil;
    FParts[LIndex].Origin := ARestore.ReadVec3;
    FParts[LIndex].Axis := ARestore.ReadMat3;
    FParts[LIndex].LocalOrigin := ARestore.ReadVec3;
    FParts[LIndex].LocalAxis := ARestore.ReadMat3;
  end;
  FHasMaster := ARestore.ReadBool;
  FOrientated := ARestore.ReadBool;
  FTime := ARestore.ReadInt;
end;

procedure TD3PhysicsStaticMulti.RestorePart(const AId: Integer; const AModel: TD3ClipModel);
begin
  FParts[AId].Model := AModel;
  Link(AId);
end;

end.
