{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of idEntity on its place       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::Event_GetAngles,   }
{  Event_SetAngles, Event_GetOrigin, Event_SetOrigin, Event_GetWorldOrigin,    }
{  Event_SetWorldOrigin, Event_GetLinearVelocity, Event_SetLinearVelocity,     }
{  Event_GetSize, Event_Touches, Event_RestorePosition,                        }
{  Event_DistanceTo, Event_DistanceToPoint).                                   }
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
unit DelphiDoom.D3Game.Entity.PlaceEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The events of <c>idEntity</c> on where it is: <c>getAngles</c> (the angles of the axis of the physics),
  ///   <c>setAngles</c>, <c>getOrigin</c> and <c>setOrigin</c> (relative to the master it is bound to),
  ///   <c>getWorldOrigin</c> and <c>setWorldOrigin</c>, <c>getLinearVelocity</c> and <c>setLinearVelocity</c> (zero
  ///   for a physics that does not move by itself, that ignores it), <c>touches</c> (the absolute bounds),
  ///   <c>distanceTo</c> (MAX_WORLD_SIZE for no entity) and <c>distanceToPoint</c>; the distances are
  ///   <c>idVec3::LengthFast</c> of the origins; <c>getSize</c> is the box; <c>restorePosition</c> teleports the
  ///   entity where the map has it
  /// </summary>
  TD3EntityPlaceEvents = class sealed
  strict private
    class procedure DeclarePosition(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class procedure DeclareMotion(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    class function BoundsIntersect(const AEntity, AOther: TD3Entity): Boolean; static;
  public
    /// <summary>The handlers on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idEntity::Event_GetSize: the sides of the bounds of the physics, those of its (first) clip model; zero
    ///   without one
    /// </summary>
    class function GetSize(const AEntity: TD3Entity): TIdVec3; static;
    /// <summary>
    ///   idEntity::Event_RestorePosition: <c>Teleport</c> to the <c>origin</c> and the <c>rotation</c> (or the
    ///   <c>angle</c>) of the spawn arguments; what is bound to the entity and would push or be dragged (a pushing
    ///   mover, an articulated figure) is named in a warning
    /// </summary>
    class procedure RestorePosition(const AEntity: TD3Entity; const AGame: ID3EntityGame); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Physics.AF, DelphiDoom.D3Game.PhysicsParametric;

const
  SPushingMover = 'teleported ''%s'' which has the pushing mover ''%s'' bound to it';
  SArticulatedFigure = 'teleported ''%s'' which has the articulated figure ''%s'' bound to it';
  // MAX_WORLD_SIZE of Lib.h: MAX_WORLD_COORD - MIN_WORLD_COORD
  MAX_WORLD_SIZE: Single = 262144.0;

class procedure TD3EntityPlaceEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getAngles', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LAngles: TIdAngles;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LAngles := TIdRotationConversions.MatToAngles(TD3Entity(ATarget).GetPhysics.GetAxis);
      LThreads.ReturnVector(TIdVec3.Create(LAngles.Pitch, LAngles.Yaw, LAngles.Roll));
    end);
  DeclarePosition(AType, ARegistry, AGame);
  DeclareMotion(AType, ARegistry, AGame);
  AType.AddEvent(ARegistry.Define('distanceTo', 'E', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LOther: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LOther := TD3Entity(ATarget).EntityFromArg(AArgs[0]);
      if not Assigned(LOther) then
        // just say it's really far away
        LThreads.ReturnFloat(MAX_WORLD_SIZE)
      else
        LThreads.ReturnFloat((TD3Entity(ATarget).GetPhysics.GetOrigin - LOther.GetPhysics.GetOrigin).LengthFast);
    end);
  AType.AddEvent(ARegistry.Define('distanceToPoint', 'v', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat((TD3Entity(ATarget).GetPhysics.GetOrigin - AArgs[0].VectorValue).LengthFast);
    end);
  AType.AddEvent(ARegistry.Define('getSize', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(GetSize(TD3Entity(ATarget)));
    end);
end;

class function TD3EntityPlaceEvents.GetSize(const AEntity: TD3Entity): TIdVec3;
var
  LPhysics: ID3Physics;
begin
  LPhysics := AEntity.GetPhysics;
  if LPhysics.GetNumClipModels = 0 then
    Exit(TIdVec3.Create(0, 0, 0));
  Result := LPhysics.GetClipModel.Bounds.Maxs - LPhysics.GetClipModel.Bounds.Mins;
end;

class procedure TD3EntityPlaceEvents.RestorePosition(const AEntity: TD3Entity; const AGame: ID3EntityGame);
var
  LAxis: TIdMat3;
  LAngles: TIdAngles;
  LOrigin: TIdVec3;
  LPart: TD3Entity;
  LPhysics: TObject;
begin
  // the rotation matrix in either full form, or single angle form
  if AEntity.SpawnArgs.GetMatrix('rotation', '1 0 0 0 1 0 0 0 1', LAxis) then
    LAngles := TIdRotationConversions.MatToAngles(LAxis)
  else
    LAngles := TIdAngles.Create(0, AEntity.SpawnArgs.GetFloat('angle'), 0);
  AEntity.SpawnArgs.GetVector('origin', '0 0 0', LOrigin);
  AEntity.Teleport(LOrigin, LAngles, nil);

  LPart := AEntity.GetNextTeamEntity;
  while Assigned(LPart) do
  begin
    if LPart.GetBindMaster = AEntity then
    begin
      LPhysics := LPart.GetPhysics as TObject;
      if LPhysics is TD3PhysicsParametric then
      begin
        if TD3PhysicsParametric(LPhysics).IsPusher then
          AGame.Warning(AnsiString(Format(SPushingMover, [string(AEntity.GetName), string(LPart.GetName)])));
      end
      else if LPhysics is TD3PhysicsAF then
        AGame.Warning(AnsiString(Format(SArticulatedFigure, [string(AEntity.GetName), string(LPart.GetName)])));
    end;
    LPart := LPart.GetNextTeamEntity;
  end;
end;

class procedure TD3EntityPlaceEvents.DeclarePosition(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getWorldOrigin', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnVector(TD3Entity(ATarget).GetPhysics.GetOrigin);
    end);
  AType.AddEvent(ARegistry.Define('setWorldOrigin', 'v', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3Entity;
    begin
      LEntity := TD3Entity(ATarget);
      LEntity.SetOrigin(LEntity.GetLocalCoordinates(AArgs[0].VectorValue));
    end);
  AType.AddEvent(ARegistry.Define('getOrigin', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LEntity: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LEntity := TD3Entity(ATarget);
      LThreads.ReturnVector(LEntity.GetLocalCoordinates(LEntity.GetPhysics.GetOrigin));
    end);
  AType.AddEvent(ARegistry.Define('setOrigin', 'v', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetOrigin(AArgs[0].VectorValue);
    end);
  AType.AddEvent(ARegistry.Define('setAngles', 'v', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LAngles: TIdVec3;
    begin
      LAngles := AArgs[0].VectorValue;
      TD3Entity(ATarget).SetAngles(TIdAngles.Create(LAngles.X, LAngles.Y, LAngles.Z));
    end);
  AType.AddEvent(ARegistry.Define('restorePosition', '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      RestorePosition(TD3Entity(ATarget), LGame);
    end);
end;

class procedure TD3EntityPlaceEvents.DeclareMotion(const AType: TD3TypeInfo;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('getLinearVelocity', '', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LMoving: ID3LinearVelocity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      // idPhysics_Static (and idPhysics_Base) answers vec3_origin
      if Supports(TD3Entity(ATarget).GetPhysics, ID3LinearVelocity, LMoving) then
        LThreads.ReturnVector(LMoving.GetLinearVelocity)
      else
        LThreads.ReturnVector(TIdVec3.Create(0, 0, 0));
    end);
  AType.AddEvent(ARegistry.Define('setLinearVelocity', 'v', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LMoving: ID3BodyVelocity;
    begin
      // idPhysics_Static (and idPhysics_Base) ignores the velocity
      if Supports(TD3Entity(ATarget).GetPhysics, ID3BodyVelocity, LMoving) then
        LMoving.SetBodyLinearVelocity(AArgs[0].VectorValue, 0);
    end);
  AType.AddEvent(ARegistry.Define('touches', 'E', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LOther: TD3Entity;
    begin
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      LOther := TD3Entity(ATarget).EntityFromArg(AArgs[0]);
      if not Assigned(LOther) then
        LThreads.ReturnInteger(0)
      else
        LThreads.ReturnInteger(Ord(BoundsIntersect(TD3Entity(ATarget), LOther)));
    end);
end;

class function TD3EntityPlaceEvents.BoundsIntersect(const AEntity, AOther: TD3Entity): Boolean;
var
  LMin, LMax, LOtherMin, LOtherMax: TIdVec3;
begin
  // idBounds::IntersectsBounds: touching faces count
  LMin := AEntity.GetPhysics.GetAbsBoundsMin;
  LMax := AEntity.GetPhysics.GetAbsBoundsMax;
  LOtherMin := AOther.GetPhysics.GetAbsBoundsMin;
  LOtherMax := AOther.GetPhysics.GetAbsBoundsMax;
  Result := not ((LOtherMax.X < LMin.X) or (LOtherMax.Y < LMin.Y) or (LOtherMax.Z < LMin.Z) or
    (LOtherMin.X > LMax.X) or (LOtherMin.Y > LMax.Y) or (LOtherMin.Z > LMax.Z));
end;

end.
