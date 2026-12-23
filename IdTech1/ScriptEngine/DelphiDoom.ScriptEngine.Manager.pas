{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the scripts of the game: sources, compiled code   }
{  and interpreters                                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  It is TPSExecManager of ps_main.pas, with its services given by the         }
{  constructor.                                                                }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.ScriptEngine.Manager;

interface

uses
  System.SysUtils,
  d_delphi,
  p_mobj_h,
  ps_compiler,
  ps_import,
  DelphiDoom.ScriptHost.ClassImporter,
  DelphiDoom.ScriptHost.Compiler,
  DelphiDoom.ScriptHost.Exec,
  DelphiDoom.Engine.Script.ActorContext.Intf,
  DelphiDoom.Logging.Intf,
  DelphiDoom.ScriptHost.Events.Intf,
  DelphiDoom.ScriptHost.Services.Intf,
  ps_defs;

type
  /// <summary>The kind of a script that is added: a normal one, the global one (its parts are merged) or none</summary>
  TScriptKind = (skNormal, skGlobal, skNone);

  /// <summary>
  ///   The scripts of the game: the sources, the compiled code, one interpreter for each, and the
  ///   interpreter that the events of the map run in. It was TPSExecManager of ps_main.pas
  /// </summary>
  TScriptManager = class
  strict private
    class function PS_BytesToStr(const ABytes: TbtString): string; static;
    class function PS_StrToBytes(const AText: string): TbtString; static;
  private
    type
      TScriptItem = record
        exec: TDoomExec;
        id: TString;
        source: TString;
        data: TString;
        kind: TScriptKind;
        valid: Boolean;
      end;
      PScriptItem = ^TScriptItem;
      TScriptItemArray = array[0..$FFF] of TScriptItem;
      PScriptItemArray = ^TScriptItemArray;
  private
    FList: PScriptItemArray;
    FNumItems: integer;
    FCompiler: TDoomCompiler;
    FImporter: TPSDoomRuntimeClassImporter;
    FGlobalExec: TDoomExec;
    FEventsExec: TDoomExec;
    FEvents: IScriptEvents;
    FGlobalIndex: integer;
    FGlobalInterface: string;
    FGlobalImplementation: string;
    FGlobalInitialization: string;
    FServices: IScriptHostServices;
    FActorContext: IEngineScriptActorContext;
    FLog: ILog;
    FVerbose: TFunc<Boolean>;
  public
    /// <summary>AVerbose says if the sources are printed after they compile (-devparm); it may be nil</summary>
    /// <exception cref="EArgumentNilException">If a service is nil</exception>
    constructor Create(const AServices: IScriptHostServices; const AActorContext: IEngineScriptActorContext;
      const ALog: ILog; const AOnExportCheck: TPSOnExportCheck; const AVerbose: TFunc<Boolean>);
    destructor Destroy; override;
    /// <summary>Index of the script with that id (case insensitive); -1 when there is none</summary>
    function IndexOf(const AId: string): integer;
    /// <summary>
    /// Adds a source script under the upper cased id and returns its index; warns and returns the existing index when the id is already there
    /// </summary>
    function AddNormalSourceFile(const AId: string; const AValue: string): integer;
    /// <summary>
    /// Splits the source into interface, implementation and initialization sections that are appended to the merged GLOBAL script; returns the index of GLOBAL
    /// </summary>
    function AddGlobalSourceFile(const AId: string; const AValue: string): integer;
    /// <summary>Adds a source script of the given kind (global or normal); warns and returns -1 for skNone</summary>
    function AddSourceFile(const AId: string; const AValue: string; const ATyp: TScriptKind): integer;
    /// <summary>
    /// Adds a script that is already compiled (its bytecode is loaded when it is compiled); warns and returns the existing index when the id is there
    /// </summary>
    function AddCompiledFile(const AId: string; const AValue: string): integer;
    /// <summary>
    /// Compiles the script at that index, or loads its bytecode; does nothing when it is already valid. Failures are logged as warnings and leave it invalid
    /// </summary>
    procedure CompileScript(const AId: Integer);
    /// <summary>
    /// Builds the GLOBAL source from the merged sections, then compiles every script and prints success or failure for each
    /// </summary>
    procedure CompileAllScripts;
    /// <summary>
    /// Runs a valid script with the actor as context; returns False for an invalid script or id, and logs runtime errors as warnings
    /// </summary>
    function RunScript(AActor: Pmobj_t; const AScid: integer): boolean;
    /// <summary>
    /// Loads the script of the map (.ddout, else .ddscript, compiled on the spot) into the events interpreter and links its events; clears the events when there is no script or a global variable has an unsupported type
    /// </summary>
    procedure LinkScriptEvents(const AMapname: string);
    /// <summary>Number of scripts held</summary>
    property Count: integer read FNumItems;
    /// <summary>The events of the map script, linked by LinkScriptEvents</summary>
    property Events: IScriptEvents read FEvents;
    /// <summary>The interpreter that the events of the map run in</summary>
    property EventsExec: TDoomExec read FEventsExec;
    /// <summary>The compiler of the scripts</summary>
    property DoomCompiler: TDoomCompiler read FCompiler;
    /// <summary>The importer that registers the runtime classes</summary>
    property DoomImporter: TPSDoomRuntimeClassImporter read FImporter;
  end;

