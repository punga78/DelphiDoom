{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the traces of the scripts                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\script\Script_Thread.cpp (the trace of   }
{  idThread, Event_Trace, Event_TracePoint and Event_GetTrace*).               }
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
unit DelphiDoom.D3Game.SysTraceEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Machine, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.AFEntity.Base;

type
  /// <summary>
  ///   <c>sys.trace</c>, <c>sys.tracePoint</c> and the questions about the last one (<c>getTraceFraction</c>,
  ///   <c>getTraceEndPos</c>, <c>getTraceNormal</c>, <c>getTraceEntity</c>, <c>getTraceJoint</c>,
  ///   <c>getTraceBody</c>). The trace is one for every thread, as the static member of the original, and is not saved.
  /// </summary>
  TD3SysTraceEvents = class(TInterfacedObject)
  strict private
    FGame: TD3GameLocal;
    FTrace: TCollisionTrace;
    // the articulated figure whose body was hit, nil for anything else
    function HitFigure: TD3AFEntityBase;
  public
    /// <summary>The traces of a game (not owned)</summary>
    constructor Create(const AGame: TD3GameLocal);
    /// <summary>
    ///   Gives the handlers to the class of the threads. Call it before <c>TD3SysWorldEvents.Declare</c>, which gives
    ///   a neutral handler to what has none. The game must live as long as the scripts run.
    /// </summary>
    class procedure Declare(const AMachine: TDoomScriptMachine; const AGame: TD3GameLocal); static;
    /// <summary>idThread::Event_Trace: a point if the box is empty</summary>
    procedure Trace(const AArgs: TDoomScriptEventArgs);
    /// <summary>idThread::Event_TracePoint</summary>
    procedure TracePoint(const AArgs: TDoomScriptEventArgs);
    /// <summary>idThread::Event_GetTraceFraction</summary>
    procedure ReturnFraction;
    /// <summary>idThread::Event_GetTraceEndPos</summary>
    procedure ReturnEndPos;
    /// <summary>idThread::Event_GetTraceNormal: null if nothing was hit</summary>
    procedure ReturnNormal;
    /// <summary>idThread::Event_GetTraceEntity: none if nothing was hit</summary>
    procedure ReturnHitEntity;
    /// <summary>idThread::Event_GetTraceJoint: the joint of an active articulated figure, or empty</summary>
    procedure ReturnJoint;
    /// <summary>idThread::Event_GetTraceBody: the body of an active articulated figure, or empty</summary>
    procedure ReturnBody;
  end;

implementation

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.ClassInfo, DelphiDoom.Geometry.Bounds,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.JointClipIds, DelphiDoom.D3Game.AF.Body;

constructor TD3SysTraceEvents.Create(const AGame: TD3GameLocal);
begin
  inherited Create;
  FGame := AGame;
end;

class procedure TD3SysTraceEvents.Declare(const AMachine: TDoomScriptMachine; const AGame: TD3GameLocal);
var
  LTraces: TD3SysTraceEvents;
  // what the handlers capture: the traces live as long as the last of them
  LKeep: IInterface;
  LThreads: TDoomScriptClassInfo;
begin
  LTraces := TD3SysTraceEvents.Create(AGame);
  LKeep := LTraces;
  LThreads := AMachine.Context.ThreadClass;
  LThreads.AddEvent(AMachine.SysEvents.Trace,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).Trace(AArgs);
    end);
  LThreads.AddEvent(AMachine.SysEvents.TracePoint,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).TracePoint(AArgs);
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceFraction,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnFraction;
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceEndPos,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnEndPos;
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceNormal,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnNormal;
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceEntity,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnHitEntity;
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceJoint,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnJoint;
    end);
  LThreads.AddEvent(AMachine.SysEvents.GetTraceBody,
    procedure(const ATarget: TObject; const ADefinition: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      (LKeep as TD3SysTraceEvents).ReturnBody;
    end);
end;

procedure TD3SysTraceEvents.Trace(const AArgs: TDoomScriptEventArgs);
var
  LZero: TIdVec3;
  LPass: TD3Entity;
begin
  LZero := TIdVec3.Create(0, 0, 0);
  LPass := FGame.GetEntityByNumber(AArgs[5].IntValue);
  if (AArgs[2].VectorValue = LZero) and (AArgs[3].VectorValue = LZero) then
    FGame.GetClip.TracePoint(FTrace, AArgs[0].VectorValue, AArgs[1].VectorValue, AArgs[4].IntValue, LPass)
  else
    FGame.GetClip.TraceBounds(FTrace, AArgs[0].VectorValue, AArgs[1].VectorValue,
      TGeoBounds.Make(AArgs[2].VectorValue, AArgs[3].VectorValue), AArgs[4].IntValue, LPass);
  ReturnFraction;
end;

procedure TD3SysTraceEvents.TracePoint(const AArgs: TDoomScriptEventArgs);
begin
  FGame.GetClip.TracePoint(FTrace, AArgs[0].VectorValue, AArgs[1].VectorValue, AArgs[2].IntValue,
    FGame.GetEntityByNumber(AArgs[3].IntValue));
  ReturnFraction;
end;

procedure TD3SysTraceEvents.ReturnFraction;
begin
  FGame.GetScriptThreads.ReturnFloat(FTrace.Fraction);
end;

procedure TD3SysTraceEvents.ReturnEndPos;
begin
  FGame.GetScriptThreads.ReturnVector(FTrace.EndPos);
end;

procedure TD3SysTraceEvents.ReturnNormal;
begin
  if FTrace.Fraction < 1 then
    FGame.GetScriptThreads.ReturnVector(FTrace.C.Normal)
  else
    FGame.GetScriptThreads.ReturnVector(TIdVec3.Create(0, 0, 0));
end;

procedure TD3SysTraceEvents.ReturnHitEntity;
var
  LEntity: TD3Entity;
begin
  LEntity := nil;
  if FTrace.Fraction < 1 then
    LEntity := FGame.GetEntityByNumber(FTrace.C.EntityNum);
  FGame.GetScriptThreads.ReturnEntity(TD3Entity.EntityArg(LEntity).IntValue);
end;

function TD3SysTraceEvents.HitFigure: TD3AFEntityBase;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if (FTrace.Fraction >= 1) or (FTrace.C.Id >= 0) then
    Exit;
  LEntity := FGame.GetEntityByNumber(FTrace.C.EntityNum);
  if (LEntity is TD3AFEntityBase) and TD3AFEntityBase(LEntity).IsActiveAF then
    Result := TD3AFEntityBase(LEntity);
end;

procedure TD3SysTraceEvents.ReturnJoint;
var
  LFigure: TD3AFEntityBase;
  LName: AnsiString;
begin
  LName := '';
  LFigure := HitFigure;
  if Assigned(LFigure) then
    LName := LFigure.Animator.GetJointName(TD3JointClipIds.ToJoint(FTrace.C.Id));
  FGame.GetScriptThreads.ReturnString(LName);
end;

procedure TD3SysTraceEvents.ReturnBody;
var
  LFigure: TD3AFEntityBase;
  LBody: TD3AFBody;
  LName: AnsiString;
begin
  LName := '';
  LFigure := HitFigure;
  if Assigned(LFigure) then
  begin
    LBody := LFigure.GetAFPhysics.GetBody(LFigure.BodyForClipModelId(FTrace.C.Id));
    if Assigned(LBody) then
      LName := LBody.Name;
  end;
  FGame.GetScriptThreads.ReturnString(LName);
end;

end.
