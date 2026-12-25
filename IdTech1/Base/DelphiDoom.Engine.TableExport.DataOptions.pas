{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the options that write and check the tables            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.DataOptions;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.Engine.TableExport.DataOptions.Intf,
  DelphiDoom.TableExport.DataTool.Intf,
  DelphiDoom.TableExport.Saver.Intf;

type
  /// <summary>
  ///   -exporttables file writes the tables of the game as a DDTABLES file, -checktables file
  ///   compares them with one (issue #272). Inert if neither is on the command line; with one of
  ///   them the program ends after the work: a difference is a fatal error. The options run right
  ///   after DEH_Init (the actions are registered) and before GAMEDEF and any patch, so the tables are the
  ///   built in ones: run without -deh or -file with patches (-nothinkers removes the actions only
  ///   later, after the patches).
  ///   -exportbuiltin file and -exportgenerated file (issue #272, slice 4) write as DDTABLES the tables
  ///   compiled in the program (the tables that Info_Init copies, S_sfx and S_music) and the constants of
  ///   the generated unit (DG_states, DG_mobjinfo, ...): the two files must be equal byte for byte
  /// </summary>
  TEngineTableDataOptions = class(TInterfacedObject, IEngineTableDataOptions)
  strict private
    FCommandLine: ICommandLine;
    FTool: IExportDataTool;
    FOutput: ITableExportOutput;
    FShutdown: IEngineShutdown;
    FExit: TProc<Integer>;
    FBuiltInTool: TFunc<IExportDataTool>;
    FGeneratedTool: TFunc<IExportDataTool>;
    function FileOf(const AOption: string): string;
  public
    /// <summary>The options of a command line, with the tool that works on the tables</summary>
    /// <param name="AExit">Ends the program with the exit code (I_Destroy)</param>
    /// <param name="ABuiltInTool">Makes the tool of the tables compiled in the program; called only for -exportbuiltin</param>
    /// <param name="AGeneratedTool">Makes the tool of the generated constants; called only for -exportgenerated</param>
    /// <exception cref="EArgumentNilException">A parameter is nil</exception>
    constructor Create(const ACommandLine: ICommandLine; const ATool: IExportDataTool;
      const AOutput: ITableExportOutput; const AShutdown: IEngineShutdown; const AExit: TProc<Integer>;
      const ABuiltInTool, AGeneratedTool: TFunc<IExportDataTool>);
    /// <summary>Does what the command line asks (nothing without the options)</summary>
    procedure Run;
  end;

implementation

const
  SOptionExport = '-exporttables';
  SOptionCheck = '-checktables';
  SOptionExportBuiltIn = '-exportbuiltin';
  SOptionExportGenerated = '-exportgenerated';
  SMissingFile = 'The option %s needs a file name after it';
  SCheckFailed = 'The tables are not the ones of %s'#13#10'%s';
  SCheckPassed = 'The tables are the ones of %s';

{ TEngineTableDataOptions }

constructor TEngineTableDataOptions.Create(const ACommandLine: ICommandLine; const ATool: IExportDataTool;
  const AOutput: ITableExportOutput; const AShutdown: IEngineShutdown; const AExit: TProc<Integer>;
  const ABuiltInTool, AGeneratedTool: TFunc<IExportDataTool>);
begin
  inherited Create;
  if not Assigned(ACommandLine) then
    raise EArgumentNilException.Create('ACommandLine');
  if not Assigned(ATool) then
    raise EArgumentNilException.Create('ATool');
  if not Assigned(AOutput) then
    raise EArgumentNilException.Create('AOutput');
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  if not Assigned(AExit) then
    raise EArgumentNilException.Create('AExit');
  if not Assigned(ABuiltInTool) then
    raise EArgumentNilException.Create('ABuiltInTool');
  if not Assigned(AGeneratedTool) then
    raise EArgumentNilException.Create('AGeneratedTool');
  FBuiltInTool := ABuiltInTool;
  FGeneratedTool := AGeneratedTool;
  FCommandLine := ACommandLine;
  FTool := ATool;
  FOutput := AOutput;
  FShutdown := AShutdown;
  FExit := AExit;
end;

function TEngineTableDataOptions.FileOf(const AOption: string): string;
var
  LValues: TArray<string>;
begin
  Result := '';
  if not FCommandLine.Has(AOption) then
    Exit;
  LValues := FCommandLine.ValuesAfter(AOption);
  if Length(LValues) = 0 then
    FShutdown.Fail(Format(SMissingFile, [AOption]))
  else
    Result := LValues[0];
end;

procedure TEngineTableDataOptions.Run;
var
  LExportFile: string;
  LCheckFile: string;
  LDifference: string;
  LBuiltInFile: string;
  LGeneratedFile: string;
begin
  LExportFile := FileOf(SOptionExport);
  LCheckFile := FileOf(SOptionCheck);
  LBuiltInFile := FileOf(SOptionExportBuiltIn);
  LGeneratedFile := FileOf(SOptionExportGenerated);
  if (LExportFile = '') and (LCheckFile = '') and (LBuiltInFile = '') and (LGeneratedFile = '') then
    Exit;
  if LBuiltInFile <> '' then
    FOutput.Print(FBuiltInTool().SaveTables(LBuiltInFile) + #13#10);
  if LGeneratedFile <> '' then
    FOutput.Print(FGeneratedTool().SaveTables(LGeneratedFile) + #13#10);
  if LExportFile <> '' then
    FOutput.Print(FTool.SaveTables(LExportFile) + #13#10);
  if LCheckFile <> '' then
  begin
    if not FTool.CheckTables(LCheckFile, LDifference) then
      FShutdown.Fail(Format(SCheckFailed, [LCheckFile, LDifference]));
    FOutput.Print(Format(SCheckPassed, [LCheckFile]) + #13#10);
  end;
  FExit(0);
end;

end.