implementation

uses
  ps_runtime,
  ps_utils,
  i_system,
  DelphiDoom.ScriptHost.Factory,
  DelphiDoom.ScriptHost.Serializer.Intf,
  DelphiDoom.ScriptHost.Events.Table;
//==============================================================================
//
// TScriptManager.Create
//
//==============================================================================
constructor TScriptManager.Create(const AServices: IScriptHostServices;
  const AActorContext: IEngineScriptActorContext; const ALog: ILog; const AOnExportCheck: TPSOnExportCheck;
  const AVerbose: TFunc<Boolean>);
begin
  inherited Create;
  if not Assigned(AServices) then
    raise EArgumentNilException.Create('AServices');
  if not Assigned(AActorContext) then
    raise EArgumentNilException.Create('AActorContext');
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FServices := AServices;
  FActorContext := AActorContext;
  FLog := ALog;
  FVerbose := AVerbose;
  FList := nil;
  FNumItems := 0;
  FGlobalIndex := -1;
  FGlobalInterface := '';
  FGlobalImplementation := '';
  FGlobalInitialization := '';
  FCompiler := TDoomCompiler.CreateDoomCompiler(FServices);
  FCompiler.OnExportCheck := AOnExportCheck;
  FImporter := TPSDoomRuntimeClassImporter.CreateDoomImporter(FServices);
  FGlobalExec := nil;
  FEventsExec := TDoomExec.CreateDoomExec(FImporter, FServices);
  FEvents := TScriptHostFactory.CreateEvents(FEventsExec, FLog);
  AddNormalSourceFile('GLOBAL', '');
end;

//==============================================================================
//
// TScriptManager.Destroy
//
//==============================================================================
destructor TScriptManager.Destroy;
var
  LI: integer;
begin
  if FNumItems > 0 then
  begin
    for LI := 0 to FNumItems - 1 do
    begin
      FList[LI].source.Free;
      FList[LI].data.Free;
      FList[LI].id.Free;
      FList[LI].exec.Free;
    end;
    TDelphiRoutines.memfree(pointer(FList), FNumItems * SizeOf(TScriptItem));
  end;
  FCompiler.Free;
  FImporter.Free;
  FEvents := nil;
  FEventsExec.Free;
end;

//==============================================================================
//
// TScriptManager.AddNormalSourceFile
//
//==============================================================================
function TScriptManager.AddNormalSourceFile(const AId: string; const AValue: string): integer;
var
  LUid: string;
begin
  LUid := TDelphiRoutines.strupper(AId);
  Result := IndexOf(LUid);
  if Result <> - 1 then
  begin
    I_Warning('TScriptManager.AddNormalSourceFile(): Script id="' + LUid + '" already exists.'#13#10);
    exit;
  end;

  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(TScriptItem), (FNumItems + 1) * SizeOf(TScriptItem));
  FList[FNumItems].source := TString.Create(AValue);
  FList[FNumItems].exec := nil;
  FList[FNumItems].id := TString.Create(LUid);
  FList[FNumItems].data := nil;
  FList[FNumItems].kind := skNormal;
  FList[FNumItems].valid := False;
  Result := FNumItems;

  inc(FNumItems);
end;

//==============================================================================
//
// TScriptManager.AddGlobalSourceFile
//
//==============================================================================
function TScriptManager.AddGlobalSourceFile(const AId: string; const AValue: string): integer;
var
  LSlist: TDStringList;
  LI: integer;
  LSection: integer;
  LS, LToken: string;
