{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the teleport events of idPlayer           }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the EVENT line of            }
{  EV_Player_ExitTeleporter).                                                  }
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
unit DelphiDoom.D3Game.Player.TeleportEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase;

type
  /// <summary>The teleport events of <c>idPlayer</c>: <c>exitTeleporter</c></summary>
  TD3PlayerTeleportEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idPlayer</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Player;

const
  SExitTeleporter: AnsiString = 'exitTeleporter';

class procedure TD3PlayerTeleportEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SExitTeleporter, '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).ExitTeleporter;
    end);
end;

end.
