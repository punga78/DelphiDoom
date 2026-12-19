{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command script               }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Script_f).      }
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
unit DelphiDoom.D3Game.SysCmds.Script;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.DoomScript.Machine, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Script_f: <c>script &lt;text&gt;</c> compiles the text as the body of a new function
  ///   <c>ConsoleFunction_&lt;n&gt;</c> (the counter of the original is the field of this object), gives the scripts
  ///   the names of all the spawned entities and runs the function on a new thread now
  /// </summary>
  TD3ScriptCommand = class
  strict private
    FCount: Integer;
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'script';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'executes a line of script';
    /// <summary>
    ///   Runs the command on that game and machine; nothing before the local player is spawned (CheatsOk) or in
    ///   multiplayer
    /// </summary>
    procedure Execute(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld; const AMachine: TDoomScriptMachine;
      const AArgs: TIdCmdArgs);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.Thread;

const
  SFunctionName = 'ConsoleFunction_%d';
  SFunctionText = 'void %s() {%s;}' + #10;
  SConsoleSource = 'console';
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;

procedure TD3ScriptCommand.Execute(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld;
  const AMachine: TDoomScriptMachine; const AArgs: TIdCmdArgs);
var
  LName, LText: AnsiString;
  LFunction: TDoomScriptFunction;
  LEntity: TD3Entity;
begin
  if not (Assigned(AGame) and Assigned(AWorld) and Assigned(AMachine)) or not Assigned(AGame.GetLocalPlayer) then
    Exit;
  // CheatsOk: net_allowCheats is not ported
  if AGame.IsMultiplayer then
  begin
    AGame.Printf(SNotInMultiplayer);
    Exit;
  end;

  LName := AnsiString(Format(SFunctionName, [FCount]));
  Inc(FCount);

  LText := AnsiString(Format(SFunctionText, [string(LName), string(AArgs.Args)]));
  if not AMachine.ScriptProgram.CompileText(SConsoleSource, LText, True) then
    Exit;
  LFunction := AMachine.ScriptProgram.FindFunction(LName);
  if not Assigned(LFunction) then
    Exit;
  // set all the entity names in case the user named one in the script that wasn't referenced in the default script
  LEntity := AGame.GetSpawnedEntities.Next;
  while Assigned(LEntity) do
  begin
    AWorld.SetScriptEntity(LEntity.GetName, LEntity.EntityNumber);
    LEntity := LEntity.SpawnNode.Next;
  end;
  AMachine.CreateThread(LFunction).Start;
end;

end.
