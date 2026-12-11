{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_EndLevel                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_EndLevel).                                                        }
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
unit DelphiDoom.D3Game.Target.EndLevel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_EndLevel: <c>activate</c> asks the session for the map of <c>nextMap</c> (<c>devmap</c> if that key
  ///   is not zero). With <c>endOfGame</c> it allows the nightmare mode and asks to disconnect (the demo build,
  ///   which asks <c>endofDemo</c>, is not ported).
  /// </summary>
  TD3TargetEndLevel = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict;

const
  SDisconnectCommand: AnsiString = 'disconnect';
  SMapCommand: AnsiString = 'map ';
  SDevMapCommand: AnsiString = 'devmap ';
  // the text of the original names the other class
  SNoNextMap: AnsiString = 'idTarget_SessionCommand::Event_Activate: no nextMap key'#10;

class procedure TD3TargetEndLevel.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetEndLevel(ATarget).EventActivate;
    end);
end;

procedure TD3TargetEndLevel.EventActivate;
var
  LNextMap: AnsiString;
begin
  if SpawnArgs.GetBool('endOfGame') then
  begin
    Game.AllowNightmare;
    Game.SetSessionCommand(SDisconnectCommand);
    Exit;
  end;
  if not SpawnArgs.GetString('nextMap', '', LNextMap) then
  begin
    Game.Printf(SNoNextMap);
    Exit;
  end;
  if SpawnArgs.GetInt('devmap', '0') <> 0 then
    Game.SetSessionCommand(SDevMapCommand + LNextMap)
  else
    Game.SetSessionCommand(SMapCommand + LNextMap);
end;

end.
