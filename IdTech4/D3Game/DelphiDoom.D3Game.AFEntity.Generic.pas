{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Generic                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.cpp (idAFEntity_Generic: Spawn, }
{  Event_Activate). Not ported: keepRunningPhysics, Save and Restore, the      }
{  combat model, and the delay of init_velocityDelay and init_avelocityDelay   }
{  (the velocity is given at once, where the original posts an event); the     }
{  figure itself is the minimal one of DelphiDoom.D3Game.AF.                   }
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
unit DelphiDoom.D3Game.AFEntity.Generic;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.AFEntity.Gibbable;

type
  /// <summary>
  ///   idAFEntity_Generic: an animated entity with an articulated figure that falls, swings and comes to rest; it
  ///   shows itself when activated. Without the declarations of the figures (a world without them) it stays still.
  /// </summary>
  TD3AFEntityGeneric = class(TD3AFEntityGibbable)
  strict private
    procedure SpawnGeneric;
    procedure EventActivate;
  public
    /// <summary>idAFEntity_Generic::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Types;

const
  SNoArticulatedFigure = 'Couldn''t load af file on entity ''%s''';
  SFigureNotPorted = 'idAFEntity_Generic ''%s'': no declarations of articulated figures, the entity stays still';

class procedure TD3AFEntityGeneric.SpawnClass(const AInstance: TD3Class);
begin
  TD3AFEntityGeneric(AInstance).SpawnGeneric;
end;

procedure TD3AFEntityGeneric.SpawnGeneric;
begin
  if not HasFigureServices then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SFigureNotPorted, [string(GetName)])));
    TakeDamage := True;
    Exit;
  end;
  if not LoadAF then
    World.Error(AnsiString(Format(SNoArticulatedFigure, [string(GetName)])));

  AF.Physics.PutToRest;
  if not SpawnArgs.GetBool('nodrop', '0') then
    AF.Physics.Activate;

  TakeDamage := True;
end;

procedure TD3AFEntityGeneric.EventActivate;
var
  LVelocity: TIdVec3;
begin
  Show;
  if not Assigned(AF) then
    Exit;
  AF.Physics.EnableImpact;
  AF.Physics.Activate;
  SpawnArgs.GetVector('init_velocity', '0 0 0', LVelocity);
  AF.Physics.SetLinearVelocity(LVelocity);
  SpawnArgs.GetVector('init_avelocity', '0 0 0', LVelocity);
  AF.Physics.SetAngularVelocity(LVelocity);
end;

class procedure TD3AFEntityGeneric.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityGeneric(ATarget).EventActivate;
    end);
end;

end.
