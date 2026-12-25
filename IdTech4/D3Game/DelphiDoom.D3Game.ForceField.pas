{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idForceField                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idForceField) and      }
{  game\physics\Force_Field.h, Force_Field.cpp (idForce_Field, held by the     }
{  entity). The force applied as a force (applyForce) is not ported: the       }
{  rigid body of the port has no external force; a field with applyForce       }
{  warns at the spawn and does nothing.                                        }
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
unit DelphiDoom.D3Game.ForceField;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>forceFieldType of Force_Field.h</summary>
  TD3ForceFieldType = (ffUniform, ffExplosion, ffImplosion);

  /// <summary>forceFieldApplyType of Force_Field.h</summary>
  TD3ForceFieldApply = (faVelocity, faForce, faImpulse);

  /// <summary>
  ///   idForceField (<c>func_forcefield</c>): while it thinks (<c>start_on</c>, or toggled by <c>activate</c> and
  ///   switched back after <c>wait</c> seconds), the bodies of trace models inside its brush get a velocity (or an
  ///   impulse) along <c>uniform</c>, away from its center (<c>explosion</c>) or toward it (<c>implosion</c>); only the
  ///   player (<c>playerOnly</c>) or the monsters (<c>monsterOnly</c>) if asked. The brush is taken from the physics:
  ///   the entity itself is not solid.
  /// </summary>
  TD3ForceField = class(TD3Entity)
  strict private
    FToggle: TDoomScriptEventDef;
    FFieldType: TD3ForceFieldType;
    FApplyType: TD3ForceFieldApply;
    FMagnitude: Single;
    FDir: TIdVec3;
    FRandomTorque: Single;
    FPlayerOnly: Boolean;
    FMonsterOnly: Boolean;
    FClipModel: TD3ClipModel;
    procedure SpawnField;
    procedure Uniform(const AForce: TIdVec3);
    procedure Toggle;
    procedure EventActivate;
    procedure EventFindTargets;
    function Accepts(const AEntity: TD3Entity): Boolean;
  public
    /// <summary>A field with no clip model, uniform up with no magnitude (the constructor of idForce_Field)</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AToggle: TDoomScriptEventDef);
    /// <summary>~idForce_Field: the clip model of the field goes</summary>
    destructor Destroy; override;
    /// <summary>idForceField::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idForceField::Think: the field is evaluated while the entity thinks</summary>
    procedure Think; override;
    /// <summary>
    ///   idForce_Field::Evaluate: every body of a trace model touching the bounds of the field and inside its clip
    ///   model is given the velocity or the impulse of the field (the random torque draws three numbers of the game
    ///   for each body)
    /// </summary>
    procedure Evaluate;
    /// <summary>
    ///   idForceField::Save: the force field (idForce_Field::Save; the clip model is the one of the spawn)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idForceField::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idForceField</c> (superclass <c>idEntity</c>) with <c>activate</c>, <c>Toggle</c> and the
    ///   <c>&lt;findTargets&gt;</c> of the spawn; call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>The type of the field</summary>
    property FieldType: TD3ForceFieldType read FFieldType;
    /// <summary>How the field acts on the bodies</summary>
    property ApplyType: TD3ForceFieldApply read FApplyType;
    /// <summary>The magnitude of the field</summary>
    property Magnitude: Single read FMagnitude;
    /// <summary>The direction of a uniform field</summary>
    property Dir: TIdVec3 read FDir;
    /// <summary>The clip model of the field; nil when the entity had none</summary>
    property FieldClipModel: TD3ClipModel read FClipModel;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.Physics.Monster;

const
  SForceFieldClass = 'idForceField';
  SToggleEvent = 'Toggle';
  SApplyForceNotPorted = 'idForceField ''%s'': applyForce is not ported, the field does nothing';
  SSaveType = 'idForceField::Restore: invalid type (%d)';

class procedure TD3ForceField.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LToggle: TDoomScriptEventDef;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LToggle := ARegistry.Define(SToggleEvent);
  LType := AClasses.Declare(SForceFieldClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3ForceField.Create(LGame, LGame, LToggle);
    end, TD3ForceField.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ForceField(ATarget).EventActivate;
    end);
  LType.AddEvent(LToggle,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ForceField(ATarget).Toggle;
    end);
  LType.AddEvent(AEvents.FindTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3ForceField(ATarget).EventFindTargets;
    end);
