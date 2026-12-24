{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the clip queries of an articulated figure }
{  that idPush moves, on the clip of the game                                  }
{                                                                              }
{  ID3AFPushSweep answered by idClip::Translation, TranslationModel, Rotation  }
{  and RotationModel. Written for this repository; licensed under the GNU      }
{  General Public License, version 2 or later.                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.PushSweep;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.D3Game.AF.PushSweep.Intf;

type
  /// <summary>
  ///   The sweeps of the bodies of a figure on the clip of the game. A pusher without a clip model of the game (a
  ///   fake) blocks nothing.
  /// </summary>
  TD3AFClipSweep = class(TInterfacedObject, ID3AFPushSweep)
  strict private
    // the clip of the game, not owned
    FClip: TD3Clip;
  public
    /// <summary>The sweeps on that clip, which must be given</summary>
    constructor Create(const AClip: TD3Clip);
    /// <summary>idClip::Translation</summary>
    procedure Translation(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>idClip::TranslationModel against the clip model of the pusher</summary>
    procedure TranslationModel(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3; const AModel: TD3ClipModel;
      const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
    /// <summary>idClip::Rotation</summary>
    procedure Rotation(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
    /// <summary>idClip::RotationModel against the clip model of the pusher</summary>
    procedure RotationModel(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
      const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert;

constructor TD3AFClipSweep.Create(const AClip: TD3Clip);
begin
  inherited Create;
  if not Assigned(AClip) then
    raise EArgumentNilException.Create('AClip');
  FClip := AClip;
end;

procedure TD3AFClipSweep.Translation(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
begin
  FClip.Translation(AResults, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), AModel,
    TD3ClipConvert.ToGeo(AAxis), AContentMask, APass);
end;

procedure TD3AFClipSweep.TranslationModel(var AResults: TCollisionTrace; const AStart, AEnd: TIdVec3;
  const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const AOther: ID3PushClipModel);
var
  LOther: TD3ClipModel;
begin
  LOther := AOther.GetClipModel;
  if not Assigned(LOther) then
  begin
    AResults := Default(TCollisionTrace);
    AResults.Fraction := 1.0;
    AResults.EndPos := TD3ClipConvert.ToGeo(AEnd);
    AResults.EndAxis := TD3ClipConvert.ToGeo(AAxis);
    Exit;
  end;
  FClip.TranslationModel(AResults, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), AModel,
    TD3ClipConvert.ToGeo(AAxis), AContentMask, LOther.Handle, LOther.Origin, LOther.Axis);
end;

procedure TD3AFClipSweep.Rotation(var AResults: TCollisionTrace; const AStart: TIdVec3; const ARotation: TIdRotation;
  const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer; const APass: TObject);
begin
  FClip.Rotation(AResults, TD3ClipConvert.ToGeo(AStart), ARotation, AModel, TD3ClipConvert.ToGeo(AAxis), AContentMask,
    APass);
end;

procedure TD3AFClipSweep.RotationModel(var AResults: TCollisionTrace; const AStart: TIdVec3;
  const ARotation: TIdRotation; const AModel: TD3ClipModel; const AAxis: TIdMat3; const AContentMask: Integer;
  const AOther: ID3PushClipModel);
var
  LOther: TD3ClipModel;
begin
  LOther := AOther.GetClipModel;
  if not Assigned(LOther) then
  begin
    AResults := Default(TCollisionTrace);
    AResults.Fraction := 1.0;
    AResults.EndAxis := TD3ClipConvert.ToGeo(AAxis);
    Exit;
  end;
  FClip.RotationModel(AResults, TD3ClipConvert.ToGeo(AStart), ARotation, AModel, TD3ClipConvert.ToGeo(AAxis),
    AContentMask, LOther.Handle, LOther.Origin, LOther.Axis);
end;

end.
