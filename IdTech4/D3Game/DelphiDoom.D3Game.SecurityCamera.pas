{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idSecurityCamera                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\SecurityCamera.h, .cpp.                  }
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
unit DelphiDoom.D3Game.SecurityCamera;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>alertMode of idSecurityCamera, in the order of the original (it is the <c>MODE</c> of the shader)</summary>
  TD3SecurityCameraMode = (scmScanning, scmLosingInterest, scmAlert, scmActivated);

  /// <summary>The events that the camera posts to itself</summary>
  TD3SecurityCameraEvents = record
    ReverseSweep: TDoomScriptEventDef;
    ContinueSweep: TDoomScriptEventDef;
    Pause: TDoomScriptEventDef;
    Alert: TDoomScriptEventDef;
    AddLight: TDoomScriptEventDef;
  end;

  /// <summary>
  ///   idSecurityCamera (<c>func_securitycamera</c>): a camera that sweeps <c>sweepAngle</c> degrees to and fro and,
  ///   when it has seen the player (within <c>scanDist</c> and <c>scanFov</c>) for <c>sightTime</c> seconds, activates
  ///   its targets. A gui can show what it sees (<c>GetCameraView</c>). When it is destroyed it falls as a rigid body.
  ///   <para>Kept from the original: after an interruption (<c>&lt;continueSweep&gt;</c>) the rest of the sweep lasts
  ///   <c>MS2SEC</c> of the speed cut to an integer, that is nothing: the camera pauses at once and turns back.
  ///   Differences: an interruption in that pause divides 0 by 0 in the original, here the fraction is 0 (the camera
  ///   pauses at once in both); a collision model that cannot be loaded is a warning (the original stops the game) and
  ///   the destroyed camera then stays where it is; the field of view is not drawn (<c>g_showEntityInfo</c>).</para>
  /// </summary>
  // stile-ok: S05 il record degli eventi e' di supporto alla sola classe
  TD3SecurityCamera = class(TD3Entity)
  strict private
    FEvents: TD3SecurityCameraEvents;
    FGravity: ID3GravityCVar;
    FCollisionModels: ID3CollisionModels;
    FAngle: Single;
    FSweepAngle: Single;
    FModelAxis: Integer;
    FFlipAxis: Boolean;
    FScanDist: Single;
    FScanFov: Single;
    FSweepStart: Single;
    FSweepEnd: Single;
    FNegativeSweep: Boolean;
    FSweeping: Boolean;
    FAlertMode: TD3SecurityCameraMode;
    FStopSweeping: Single;
    FScanFovCos: Single;
    FViewOffset: TIdVec3;
    FPvsArea: Integer;
    // the rigid body of a destroyed camera, nil before. The reference counts the object
    FBody: TD3PhysicsRigidBody;
    FBodyReference: IInterface;
    class function DefineEvents(const ARegistry: TDoomScriptEventRegistry): TD3SecurityCameraEvents; static;
    procedure SpawnCamera;
    procedure CheckCollisionModel;
    function CollisionModelName: AnsiString;
    function CreateBody: Boolean;
    function GravityVector: TIdVec3;
    function GetScanAxis: TIdVec3;
    function CanSeePlayer: Boolean;
    function SharesViewWith(const AEntity: TD3Entity): Boolean;
    procedure SetAlertMode(const AMode: TD3SecurityCameraMode);
    procedure StartCameraSound(const AKey: AnsiString);
    procedure StartCameraFx(const AKey: AnsiString);
    procedure StartSweep;
    procedure SeePlayer;
    procedure LosePlayer;
    procedure Sweep;
    procedure EventReverseSweep;
    procedure EventContinueSweep;
    procedure EventPause;
    procedure EventAlert;
    procedure EventAddLight;
  public
    /// <summary>An entity of the world; without the gravity or the collision models see <c>TD3Moveable</c></summary>
    constructor Create(const AGame: TD3GameLocal; const AEvents: TD3SecurityCameraEvents;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
    /// <summary>idSecurityCamera::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Declares <c>idSecurityCamera</c> (superclass <c>idEntity</c>) with its five events; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels); static;
    /// <summary>idSecurityCamera::Think</summary>
    procedure Think; override;
    /// <summary>idSecurityCamera::Killed: <c>fx_destroyed</c>, then it falls</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>idSecurityCamera::Pain: <c>fx_damage</c></summary>
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    /// <summary>idSecurityCamera::GetRenderView: what a gui shows of this camera</summary>
    procedure GetCameraView(out AOrigin: TIdVec3; out AAxis: TIdMat3; out AFov: Single);
    /// <summary>idSecurityCamera::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idSecurityCamera::Restore: a camera saved after its destruction makes its rigid body again (the trace model
    ///   is the one of the keys, as at the spawn: the original has it in the save)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>True: the body of a destroyed camera is made by its restore</summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>alertMode</summary>
    property AlertMode: TD3SecurityCameraMode read FAlertMode;
    /// <summary>sweeping: the camera is turning</summary>
    property Sweeping: Boolean read FSweeping;
    /// <summary>physicsObj: the rigid body of a destroyed camera, nil before</summary>
    property Body: TD3PhysicsRigidBody read FBody;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Scanner.IdDict, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.Entity.FxEvents,
  DelphiDoom.D3Game.MapPvs.Intf, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ShotWorld,
  DelphiDoom.D3Game.Portals.Intf;

const
  SSecurityCameraClass = 'idSecurityCamera';
  SLightClass = 'idLight';
  SNoCollisionModel = 'idSecurityCamera ''%s'': cannot load collision model %s' + #10;
  SSaveMode: AnsiString = 'idSecurityCamera::Restore: invalid alert mode';
  SSaveBody: AnsiString = 'idSecurityCamera::Restore: the rigid body cannot be made';
  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_SEC2MS: Single = 1000;
  // MASK_OPAQUE and MASK_SOLID of Game_local.h
  MASK_OPAQUE = CONTENTS_OPAQUE;
  MASK_SOLID = CONTENTS_SOLID;
  CAMERA_CLIP_MASK = MASK_SOLID or CONTENTS_BODY or CONTENTS_CORPSE or CONTENTS_MOVEABLECLIP;
  // the full angle in degrees to half of it in radians
  HALF_FOV_DEGREES = 360.0;
  BODY_DENSITY = 0.02;
  // no render world
  NO_AREA = -1;

constructor TD3SecurityCamera.Create(const AGame: TD3GameLocal; const AEvents: TD3SecurityCameraEvents;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
begin
  inherited Create(AGame, AGame);
  FEvents := AEvents;
  FGravity := AGravity;
  FCollisionModels := ACollisionModels;
end;

class function TD3SecurityCamera.DefineEvents(const ARegistry: TDoomScriptEventRegistry): TD3SecurityCameraEvents;
begin
  Result.ReverseSweep := ARegistry.Define('<reverseSweep>');
  Result.ContinueSweep := ARegistry.Define('<continueSweep>');
  Result.Pause := ARegistry.Define('<pause>');
  Result.Alert := ARegistry.Define('<alert>');
  Result.AddLight := ARegistry.Define('<addLight>');
end;

class procedure TD3SecurityCamera.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
var
  LGame: TD3GameLocal;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
  LEvents: TD3SecurityCameraEvents;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  LEvents := DefineEvents(ARegistry);
  LType := AClasses.Declare(SSecurityCameraClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3SecurityCamera.Create(LGame, LEvents, LGravity, LCollisionModels);
    end, TD3SecurityCamera.SpawnClass);
  LType.AddEvent(LEvents.ReverseSweep,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3SecurityCamera(ATarget).EventReverseSweep;
    end);
  LType.AddEvent(LEvents.ContinueSweep,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3SecurityCamera(ATarget).EventContinueSweep;
    end);
  LType.AddEvent(LEvents.Pause,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3SecurityCamera(ATarget).EventPause;
    end);
  LType.AddEvent(LEvents.Alert,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3SecurityCamera(ATarget).EventAlert;
    end);
  LType.AddEvent(LEvents.AddLight,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3SecurityCamera(ATarget).EventAddLight;
    end);
end;

class procedure TD3SecurityCamera.SpawnClass(const AInstance: TD3Class);
begin
  TD3SecurityCamera(AInstance).SpawnCamera;
end;

procedure TD3SecurityCamera.SpawnCamera;
var
  LPortals: ID3GamePortals;
begin
  FSweepAngle := SpawnArgs.GetFloat('sweepAngle', '90');
  ChangeHealth(SpawnArgs.GetInt('health', '100'));
  FScanFov := SpawnArgs.GetFloat('scanFov', '90');
  FScanDist := SpawnArgs.GetFloat('scanDist', '200');
  FFlipAxis := SpawnArgs.GetBool('flipAxis');

  FModelAxis := SpawnArgs.GetInt('modelAxis');
  if (FModelAxis < 0) or (FModelAxis > 2) then
    FModelAxis := 0;

  FViewOffset := SpawnArgs.GetVector('viewOffset', '0 0 0');

  if SpawnArgs.GetBool('spotLight') then
    PostEventMS(FEvents.AddLight, 0);

  FNegativeSweep := FSweepAngle < 0;
  FSweepAngle := Abs(FSweepAngle);

  FScanFovCos := Cos(FScanFov * Pi / HALF_FOV_DEGREES);

  FAngle := TIdRotationConversions.MatToAngles(GetPhysics.GetAxis).Yaw;
  StartSweep;
  SetAlertMode(scmScanning);
  BecomeActive(D3_TH_THINK);

  if Health <> 0 then
    TakeDamage := True;

  FPvsArea := NO_AREA;
  if Supports(Game, ID3GamePortals, LPortals) then
    FPvsArea := LPortals.PointInArea(GetPhysics.GetOrigin);
  // if no target is given the camera shows itself
  if SpawnArgs.GetString('cameraTarget') = '' then
    SpawnArgs.SetValue('cameraTarget', SpawnArgs.GetString('name'));

  CheckCollisionModel;

  // the clip mask of the original does nothing on the static physics
  GetPhysics.SetContents(CONTENTS_SOLID);
end;

function TD3SecurityCamera.CollisionModelName: AnsiString;
begin
  // check if a clip model is set, else use the visual model
  Result := SpawnArgs.GetString('clipmodel', '');
  if Result = '' then
    Result := SpawnArgs.GetString('model');
end;

procedure TD3SecurityCamera.CheckCollisionModel;
var
  LClip: TD3Clip;
  LTraceModel: TTraceModel;
  LHandle: Integer;
begin
  LClip := Game.GetClip;
  if not Assigned(LClip) or not Assigned(FCollisionModels) then
    Exit;
  LTraceModel := TTraceModel.Create;
  try
    LHandle := FCollisionModels.LoadModel(CollisionModelName);
    if (LHandle = 0) or not LClip.Manager.TrmFromModel(LHandle, LTraceModel) then
      Game.Warning(AnsiString(Format(SNoCollisionModel, [string(GetName), string(CollisionModelName)])));
  finally
    LTraceModel.Free;
  end;
end;

function TD3SecurityCamera.GravityVector: TIdVec3;
var
  LGravity: Single;
begin
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  Result := TIdVec3.Create(0, 0, -LGravity);
end;

function TD3SecurityCamera.CreateBody: Boolean;
var
  LClip: TD3Clip;
  LTraceModel: TTraceModel;
  LModel: TD3ClipModel;
  LHandle: Integer;
begin
  LClip := Game.GetClip;
  if not Assigned(LClip) or not Assigned(FCollisionModels) then
    Exit(False);
  LTraceModel := TTraceModel.Create;
  try
    LHandle := FCollisionModels.LoadModel(CollisionModelName);
    if (LHandle = 0) or not LClip.Manager.TrmFromModel(LHandle, LTraceModel) then
      Exit(False);
    LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  if not Assigned(FBody) then
  begin
    FBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, LClip, Self);
    FBodyReference := FBody;
  end;
  FBody.SetBody(LModel, BODY_DENSITY);
  Result := True;
end;

procedure TD3SecurityCamera.GetCameraView(out AOrigin: TIdVec3; out AAxis: TIdMat3; out AFov: Single);
var
  LAngles: TIdAngles;
begin
  GetScanAxis.ToAngles(LAngles.Pitch, LAngles.Yaw, LAngles.Roll);
  AAxis := TIdRotationConversions.AnglesToMat(LAngles);
  AOrigin := GetPhysics.GetOrigin + FViewOffset;
  AFov := FScanFov;
end;

function TD3SecurityCamera.GetScanAxis: TIdVec3;
begin
  Result := GetPhysics.GetAxis.Rows[FModelAxis];
  if FFlipAxis then
    Result := Result * -1;
end;

function TD3SecurityCamera.SharesViewWith(const AEntity: TD3Entity): Boolean;
var
  LPvs: ID3MapPvs;
  LAreas: TArray<Integer>;
  LCount: Integer;
begin
  if not Supports(Game, ID3MapPvs, LPvs) then
    Exit(True);
  LCount := AEntity.GetPVSAreas(LAreas);
  Result := LPvs.AreasShareView([FPvsArea], 1, LAreas, LCount);
end;

function TD3SecurityCamera.CanSeePlayer: Boolean;
var
  LPlayer: TD3Entity;
  LDirection: TIdVec3;
  LWorld: ID3ShotWorld;
  LTrace: TD3ShotTrace;
begin
  Result := False;
  // the only client is the local player
  LPlayer := Game.GetLocalPlayer;
  if not Assigned(LPlayer) or LPlayer.NoTarget then
    Exit;

  // if there is no way we can see this player
  if not SharesViewWith(LPlayer) then
    Exit;

  LDirection := LPlayer.GetPhysics.GetOrigin - GetPhysics.GetOrigin;
  if LDirection.Normalize > FScanDist then
    Exit;
  if LDirection * GetScanAxis < FScanFovCos then
    Exit;

  LWorld := TD3GameShotWorld.Create(Game, World);
  LTrace := LWorld.Translation(GetPhysics.GetOrigin, TD3ActorEyes.EyePosition(LPlayer), nil, TIdMat3.Identity,
    MASK_OPAQUE, Self);
  Result := (LTrace.Fraction = 1.0) or (LTrace.Entity = LPlayer);
end;

procedure TD3SecurityCamera.SetAlertMode(const AMode: TD3SecurityCameraMode);
begin
  FAlertMode := AMode;
  SetShaderParm(D3_SHADERPARM_MODE, Ord(FAlertMode));
end;

procedure TD3SecurityCamera.StartCameraSound(const AKey: AnsiString);
var
  LLength: Integer;
begin
  StartSound(AKey, D3_SND_CHANNEL_BODY, 0, LLength);
end;

procedure TD3SecurityCamera.StartCameraFx(const AKey: AnsiString);
begin
  TD3EntityFxEvents.StartFx(Game as TD3GameLocal, SpawnArgs.GetString(AKey), GetPhysics.GetOrigin,
    GetPhysics.GetAxis, Self, True);
end;

procedure TD3SecurityCamera.Think;
begin
  if ((ThinkFlags and D3_TH_THINK) <> 0) and (Health <= 0) then
  begin
    BecomeInactive(D3_TH_THINK);
    Exit;
  end;

  RunPhysics;

  if (ThinkFlags and D3_TH_THINK) = 0 then
    Exit;
  if CanSeePlayer then
  begin
    if FAlertMode = scmScanning then
      SeePlayer;
  end
  else
  begin
    if FAlertMode = scmAlert then
      LosePlayer;
    if FSweeping then
      Sweep;
  end;
end;

procedure TD3SecurityCamera.SeePlayer;
begin
  SetAlertMode(scmAlert);
  FStopSweeping := Game.GetTime;
  if FSweeping then
    CancelEvent(FEvents.Pause)
  else
    CancelEvent(FEvents.ReverseSweep);
  FSweeping := False;
  StopSound(D3_SND_CHANNEL_ANY);
  StartCameraSound('snd_sight');
  PostEventSec(FEvents.Alert, SpawnArgs.GetFloat('sightTime', '5'));
end;

procedure TD3SecurityCamera.LosePlayer;
begin
  SetAlertMode(scmLosingInterest);
  CancelEvent(FEvents.Alert);
  PostEventSec(FEvents.ContinueSweep, SpawnArgs.GetFloat('sightResume', '1.5'));
end;

procedure TD3SecurityCamera.Sweep;
var
  LAngles: TIdAngles;
  LTravel: Single;
begin
  // <continueSweep> leaves no duration, and the pause it posts comes before the next think
  if FSweepEnd = FSweepStart then
    Exit;
  LAngles := TIdRotationConversions.MatToAngles(GetPhysics.GetAxis);
  LTravel := (Game.GetTime - FSweepStart) / (FSweepEnd - FSweepStart) * FSweepAngle;
  if FNegativeSweep then
    LAngles.Yaw := FAngle + LTravel
  else
    LAngles.Yaw := FAngle - LTravel;
  SetAngles(LAngles);
end;

procedure TD3SecurityCamera.StartSweep;
var
  LSpeed: Integer;
begin
  FSweeping := True;
  FSweepStart := Game.GetTime;
  LSpeed := Round(SpawnArgs.GetFloat('sweepSpeed', '5') * D3_SEC2MS);
  FSweepEnd := FSweepStart + LSpeed;
  PostEventMS(FEvents.Pause, LSpeed);
  StartCameraSound('snd_moving');
end;

procedure TD3SecurityCamera.EventContinueSweep;
var
  LFraction: Single;
  LSpeed: Integer;
begin
  LFraction := 0;
  if FSweepEnd <> FSweepStart then
    LFraction := (FStopSweeping - FSweepStart) / (FSweepEnd - FSweepStart);
  FSweepStart := Game.GetTime - (FSweepEnd - FSweepStart) * LFraction;
  // the original converts the wrong way (MS2SEC): 0 for any speed below 1000
  LSpeed := Trunc(SpawnArgs.GetFloat('sweepSpeed', '5') * D3_MS2SEC);
  FSweepEnd := FSweepStart + LSpeed;
  PostEventMS(FEvents.Pause, Trunc(LSpeed * (1.0 - LFraction)));
  StartCameraSound('snd_moving');
  SetAlertMode(scmScanning);
  FSweeping := True;
end;

procedure TD3SecurityCamera.EventAlert;
begin
  SetAlertMode(scmActivated);
  StopSound(D3_SND_CHANNEL_ANY);
  StartCameraSound('snd_activate');
  ActivateTargets(Self);
  CancelEvent(FEvents.ContinueSweep);
  PostEventSec(FEvents.ContinueSweep, SpawnArgs.GetFloat('wait', '20'));
end;

procedure TD3SecurityCamera.EventReverseSweep;
begin
  FAngle := TIdRotationConversions.MatToAngles(GetPhysics.GetAxis).Yaw;
  FNegativeSweep := not FNegativeSweep;
  StartSweep;
end;

procedure TD3SecurityCamera.EventPause;
begin
  FSweeping := False;
  StopSound(D3_SND_CHANNEL_ANY);
  StartCameraSound('snd_stop');
  PostEventSec(FEvents.ReverseSweep, SpawnArgs.GetFloat('sweepWait', '0.5'));
end;

procedure TD3SecurityCamera.EventAddLight;
var
  LArgs: TIdDict;
  LLight: TD3Entity;
  LOrigin, LDirection, LTarget, LRight, LUp: TIdVec3;
  LRadius: Single;
begin
  LOrigin := GetPhysics.GetOrigin;
  LDirection := GetScanAxis;
  LDirection.NormalVectors(LRight, LUp);
  LTarget := LOrigin + LDirection * FScanDist;

  LRadius := Tan(FScanFov * Pi / HALF_FOV_DEGREES);
  LUp := LDirection + LUp * LRadius;
  LUp.Normalize;
  LUp := LOrigin + LUp * FScanDist - LTarget;
  LRight := LDirection + LRight * LRadius;
  LRight.Normalize;
  LRight := LOrigin + LRight * FScanDist - LTarget;

  LArgs := TIdDict.Create;
  try
    LArgs.SetVector('origin', LOrigin + SpawnArgs.GetVector('lightOffset', '0 0 0'));
    // the original gives the point of the world, although a light wants it from its origin
    LArgs.SetVector('light_target', LTarget);
    LArgs.SetVector('light_right', LRight);
    LArgs.SetVector('light_up', LUp);
    LArgs.SetFloat('angle', GetPhysics.GetAxis.Rows[0].ToYaw);
    LLight := Game.SpawnEntityClass(SLightClass, LArgs);
  finally
    LArgs.Free;
  end;
  if Assigned(LLight) then
    LLight.Bind(Self, True);
end;

procedure TD3SecurityCamera.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  FSweeping := False;
  StopSound(D3_SND_CHANNEL_ANY);
  StartCameraFx('fx_destroyed');

  LOrigin := GetPhysics.GetOrigin;
  LAxis := GetPhysics.GetAxis;
  if not CreateBody then
    Exit;
  FBody.SetOrigin(LOrigin);
  FBody.SetAxis(LAxis);
  FBody.SetBouncyness(0.2);
  FBody.SetFriction(0.6, 0.6, 0.2);
  FBody.SetGravity(GravityVector);
  FBody.SetContents(CONTENTS_SOLID);
  FBody.SetClipMask(CAMERA_CLIP_MASK);
  SetPhysics(FBody);
  FBody.DropToFloor;
end;

function TD3SecurityCamera.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
  const ALocation: Integer): Boolean;