end;

constructor TD3ForceField.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AToggle: TDoomScriptEventDef);
begin
  inherited Create(AWorld, AEventCanceller);
  FToggle := AToggle;
  FFieldType := ffUniform;
  FApplyType := faForce;
  FMagnitude := 0;
  FDir := TIdVec3.Create(0, 0, 1);
  FRandomTorque := 0;
end;

destructor TD3ForceField.Destroy;
begin
  FreeAndNil(FClipModel);
  inherited Destroy;
end;

class procedure TD3ForceField.SpawnClass(const AInstance: TD3Class);
begin
  TD3ForceField(AInstance).SpawnField;
end;

procedure TD3ForceField.Uniform(const AForce: TIdVec3);
begin
  FDir := AForce;
  FMagnitude := FDir.Normalize;
  FFieldType := ffUniform;
end;

procedure TD3ForceField.SpawnField;
var
  LUniform: TIdVec3;
  LValue: Single;
begin
  if SpawnArgs.GetVector('uniform', '0 0 0', LUniform) then
    Uniform(LUniform)
  else if SpawnArgs.GetFloat('explosion', '0', LValue) then
  begin
    FMagnitude := LValue;
    FFieldType := ffExplosion;
  end
  else if SpawnArgs.GetFloat('implosion', '0', LValue) then
  begin
    FMagnitude := LValue;
    FFieldType := ffImplosion;
  end;

  if SpawnArgs.GetFloat('randomTorque', '0', LValue) then
    FRandomTorque := LValue;

  if SpawnArgs.GetBool('applyForce', '0') then
  begin
    FApplyType := faForce;
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SApplyForceNotPorted, [string(GetName)])));
  end
  else if SpawnArgs.GetBool('applyImpulse', '0') then
    FApplyType := faImpulse
  else
    FApplyType := faVelocity;

  FPlayerOnly := SpawnArgs.GetBool('playerOnly', '0');
  FMonsterOnly := SpawnArgs.GetBool('monsterOnly', '0');

  // set the collision model on the force field, and remove it from the physics object
  if GetPhysics.GetNumClipModels > 0 then
    FClipModel := TD3ClipModel.Create(GetPhysics.GetClipModel);
  GetPhysics.SetClipModel(nil);

  if SpawnArgs.GetBool('start_on') then
    BecomeActive(D3_TH_THINK);
end;

procedure TD3ForceField.Toggle;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    BecomeInactive(D3_TH_THINK)
  else
    BecomeActive(D3_TH_THINK);
end;

procedure TD3ForceField.EventActivate;
var
  LWait: Single;
begin
  Toggle;
  if SpawnArgs.GetFloat('wait', '0.01', LWait) then
    PostEventSec(FToggle, LWait);
end;

procedure TD3ForceField.EventFindTargets;
begin
  FindTargets;
  RemoveNullTargets;
  if NumTargets > 0 then
    Uniform(GetTarget(0).GetPhysics.GetOrigin - GetPhysics.GetOrigin);
end;

procedure TD3ForceField.Think;
begin
  // evaluate force; Present has nothing to present in the port
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    Evaluate;
end;

function TD3ForceField.Accepts(const AEntity: TD3Entity): Boolean;
var
  LPhysics: TObject;
begin
  Result := True;
  if not (FPlayerOnly or FMonsterOnly) then
    Exit;
  LPhysics := AEntity.GetPhysics as TObject;
  // physics->IsType( idPhysics_Player::Type ) and idPhysics_Monster::Type
  if FPlayerOnly then
    Result := LPhysics is TD3PhysicsPlayer
  else
    Result := LPhysics is TD3PhysicsMonster;
end;

procedure TD3ForceField.Evaluate;
var
  LClip: TD3Clip;
  LBounds: TGeoBounds;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LEntity: TD3Entity;
  LIndex: Integer;
  LForce, LTorque, LAngular, LModelOrigin, LFieldOrigin: TIdVec3;
  LVelocity: ID3BodyVelocity;