begin
  LSlist := TDStringList.Create;
  LSlist.Text := AValue;

  // JVAL: Split the input source to sections
  FGlobalInterface :=
    FGlobalInterface +
      '// --- "' + AId + '" Interface --- '#13#10;
  FGlobalImplementation :=
    FGlobalImplementation +
      '// --- "' + AId + '" Implementation --- '#13#10;
  FGlobalInitialization :=
    FGlobalInitialization +
      '// --- "' + AId + '" Initialization --- '#13#10;

  LSection := 0; // Means "interface"
  for LI := 0 to LSlist.Count - 1 do
  begin
    LS := LSlist.Strings[LI];
    LToken := TDelphiRoutines.strupper(TDelphiRoutines.strtrim(LS));
    if LToken = 'INTERFACE' then
      LSection := 0
    else if LToken = 'IMPLEMENTATION' then
      LSection := 1
    else if LToken = 'INITIALIZATION' then
      LSection := 2
    else
    begin
      case LSection of
        0:
          begin
            FGlobalInterface := FGlobalInterface + LS + #13#10;
          end;
        1:
          begin
            FGlobalImplementation := FGlobalImplementation + LS + #13#10;
          end;
        2:
          begin
            if TDelphiRoutines.strupper(TDelphiRoutines.strtrim(LS)) <> 'END.' then
              FGlobalInitialization := FGlobalInitialization + LS + #13#10;
          end;
      end;
    end;
  end;
  LSlist.Free;
  Result := IndexOf('GLOBAL');
end;

//==============================================================================
//
// TScriptManager.AddSourceFile
//
//==============================================================================
function TScriptManager.AddSourceFile(const AId: string; const AValue: string;
      const ATyp: TScriptKind): integer;
