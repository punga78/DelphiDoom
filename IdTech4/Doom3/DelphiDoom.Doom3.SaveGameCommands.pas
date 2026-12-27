{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the commands saveGame and loadGame    }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (SaveGame_f,            }
{  LoadGame_f and their registration in idSessionLocal::Init).                 }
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
unit DelphiDoom.Doom3.SaveGameCommands;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Console.CmdSystem.Intf, DelphiDoom.D3Host.Intf,
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.Doom3.SessionSaves;

type
  /// <summary>
  ///   The commands <c>saveGame</c> and <c>loadGame</c> of the session (SaveGame_f, LoadGame_f): with no argument or
  ///   <c>quick</c> the name is the quick save of the language (<c>#str_07178</c>), otherwise the first argument. A
  ///   save that was written prints <c>Saved name</c> (the quick save its bare name). The <c>console-&gt;Close()</c>
  ///   of LoadGame_f does nothing: the console is not ported.
  /// </summary>
  TD3SaveGameCommands = class
  strict private
    FGames: ID3SessionGames;
    FLanguage: TD3SaveLanguage;
    FPrinter: ID3Printer;
    function IsQuick(const AArgs: TIdCmdArgs): Boolean;
    procedure Printf(const AText: AnsiString);
  public
    const
      /// <summary>The name of the save command</summary>
      SAVE_COMMAND: AnsiString = 'saveGame';
      /// <summary>The name of the load command</summary>
      LOAD_COMMAND: AnsiString = 'loadGame';
      /// <summary>The string of the language with the name of the quick save</summary>
      QUICK_SAVE_STRING: AnsiString = '#str_07178';
    /// <summary>
    ///   Over the saves of the session and the dictionary of the language; <c>APrinter</c> may be nil.
    ///   EArgumentNilException when the others are nil
    /// </summary>
    constructor Create(const AGames: ID3SessionGames; const ALanguage: TD3SaveLanguage; const APrinter: ID3Printer);
    /// <summary>Registers both commands (CMD_FL_SYSTEM | CMD_FL_CHEAT, as the original)</summary>
    procedure Register(const ACommands: ICmdCommands);
    /// <summary>SaveGame_f</summary>
    procedure SaveGame(const AArgs: TIdCmdArgs);
    /// <summary>LoadGame_f</summary>
    procedure LoadGame(const AArgs: TIdCmdArgs);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.CmdSystem.Types;

const
  SQuick = 'quick';
  SSaved = 'Saved %s';
  SSaveDescription = 'saves a game';
  SLoadDescription = 'loads a game';

constructor TD3SaveGameCommands.Create(const AGames: ID3SessionGames; const ALanguage: TD3SaveLanguage;
  const APrinter: ID3Printer);
begin
  inherited Create;
  if not Assigned(AGames) then
    raise EArgumentNilException.Create('AGames');
  if not Assigned(ALanguage) then
    raise EArgumentNilException.Create('ALanguage');
  FGames := AGames;
  FLanguage := ALanguage;
  FPrinter := APrinter;
end;

procedure TD3SaveGameCommands.Register(const ACommands: ICmdCommands);
begin
  ACommands.AddCommand(SAVE_COMMAND, SaveGame, CMD_FL_SYSTEM or CMD_FL_CHEAT, SSaveDescription);
  ACommands.AddCommand(LOAD_COMMAND, LoadGame, CMD_FL_SYSTEM or CMD_FL_CHEAT, SLoadDescription);
end;

function TD3SaveGameCommands.IsQuick(const AArgs: TIdCmdArgs): Boolean;
begin
  Result := (AArgs.Argc < 2) or SameText(string(AArgs.Argv(1)), SQuick);
end;

procedure TD3SaveGameCommands.Printf(const AText: AnsiString);
begin
  if Assigned(FPrinter) then
    FPrinter.Printf(AText + #10);
end;

procedure TD3SaveGameCommands.SaveGame(const AArgs: TIdCmdArgs);
var
  LSaveName: AnsiString;
begin
  if IsQuick(AArgs) then
  begin
    LSaveName := FLanguage(QUICK_SAVE_STRING);
    if FGames.SaveGame(LSaveName) then
      Printf(LSaveName);
  end
  else if FGames.SaveGame(AArgs.Argv(1)) then
    Printf(AnsiString(Format(SSaved, [string(AArgs.Argv(1))])));
end;

procedure TD3SaveGameCommands.LoadGame(const AArgs: TIdCmdArgs);
begin
  // console->Close(): there is no console
  if IsQuick(AArgs) then
    FGames.LoadGame(FLanguage(QUICK_SAVE_STRING))
  else
    FGames.LoadGame(AArgs.Argv(1));
end;

end.
