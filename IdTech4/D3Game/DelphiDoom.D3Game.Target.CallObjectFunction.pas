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
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.ObjectFunctions.Intf, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_CallObjectFunction: <c>activate</c> calls the function of the <c>call</c> key on the script object of
  ///   every target, each on a new thread that starts at once; the targets without a script object are skipped. A
  ///   function the object has not, or with other parameters than self, is an error of the game, as in the
  ///   original. A game with no script machine has no script objects: nothing runs.
  /// </summary>
  TD3TargetCallObjectFunction = class(TD3Target)
  strict private
    procedure EventActivate;
    procedure CallOn(const AFunctions: ID3ObjectFunctions; const AEntity: TD3Entity; const AFunctionName: AnsiString);
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SFunctionNotFound = 'Function ''%s'' not found on entity ''%s'' for function call from ''%s''';
  SWrongParameters = 'Function ''%s'' on entity ''%s'' has the wrong number of parameters for function call ' +
    'from ''%s''';
  SWrongType = 'Function ''%s'' on entity ''%s'' is the wrong type for function call from ''%s''';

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
  LFunctions: ID3ObjectFunctions;
  LFunctionName: AnsiString;
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  if not Assigned(Game) or not Supports(Game.GetActorScripts, ID3ObjectFunctions, LFunctions) then
    Exit;
  LFunctionName := SpawnArgs.GetString('call');
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
      CallOn(LFunctions, LEntity, LFunctionName);
  end;
end;

procedure TD3TargetCallObjectFunction.CallOn(const AFunctions: ID3ObjectFunctions; const AEntity: TD3Entity;
  const AFunctionName: AnsiString);
var
  LMessage: string;
begin
  case AFunctions.StartObjectFunction(AEntity.EntityNumber, AFunctionName) of
    ocrNoFunction:
      LMessage := SFunctionNotFound;
    ocrWrongParameters:
      LMessage := SWrongParameters;
    ocrWrongType:
      LMessage := SWrongType;
  else
    Exit;
  end;
  raise ED3GameException.CreateFmt(LMessage, [string(AFunctionName), string(AEntity.GetName), string(GetName)]);
end;

end.