begin
  StartCameraFx('fx_damage');
  Result := True;
end;

class procedure TD3SecurityCamera.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LCamera: TD3SecurityCamera;
begin
  LCamera := TD3SecurityCamera(AInstance);
  ASave.WriteFloat(LCamera.FAngle);
  ASave.WriteFloat(LCamera.FSweepAngle);
  ASave.WriteInt(LCamera.FModelAxis);
  ASave.WriteBool(LCamera.FFlipAxis);
  ASave.WriteFloat(LCamera.FScanDist);
  ASave.WriteFloat(LCamera.FScanFov);
  ASave.WriteFloat(LCamera.FSweepStart);
  ASave.WriteFloat(LCamera.FSweepEnd);
  ASave.WriteBool(LCamera.FNegativeSweep);
  ASave.WriteBool(LCamera.FSweeping);
  ASave.WriteInt(Ord(LCamera.FAlertMode));
  ASave.WriteFloat(LCamera.FStopSweeping);
  ASave.WriteFloat(LCamera.FScanFovCos);
  ASave.WriteVec3(LCamera.FViewOffset);
  ASave.WriteInt(LCamera.FPvsArea);
  ASave.WriteBool(Assigned(LCamera.FBody));
  if Assigned(LCamera.FBody) then
    LCamera.FBody.SaveTo(ASave);
