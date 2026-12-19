{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_Damage                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_Damage).  }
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
unit DelphiDoom.D3Game.Target.Damage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_Damage: <c>activate</c> hurts the targets with the damage def of the <c>def_damage</c> key
  ///   (<c>damage_generic</c>)
  /// </summary>
  TD3TargetDamage = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity;

class procedure TD3TargetDamage.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetDamage(ATarget).EventActivate;
    end);
end;

procedure TD3TargetDamage.EventActivate;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LDamage: AnsiString;
begin
  LDamage := SpawnArgs.GetString('def_damage', 'damage_generic');
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
      LEntity.Damage(Self, Self, TIdVec3.Create(0, 0, 0), LDamage, 1.0, D3_INVALID_JOINT);
  end;
end;

end.
