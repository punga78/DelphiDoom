{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_CallObjectFunction               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_CallObjectFunction).}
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
unit DelphiDoom.D3Game.Target.CallObjectFunction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_CallObjectFunction: <c>activate</c> calls the function of the <c>call</c> key on the script object of
  ///   every target. No entity has a script object here (not ported), so a target that asks for one
  ///   (<c>scriptobject</c>) is warned about and the others are skipped, as the original does.
  /// </summary>
  TD3TargetCallObjectFunction = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Entity;

const
  SNoScriptObject = 'Script objects are not ported: ''%s'' cannot be called on ''%s''';

class procedure TD3TargetCallObjectFunction.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetCallObjectFunction(ATarget).EventActivate;
    end);
end;

procedure TD3TargetCallObjectFunction.EventActivate;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) and (Length(LEntity.SpawnArgs.GetString('scriptobject')) > 0) then
      Game.Warning(AnsiString(Format(SNoScriptObject, [string(SpawnArgs.GetString('call')), string(LEntity.GetName)])));
  end;
end;

end.
