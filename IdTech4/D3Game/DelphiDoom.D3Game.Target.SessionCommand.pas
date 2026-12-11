{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_SessionCommand                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_SessionCommand).                                                  }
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
unit DelphiDoom.D3Game.Target.SessionCommand;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_SessionCommand: <c>activate</c> gives the session the command of the <c>command</c> key
  /// </summary>
  TD3TargetSessionCommand = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict;

class procedure TD3TargetSessionCommand.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSessionCommand(ATarget).EventActivate;
    end);
end;

procedure TD3TargetSessionCommand.EventActivate;
begin
  Game.SetSessionCommand(SpawnArgs.GetString('command'));
end;

end.
