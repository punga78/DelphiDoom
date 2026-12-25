{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_SetKeyVal                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_SetKeyVal).                                                       }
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
unit DelphiDoom.D3Game.Target.SetKeyVal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_SetKeyVal (<c>target_setkeyval</c>): <c>activate</c> writes the pairs of the <c>keyval</c> keys
  ///   (<c>key;value</c>, a separator at the start or none is skipped) into the spawn arguments of every target; a key
  ///   that starts with <c>gui_</c> (case ignored) goes to the guis of the target too. Then every target updates its
  ///   changeable spawn arguments (UpdateChangeableSpawnArgs). The states written in the guis are kept as the ones the
  ///   scripts write (the save holds them; the original saves the whole gui). No member of its own.
  /// </summary>
  TD3TargetSetKeyVal = class(TD3Target)
  strict private
    procedure EventActivate;
    procedure SetKeyValue(const AEntity: TD3Entity; const APair: AnsiString);
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef;

const
  SKeyValPrefix: AnsiString = 'keyval';
  SGuiPrefix: AnsiString = 'gui_';
  SSeparator: AnsiChar = ';';

class procedure TD3TargetSetKeyVal.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetKeyVal(ATarget).EventActivate;
    end);
end;

procedure TD3TargetSetKeyVal.SetKeyValue(const AEntity: TD3Entity; const APair: AnsiString);
var
  LSeparator: Integer;
  LKey: AnsiString;
  LValue: AnsiString;
begin
  // idStr::Find gives the index from 0: the pair counts only with a key before the separator
  LSeparator := System.AnsiStrings.AnsiPos(SSeparator, APair) - 1;
  if LSeparator <= 0 then
    Exit;
  LKey := Copy(APair, 1, LSeparator);
  LValue := Copy(APair, LSeparator + 2, MaxInt);
  AEntity.SpawnArgs.SetValue(LKey, LValue);
  if Assigned(AEntity.Guis) and Assigned(Game) and
    (System.AnsiStrings.AnsiStrLIComp(PAnsiChar(LKey), PAnsiChar(SGuiPrefix), Length(SGuiPrefix)) = 0) then
    AEntity.Guis.SetGuiParm(LKey, LValue, AEntity.SpawnArgs, Game.GetTime);
end;

procedure TD3TargetSetKeyVal.EventActivate;
var
  LTargetIndex: Integer;
  LIndex: Integer;
  LEntity: TD3Entity;
  LKeyValue: TIdKeyValue;
begin
  for LTargetIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LTargetIndex);
    if not Assigned(LEntity) then
      Continue;
    LIndex := SpawnArgs.MatchPrefix(SKeyValPrefix);
    while LIndex >= 0 do
    begin
      if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
        SetKeyValue(LEntity, LKeyValue.Value);
      LIndex := SpawnArgs.MatchPrefix(SKeyValPrefix, LIndex);
    end;
    // UpdateVisuals and Present of the original: the presenter compares the parameters at every frame
    LEntity.UpdateChangeableSpawnArgs(nil);
  end;
end;

end.
