{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the clip model of the pusher }
{  of the scenarios of the pushed bodies                                       }
{                                                                              }
{  The pusher of Tools\Verifica\255\harness_pushbody.cpp (cliptrans and        }
{  cliprot with "pusher"): at 1 2 3, turned about z.                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PusherModelFake;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>The clip model of the pusher of the harness: at 1 2 3, turned about z, no clip model of the game</summary>
  TD3ScenarioPusherModel = class(TInterfacedObject, ID3PushClipModel)
  public
    /// <summary>Empty bounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>1 2 3</summary>
    function GetOrigin: TIdVec3;
    /// <summary>0 1 0 / -1 0 0 / 0 0 1</summary>
    function GetAxis: TIdMat3;
    /// <summary>True</summary>
    function IsEnabled: Boolean;
    /// <summary>Nothing</summary>
    procedure Enable;
    /// <summary>Nothing</summary>
    procedure Disable;
    /// <summary>Nothing</summary>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>Nothing</summary>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <summary>0</summary>
    function GetEntityNumber: Integer;
    /// <summary>0</summary>
    function GetId: Integer;
    /// <summary>nil</summary>
    function GetClipModel: TD3ClipModel;
  end;

implementation

function TD3ScenarioPusherModel.GetBounds: TGeoBounds;
begin
  Result.Clear;
end;

function TD3ScenarioPusherModel.GetOrigin: TIdVec3;
begin
  Result := TIdVec3.Create(1, 2, 3);
end;

function TD3ScenarioPusherModel.GetAxis: TIdMat3;
begin
  Result := TIdMat3.Create(TIdVec3.Create(0, 1, 0), TIdVec3.Create(-1, 0, 0), TIdVec3.Create(0, 0, 1));
end;

function TD3ScenarioPusherModel.IsEnabled: Boolean;
begin
  Result := True;
end;

procedure TD3ScenarioPusherModel.Enable;
begin
end;

procedure TD3ScenarioPusherModel.Disable;
begin
end;

procedure TD3ScenarioPusherModel.Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
end;

procedure TD3ScenarioPusherModel.SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
end;

function TD3ScenarioPusherModel.GetEntityNumber: Integer;
begin
  Result := 0;
end;

function TD3ScenarioPusherModel.GetId: Integer;
begin
  Result := 0;
end;

function TD3ScenarioPusherModel.GetClipModel: TD3ClipModel;
begin
  Result := nil;
end;

end.
