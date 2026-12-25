{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_LockDoor                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_LockDoor).                                                        }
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
unit DelphiDoom.D3Game.Target.LockDoor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_LockDoor (<c>target_lock</c>): <c>activate</c> unlocks each target door that is locked and locks the
  ///   others with the value of <c>locked</c> (1 if missing). Targets that are not doors are skipped. No member of its
  ///   own: the locks are saved by the doors.
  /// </summary>
  TD3TargetLockDoor = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door;

class procedure TD3TargetLockDoor.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetLockDoor(ATarget).EventActivate;
    end);
end;

procedure TD3TargetLockDoor.EventActivate;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LLock: Integer;
begin
  LLock := SpawnArgs.GetInt('locked', '1');
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if not (LEntity is TD3Door) then
      Continue;
    if TD3Door(LEntity).IsLocked <> 0 then
      TD3Door(LEntity).Lock(0)
    else
      TD3Door(LEntity).Lock(LLock);
  end;
end;

end.
