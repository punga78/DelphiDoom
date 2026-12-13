{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Generic without the            }
{  articulated figure                                                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.cpp (idAFEntity_Generic: Spawn, }
{  Event_Activate). Not ported, because they all act on the articulated        }
{  figure: idPhysics_AF (the entity keeps the static physics), the combat      }
{  model, PutToRest, nodrop, init_velocity, init_avelocity and                 }
{  keepRunningPhysics.                                                         }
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
  ///   idAFEntity_Generic: here an animated entity that shows itself when activated and does not move. The missing
  ///   articulated figure is warned at the spawn.
  /// </summary>
  TD3AFEntityGeneric = class(TD3AFEntityGibbable)
  strict private
    procedure SpawnGeneric;
  public
    /// <summary>idAFEntity_Generic::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef;

const
  SNoArticulatedFigure = 'Couldn''t load af file on entity ''%s''';
  SFigureNotPorted = 'idAFEntity_Generic ''%s'': the articulated figure physics is not ported, the entity stays still';

class procedure TD3AFEntityGeneric.SpawnClass(const AInstance: TD3Class);
begin
  TD3AFEntityGeneric(AInstance).SpawnGeneric;
end;

procedure TD3AFEntityGeneric.SpawnGeneric;
var
  LFigure: AnsiString;
begin
  if not SpawnArgs.GetString('articulatedFigure', '*unknown*', LFigure) then
    World.Error(AnsiString(Format(SNoArticulatedFigure, [string(GetName)])));
  if Assigned(Game) then
    Game.Warning(AnsiString(Format(SFigureNotPorted, [string(GetName)])));
  TakeDamage := True;
end;

class procedure TD3AFEntityGeneric.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityGeneric(ATarget).Show;
    end);
end;

end.
