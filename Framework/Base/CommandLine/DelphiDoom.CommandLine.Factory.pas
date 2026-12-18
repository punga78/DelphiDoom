{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - the factory: the composition root        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.Factory;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Intf, DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.QueriedCommandLine.Intf, DelphiDoom.CommandLine.ResponseFileExpander.Intf, DelphiDoom.CommandLine.CommandLineStartup.Intf, DelphiDoom.CommandLine.ProgramEnvironment.Intf, DelphiDoom.CommandLine.ResponseFileSource.Intf, DelphiDoom.CommandLine.SaveFileNames.Intf, DelphiDoom.CommandLine.CommandLineBuilder.Intf;

type
  /// <summary>The only place that knows the classes behind the interfaces of the library</summary>
  TCommandLineFactory = class
  public
    /// <summary>
    /// Creates an empty builder of command lines.
    /// </summary>
    class function CreateBuilder: ICommandLineBuilder; static;
    /// <summary>The command line of the start: the process, the default file of the program</summary>
    class function CreateStartup(const ABuilder: ICommandLineBuilder; const ASaveFileNames: ISaveFileNames;
      const AEnvironment: IProgramEnvironment;
      const AApplicationName, ADefaultFileName: string): ICommandLineStartup; static;
    /// <summary>The expander of the response files (@name); the messages go to ALog</summary>
    class function CreateResponseFileExpander(const ASource: IResponseFileSource;
      const ALog: ILog): IResponseFileExpander; static;
    /// <summary>A command line made of the given arguments, the program name first</summary>
    class function CreateCommandLine(const AArguments: TArray<string>): ICommandLine; static;
    /// <summary>The command line that the classes receive before the arguments are read; see Attach</summary>
    class function CreateQueriedCommandLine: IQueriedCommandLine; static;
    /// <summary>The names of the files of the engine; AWorkingFolder is the one of the CD-ROM mode</summary>
    class function CreateSaveFileNames(const ACommandLine: ICommandLine;
      const AIsProgramOnCdRom: TFunc<Boolean>; const AEnsureDirectory: TProc<string>;
      const AWorkingFolder: string): ISaveFileNames; static;
  end;

implementation

uses
  DelphiDoom.CommandLine.Builder, DelphiDoom.CommandLine.Arguments,
  DelphiDoom.CommandLine.Queried, DelphiDoom.CommandLine.SaveFileNames,
  DelphiDoom.CommandLine.ResponseFile, DelphiDoom.CommandLine.Startup;

{ TCommandLineFactory }

class function TCommandLineFactory.CreateResponseFileExpander(const ASource: IResponseFileSource;
  const ALog: ILog): IResponseFileExpander;
begin
  Result := TResponseFileExpander.Create(ASource, ALog);
end;

class function TCommandLineFactory.CreateStartup(const ABuilder: ICommandLineBuilder;
  const ASaveFileNames: ISaveFileNames; const AEnvironment: IProgramEnvironment;
  const AApplicationName, ADefaultFileName: string): ICommandLineStartup;
begin
  Result := TCommandLineStartup.Create(ABuilder, ASaveFileNames, AEnvironment, AApplicationName,
    ADefaultFileName);
end;

class function TCommandLineFactory.CreateBuilder: ICommandLineBuilder;
begin
  Result := TCommandLineBuilder.Create;
end;

class function TCommandLineFactory.CreateCommandLine(const AArguments: TArray<string>): ICommandLine;
begin
  Result := TCommandLine.Create(AArguments);
end;

class function TCommandLineFactory.CreateQueriedCommandLine: IQueriedCommandLine;
begin
  Result := TQueriedCommandLine.Create;
end;

class function TCommandLineFactory.CreateSaveFileNames(const ACommandLine: ICommandLine;
  const AIsProgramOnCdRom: TFunc<Boolean>; const AEnsureDirectory: TProc<string>;
  const AWorkingFolder: string): ISaveFileNames;
begin
  Result := TSaveFileNames.Create(ACommandLine, AIsProgramOnCdRom, AEnsureDirectory, AWorkingFolder);
end;

end.
