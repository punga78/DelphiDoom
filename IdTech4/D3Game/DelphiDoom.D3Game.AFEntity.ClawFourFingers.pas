{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_ClawFourFingers                }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp                 }
{  (idAFEntity_ClawFourFingers: Spawn, Event_SetFingerAngle,                   }
{  Event_StopFingers). Save and Restore write nothing of their own: the fingers}
{  are constraints of the figure, which idAFEntity_Base saves. Not ported: the }
{  combat model of the entity (SetCombatModel), as in idAFEntity_Base.         }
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
unit DelphiDoom.D3Game.AFEntity.ClawFourFingers;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.Figures.Intf,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.AF.Constraint.Hinge, DelphiDoom.D3Game.AFEntity.Base;

type
  /// <summary>
  ///   idAFEntity_ClawFourFingers: a claw (the crane of alphalabs3) whose four fingers are the hinges <c>claw1</c> to
  ///   <c>claw4</c> of its articulated figure; the scripts close and open them with <c>setFingerAngle</c> and
  ///   <c>stopFingers</c>
  /// </summary>
  TD3AFEntityClawFourFingers = class(TD3AFEntityBase)
  strict private
    const
      FINGERS = 4;
    var
      // constraints of the figure, not owned
      FFingers: array[0..FINGERS - 1] of TD3AFConstraintHinge;
    procedure SpawnClaw;
  public
    /// <summary>idAFEntity_ClawFourFingers::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The class, its factory and its <c>EVENT</c> lines; <c>idAFEntity_Base</c> must be declared</summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AAnimation: ID3Animation; const AFigures: ID3ArticulatedFigures;
      const AGravity: ID3GravityCVar); static;
    /// <summary>idAFEntity_ClawFourFingers::Event_SetFingerAngle: the fingers turn to an angle, half a degree a step</summary>
    procedure SetFingerAngle(const AAngle: Single);
    /// <summary>idAFEntity_ClawFourFingers::Event_StopFingers: the fingers stay where they are</summary>
    procedure StopFingers;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.AF.Constraint;

const
  SClawClass = 'idAFEntity_ClawFourFingers';
  SBaseClass = 'idAFEntity_Base';
  SSetFingerAngle = 'setFingerAngle';
  SStopFingers = 'stopFingers';
  SNoFigure = 'idClaw_FourFingers ''%s'': no articulated figure';
  SNoFinger = 'idClaw_FourFingers ''%s'': can''t find claw constraint ''%s''';
  CLAW_CONSTRAINT_NAMES: array[0..3] of AnsiString = ('claw1', 'claw2', 'claw3', 'claw4');
  // degrees a step
  FINGER_SPEED: Single = 0.5;

class procedure TD3AFEntityClawFourFingers.Declare(const AClasses: TD3ClassSystem;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AAnimation: ID3Animation;
  const AFigures: ID3ArticulatedFigures; const AGravity: ID3GravityCVar);
var
  LType: TD3TypeInfo;
begin
  LType := AClasses.Declare(SClawClass, SBaseClass,
    function: TD3Class
    var
      LEntity: TD3AFEntityClawFourFingers;
    begin
      LEntity := TD3AFEntityClawFourFingers.Create(AGame, AGame, AAnimation);
      LEntity.SetFigureServices(AFigures, AGravity);
      Result := LEntity;
    end, TD3AFEntityClawFourFingers.SpawnClass);
  LType.AddEvent(ARegistry.Define(SSetFingerAngle, 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityClawFourFingers(ATarget).SetFingerAngle(AArgs[0].FloatValue);
    end);
  LType.AddEvent(ARegistry.Define(SStopFingers, ''),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityClawFourFingers(ATarget).StopFingers;
    end);
end;

class procedure TD3AFEntityClawFourFingers.SpawnClass(const AInstance: TD3Class);
begin
  TD3AFEntityClawFourFingers(AInstance).SpawnClaw;
end;

procedure TD3AFEntityClawFourFingers.SpawnClaw;
var
  LIndex: Integer;
  LConstraint: TD3AFConstraint;
begin
  // the original dereferences the missing figure
  if not LoadAF then
    World.Error(AnsiString(Format(SNoFigure, [string(GetName)])));

  AF.Physics.LockWorldConstraints(True);
  AF.Physics.SetForcePushable(True);
  SetPhysics(AF.Physics);

  TakeDamage := True;

  for LIndex := 0 to FINGERS - 1 do
  begin
    LConstraint := AF.Physics.FindConstraint(CLAW_CONSTRAINT_NAMES[LIndex]);
    if not (LConstraint is TD3AFConstraintHinge) then
      World.Error(AnsiString(Format(SNoFinger, [string(GetName), string(CLAW_CONSTRAINT_NAMES[LIndex])])));
    FFingers[LIndex] := TD3AFConstraintHinge(LConstraint);
  end;
end;

procedure TD3AFEntityClawFourFingers.SetFingerAngle(const AAngle: Single);
var
  LFinger: TD3AFConstraintHinge;
begin
  for LFinger in FFingers do
  begin
    LFinger.SetSteerAngle(AAngle);
    LFinger.SetSteerSpeed(FINGER_SPEED);
  end;
  AF.Physics.Activate;
end;

procedure TD3AFEntityClawFourFingers.StopFingers;
var
  LFinger: TD3AFConstraintHinge;
begin
  for LFinger in FFingers do
    LFinger.SetSteerAngle(LFinger.GetAngle);
end;

end.
