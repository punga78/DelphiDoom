{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - the factory: the composition root             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.Factory;

{$I DelphiDoom.Console.inc}

interface

uses
  DelphiDoom.Logging.Intf, DelphiDoom.Console.Types, DelphiDoom.Console.Intf,
  DelphiDoom.Console.AutoExec, DelphiDoom.Console.CommandQueue, DelphiDoom.Console.CheatTable,
  DelphiDoom.Console.CheatSequence, DelphiDoom.Console.Completer, DelphiDoom.Console.History,
  DelphiDoom.Console.InputLine, DelphiDoom.Console.StandardCommands,
  DelphiDoom.Console.VariableCommands;

type
  /// <summary>
  ///   The only place that knows the classes of the console. What gives back an object (not an
  ///   interface) is owned by the caller
  /// </summary>
  TConsoleFactory = class
  public
    /// <summary>
    /// Makes the command registry.
    /// </summary>
    class function CreateRegistry: ICommandRegistry; static;
    /// <summary>
    /// Makes the interpreter that runs lines against the registry.
    /// </summary>
    class function CreateInterpreter(const ARegistry: ICommandRegistry): IConsoleInterpreter; static;
    /// <summary>
    /// Makes the runner of script files and texts.
    /// </summary>
    class function CreateScriptRunner(const AInterpreter: IConsoleInterpreter;
      const AFileSystem: IConsoleFileSystem; const AOutput: IConsoleOutput;
      const ALog: ILog): IConsoleScriptRunner; static;
    /// <summary>
    /// Makes the commands that read and write game variables (get, set, type). The caller owns the
    /// object.
    /// </summary>
    class function CreateVariableCommands(const ARegistry: ICommandRegistry;
      const AVariables: IConsoleVariableSource; const AOutput: IConsoleOutput; const ALog: ILog;
      const ANetGame: TConsoleNetGameQuery): TConsoleVariableCommands; static;
    /// <summary>
    /// Makes the standard commands (echo, exec and the like). The caller owns the object.
    /// </summary>
    class function CreateStandardCommands(const ARegistry: ICommandRegistry;
      const AOutput: IConsoleOutput; const ARunner: IConsoleScriptRunner): TConsoleStandardCommands; static;
    /// <summary>
    /// Makes the runner of the startup scripts. The caller owns the object.
    /// </summary>
    class function CreateAutoExec(const AStartup: IConsoleStartupSource;
      const ARunner: IConsoleScriptRunner; const AOutput: IConsoleOutput;
      const AApplicationTitle: string): TConsoleAutoExec; static;
    /// <summary>The group of dir, cd, cat and the web page commands (Register adds them)</summary>
    class function CreateUtilityCommands(const ARegistry: ICommandRegistry;
      const AOutput: IConsoleOutput; const AFiles: IConsoleFileLister;
      const ABrowser: IConsoleBrowser; const AInterpreter: IConsoleInterpreter): IConsoleCommandGroup; static;
    /// <summary>The group of lumpsize, lumpnum, numlumps and savelumptodisk (Register adds them)</summary>
    class function CreateLumpCommands(const ARegistry: ICommandRegistry;
      const AOutput: IConsoleOutput; const ALumps: IConsoleLumpSource;
      const AFiles: IConsoleLumpFiles; const ALog: ILog): IConsoleCommandGroup; static;
    /// <summary>
    /// Makes the queue of commands requested by the game. The caller owns the object.
    /// </summary>
    class function CreateCommandQueue(const AInterpreter: IConsoleInterpreter): TConsoleCommandQueue; static;
    /// <summary>
    /// Makes an empty input history. The caller owns the object (or hands it to an input line,
    /// which frees it).
    /// </summary>
    class function CreateHistory: TConsoleHistory; static;
    /// <summary>
    /// Makes the completer of command and variable names. The caller owns the object (or hands it
    /// to an input line).
    /// </summary>
    class function CreateCompleter(const ARegistry: ICommandRegistry;
      const AVariables: IConsoleVariableSource): TConsoleCompleter; static;
    /// <summary>The line owns AHistory and ACompleter (the completer may be nil)</summary>
    class function CreateInputLine(const APrompt: string; const AInterpreter: IConsoleInterpreter;
      const AOutput: IConsoleOutput; AHistory: TConsoleHistory;
      ACompleter: TConsoleCompleter): TConsoleInputLine; static;
    /// <summary>
    /// Makes an empty cheat table. The caller owns the object.
    /// </summary>
    class function CreateCheatTable: TCheatTable; static;
    /// <summary>
    /// Makes a cheat sequence from its definition. The caller owns the object.
    /// </summary>
    class function CreateCheatSequence(const ASequence: AnsiString): TCheatSequence; static;
  end;

implementation

uses
  DelphiDoom.Console.CommandRegistry, DelphiDoom.Console.Interpreter,
  DelphiDoom.Console.ScriptRunner, DelphiDoom.Console.UtilityCommands,
  DelphiDoom.Console.LumpCommands;

{ TConsoleFactory }

class function TConsoleFactory.CreateRegistry: ICommandRegistry;
begin
  Result := TCommandRegistry.Create;
end;

class function TConsoleFactory.CreateInterpreter(const ARegistry: ICommandRegistry): IConsoleInterpreter;
begin
  Result := TConsoleInterpreter.Create(ARegistry);
end;

class function TConsoleFactory.CreateScriptRunner(const AInterpreter: IConsoleInterpreter;
  const AFileSystem: IConsoleFileSystem; const AOutput: IConsoleOutput;
  const ALog: ILog): IConsoleScriptRunner;
begin
  Result := TConsoleScriptRunner.Create(AInterpreter, AFileSystem, AOutput, ALog);
end;

class function TConsoleFactory.CreateVariableCommands(const ARegistry: ICommandRegistry;
  const AVariables: IConsoleVariableSource; const AOutput: IConsoleOutput; const ALog: ILog;
  const ANetGame: TConsoleNetGameQuery): TConsoleVariableCommands;
begin
  Result := TConsoleVariableCommands.Create(ARegistry, AVariables, AOutput, ALog, ANetGame);
end;

class function TConsoleFactory.CreateStandardCommands(const ARegistry: ICommandRegistry;
  const AOutput: IConsoleOutput; const ARunner: IConsoleScriptRunner): TConsoleStandardCommands;
begin
  Result := TConsoleStandardCommands.Create(ARegistry, AOutput, ARunner);
end;

class function TConsoleFactory.CreateUtilityCommands(const ARegistry: ICommandRegistry;
  const AOutput: IConsoleOutput; const AFiles: IConsoleFileLister;
  const ABrowser: IConsoleBrowser; const AInterpreter: IConsoleInterpreter): IConsoleCommandGroup;
begin
  Result := TConsoleUtilityCommands.Create(ARegistry, AOutput, AFiles, ABrowser, AInterpreter);
end;

class function TConsoleFactory.CreateLumpCommands(const ARegistry: ICommandRegistry;
  const AOutput: IConsoleOutput; const ALumps: IConsoleLumpSource;
  const AFiles: IConsoleLumpFiles; const ALog: ILog): IConsoleCommandGroup;
begin
  Result := TConsoleLumpCommands.Create(ARegistry, AOutput, ALumps, AFiles, ALog);
end;

class function TConsoleFactory.CreateAutoExec(const AStartup: IConsoleStartupSource;
  const ARunner: IConsoleScriptRunner; const AOutput: IConsoleOutput;
  const AApplicationTitle: string): TConsoleAutoExec;
begin
  Result := TConsoleAutoExec.Create(AStartup, ARunner, AOutput, AApplicationTitle);
end;

class function TConsoleFactory.CreateCommandQueue(
  const AInterpreter: IConsoleInterpreter): TConsoleCommandQueue;
begin
  Result := TConsoleCommandQueue.Create(AInterpreter);
end;

class function TConsoleFactory.CreateHistory: TConsoleHistory;
begin
  Result := TConsoleHistory.Create;
end;

class function TConsoleFactory.CreateCompleter(const ARegistry: ICommandRegistry;
  const AVariables: IConsoleVariableSource): TConsoleCompleter;
begin
  Result := TConsoleCompleter.Create(ARegistry, AVariables);
end;

class function TConsoleFactory.CreateInputLine(const APrompt: string;
  const AInterpreter: IConsoleInterpreter; const AOutput: IConsoleOutput;
  AHistory: TConsoleHistory; ACompleter: TConsoleCompleter): TConsoleInputLine;
begin
  Result := TConsoleInputLine.Create(APrompt, AInterpreter, AOutput, AHistory, ACompleter);
end;

class function TConsoleFactory.CreateCheatTable: TCheatTable;
begin
  Result := TCheatTable.Create;
end;

class function TConsoleFactory.CreateCheatSequence(const ASequence: AnsiString): TCheatSequence;
begin
  Result := TCheatSequence.Create(ASequence);
end;

end.
