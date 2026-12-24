{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - gameLocal.push                            }
{                                                                              }
{  The idPush of the game on the entities of the game (TD3GamePushWorld) and   }
{  the clip model of the physics of the pusher. Written for this repository;   }
{  licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GamePush;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.Push, DelphiDoom.D3Game.GamePush.Intf;

type
  /// <summary>The push of a game: one idPush on the world of the game</summary>
  TD3GamePush = class(TInterfacedObject, ID3GamePush)
  strict private
    // the game is not reference counted and owns this object: a holder that outlives it must not call it
    [unsafe] FGame: ID3EntityGame;
    FWorld: ID3PushWorld;
    FPush: TD3Push;
    function MakePusher(const AEntity: TObject; out APusher: TD3Pusher): Boolean;
  public
    /// <summary>The push of that game; both must be given</summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
    destructor Destroy; override;
    /// <summary>gameLocal.push</summary>
    function GetPush: TD3Push;
    /// <summary>The physics of the entity for idPush</summary>
    function GetBody(const AEntity: TObject): ID3PushBody;
    /// <summary>idPush::ClipPush</summary>
    function ClipPush(const APusher: TObject; var AResults: TCollisionTrace; const AFlags: Integer;
      const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;
    /// <summary>idPush::ClipTranslationalPush</summary>
    function ClipTranslationalPush(const APusher: TObject; var AResults: TCollisionTrace; const AFlags: Integer;
      const ANewOrigin, ATranslation: TIdVec3): Single;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.PushWorld,
  DelphiDoom.D3Game.PushClipModel;

constructor TD3GamePush.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FGame := AGame;
  FWorld := TD3GamePushWorld.Create(AGame, AWorld);
  FPush := TD3Push.Create(FWorld);
end;

destructor TD3GamePush.Destroy;
begin
  FPush.Free;
  inherited Destroy;
end;

function TD3GamePush.GetPush: TD3Push;
begin
  Result := FPush;
end;

function TD3GamePush.GetBody(const AEntity: TObject): ID3PushBody;
begin
  Result := FWorld.GetBody(AEntity);
end;

function TD3GamePush.MakePusher(const AEntity: TObject; out APusher: TD3Pusher): Boolean;
var
  LModel: TD3ClipModel;
begin
  APusher := Default(TD3Pusher);
  Result := (AEntity is TD3Entity) and Assigned(FGame.GetClip);
  if not Result then
    Exit;
  LModel := TD3Entity(AEntity).GetPhysics.GetClipModel;
  Result := Assigned(LModel);
  if not Result then
    Exit;
  APusher.Entity := AEntity;
  APusher.Body := FWorld.GetBody(AEntity);
  APusher.Model := TD3PushClipModel.Create(FGame.GetClip, LModel, TD3Entity(AEntity));
end;

function TD3GamePush.ClipPush(const APusher: TObject; var AResults: TCollisionTrace; const AFlags: Integer;
  const AOldOrigin: TIdVec3; const AOldAxis: TIdMat3; var ANewOrigin: TIdVec3; var ANewAxis: TIdMat3): Single;
var
  LPusher: TD3Pusher;
begin
  if not MakePusher(APusher, LPusher) then
  begin
    AResults := Default(TCollisionTrace);
    AResults.Fraction := 1.0;
    AResults.EndPos := TD3ClipConvert.ToGeo(ANewOrigin);
    AResults.EndAxis := TD3ClipConvert.ToGeo(ANewAxis);
    Exit(0.0);
  end;
  Result := FPush.ClipPush(AResults, LPusher, AFlags, AOldOrigin, AOldAxis, ANewOrigin, ANewAxis);
end;

function TD3GamePush.ClipTranslationalPush(const APusher: TObject; var AResults: TCollisionTrace;
  const AFlags: Integer; const ANewOrigin, ATranslation: TIdVec3): Single;
var
  LPusher: TD3Pusher;
begin
  if not MakePusher(APusher, LPusher) then
  begin
    AResults := Default(TCollisionTrace);
    AResults.Fraction := 1.0;
    AResults.EndPos := TD3ClipConvert.ToGeo(ANewOrigin);
    Exit(0.0);
  end;
  Result := FPush.ClipTranslationalPush(AResults, LPusher, AFlags, ANewOrigin, ATranslation);
end;

end.
