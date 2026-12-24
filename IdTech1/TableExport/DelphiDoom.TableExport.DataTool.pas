{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - writes and checks the DDTABLES file       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataTool;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.DataFiles.Intf, DelphiDoom.TableExport.DataTool.Intf;

type
  /// <summary>
  ///   The tool behind the options of the engine that write and check the tables: it gets the
  ///   tables of the engine and the disk from outside, so it runs on fakes too
  /// </summary>
  TExportDataTool = class(TInterfacedObject, IExportDataTool)
  strict private
    FThings: IExportThingSource;
    FStates: IExportStateSource;
    FSounds: IExportSoundSource;
    FActions: IExportActionCheck;
    FFiles: IExportDataFiles;
    FEnums: IExportEnumNames;
    function FindUnnamedAction: Integer;
    function FindUnresolvedAction(out AResolved: string): Integer;
  public
    /// <summary>A tool of the tables of the engine</summary>
    /// <exception cref="EArgumentNilException">A parameter is nil</exception>
    constructor Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource; const AActions: IExportActionCheck; const AFiles: IExportDataFiles); overload;
    /// <summary>
    ///   A tool that writes the names of the enumerations of AEnums too, in the sections NAMES (issue #272,
    ///   slice 7: the tables that the generator of the unit of the data reads); the check does not compare them
    /// </summary>
    /// <exception cref="EArgumentNilException">A parameter is nil</exception>
    constructor Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource; const AActions: IExportActionCheck; const AFiles: IExportDataFiles;
      const AEnums: IExportEnumNames); overload;
    /// <summary>Writes the tables to the file; the answer says what was written</summary>
    function SaveTables(const AFileName: string): string;
    /// <summary>True if the tables are the ones of the file; otherwise ADifference says why</summary>
    function CheckTables(const AFileName: string; out ADifference: string): Boolean;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.DataWriter,
  DelphiDoom.TableExport.DataReader, DelphiDoom.TableExport.DataComparer;

const
  SToolSaved = '%d sprites, %d states, %d things, %d sounds, %d songs written to %s';
  SToolUnnamedActions = '; %d states have an action without a name (first: state %d)';
  SToolMissingFile = 'the file %s is not there';
  SToolInvalidFile = '%s: %s';
  SToolUnnamedAction = 'state %d has an action but the engine gives no name for it';
  SToolUnresolvedAction = 'state %d: the action %s does not give back the handler of the state (found "%s")';

{ TExportDataTool }

constructor TExportDataTool.Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
  const ASounds: IExportSoundSource; const AActions: IExportActionCheck; const AFiles: IExportDataFiles);
begin
  inherited Create;
  if not Assigned(AThings) then
    raise EArgumentNilException.Create('AThings');
  if not Assigned(AStates) then
    raise EArgumentNilException.Create('AStates');
  if not Assigned(ASounds) then
    raise EArgumentNilException.Create('ASounds');
  if not Assigned(AActions) then
    raise EArgumentNilException.Create('AActions');
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FThings := AThings;
  FStates := AStates;
  FSounds := ASounds;
  FActions := AActions;
  FFiles := AFiles;
end;

constructor TExportDataTool.Create(const AThings: IExportThingSource; const AStates: IExportStateSource;
  const ASounds: IExportSoundSource; const AActions: IExportActionCheck; const AFiles: IExportDataFiles;
  const AEnums: IExportEnumNames);
begin
  Create(AThings, AStates, ASounds, AActions, AFiles);
  if not Assigned(AEnums) then
    raise EArgumentNilException.Create('AEnums');
  FEnums := AEnums;
end;

function TExportDataTool.FindUnnamedAction: Integer;
var
  LState: TExportState;
begin
  // A handler that the registry does not know has an empty name: two different actions would look equal
  for Result := 0 to FStates.Count - 1 do
  begin
    LState := FStates.Get(Result);
    if LState.HasAction and (LState.ActionName = '') then
      Exit;
  end;
  Result := -1;
end;

function TExportDataTool.FindUnresolvedAction(out AResolved: string): Integer;
var
  LState: TExportState;
begin
  // The name of the action must find in the registry the very handler of the state
  for Result := 0 to FStates.Count - 1 do
  begin
    LState := FStates.Get(Result);
    if LState.HasAction and (LState.ActionName <> '') then
    begin
      AResolved := FActions.ResolveName(Result, LState.ActionName);
      if AResolved <> LState.ActionName then
        Exit;
    end;
  end;
  Result := -1;
end;

function TExportDataTool.SaveTables(const AFileName: string): string;
var
  LWriter: TExportDataWriter;
  LIndex: Integer;
  LCount: Integer;
  LState: TExportState;
  LFirst: Integer;
begin
  if Assigned(FEnums) then
    LWriter := TExportDataWriter.Create(FThings, FStates, FSounds, FEnums)
  else
    LWriter := TExportDataWriter.Create(FThings, FStates, FSounds);
  try
    FFiles.WriteText(AFileName, LWriter.Write);
  finally
    LWriter.Free;
  end;
  Result := Format(SToolSaved, [FStates.SpriteCount, FStates.Count, FThings.Count, FSounds.SoundCount, FSounds.MusicCount,
    AFileName]);
  LCount := 0;
  LFirst := -1;
  for LIndex := 0 to FStates.Count - 1 do
  begin
    LState := FStates.Get(LIndex);
    if LState.HasAction and (LState.ActionName = '') then
    begin
      if LFirst < 0 then
        LFirst := LIndex;
      Inc(LCount);
    end;
  end;
  if LCount > 0 then
    Result := Result + Format(SToolUnnamedActions, [LCount, LFirst]);
end;

function TExportDataTool.CheckTables(const AFileName: string; out ADifference: string): Boolean;
var
  LReader: TExportDataReader;
  LComparer: TExportDataComparer;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LSounds: IExportSoundSource;
  LUnnamed: Integer;
  LResolved: string;
begin
  ADifference := '';
  if not FFiles.Exists(AFileName) then
  begin
    ADifference := Format(SToolMissingFile, [AFileName]);
    Exit(False);
  end;
  LReader := TExportDataReader.Create;
  try
    try
      LReader.Read(FFiles.ReadText(AFileName), LThings, LStates, LSounds);
    except
      on LError: ETableExportException do
      begin
        ADifference := Format(SToolInvalidFile, [AFileName, LError.Message]);
        Exit(False);
      end;
    end;
  finally
    LReader.Free;
  end;
  LComparer := TExportDataComparer.Create;
  try
    if LComparer.FindDifference(LThings, LStates, LSounds, FThings, FStates, FSounds, ADifference) then
      Exit(False);
  finally
    LComparer.Free;
  end;
  LUnnamed := FindUnnamedAction;
  if LUnnamed >= 0 then
  begin
    ADifference := Format(SToolUnnamedAction, [LUnnamed]);
    Exit(False);
  end;
  LUnnamed := FindUnresolvedAction(LResolved);
  if LUnnamed >= 0 then
  begin
    ADifference := Format(SToolUnresolvedAction, [LUnnamed, FStates.Get(LUnnamed).ActionName, LResolved]);
    Exit(False);
  end;
  Result := True;
end;

end.
