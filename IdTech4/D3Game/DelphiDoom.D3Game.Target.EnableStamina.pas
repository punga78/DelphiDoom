{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_EnableStamina                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_EnableStamina).                                                   }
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
unit DelphiDoom.D3Game.Target.EnableStamina;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_EnableStamina: <c>activate</c> writes <c>pm_stamina</c>, 0 (the player never tires) or, with
  ///   <c>enable</c>, the value of the key <c>pm_stamina</c> of the local player; nothing without a player. No member
  ///   of its own (the cvar is not in the save, as in the original).
  /// </summary>
  TD3TargetEnableStamina = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity;

class procedure TD3TargetEnableStamina.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetEnableStamina(ATarget).EventActivate;
    end);
end;

procedure TD3TargetEnableStamina.EventActivate;
var
  LPlayer: TD3Entity;
  LCVars: ID3WorldCVars;
begin
  LPlayer := Game.GetLocalPlayer;
  LCVars := Game.GetWorldCVars;
  if not Assigned(LPlayer) or not Assigned(LCVars) then
    Exit;
  if SpawnArgs.GetBool('enable') then
    LCVars.SetStamina(LPlayer.SpawnArgs.GetFloat('pm_stamina'))
  else
    LCVars.SetStamina(0);
end;

end.
