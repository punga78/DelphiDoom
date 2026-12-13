{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_SetPrimaryObjective              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_SetPrimaryObjective).}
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
unit DelphiDoom.D3Game.Target.SetPrimaryObjective;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_SetPrimaryObjective: <c>activate</c> writes the <c>text</c> key as the mission objective of the
  ///   player. With no language dictionary the default is the key of the string.
  /// </summary>
  TD3TargetSetPrimaryObjective = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Player;

const
  SDefaultObjective = '#str_04253';

class procedure TD3TargetSetPrimaryObjective.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetPrimaryObjective(ATarget).EventActivate;
    end);
end;

procedure TD3TargetSetPrimaryObjective.EventActivate;
begin
  if Game.GetLocalPlayer is TD3Player then
    TD3Player(Game.GetLocalPlayer).Journal.PrimaryObjective := SpawnArgs.GetString('text', SDefaultObjective);
end;

end.