begin
  if not Assigned(FClipModel) or not Assigned(Game) then
    Exit;
  LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;

  LBounds.FromTransformedBounds(FClipModel.Bounds, FClipModel.Origin, FClipModel.Axis);
  LFieldOrigin := TD3ClipConvert.ToId(FClipModel.Origin);
  LTorque.Zero;
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, -1, LModels, D3_MAX_GENTITIES);
    for LIndex := 0 to LModels.Count - 1 do
    begin
      LModel := LModels[LIndex];
      if not LModel.IsTraceModel then
        Continue;
      if not (LModel.Entity is TD3Entity) then
        Continue;
      LEntity := TD3Entity(LModel.Entity);
      if not Accepts(LEntity) then
        Continue;
      if LClip.ContentsModel(LModel.Origin, LModel, LModel.Axis, -1, FClipModel.Handle, FClipModel.Origin,
        FClipModel.Axis) = 0 then
        Continue;

      LModelOrigin := TD3ClipConvert.ToId(LModel.Origin);
      case FFieldType of
        ffUniform:
          LForce := FDir;
        ffExplosion:
          begin
            LForce := LModelOrigin - LFieldOrigin;
            LForce.Normalize;
          end;
      else
        begin
          LForce := LFieldOrigin - LModelOrigin;
          LForce.Normalize;
        end;
      end;

      if FRandomTorque <> 0 then
      begin
        LTorque.X := Game.CRandomFloat;
        LTorque.Y := Game.CRandomFloat;
        LTorque.Z := Game.CRandomFloat;
        if LTorque.Normalize = 0 then
          LTorque.Z := 1;
      end;

      case FApplyType of
        faVelocity:
          if Supports(LEntity.GetPhysics, ID3BodyVelocity, LVelocity) then
          begin
            LVelocity.SetBodyLinearVelocity(LForce * FMagnitude, LModel.Id);
            if FRandomTorque <> 0 then
            begin
              LAngular := LVelocity.GetBodyAngularVelocity(LModel.Id);
              LVelocity.SetBodyAngularVelocity((LAngular + LTorque * FRandomTorque) * 0.5, LModel.Id);
            end;
          end;
        faImpulse:
          if FRandomTorque <> 0 then
            LEntity.ApplyImpulse(LModel.Id, LModelOrigin + LTorque.Cross(FDir) * FRandomTorque, FDir * FMagnitude)
          else
            LEntity.ApplyImpulse(LModel.Id, LModelOrigin, LForce * FMagnitude);
      end;
    end;
  finally
    LModels.Free;
  end;
end;

class procedure TD3ForceField.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LField: TD3ForceField;
begin
  LField := TD3ForceField(AInstance);
  ASave.WriteInt(Ord(LField.FFieldType));
  ASave.WriteInt(Ord(LField.FApplyType));
  ASave.WriteFloat(LField.FMagnitude);
  ASave.WriteVec3(LField.FDir);
  ASave.WriteFloat(LField.FRandomTorque);
  ASave.WriteBool(LField.FPlayerOnly);
  ASave.WriteBool(LField.FMonsterOnly);
end;

class procedure TD3ForceField.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LField: TD3ForceField;
  LValue: Integer;
begin
  LField := TD3ForceField(AInstance);
  LValue := ARestore.ReadInt;
  if (LValue < Ord(Low(TD3ForceFieldType))) or (LValue > Ord(High(TD3ForceFieldType))) then
    ARestore.Error(AnsiString(Format(SSaveType, [LValue])));
  LField.FFieldType := TD3ForceFieldType(LValue);
  LValue := ARestore.ReadInt;
  if (LValue < Ord(Low(TD3ForceFieldApply))) or (LValue > Ord(High(TD3ForceFieldApply))) then
    ARestore.Error(AnsiString(Format(SSaveType, [LValue])));
  LField.FApplyType := TD3ForceFieldApply(LValue);
  LField.FMagnitude := ARestore.ReadFloat;
  LField.FDir := ARestore.ReadVec3;
  LField.FRandomTorque := ARestore.ReadFloat;
  LField.FPlayerOnly := ARestore.ReadBool;
  LField.FMonsterOnly := ARestore.ReadBool;
end;

end.
