{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics that idPush never moves       }
{                                                                              }
{  The answers of idPhysics_Static and idPhysics_Parametric to idPush          }
{  (game\physics\Physics_Static.cpp, Physics_Parametric.cpp: IsPushable false, }
{  no contacts, the clip mask of idPhysics_Base) for a physics of the port     }
{  that does not support ID3PushBody.                                          }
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
unit DelphiDoom.D3Game.StaticPushBody;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>
  ///   A physics as idPush sees it when the port does not push it: not pushable, no ground contact, the contents of
  ///   its clip model; the moves do nothing. It is also the physics of a pusher that is a parametric body.
  /// </summary>
  TD3StaticPushBody = class(TInterfacedObject, ID3PushBody)
  strict private
    FPhysics: ID3Physics;
  public
    /// <summary>The answers of that physics (it must be given)</summary>
    constructor Create(const APhysics: ID3Physics);
    /// <summary>False</summary>
    function IsPushable: Boolean;
    /// <summary>0, the clipMask of idPhysics_Base</summary>
    function GetClipMask: Integer;
    /// <summary>The contents of the physics</summary>
    function GetContents: Integer;
    /// <summary>False: no contacts</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>False: no contacts</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>0</summary>
    function GetMass: Single;
    /// <summary>The origin of the physics</summary>
    function GetOrigin: TIdVec3;
    /// <summary>The axis of the physics</summary>
    function GetAxis: TIdMat3;
    /// <summary>Nothing</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>Nothing</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>Nothing</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>Nothing</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>Nothing hit</summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>Nothing hit</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>Nothing</summary>
    procedure SaveState;
    /// <summary>Nothing</summary>
    procedure RestoreState;
    /// <summary>Nothing</summary>
    procedure EvaluateContacts;
    /// <summary>The clip of the physics out of the collision tests</summary>
    procedure DisableClip;
    /// <summary>The clip of the physics back in the collision tests</summary>
    procedure EnableClip;
    /// <summary>False</summary>
    function IsActorPhysics: Boolean;
    /// <summary>Nothing</summary>
    procedure SetPushed(const ADeltaTime: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ClipConvert;

constructor TD3StaticPushBody.Create(const APhysics: ID3Physics);
begin
  inherited Create;
  if not Assigned(APhysics) then
    raise EArgumentNilException.Create('APhysics');
  FPhysics := APhysics;
end;

function TD3StaticPushBody.IsPushable: Boolean;
begin
  Result := False;
end;

function TD3StaticPushBody.GetClipMask: Integer;
begin
  Result := 0;
end;

function TD3StaticPushBody.GetContents: Integer;
begin
  Result := FPhysics.GetContents;
end;

function TD3StaticPushBody.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := False;
end;

function TD3StaticPushBody.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := False;
end;

function TD3StaticPushBody.GetMass: Single;
begin
  Result := 0.0;
end;

function TD3StaticPushBody.GetOrigin: TIdVec3;
begin
  Result := FPhysics.GetOrigin;
end;

function TD3StaticPushBody.GetAxis: TIdMat3;
begin
  Result := FPhysics.GetAxis;
end;

procedure TD3StaticPushBody.SetOrigin(const AOrigin: TIdVec3);
begin
end;

procedure TD3StaticPushBody.SetAxis(const AAxis: TIdMat3);
begin
end;

procedure TD3StaticPushBody.Translate(const ATranslation: TIdVec3);
begin
end;

procedure TD3StaticPushBody.Rotate(const ARotation: TIdRotation);
begin
end;

procedure TD3StaticPushBody.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
begin
  AResults := Default(TCollisionTrace);
  AResults.Fraction := 1.0;
  AResults.EndPos := TD3ClipConvert.ToGeo(FPhysics.GetOrigin + ATranslation);
  AResults.EndAxis := TD3ClipConvert.ToGeo(FPhysics.GetAxis);
end;

procedure TD3StaticPushBody.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
begin
  AResults := Default(TCollisionTrace);
  AResults.Fraction := 1.0;
  AResults.EndPos := TD3ClipConvert.ToGeo(FPhysics.GetOrigin);
  AResults.EndAxis := TD3ClipConvert.ToGeo(FPhysics.GetAxis);
end;

procedure TD3StaticPushBody.SaveState;
begin
end;

procedure TD3StaticPushBody.RestoreState;
begin
end;

procedure TD3StaticPushBody.EvaluateContacts;
begin
end;

procedure TD3StaticPushBody.DisableClip;
begin
  FPhysics.DisableClip;
end;

procedure TD3StaticPushBody.EnableClip;
begin
  FPhysics.EnableClip;
end;

function TD3StaticPushBody.IsActorPhysics: Boolean;
begin
  Result := False;
end;

procedure TD3StaticPushBody.SetPushed(const ADeltaTime: Integer);
begin
end;

end.
