{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the commands of the game to the session   }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (the block of           }
{  idSessionLocal::RunGameTic that reads ret.sessionCommand).                  }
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
unit DelphiDoom.D3Host.SessionCommand;

{$I DelphiDoom.D3Host.inc}

interface

type
  /// <summary>What the session does for a command of the game</summary>
  TD3SessionAction = (saNone, saLoadMap, saStop, saDied);

  /// <summary>A <c>sessionCommand</c> of the game, read as the session of the original reads it</summary>
  TD3SessionCommand = record
    /// <summary>What to do</summary>
    Action: TD3SessionAction;
    /// <summary>The map of <c>saLoadMap</c> (<c>maps/name</c>, without extension); empty otherwise</summary>
    MapName: AnsiString;
    /// <summary>The map of <c>saLoadMap</c> comes from <c>devmap</c>: no autosave at its start</summary>
    DevMap: Boolean;
    /// <summary>
    ///   <c>map name</c> and <c>devmap name</c> load the map (the <c>devmap</c> key of the server info is not
    ///   ported), <c>died</c> unloads the map and opens the restart menu, <c>disconnect</c> stops the game. Any other
    ///   command, and a map command with no name, does nothing (<c>endOfDemo</c> is only of the demo build).
    /// </summary>
    class function Parse(const ACommand: AnsiString): TD3SessionCommand; static;
    /// <summary>True if the command is <c>disconnect</c> (the session goes back to the main menu)</summary>
    class function IsDisconnect(const ACommand: AnsiString): Boolean; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.CmdArgs;

const
  SMapFolder: AnsiString = 'maps/';
  SMapCommand = 'map';
  SDevMapCommand = 'devmap';
  SDiedCommand = 'died';
  SDisconnectCommand = 'disconnect';

class function TD3SessionCommand.Parse(const ACommand: AnsiString): TD3SessionCommand;
var
  LArgs: TIdCmdArgs;
  LVerb: string;
begin
  Result.Action := saNone;
  Result.MapName := '';
  Result.DevMap := False;
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    LVerb := string(LArgs.Argv(0));
    if SameText(LVerb, SDiedCommand) then
      Result.Action := saDied
    else if SameText(LVerb, SDisconnectCommand) then
      Result.Action := saStop
    else if (SameText(LVerb, SMapCommand) or SameText(LVerb, SDevMapCommand)) and (LArgs.Argv(1) <> '') then
    begin
      Result.Action := saLoadMap;
      Result.MapName := SMapFolder + AnsiString(ChangeFileExt(string(LArgs.Argv(1)), ''));
      Result.DevMap := SameText(LVerb, SDevMapCommand);
    end;
  finally
    LArgs.Free;
  end;
end;

class function TD3SessionCommand.IsDisconnect(const ACommand: AnsiString): Boolean;
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ACommand, False);
    Result := SameText(string(LArgs.Argv(0)), SDisconnectCommand);
  finally
    LArgs.Free;
  end;
end;

end.
