{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the clip model of a pusher for idPush     }
{                                                                              }
{  The members of idClipModel that game\physics\Push.cpp uses (GetBounds,      }
{  GetOrigin, GetAxis, IsEnabled, Enable, Disable, Link, SetPosition,          }
{  GetEntity, GetId) on a TD3ClipModel linked in the clip of the game.         }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PushClipModel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>The clip model of the physics of a pusher, linked for its entity in the clip of the game</summary>
  TD3PushClipModel = class(TInterfacedObject, ID3PushClipModel)
  strict private
    FClip: TD3Clip;
    FModel: TD3ClipModel;
    FEntity: TD3Entity;
  public
    /// <summary>The model of that entity in that clip; all must be given</summary>
    constructor Create(const AClip: TD3Clip; const AModel: TD3ClipModel; const AEntity: TD3Entity);
    /// <summary>idClipModel::GetBounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idClipModel::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idClipModel::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idClipModel::IsEnabled</summary>
    function IsEnabled: Boolean;
    /// <summary>idClipModel::Enable</summary>
    procedure Enable;
    /// <summary>idClipModel::Disable</summary>
    procedure Disable;
    /// <summary>idClipModel::Link with its entity and id</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::SetPosition</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>The number of the entity</summary>
    function GetEntityNumber: Integer;
    /// <summary>idClipModel::GetId</summary>
    function GetId: Integer;
    /// <summary>The model</summary>
    function GetClipModel: TD3ClipModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ClipConvert;

constructor TD3PushClipModel.Create(const AClip: TD3Clip; const AModel: TD3ClipModel; const AEntity: TD3Entity);
begin
  inherited Create;
  if not Assigned(AClip) then
    raise EArgumentNilException.Create('AClip');
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  if not Assigned(AEntity) then
    raise EArgumentNilException.Create('AEntity');
  FClip := AClip;
  FModel := AModel;
  FEntity := AEntity;
end;

function TD3PushClipModel.GetBounds: TGeoBounds;
begin
  Result := FModel.Bounds;
end;

function TD3PushClipModel.GetOrigin: TIdVec3;
begin
  Result := TD3ClipConvert.ToId(FModel.Origin);
end;

function TD3PushClipModel.GetAxis: TIdMat3;
begin
  Result := TD3ClipConvert.ToId(FModel.Axis);
end;

function TD3PushClipModel.IsEnabled: Boolean;
begin
  Result := FModel.IsEnabled;
end;

procedure TD3PushClipModel.Enable;
begin
  FModel.Enable;
end;

procedure TD3PushClipModel.Disable;
begin
  FModel.Disable;
end;

procedure TD3PushClipModel.Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FClip.Link(FModel, FEntity, FModel.Id, TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(AAxis));
end;

procedure TD3PushClipModel.SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FModel.SetPosition(TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(AAxis));
end;

function TD3PushClipModel.GetEntityNumber: Integer;
begin
  Result := FEntity.EntityNumber;
end;

function TD3PushClipModel.GetId: Integer;
begin
  Result := FModel.Id;
end;

function TD3PushClipModel.GetClipModel: TD3ClipModel;
begin
  Result := FModel;
end;

end.
