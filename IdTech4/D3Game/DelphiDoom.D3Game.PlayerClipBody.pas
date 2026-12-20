{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the body of the player on idClip          }
{                                                                              }
{  The clip model of idPlayer::SetClipModel (a box of pm_bboxwidth by          }
{  pm_normalheight) and the queries that idPhysics_Player makes of             }
{  gameLocal.clip with it: Translation, Contents, Contacts, the link.          }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerClipBody;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.PlayerBody.Intf;

type
  /// <summary>The box of the player as a trace model on idClip; the entity is the pass entity of every query</summary>
  TD3PlayerClipBody = class(TInterfacedObject, ID3PlayerBody)
  strict private
    FClip: TD3Clip;
    FEntity: TObject;
    FModel: TD3ClipModel;
  public
    /// <summary>A box of the bounds at the origin, not linked yet</summary>
    constructor Create(const AClip: TD3Clip; const AEntity: TObject; const ABounds: TGeoBounds);
    /// <summary>Unlinks and frees the clip model</summary>
    destructor Destroy; override;
    /// <summary>gameLocal.clip.Translation of the box</summary>
    procedure Translation(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3; const AContentMask: Integer);
    /// <summary>gameLocal.clip.Contents of the box</summary>
    function Contents(const AOrigin: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>gameLocal.clip.Contents of a point</summary>
    function PointContents(const APoint: TIdVec3; const AContentMask: Integer): Integer;
    /// <summary>gameLocal.clip.Contacts of the box at its origin</summary>
    function Contacts(const AContacts: TList<TContactInfo>; const AMaxContacts: Integer;
      const ADirection: TIdVec3; const ADepth: Single; const AContentMask: Integer): Integer;
    /// <summary>The bounds of the box</summary>
    function GetBounds: TGeoBounds;
    /// <summary>idClipModel::LoadModel( idTraceModel( bounds ) )</summary>
    procedure SetBounds(const ABounds: TGeoBounds);
    /// <summary>The contents of the clip model</summary>
    procedure SetContents(const AContents: Integer);
    /// <summary>The contents of the clip model</summary>
    function GetContents: Integer;
    /// <summary>The origin of the clip model</summary>
    function GetOrigin: TIdVec3;
    /// <summary>The axis of the clip model</summary>
    function GetAxis: TIdMat3;
    /// <summary>idClipModel::SetPosition</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::Link</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>idClipModel::Unlink</summary>
    procedure Unlink;
    /// <summary>idPhysics_Base::IsOutsideWorld</summary>
    function IsOutsideWorld: Boolean;
    /// <summary>idPhysics_Actor::ClipContents</summary>
    function ClipContents(const AModel: TD3ClipModel): Integer;
    /// <summary>The clip model</summary>
    function GetClipModel: TD3ClipModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.D3Game.ClipConvert;

const
  D3_WORLD_EXPAND: Single = 128.0;

constructor TD3PlayerClipBody.Create(const AClip: TD3Clip; const AEntity: TObject; const ABounds: TGeoBounds);
var
  LTraceModel: TTraceModel;
begin
  if not Assigned(AClip) then
    raise EArgumentNilException.Create('AClip');
  inherited Create;
  FClip := AClip;
  FEntity := AEntity;
  LTraceModel := TTraceModel.CreateBox(ABounds);
  try
    FModel := TD3ClipModel.Create(AClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

destructor TD3PlayerClipBody.Destroy;
begin
  FreeAndNil(FModel);
  inherited Destroy;
end;

procedure TD3PlayerClipBody.Translation(var ATrace: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AContentMask: Integer);
begin
  FClip.Translation(ATrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), FModel, FModel.Axis,
    AContentMask, FEntity);
end;

function TD3PlayerClipBody.Contents(const AOrigin: TIdVec3; const AContentMask: Integer): Integer;
begin
  Result := FClip.Contents(TD3ClipConvert.ToGeo(AOrigin), FModel, FModel.Axis, AContentMask, FEntity);
end;

function TD3PlayerClipBody.PointContents(const APoint: TIdVec3; const AContentMask: Integer): Integer;
begin
  Result := FClip.Contents(TD3ClipConvert.ToGeo(APoint), nil, TGeoMat3.Identity, AContentMask, FEntity);
end;

function TD3PlayerClipBody.Contacts(const AContacts: TList<TContactInfo>; const AMaxContacts: Integer;
  const ADirection: TIdVec3; const ADepth: Single; const AContentMask: Integer): Integer;
begin
  Result := FClip.Contacts(AContacts, AMaxContacts, FModel.Origin, TD3ClipConvert.ToGeo(ADirection), ADepth,
    FModel, FModel.Axis, AContentMask, FEntity);
end;

function TD3PlayerClipBody.GetBounds: TGeoBounds;
begin
  Result := FModel.Bounds;
end;

procedure TD3PlayerClipBody.SetBounds(const ABounds: TGeoBounds);
var
  LTraceModel: TTraceModel;
begin
  LTraceModel := TTraceModel.CreateBox(ABounds);
  try
    FModel.LoadModel(LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

procedure TD3PlayerClipBody.SetContents(const AContents: Integer);
begin
  FModel.Contents := AContents;
end;

function TD3PlayerClipBody.GetContents: Integer;
begin
  Result := FModel.Contents;
end;

function TD3PlayerClipBody.GetOrigin: TIdVec3;
begin
  Result := TD3ClipConvert.ToId(FModel.Origin);
end;

function TD3PlayerClipBody.GetAxis: TIdMat3;
begin
  Result := TD3ClipConvert.ToId(FModel.Axis);
end;

procedure TD3PlayerClipBody.SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FModel.SetPosition(TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(AAxis));
end;

procedure TD3PlayerClipBody.Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  FClip.Link(FModel, FEntity, 0, TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(AAxis));
end;

procedure TD3PlayerClipBody.Unlink;
begin
  FModel.Unlink;
end;

function TD3PlayerClipBody.IsOutsideWorld: Boolean;
var
  LWorld: TGeoBounds;
begin
  LWorld := FClip.WorldBounds.Expand(D3_WORLD_EXPAND);
  Result := not LWorld.IntersectsBounds(FModel.AbsBounds);
end;

function TD3PlayerClipBody.ClipContents(const AModel: TD3ClipModel): Integer;
begin
  if Assigned(AModel) then
    Result := FClip.ContentsModel(FModel.Origin, FModel, FModel.Axis, -1, AModel.Handle, AModel.Origin, AModel.Axis)
  else
    Result := FClip.Contents(FModel.Origin, FModel, FModel.Axis, -1, nil);
end;

function TD3PlayerClipBody.GetClipModel: TD3ClipModel;
begin
  Result := FModel;
end;

end.