begin
  if ATyp = skGlobal then
    result := AddGlobalSourceFile(AId, AValue)
  else if ATyp = skNormal then
    result := AddNormalSourceFile(AId, AValue)
  else
  begin
    I_Warning('TScriptManager.AddSourceFile(): Internal error! Unidentified script type.'#13#10);
    Result := -1;
  end;
end;

//==============================================================================
//
// TScriptManager.AddCompiledFile
//
//==============================================================================
function TScriptManager.AddCompiledFile(const AId: string; const AValue: string): integer;
var
  LUid: string;
begin
  LUid := TDelphiRoutines.strupper(AId);
  Result := IndexOf(LUid);
  if Result <> - 1 then
  begin
    I_Warning('TScriptManager.AddCompiledFile(): Script id="' + LUid + '" already exists.'#13#10);
    exit;
  end;

  TDelphiRoutines.realloc(pointer(FList), FNumItems * SizeOf(TScriptItem), (FNumItems + 1) * SizeOf(TScriptItem));
  FList[FNumItems].source := nil;
  FList[FNumItems].exec := nil;
  FList[FNumItems].id := TString.Create(LUid);
  FList[FNumItems].data := TString.Create(AValue);
  FList[FNumItems].kind := skNormal;
  FList[FNumItems].valid := False;
  Result := FNumItems;

  inc(FNumItems);
end;

//==============================================================================
//
// PS_BytesToStr
// Compiled script bytecode is binary: keep a 1:1 mapping between byte values
// and character codes, independently of the system code page.
//
//==============================================================================
class function TScriptManager.PS_BytesToStr(const ABytes: TbtString): string;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(ABytes));
  for LIndex := 1 to Length(ABytes) do
    Result[LIndex] := Char(Ord(ABytes[LIndex]));
end;

//==============================================================================
//
// PS_StrToBytes
//
//==============================================================================
class function TScriptManager.PS_StrToBytes(const AText: string): TbtString;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
    Result[LIndex] := TbtChar(Ord(AText[LIndex]));
end;

//==============================================================================
//
// TScriptManager.CompileScript
//
//==============================================================================
procedure TScriptManager.CompileScript(const AId: Integer);
var
  LClist: TDStringList;
  LI: integer;
  LData: TbtString;
  LDE: TDoomExec;
begin
  if FList[AId].valid then
    exit;

  if not Assigned(FList[AId].source) then
  begin
    if not Assigned(FList[AId].exec) then
      FList[AId].exec := TDoomExec.CreateDoomExec(FImporter, FServices);
    LDE := FList[AId].exec;
    FList[AId].valid := LDE.LoadData(PS_StrToBytes(FList[AId].data.str)); // Load the data from the Data string.
    if not FList[AId].valid then
    begin
      { For some reason the script could not be loaded. This is usually the case when a
        library that has been used at compile time isn't registered at runtime. }
      // JVAL: This could happen if script was compiled with previous version of pscomp
      I_Warning('TScriptManager.Add(): Internal error! Can not load script assembly.'#13#10);
      I_Warning(string(TIFErrorToString(LDE.ExceptionCode, LDE.ExceptionString)) + #13#10);
    end;
    exit;
  end;

  if FCompiler.CompileDoomScript(TbtString(FList[AId].source.str), LData) then
  begin
    FList[AId].data := TString.Create(PS_BytesToStr(LData));
    if not Assigned(FList[AId].exec) then
      FList[AId].exec := TDoomExec.CreateDoomExec(FImporter, FServices);
    LDE := FList[AId].exec;
    FList[AId].valid := LDE.LoadData(LData); // Load the data from the Data string.
    if not FList[AId].valid then
    begin
      { For some reason the script could not be loaded. This is usually the case when a
        library that has been used at compile time isn't registered at runtime. }
      // JVAL: This could happen if script was compiled with previous version of pscomp
      I_Warning('TScriptManager.Add(): Internal error! Can not load script assembly.'#13#10);
      I_Warning(string(TIFErrorToString(LDE.ExceptionCode, LDE.ExceptionString)) + #13#10);
    end;
    if Assigned(FVerbose) and FVerbose() then
    begin
      LClist := TDStringList.Create;
      LClist.Text := FList[AId].source.str;
      for LI := 0 to LClist.Count - 1 do
        TConsolePrinter.Printf(TDelphiRoutines.IntToStrZfill(6, LI + 1) + ': ' + LClist.Strings[LI] + #13#10);
      LClist.Free;
    end;
  end
  else
  begin
    I_Warning('TScriptManager.Add(): Can not compile script:'#13#10);
    LClist := TDStringList.Create;
    LClist.Text := FList[AId].source.str;
    for LI := 0 to LClist.Count - 1 do
      I_Warning(TDelphiRoutines.IntToStrZfill(6, LI + 1) + ': ' + LClist.Strings[LI] + #13#10);
    for LI := 0 to FCompiler.MsgCount - 1 do
    begin
      I_Warning('//---------------------------------------------------------'#13#10);
      I_Warning(' Pos: ' + TDelphiRoutines.IntToStrZfill(6, FCompiler.Msg[LI].Pos) +
                ' Compiler: ' + string(FCompiler.Msg[LI].MessageToString) + #13#10);
      I_Warning(' <<' + Copy(FList[AId].source.str, FCompiler.Msg[LI].Pos, 80) + '>>'#13#10);
      I_Warning('//---------------------------------------------------------'#13#10);
    end;
    LClist.Free;
  end;
end;

//==============================================================================
//
// TScriptManager.CompileAllScripts
//
//==============================================================================
procedure TScriptManager.CompileAllScripts;
var
  LI: integer;
  LGlobalsource: string;
begin
  FGlobalIndex := IndexOf('GLOBAL');
  if FGlobalIndex < 0 then // JVAL: Should not happen
    I_Warning('TScriptManager.CompileAllScripts(): GLOBAL Script not found.'#13#10)
  else
  begin
    LGlobalsource :=
      'uses all;'#13#10 +
      FGlobalInterface +
      FGlobalImplementation +
      'begin'#13#10 +
      FGlobalInitialization +
      'end.'#13#10;
    FList[FGlobalIndex].source.str := LGlobalsource;
    FList[FGlobalIndex].exec := FGlobalExec;
    FList[FGlobalIndex].data := nil;
    FList[FGlobalIndex].kind := skGlobal;
    FList[FGlobalIndex].valid := False;
  end;

  for LI := 0 to FNumItems - 1 do
  begin
    CompileScript(LI);
    if FList[LI].valid then
      TConsolePrinter.Printf(' "%s"...success'#13#10, [FList[LI].id.str])
    else
    begin
      I_Warning(' "%s"...failed'#13#10, [FList[LI].id.str]);
      I_Warning('//---------------------------------------------------------'#13#10);
      I_Warning(#13#10);
    end;
  end;

  FGlobalExec := FList[FGlobalIndex].exec;
end;

//==============================================================================
//
// TScriptManager.RunScript
//
//==============================================================================
function TScriptManager.RunScript(AActor: Pmobj_t; const AScid: integer): boolean;
var
  LDE: TDoomExec;
begin
  if AScid > - 1 then
    if FList[AScid].valid then
    begin
      FActorContext.Enter(AActor);
      LDE := FList[AScid].exec;
      result := LDE.RunScript;
      if LDE.ExceptionCode <> erNoError then
        I_Warning('[Runtime Error] : ' +
          string(TIFErrorToString(LDE.ExceptionCode, LDE.ExceptionString)) +
          ' in ' +
          TDelphiRoutines.itoa(LDE.ExceptionProcNo) +
          ' at ' +
          TDelphiRoutines.itoa(LDE.ExceptionPos));
      FActorContext.Leave;
      exit;
    end;

  result := false;
end;

//==============================================================================
//
// TScriptManager.LinkScriptEvents
//
//==============================================================================
procedure TScriptManager.LinkScriptEvents(const AMapname: string);
var
  LIdx: Integer;

  function ValidateVarType(AAType: TPSTypeRec): string;
  var
    LI: Integer;
  begin
    //Check against our set of allowed types
    if not (AAType.BaseType in SCRIPT_SERIALIZABLE_TYPES) then
    begin
      TTextFormatter.Sprintf(Result, 'TScriptManager.LinkScriptEvents(): Unsupported global variable type %d (%s)'#13#10,
        [AAType.BaseType, AAType.ExportName]);
      Exit;
    end;

    //Check elements of arrays/records are valid too
    case AAType.BaseType of
      btArray,
      btStaticArray:
        Result := ValidateVarType(TPSTypeRec_Array(AAType).ArrayType);
      btRecord:
        begin
          Result := '';
          for LI := 0 to TPSTypeRec_Record(AAType).FieldTypes.Count - 1 do
            Result := Result + ValidateVarType(TPSTypeRec_Record(AAType).FieldTypes[LI]);
        end;
    end;
  end;

var
  LI, LJ: integer;
  LV: PIFVariant;
  LErrstr: string;
  LErrlst: TDStringList;
  LData: string;
  LUS: string;
begin
  FEvents.Clear;
  LIdx := IndexOf(AMapname);
  if LIdx < 0 then
  begin
    LData := FServices.Sources.ReadText(AMapname + '.ddout');
    if LData <> '' then
      LIdx := AddCompiledFile(AMapname, LData);
    if LIdx < 0 then
    begin
      LData := FServices.Sources.ReadText(AMapname + '.ddscript');
      if LData <> '' then
        LIdx := AddNormalSourceFile(AMapname, LData);
      if LIdx < 0 then
      begin
        FEventsExec.Clear;
        Exit;
      end;
      CompileScript(LIdx);
    end;
  end;

  if not FList[LIdx].valid then
    Exit;

  if not FEventsExec.LoadData(PS_StrToBytes(FList[LIdx].data.str)) then
  begin
    I_Warning('TScriptManager.LinkScriptEvents(): Internal error! Can not load script assembly.'#13#10);
    I_Warning(string(TIFErrorToString(FEventsExec.ExceptionCode, FEventsExec.ExceptionString)) + #13#10);
    FEventsExec.Clear;
    Exit;
  end;

  LErrstr := '';
  for LI := 0 to FEventsExec.GetVarCount - 1 do
  begin
    LV := FEventsExec.GetVarNo(LI);
    LUS := TDelphiRoutines.strupper(string(LV.FType.ExportName));
    if (LUS = '!TACTORS') or
       (LUS = '!TMAPFLOATS') or
       (LUS = '!TMAPINTEGERS') or
       (LUS = '!TMAPSTRINGS') or
       (LUS = '!TWORLDFLOATS') or
       (LUS = '!TWORLDINTEGERS') or
       (LUS = '!TWORLDSTRINGS') or
       (LUS = '!TVERTEXES') or
       (LUS = '!TSIDES') or
       (LUS = '!TLINES') or
       (LUS = '!TSECTORS') or
       (LUS = '!TOVERLAY') or
       (LUS = '!TMOBJINFO') then
      Continue;

    LErrstr := ValidateVarType(LV.FType);
    if LErrstr <> '' then
    begin
      LErrlst := TDStringList.Create;
      LErrlst.Text := LErrstr;
      for LJ := 0 to LErrlst.Count - 1 do
        I_Warning(LErrlst.Strings[LJ]);
      LErrlst.Free;
      //Don't allow the script to run
      FEventsExec.Clear;
      Exit;
    end;
  end;
  FEvents.LinkEvents;
end;

//==============================================================================
//
// TScriptManager.IndexOf
//
//==============================================================================
function TScriptManager.IndexOf(const AId: string): integer;
var
  LCheck: string;
  LI: integer;
begin
  LCheck := TDelphiRoutines.strupper(AId);
  for LI := 0 to FNumItems - 1 do
    if FList[LI].id.str = LCheck then
    begin
      result := LI;
      exit;
    end;
  result := -1;
end;


end.
