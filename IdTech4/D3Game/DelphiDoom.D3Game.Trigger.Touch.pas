{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTrigger_Touch                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Trigger.h, Trigger.cpp (idTrigger_Touch).}
{  Save and Restore write nothing: the clip model is the one of the spawn, that}
{  nothing moves, and the think flags are of idEntity.                         }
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
unit DelphiDoom.D3Game.Trigger.Touch;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Trigger, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idTrigger_Touch: while it thinks it looks itself for what is in its volume (moveables too, which do not touch the
  ///   triggers) and, for each clip model and at every frame, activates its targets and calls its script function with
  ///   the entity. Activating it switches it on and off; <c>start_on</c> starts it on.
  /// </summary>
  TD3TriggerTouch = class(TD3Trigger)
  strict private
    FClipModel: TD3ClipModel;
    procedure TouchEntities;
    procedure EventTrigger;
  public
    destructor Destroy; override;
    /// <summary>idTrigger_Touch::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The class, its factory and its <c>EVENT</c> line (<c>activate</c>); idTrigger must be declared</summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>idTrigger_Touch::Think</summary>
    procedure Think; override;
    /// <summary>idTrigger_Touch::Enable</summary>
    procedure Enable; override;
    /// <summary>idTrigger_Touch::Disable</summary>
    procedure Disable; override;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Bounds, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityFunctions.Intf;

const
  STouchClass = 'idTrigger_Touch';
  STriggerClass = 'idTrigger';

destructor TD3TriggerTouch.Destroy;
begin
  FreeAndNil(FClipModel);
  inherited Destroy;
end;

class procedure TD3TriggerTouch.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
begin
  AClasses.Declare(STouchClass, STriggerClass,
    function: TD3Class
    begin
      Result := TD3TriggerTouch.Create(AGame, AGame);
    end, TD3TriggerTouch.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TriggerTouch(ATarget).EventTrigger;
    end);
end;

class procedure TD3TriggerTouch.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3TriggerTouch;
begin
  LSelf := TD3TriggerTouch(AInstance);
  // get the clip model
  if Assigned(LSelf.GetPhysics.GetClipModel) then
    LSelf.FClipModel := TD3ClipModel.Create(LSelf.GetPhysics.GetClipModel);

  // remove the collision model from the physics object
  LSelf.GetPhysics.SetClipModel(nil);

  if LSelf.SpawnArgs.GetBool('start_on') then
    LSelf.BecomeActive(D3_TH_THINK);
end;

procedure TD3TriggerTouch.TouchEntities;
var
  LBounds: TGeoBounds;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LEntity: TD3Entity;
  LFunctions: ID3EntityFunctions;
begin
  if not Assigned(FClipModel) or (Length(GetScriptFunction) = 0) then
    Exit;

  if not Supports(Game.GetSpawnFunctions, ID3EntityFunctions, LFunctions) then
    LFunctions := nil;
  LBounds.FromTransformedBounds(FClipModel.Bounds, FClipModel.Origin, FClipModel.Axis);
  LModels := TList<TD3ClipModel>.Create;
  try
    Game.GetClip.ClipModelsTouchingBounds(LBounds, -1, LModels, D3_MAX_GENTITIES);
    for LModel in LModels do
    begin
      if not LModel.IsTraceModel or not (LModel.Entity is TD3Entity) then
        Continue;
      LEntity := TD3Entity(LModel.Entity);
      if Game.GetClip.ContentsModel(LModel.Origin, LModel, LModel.Axis, -1, FClipModel.Handle, FClipModel.Origin,
        FClipModel.Axis) = 0 then
        Continue;

      ActivateTargets(LEntity);

      // idThread *thread = new idThread(); thread->CallFunction( entity, scriptFunction, false );
      if Assigned(LFunctions) then
        LFunctions.StartEntityFunction(LEntity.EntityNumber, GetScriptFunction);
    end;
  finally
    LModels.Free;
  end;
end;

procedure TD3TriggerTouch.Think;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    TouchEntities;
  inherited Think;
end;

procedure TD3TriggerTouch.EventTrigger;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    BecomeInactive(D3_TH_THINK)
  else
    BecomeActive(D3_TH_THINK);
end;

procedure TD3TriggerTouch.Enable;
begin
  BecomeActive(D3_TH_THINK);
end;

procedure TD3TriggerTouch.Disable;
begin
  BecomeInactive(D3_TH_THINK);
end;

end.
