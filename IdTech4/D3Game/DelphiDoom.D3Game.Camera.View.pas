{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idCameraView                              }
{                                                                              }
{  Port of Doom 3 (id Software): idCameraView (game\Camera.cpp), idVec3::ToMat3}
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
unit DelphiDoom.D3Game.Camera.View;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.Camera.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idCameraView (<c>func_cameraview</c>): the view from an entity (itself, or the <c>attachedTo</c> one), looking
  ///   along its axis or towards the <c>attachedView</c> one. <c>activate</c> starts and stops it if it has the
  ///   <c>trigger</c> key. The spawn ends with UpdateChangeableSpawnArgs, as in the original (the guis of the camera).
  /// </summary>
  TD3CameraView = class(TD3Camera)
  strict private
    FFov: Single;
    FAttachedTo: TD3EntityPtr;
    FAttachedView: TD3EntityPtr;
    FSetAttachments: TDoomScriptEventDef;
    procedure SpawnView;
    procedure EventActivate;
    procedure EventSetAttachments;
    procedure SetAttachment(var AEntity: TD3EntityPtr; const AKey: AnsiString);
    class function DirectionToAxis(const ADirection: TIdVec3): TIdMat3; static;
  public
    /// <summary>
    ///   An entity of the world, with a field of view of 90; the event is <c>&lt;getattachments&gt;</c>, which the
    ///   spawn posts
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const ASetAttachments: TDoomScriptEventDef;
      const AEventCanceller: ID3EventCanceller = nil);
    /// <summary>idCameraView::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c> and <c>&lt;getattachments&gt;</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ASetAttachments: TDoomScriptEventDef); static;
    /// <summary>
    ///   idCameraView::GetViewParms. An attached entity that was removed is the camera itself again (the original
    ///   keeps a dangling pointer).
    /// </summary>
    procedure GetViewParms(var AView: TD3ViewParms); override;
    /// <summary>idCameraView::Stop: the game goes back to the player and the targets are activated</summary>
    procedure Stop; override;
    /// <summary>The <c>fov</c> key</summary>
    property Fov: Single read FFov;
    /// <summary>idCameraView::Save (T33): fov, attachedTo, attachedView</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idCameraView::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.DoomScript.Types;

constructor TD3CameraView.Create(const AWorld: ID3EntityWorld; const ASetAttachments: TDoomScriptEventDef;
  const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
  FSetAttachments := ASetAttachments;
  FFov := 90;
end;

class procedure TD3CameraView.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ASetAttachments: TDoomScriptEventDef);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraView(ATarget).EventActivate;
    end);
  AType.AddEvent(ASetAttachments,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraView(ATarget).EventSetAttachments;
    end);
end;

class procedure TD3CameraView.SpawnClass(const AInstance: TD3Class);
begin
  TD3CameraView(AInstance).SpawnView;
end;

procedure TD3CameraView.SpawnView;
begin
  // if no target specified use ourself
  if Length(SpawnArgs.GetString('cameraTarget')) = 0 then
    SpawnArgs.SetValue('cameraTarget', SpawnArgs.GetString('name'));
  FFov := SpawnArgs.GetFloat('fov', '90');
  PostEventMS(FSetAttachments, 0);
  UpdateChangeableSpawnArgs(nil);
end;

procedure TD3CameraView.EventSetAttachments;
begin
  SetAttachment(FAttachedTo, 'attachedTo');
  SetAttachment(FAttachedView, 'attachedView');
end;

procedure TD3CameraView.SetAttachment(var AEntity: TD3EntityPtr; const AKey: AnsiString);
var
  LName: AnsiString;
begin
  LName := SpawnArgs.GetString(AKey);
  if (Length(LName) > 0) and Assigned(Game) then
    AEntity := TD3EntityPtr.Make(Game, Game.FindEntity(LName));
end;

procedure TD3CameraView.EventActivate;
begin
  if (not Assigned(Game)) or (not SpawnArgs.GetBool('trigger')) then
    Exit;
  if Game.GetCamera <> Self then
    Game.SetCamera(Self)
  else
    Game.SetCamera(nil);
end;

procedure TD3CameraView.Stop;
begin
  if not Assigned(Game) then
    Exit;
  Game.SetCamera(nil);
  ActivateTargets(Game.GetLocalPlayer);
end;

class function TD3CameraView.DirectionToAxis(const ADirection: TIdVec3): TIdMat3;
var
  LRight: TIdVec3;
  LSquare: Single;
begin
  LSquare := ADirection.X * ADirection.X + ADirection.Y * ADirection.Y;
  if LSquare = 0 then
    LRight := TIdVec3.Create(1, 0, 0)
  else
  begin
    LSquare := TIdMath.InvSqrt(LSquare);
    LRight := TIdVec3.Create(-ADirection.Y * LSquare, ADirection.X * LSquare, 0);
  end;
  Result := TIdMat3.Create(ADirection, LRight, ADirection.Cross(LRight));
end;

procedure TD3CameraView.GetViewParms(var AView: TD3ViewParms);
var
  LEntity: TD3Entity;
  LViewEntity: TD3Entity;
  LDirection: TIdVec3;
begin
  if not Assigned(Game) then
    Exit;
  LEntity := FAttachedTo.GetEntity(Game);
  if not Assigned(LEntity) then
    LEntity := Self;
  LViewEntity := FAttachedView.GetEntity(Game);

  AView.Origin := LEntity.GetPhysics.GetOrigin;
  if Assigned(LViewEntity) then
  begin
    LDirection := LViewEntity.GetPhysics.GetOrigin - AView.Origin;
    LDirection.Normalize;
    AView.Axis := DirectionToAxis(LDirection);
  end
  else
    AView.Axis := LEntity.GetPhysics.GetAxis;

  Game.CalcViewFov(FFov, AView.FovX, AView.FovY);
end;

class procedure TD3CameraView.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LCamera: TD3CameraView;
begin
  LCamera := TD3CameraView(AInstance);
  ASave.WriteFloat(LCamera.FFov);
  ASave.WriteInt(LCamera.FAttachedTo.Value);
  ASave.WriteInt(LCamera.FAttachedView.Value);
end;

class procedure TD3CameraView.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LCamera: TD3CameraView;
begin
  LCamera := TD3CameraView(AInstance);
  LCamera.FFov := ARestore.ReadFloat;
  LCamera.FAttachedTo := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LCamera.FAttachedView := TD3EntityPtr.FromValue(ARestore.ReadInt);
end;

end.
