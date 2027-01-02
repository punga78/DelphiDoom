{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idActivator                               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idActivator).          }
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
unit DelphiDoom.D3Game.Activator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idActivator (<c>func_activator</c>): an entity that is not displayed and touches the triggers it crosses; bound
  ///   to a mover, the mover fires them on its way (the triggers that only the player fires ignore it). It thinks
  ///   unless <c>start_off</c>, every <c>activate</c> switches it, and without <c>stay_on</c> it stops at the first
  ///   trigger.
  /// </summary>
  TD3Activator = class(TD3Entity)
  strict private
    FStayOn: Boolean;
    procedure SpawnActivator;
    procedure EventActivate;
  public
    /// <summary>idActivator::Spawn: a box of side 8 with no contents</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idActivator::Think: touches the triggers while it is on</summary>
    procedure Think; override;
    /// <summary>idActivator::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idActivator::Restore: one with <c>stay_on</c> thinks again, also if it had been switched off (as in the
    ///   original)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idActivator</c> (superclass <c>idEntity</c>) with <c>activate</c>; call it before
    ///   <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>True for one that goes on after the first trigger</summary>
    property StayOn: Boolean read FStayOn;
  end;

implementation

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Types;

const
  SActivatorClass = 'idActivator';
  // half the side of the box: idBounds( vec3_origin ).Expand( 4 )
  ACTIVATOR_HALF_SIDE = 4.0;

class procedure TD3Activator.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AClasses.Declare(SActivatorClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Activator.Create(LGame, LGame);
    end, TD3Activator.SpawnClass).AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Activator(ATarget).EventActivate;
    end);
end;

class procedure TD3Activator.SpawnClass(const AInstance: TD3Class);
begin
  TD3Activator(AInstance).SpawnActivator;
end;

procedure TD3Activator.SpawnActivator;
var
  LBounds: TGeoBounds;
  LClip: TD3Clip;
  LTraceModel: TTraceModel;
  LModel: TD3ClipModel;
begin
  FStayOn := SpawnArgs.GetBool('stay_on');
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  // a game without a clip has no triggers to touch
  if Assigned(LClip) then
  begin
    LBounds.Zero;
    LBounds := LBounds.Expand(ACTIVATOR_HALF_SIDE);
    LTraceModel := TTraceModel.CreateBox(LBounds);
    try
      LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
    finally
      LTraceModel.Free;
    end;
    GetPhysics.SetClipModel(LModel);
  end;
  GetPhysics.SetContents(0);
  if not SpawnArgs.GetBool('start_off') then
    BecomeActive(D3_TH_THINK);
end;

procedure TD3Activator.Think;
begin
  RunPhysics;
  // Present has nothing to present in the port
  if ((ThinkFlags and D3_TH_THINK) <> 0) and TouchTriggers and not FStayOn then
    BecomeInactive(D3_TH_THINK);
end;

procedure TD3Activator.EventActivate;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    BecomeInactive(D3_TH_THINK)
  else
    BecomeActive(D3_TH_THINK);
end;

class procedure TD3Activator.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteBool(TD3Activator(AInstance).FStayOn);
end;

class procedure TD3Activator.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LActivator: TD3Activator;
begin
  LActivator := TD3Activator(AInstance);
  LActivator.FStayOn := ARestore.ReadBool;
  if LActivator.FStayOn then
    LActivator.BecomeActive(D3_TH_THINK);
end;

end.
