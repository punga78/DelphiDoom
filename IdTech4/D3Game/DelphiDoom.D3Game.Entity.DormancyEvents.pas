{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the dormancy event of idEntity            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::Event_Set          }
{  NeverDormant). Based on the Doom 3 GPL Source Code.                         }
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
unit DelphiDoom.D3Game.Entity.DormancyEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase;

type
  /// <summary>The event of <c>idEntity</c> that sets whether it can go dormant: <c>setNeverDormant</c></summary>
  TD3EntityDormancyEvents = class sealed
  public
    /// <summary>The handler on the type <c>idEntity</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Entity;

class procedure TD3EntityDormancyEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('setNeverDormant', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Entity(ATarget).SetNeverDormant(AArgs[0].IntValue <> 0);
    end);
end;

end.
