{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPlat                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idPlat, the class of }
{  func_plat).                                                                 }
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
unit DelphiDoom.D3Game.Plat;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idPlat: a binary mover that rests at the bottom (<c>height</c> units, or its own height less <c>lip</c>, below
  ///   where the map puts it) and goes up when a living player touches the trigger over its lower position, then comes
  ///   back after <c>wait</c> seconds (1 by default). With <c>no_touch</c> it has no trigger and only moves when
  ///   activated.
  /// </summary>
  TD3Plat = class(TD3MoverBinary)
  strict private
    FCrushDamage: Single;
    FTrigger: TD3ClipModel;
    FLocalTriggerOrigin: TIdVec3;
    FLocalTriggerAxis: TIdMat3;
    procedure SpawnPlat;
    procedure GetLocalBounds(out AMins, AMaxs: TIdVec3);
    procedure SpawnPlatTrigger;
    procedure GetLocalTriggerPosition;
    procedure SaveTrigger(const ASave: ID3SaveGame);
    procedure RestoreTrigger(const ARestore: ID3RestoreGame);
    procedure EventTouch(const AOther: TD3Entity);
    procedure EventTeamBlocked;
    procedure EventPartBlocked(const ABlockingEntity: TD3Entity);
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
  protected
    /// <summary>idPlat::PostBind: the trigger goes into the space of the new master</summary>
    procedure PostBind; override;
  public
    destructor Destroy; override;
    /// <summary>idPlat::Spawn (the spawns of idEntity and idMover_Binary run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idPlat::Save: the trigger, with its id (a bound plat links it again with the id 0), and its place in the
    ///   space of the master
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idPlat::Restore: the trigger of the save takes the place of the one of the spawn function. The crush damage is
    ///   the one of the spawn (the original does not save it, and has none after a load)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idPlat</c> (superclass <c>idMover_Binary</c>) with its events. It is not in
    ///   <c>TD3WorldClasses</c>, so that the numbers of the types of the golden files stay: call it after that and
    ///   before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idPlat::Think: the trigger follows the master while the physics runs</summary>
    procedure Think; override;
    /// <summary>The clip model of the trigger, nil with <c>no_touch</c> or without a clip</summary>
    property Trigger: TD3ClipModel read FTrigger;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Clip;

const
  D3_PLAT_CLASS_NAME = 'idPlat';
  D3_MOVER_BINARY_CLASS_NAME = 'idMover_Binary';
  D3_CRUSH_DAMAGE_DEF: AnsiString = 'damage_moverCrush';
  // the clip model id of the trigger of a mover
  D3_TRIGGER_CLIP_ID = 255;
  // the trigger stays this far inside the sides of the plat and reaches this far above it
  D3_TRIGGER_INSET = 33;
  D3_TRIGGER_TOP = 8;

class procedure TD3Plat.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  DeclareEvents(AClasses.Declare(D3_PLAT_CLASS_NAME, D3_MOVER_BINARY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Plat.Create(LGame, LGame);
    end, TD3Plat.SpawnClass), AEvents, ARegistry);
end;

class procedure TD3Plat.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Plat(ATarget).EventTouch(TD3Plat(ATarget).EntityFromArg(AArgs[0]));
    end);
  // nothing posts the two blocked events here (idPush is not ported)
  AType.AddEvent(ARegistry.Define('<teamblocked>', 'ee'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Plat(ATarget).EventTeamBlocked;
    end);
  AType.AddEvent(ARegistry.Define('<partblocked>', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Plat(ATarget).EventPartBlocked(TD3Plat(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

destructor TD3Plat.Destroy;
begin
  // the trigger clip model unlinks itself
  FTrigger.Free;
  inherited Destroy;
end;

class procedure TD3Plat.SpawnClass(const AInstance: TD3Class);
begin
  TD3Plat(AInstance).SpawnPlat;
end;

procedure TD3Plat.GetLocalBounds(out AMins, AMaxs: TIdVec3);
var
  LModel: TD3ClipModel;
  LOrigin: TIdVec3;
begin
  // GetPhysics()->GetBounds(): those of the clip model, without the epsilon of the absolute bounds
  LModel := PhysicsObj.GetClipModel;
  if Assigned(LModel) then
  begin
    AMins := LModel.Bounds.Mins;
    AMaxs := LModel.Bounds.Maxs;
  end
  else
  begin
    LOrigin := GetPhysics.GetOrigin;
    AMins := GetPhysics.GetAbsBoundsMin - LOrigin;
    AMaxs := GetPhysics.GetAbsBoundsMax - LOrigin;
  end;
end;

procedure TD3Plat.SpawnPlat;
var
  LLip: Single;
  LHeight: Single;
  LTime: Single;
  LSpeed: Single;
  LAccelTime: Single;
  LDecelTime: Single;
  LWait: Single;
  LNoTouch: Boolean;
  LMins: TIdVec3;
  LMaxs: TIdVec3;
  LBottom: TIdVec3;
  LTop: TIdVec3;
begin
  FLocalTriggerOrigin.Zero;
  FLocalTriggerAxis := TIdMat3.Identity;

  SpawnArgs.GetFloat('speed', '100', LSpeed);
  SpawnArgs.GetFloat('damage', '0', FCrushDamage);
  SpawnArgs.GetFloat('wait', '1', LWait);
  Wait := LWait;
  SpawnArgs.GetFloat('lip', '8', LLip);
  SpawnArgs.GetFloat('accel_time', '0.25', LAccelTime);
  SpawnArgs.GetFloat('decel_time', '0.25', LDecelTime);

  // create second position
  if not SpawnArgs.GetFloat('height', '0', LHeight) then
  begin
    GetLocalBounds(LMins, LMaxs);
    LHeight := (LMaxs.Z - LMins.Z) - LLip;
  end;

  SpawnArgs.GetBool('no_touch', '0', LNoTouch);

  // pos1 is the rest (bottom) position, pos2 is the top
  LTop := GetPhysics.GetOrigin;
  LBottom := LTop;
  LBottom.Z := LBottom.Z - LHeight;

  if SpawnArgs.GetFloat('time', '1', LTime) then
    InitTime(LBottom, LTop, LTime, LAccelTime, LDecelTime)
  else
    InitSpeed(LBottom, LTop, LSpeed, LAccelTime, LDecelTime);

  SetMoverState(msPos1, Game.GetTime);

  // spawn the trigger if one hasn't been custom made
  if not LNoTouch then
    SpawnPlatTrigger;
end;

procedure TD3Plat.SpawnPlatTrigger;
var
  LClip: TD3Clip;
  LMins: TIdVec3;
  LMaxs: TIdVec3;
  LBounds: TGeoBounds;
  LTraceModel: TTraceModel;
begin
  LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;

  // the middle trigger will be a thin trigger just above the starting position
  GetLocalBounds(LMins, LMaxs);

  LBounds.Mins[0] := LMins.X + D3_TRIGGER_INSET;
  LBounds.Mins[1] := LMins.Y + D3_TRIGGER_INSET;
  LBounds.Mins[2] := LMins.Z;

  LBounds.Maxs[0] := LMaxs.X - D3_TRIGGER_INSET;
  LBounds.Maxs[1] := LMaxs.Y - D3_TRIGGER_INSET;
  LBounds.Maxs[2] := LMaxs.Z + D3_TRIGGER_TOP;

  if LBounds.Maxs[0] <= LBounds.Mins[0] then
  begin
    LBounds.Mins[0] := (LMins.X + LMaxs.X) * 0.5;
    LBounds.Maxs[0] := LBounds.Mins[0] + 1;
  end;
  if LBounds.Maxs[1] <= LBounds.Mins[1] then
  begin
    LBounds.Mins[1] := (LMins.Y + LMaxs.Y) * 0.5;
    LBounds.Maxs[1] := LBounds.Mins[1] + 1;
  end;

  LTraceModel := TTraceModel.CreateBox(LBounds);
  try
    FTrigger := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  LClip.Link(FTrigger, Self, D3_TRIGGER_CLIP_ID, GetPhysics.GetOrigin, TIdMat3.Identity);
  FTrigger.Contents := CONTENTS_TRIGGER;
end;

procedure TD3Plat.SaveTrigger(const ASave: ID3SaveGame);
begin
  // the parts of WriteClipModel that the trigger has: a box linked once
  ASave.WriteBool(Assigned(FTrigger));
  if not Assigned(FTrigger) then
    Exit;
  ASave.WriteBounds(FTrigger.Bounds);
  ASave.WriteInt(FTrigger.Id);
  ASave.WriteVec3(FTrigger.Origin);
  ASave.WriteMat3(FTrigger.Axis);
  ASave.WriteInt(FTrigger.Contents);
  ASave.WriteBool(FTrigger.IsEnabled);
end;

procedure TD3Plat.RestoreTrigger(const ARestore: ID3RestoreGame);
var
  LClip: TD3Clip;
  LTraceModel: TTraceModel;
  LBounds: TGeoBounds;
  LId: Integer;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LContents: Integer;
  LEnabled: Boolean;
begin
  FreeAndNil(FTrigger);
  if not ARestore.ReadBool then
    Exit;
  LBounds := ARestore.ReadBounds;
  LId := ARestore.ReadInt;
  LOrigin := ARestore.ReadVec3;
  LAxis := ARestore.ReadMat3;
  LContents := ARestore.ReadInt;
  LEnabled := ARestore.ReadBool;
  LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;
  LTraceModel := TTraceModel.CreateBox(LBounds);
  try
    FTrigger := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  LClip.Link(FTrigger, Self, LId, LOrigin, LAxis);
  FTrigger.Contents := LContents;
  if not LEnabled then
    FTrigger.Disable;
end;

class procedure TD3Plat.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LPlat: TD3Plat;
begin
  LPlat := TD3Plat(AInstance);
  LPlat.SaveTrigger(ASave);
  ASave.WriteVec3(LPlat.FLocalTriggerOrigin);
  ASave.WriteMat3(LPlat.FLocalTriggerAxis);
end;

class procedure TD3Plat.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LPlat: TD3Plat;
begin
  LPlat := TD3Plat(AInstance);
  LPlat.RestoreTrigger(ARestore);
  LPlat.FLocalTriggerOrigin := ARestore.ReadVec3;
  LPlat.FLocalTriggerAxis := ARestore.ReadMat3;
end;

procedure TD3Plat.Think;
var
  LMasterOrigin: TIdVec3;
  LMasterAxis: TIdMat3;
begin
  inherited Think;

  if (ThinkFlags and D3_TH_PHYSICS) = 0 then
    Exit;
  // update trigger position (with id 0, as the original)
  if GetMasterPosition(LMasterOrigin, LMasterAxis) and Assigned(FTrigger) then
    Game.GetClip.Link(FTrigger, Self, 0,
      LMasterOrigin + FLocalTriggerOrigin * LMasterAxis,
      FLocalTriggerAxis * LMasterAxis);
end;

procedure TD3Plat.PostBind;
begin
  inherited PostBind;
  GetLocalTriggerPosition;
end;

procedure TD3Plat.GetLocalTriggerPosition;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  if not Assigned(FTrigger) then
    Exit;

  GetMasterPosition(LOrigin, LAxis);
  FLocalTriggerOrigin := (FTrigger.Origin - LOrigin) * LAxis.Transpose;
  FLocalTriggerAxis := FTrigger.Axis * LAxis.Transpose;
end;

procedure TD3Plat.EventTouch(const AOther: TD3Entity);
begin
  if not Assigned(AOther) or not AOther.IsPlayer then
    Exit;

  if (MoverState = msPos1) and Assigned(FTrigger) and (TouchTrace.C.Id = FTrigger.Id) and (AOther.Health > 0) then
    UseBinaryMover(AOther);
end;

procedure TD3Plat.EventTeamBlocked;
begin
  // reverse direction
  UseBinaryMover(GetActivator);
end;

procedure TD3Plat.EventPartBlocked(const ABlockingEntity: TD3Entity);
begin
  // the damage key is the scale of the damage def, as in the original
  if (FCrushDamage > 0) and Assigned(ABlockingEntity) then
    ABlockingEntity.Damage(Self, Self, TIdVec3.Create(0, 0, 0), D3_CRUSH_DAMAGE_DEF, FCrushDamage, D3_INVALID_JOINT);
end;

end.