end;

class procedure TD3SecurityCamera.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LCamera: TD3SecurityCamera;
  LMode: Integer;
begin
  LCamera := TD3SecurityCamera(AInstance);
  LCamera.FAngle := ARestore.ReadFloat;
  LCamera.FSweepAngle := ARestore.ReadFloat;
  LCamera.FModelAxis := EnsureRange(ARestore.ReadInt, 0, 2);
  LCamera.FFlipAxis := ARestore.ReadBool;
  LCamera.FScanDist := ARestore.ReadFloat;
  LCamera.FScanFov := ARestore.ReadFloat;
  LCamera.FSweepStart := ARestore.ReadFloat;
  LCamera.FSweepEnd := ARestore.ReadFloat;
  LCamera.FNegativeSweep := ARestore.ReadBool;
  LCamera.FSweeping := ARestore.ReadBool;
  LMode := ARestore.ReadInt;
  if (LMode < Ord(Low(TD3SecurityCameraMode))) or (LMode > Ord(High(TD3SecurityCameraMode))) then
    ARestore.Error(SSaveMode);
  LCamera.FAlertMode := TD3SecurityCameraMode(LMode);
  LCamera.FStopSweeping := ARestore.ReadFloat;
  LCamera.FScanFovCos := ARestore.ReadFloat;
  LCamera.FViewOffset := ARestore.ReadVec3;
  LCamera.FPvsArea := ARestore.ReadInt;
  if not ARestore.ReadBool then
    Exit;
  if not LCamera.CreateBody then
    ARestore.Error(SSaveBody);
  LCamera.FBody.RestoreFrom(ARestore);
  LCamera.RestorePhysics(LCamera.FBody);
end;

function TD3SecurityCamera.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.
