{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_GiveEmail                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_GiveEmail).}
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
unit DelphiDoom.D3Game.Target.GiveEmail;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_GiveEmail: <c>activate</c> gives the player the email of the <c>email</c> key, or, to a player with
  ///   no PDA, a tip that says one is needed. The email is not added to the declaration of the PDA.
  /// </summary>
  TD3TargetGiveEmail = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Player;

class procedure TD3TargetGiveEmail.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetGiveEmail(ATarget).EventActivate;
    end);
end;

procedure TD3TargetGiveEmail.EventActivate;
var
  LPlayer: TD3Player;
begin
  // the original dereferences a missing player
  if not (Game.GetLocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(Game.GetLocalPlayer);
  if LPlayer.Journal.Pdas.Count > 0 then
    LPlayer.Journal.GiveEmail(SpawnArgs.GetString('email'))
  else
    LPlayer.ShowTip(SpawnArgs.GetString('text_infoTitle'), SpawnArgs.GetString('text_PDANeeded'), True);
end;

end.
