{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a projectile as its launcher sees it     }
{                                                                              }
{  ID3MissileProjectile over an idProjectile of the game, held by an           }
{  idEntityPtr (the projectile may go while it is held). Written for the       }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ProjectileHandle;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>A projectile of the game; every call does nothing once the projectile is gone</summary>
  TD3ProjectileHandle = class(TInterfacedObject, ID3MissileProjectile)
  strict private
    FGame: ID3EntityGame;
    FPointer: TD3EntityPtr;
    function Projectile: TD3Projectile;
  public
    /// <summary>The handle of a projectile of that game</summary>
    constructor Create(const AGame: ID3EntityGame; const AProjectile: TD3Projectile);
    /// <inheritdoc/>
    function GetEntity: TObject;
    /// <inheritdoc/>
    procedure CreateAt(const AOwner: TObject; const AStart, ADir: TIdVec3);
    /// <inheritdoc/>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire, ALaunchPower,
      ADamagePower: Single);
    /// <inheritdoc/>
    function GetClipModel: TObject;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetClipModelAxis: TIdMat3;
    /// <inheritdoc/>
    function GetAxis: TIdMat3;
    /// <inheritdoc/>
    procedure Delete;
    /// <inheritdoc/>
    procedure PostRemove;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert;

constructor TD3ProjectileHandle.Create(const AGame: ID3EntityGame; const AProjectile: TD3Projectile);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FGame := AGame;
  FPointer := TD3EntityPtr.Make(AGame, AProjectile);
end;

function TD3ProjectileHandle.Projectile: TD3Projectile;
var
  LEntity: TD3Entity;
begin
  LEntity := FPointer.GetEntity(FGame);
  if LEntity is TD3Projectile then
    Result := TD3Projectile(LEntity)
  else
    Result := nil;
end;

function TD3ProjectileHandle.GetEntity: TObject;
begin
  Result := Projectile;
end;

procedure TD3ProjectileHandle.CreateAt(const AOwner: TObject; const AStart, ADir: TIdVec3);
var
  LOwner: TD3Entity;
  LProjectile: TD3Projectile;
begin
  LProjectile := Projectile;
  if not Assigned(LProjectile) then
    Exit;
  LOwner := nil;
  if AOwner is TD3Entity then
    LOwner := TD3Entity(AOwner);
  LProjectile.CreateProjectile(LOwner, AStart, ADir);
end;

procedure TD3ProjectileHandle.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire,
  ALaunchPower, ADamagePower: Single);
var
  LProjectile: TD3Projectile;
begin
  LProjectile := Projectile;
  if Assigned(LProjectile) then
    LProjectile.Launch(AStart, ADir, APushVelocity, ATimeSinceFire, ALaunchPower, ADamagePower);
end;

function TD3ProjectileHandle.GetClipModel: TObject;
var
  LProjectile: TD3Projectile;
begin
  Result := nil;
  LProjectile := Projectile;
  if Assigned(LProjectile) then
    Result := LProjectile.GetPhysics.GetClipModel;
end;

function TD3ProjectileHandle.GetBounds: TGeoBounds;
var
  LProjectile: TD3Projectile;
  LModel: TD3ClipModel;
begin
  Result := TGeoBounds.Make(TGeoVec3.Origin, TGeoVec3.Origin);
  LProjectile := Projectile;
  if not Assigned(LProjectile) then
    Exit;
  LModel := LProjectile.GetPhysics.GetClipModel;
  if Assigned(LModel) then
    Result := LModel.Bounds;
end;

function TD3ProjectileHandle.GetClipModelAxis: TIdMat3;
var
  LProjectile: TD3Projectile;
  LModel: TD3ClipModel;
begin
  Result := TIdMat3.Identity;
  LProjectile := Projectile;
  if not Assigned(LProjectile) then
    Exit;
  LModel := LProjectile.GetPhysics.GetClipModel;
  if Assigned(LModel) then
    Result := TD3ClipConvert.ToId(LModel.Axis);
end;

function TD3ProjectileHandle.GetAxis: TIdMat3;
var
  LProjectile: TD3Projectile;
begin
  Result := TIdMat3.Identity;
  LProjectile := Projectile;
  if Assigned(LProjectile) then
    Result := LProjectile.GetPhysics.GetAxis;
end;

procedure TD3ProjectileHandle.Delete;
var
  LProjectile: TD3Projectile;
begin
  LProjectile := Projectile;
  FPointer := TD3EntityPtr.Make(FGame, nil);
  LProjectile.Free;
end;

procedure TD3ProjectileHandle.PostRemove;
var
  LProjectile: TD3Projectile;
begin
  LProjectile := Projectile;
  if Assigned(LProjectile) then
    LProjectile.PostEventMS(FGame.GetEvents.Remove, 0);
end;

end.
