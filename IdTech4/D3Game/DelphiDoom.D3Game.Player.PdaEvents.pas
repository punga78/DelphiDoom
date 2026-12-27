{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the PDA events of idPlayer                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (Event_OpenPDA,              }
{  Event_InPDA).                                                               }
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
unit DelphiDoom.D3Game.Player.PdaEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   The PDA events of <c>idPlayer</c>: <c>openPDA</c> (TogglePDA, in single player) and <c>inPDA</c> (the
  ///   objective system is open)
  /// </summary>
  TD3PlayerPdaEvents = class sealed
  public
    /// <summary>The handlers on the type <c>idPlayer</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: ID3EntityGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Player;

const
  SOpenPda: AnsiString = 'openPDA';
  SInPda: AnsiString = 'inPDA';

class procedure TD3PlayerPdaEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: ID3EntityGame);
var
  LGame: ID3EntityGame;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define(SOpenPda, '', #0),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // a game of one player: never the multiplayer
      TD3Player(ATarget).Pda.Toggle;
    end);
  AType.AddEvent(ARegistry.Define(SInPda, '', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := LGame.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnInteger(Ord(TD3Player(ATarget).Pda.IsOpen));
    end);
end;

end.
