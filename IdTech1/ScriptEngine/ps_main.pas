//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Pascal Script wrapper.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit ps_main;
{$I Doom32.inc}

interface

uses
  p_mobj_h,
  ps_compiler,
  ps_runtime,
  DelphiDoom.Logging.Intf,
  DelphiDoom.ScriptEngine.Manager;

type
  // stile-ok: S06 nome storico, lo usa il catalogo degli script di ActorDef
  psscripttype_t = (pst_normal, pst_global, pst_none);

//==============================================================================
//
// PS_ConfigureStateServices
// The log of the events and of the serializer of the script state, given by the
// composition root (before PS_Init)
//
//==============================================================================
procedure PS_ConfigureStateServices(const ALog: ILog);

//==============================================================================
//
// PS_Init
//
//==============================================================================
procedure PS_Init;

//==============================================================================
//
// PS_ShutDown
//
//==============================================================================
procedure PS_ShutDown;

//==============================================================================
//
// PS_AddSourceScript
//
//==============================================================================
procedure PS_AddSourceScript(const AScriptName: string; const AScript: string;
  const AScriptType: psscripttype_t);

//==============================================================================
//
// PS_AddCompiledScript
//
//==============================================================================
procedure PS_AddCompiledScript(const AScriptName: string; const AScript: string);

//==============================================================================
//
// PS_CompileAllScripts
//
//==============================================================================
procedure PS_CompileAllScripts;

//==============================================================================
//
// PS_NewWorld
//
//==============================================================================
procedure PS_NewWorld;

//==============================================================================
//
// PS_NewMap
//
//==============================================================================
procedure PS_NewMap;

//==============================================================================
//
// PS_LinkScriptEvents
//
//==============================================================================
procedure PS_LinkScriptEvents(const AMapName: string);

//==============================================================================
// PS_EventActorDied
//
// Events
// Must be in sync with ScriptOnExportCheck and TScriptEvents class
//
//==============================================================================
procedure PS_EventActorDied(AActor: Pmobj_t; AKiller: Pmobj_t);

//==============================================================================
//
// PS_EventPlayerDied
//
//==============================================================================
procedure PS_EventPlayerDied(APlayerNumber: Integer; AKiller: Pmobj_t);

//==============================================================================
//
// PS_EventPlayerEnter
//
//==============================================================================
procedure PS_EventPlayerEnter(APlayerNumber: Integer);

//==============================================================================
//
// PS_EventCrossLine
//
//==============================================================================
procedure PS_EventCrossLine(AActor: Pmobj_t; ALine: Integer; AOldside: Integer);

//==============================================================================
//
// PS_EventShootLine
//
//==============================================================================
procedure PS_EventShootLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);

//==============================================================================
//
// PS_EventUseLine
//
//==============================================================================
procedure PS_EventUseLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);

//==============================================================================
//
// PS_EventTick
//
//==============================================================================
procedure PS_EventTick(ATick: integer);

//==============================================================================
//
// PS_EventTimerEverySecond
//
//==============================================================================
procedure PS_EventTimerEverySecond(ASecond: integer);

//==============================================================================
//
// PS_EventTimerEveryMinute
//
//==============================================================================
procedure PS_EventTimerEveryMinute(AMinute: integer);

//==============================================================================
//
// PS_EventMapStart
//
//==============================================================================
procedure PS_EventMapStart;

//-------------------- Map Script Serialization --------------------------------

//==============================================================================
//
// PS_MapScriptSaveToFile
//
//==============================================================================
function PS_MapScriptSaveToFile(const AFileName: string): boolean;

//==============================================================================
//
// PS_MapScriptSaveSize
//
//==============================================================================
function PS_MapScriptSaveSize: integer;

//==============================================================================
//
// PS_MapScriptLoadFromFile
//
//==============================================================================
function PS_MapScriptLoadFromFile(const AFileName: string): boolean;

//==============================================================================
//
// A_RunScript
//
//==============================================================================
procedure A_RunScript(AActor: Pmobj_t);

//==============================================================================
//
// ScriptOnExportCheck
//
//==============================================================================
function ScriptOnExportCheck(
  ASender: TPSPascalCompiler; AProc: TPSInternalProcedure; const AProcDecl: AnsiString): Boolean;

type
  /// <summary>
  ///   The facade of the scripts in the engine, as static methods with the names of the old free routines (issue #266):
  ///   life cycle of the manager, events, serializer of the script state, console command and A_RunScript. The old names
  ///   stay in the interface as one line delegates
  /// </summary>
  TScriptMainRoutines = class sealed
  strict private
    class function PS_StateLog: ILog; static;
    class function PS_Manager: TScriptManager; static;
    class procedure CmdCompileScript(const ASource, ADestination: string); static;
    class procedure PS_DoRunScript(AActor: Pmobj_t; const AScriptId: integer); static;
    class function PS_GetScriptIDFromName(const AScriptName: string): integer; static;
  public
    /// <summary>Gives the log of the events and of the serializer (composition root, before PS_Init)</summary>
    class procedure PS_ConfigureStateServices(const ALog: ILog); static;
    /// <summary>Checks the parameters of the events that a script declares</summary>
    class function ScriptOnExportCheck(
      ASender: TPSPascalCompiler; AProc: TPSInternalProcedure; const AProcDecl: AnsiString): Boolean; static;
    /// <summary>Creates the manager of the scripts and adds the console command compilescript</summary>
    class procedure PS_Init; static;
    /// <summary>Releases what PS_Init created</summary>
    class procedure PS_ShutDown; static;
    /// <summary>Adds a script to compile</summary>
    class procedure PS_AddSourceScript(const AScriptName: string; const AScript: string;
      const AScriptType: psscripttype_t); static;
    /// <summary>Adds a compiled script read from the PAK</summary>
    class procedure PS_AddCompiledScript(const AScriptName: string; const AScript: string); static;
    /// <summary>Creates the overlay and compiles the added scripts</summary>
    class procedure PS_CompileAllScripts; static;
    /// <summary>Clears variables, overlay and events for a new game</summary>
    class procedure PS_NewWorld; static;
    /// <summary>Clears the variables of the map, the overlay and the events</summary>
    class procedure PS_NewMap; static;
    /// <summary>Links the events of the scripts of a map</summary>
    class procedure PS_LinkScriptEvents(const AMapName: string); static;
    /// <summary>Script event EventActorDied</summary>
    class procedure PS_EventActorDied(AActor: Pmobj_t; AKiller: Pmobj_t); static;
    /// <summary>Script event EventPlayerEnter</summary>
    class procedure PS_EventPlayerEnter(APlayerNumber: Integer); static;
    /// <summary>Script event EventPlayerDied</summary>
    class procedure PS_EventPlayerDied(APlayerNumber: Integer; AKiller: Pmobj_t); static;
    /// <summary>Script event EventCrossLine</summary>
    class procedure PS_EventCrossLine(AActor: Pmobj_t; ALine: Integer; AOldside: Integer); static;
    /// <summary>Script event EventShootLine</summary>
    class procedure PS_EventShootLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer); static;
    /// <summary>Script event EventUseLine</summary>
    class procedure PS_EventUseLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer); static;
    /// <summary>Script event EventTick</summary>
    class procedure PS_EventTick(ATick: integer); static;
    /// <summary>Script event EventTimerEverySecond</summary>
    class procedure PS_EventTimerEverySecond(ASecond: integer); static;
    /// <summary>Script event EventTimerEveryMinute</summary>
    class procedure PS_EventTimerEveryMinute(AMinute: integer); static;
    /// <summary>Script event EventMapStart</summary>
    class procedure PS_EventMapStart; static;
    /// <summary>Saves the state of the script of the map</summary>
    class function PS_MapScriptSaveToFile(const AFileName: string): boolean; static;
    /// <summary>Size of the saved state of the script of the map</summary>
    class function PS_MapScriptSaveSize: integer; static;
    /// <summary>Loads the state of the script of the map</summary>
    class function PS_MapScriptLoadFromFile(const AFileName: string): boolean; static;
    /// <summary>Codepointer A_RunScript of the states</summary>
    class procedure A_RunScript(AActor: Pmobj_t); static;
  end;

implementation

uses
  g_game,
  d_delphi,
  c_cmds,
  d_main,
  d_player,
  i_system,
  p_common,
  ps_import,
  ps_dll,
  DelphiDoom.ScriptHost.Events.Intf,
  DelphiDoom.ScriptHost.Events.Table,
  DelphiDoom.ScriptHost.Factory,
  DelphiDoom.ScriptHost.Serializer.Intf,
  psi_game,
  psi_globals,
  psi_overlay,
  DelphiDoom.Engine.Script.Overlay.Commands,
  w_folders,
  w_pak,
  ps_defs,
  ps_utils;

var
  // given by the composition root
  ps_state_log: ILog = nil;

//==============================================================================
//
// PS_ConfigureStateServices
//
//==============================================================================
class procedure TScriptMainRoutines.PS_ConfigureStateServices(const ALog: ILog);
begin
  ps_state_log := ALog;
end;

procedure PS_ConfigureStateServices(const ALog: ILog);
begin
  TScriptMainRoutines.PS_ConfigureStateServices(ALog);
end;

//==============================================================================
//
// TScriptMainRoutines.PS_StateLog
//
//==============================================================================
class function TScriptMainRoutines.PS_StateLog: ILog;
begin
  if not Assigned(ps_state_log) then
    I_Error('PS_ConfigureStateServices() was not called: the log of the script events is missing');
  Result := ps_state_log;
end;

//==============================================================================
//
// ScriptOnExportCheck
//
//==============================================================================
class function TScriptMainRoutines.ScriptOnExportCheck(
  ASender: TPSPascalCompiler; AProc: TPSInternalProcedure; const AProcDecl: AnsiString): Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  for LIndex := Low(SCRIPT_EVENT_SIGNATURES) to High(SCRIPT_EVENT_SIGNATURES) do
    if (AProc.Name = SCRIPT_EVENT_SIGNATURES[LIndex].Name) then
      if not ExportCheck(ASender, AProc,
        Slice(SCRIPT_EVENT_SIGNATURES[LIndex].Typ, SCRIPT_EVENT_SIGNATURES[LIndex].ParamCount + 1),
        Slice(SCRIPT_EVENT_SIGNATURES[LIndex].Dir, SCRIPT_EVENT_SIGNATURES[LIndex].ParamCount)) then
      begin
        //  Parameter missmatch
        ASender.MakeErrorEx(SCRIPT_EVENT_SIGNATURES[LIndex].Name, ecInvalidEventParameters, '',
          AProc.DeclarePos, AProc.DeclareRow, AProc.DeclareCol);
        Result := False;
        Exit;
      end;
end;

function ScriptOnExportCheck(
  ASender: TPSPascalCompiler; AProc: TPSInternalProcedure; const AProcDecl: AnsiString): Boolean;
begin
  Result := TScriptMainRoutines.ScriptOnExportCheck(ASender, AProc, AProcDecl);
end;

var
  ps_manager_ref: TScriptManager = nil;

//==============================================================================
//
// TScriptMainRoutines.PS_Manager
//
//==============================================================================
class function TScriptMainRoutines.PS_Manager: TScriptManager;
begin
  if not Assigned(ps_manager_ref) then
    I_Error('PS_Init() was not called: the manager of the scripts is missing');
  Result := ps_manager_ref;
end;

//==============================================================================
//
// TScriptMainRoutines.CmdCompileScript
//
//==============================================================================
class procedure TScriptMainRoutines.CmdCompileScript(const ASource, ADestination: string);
var
  LData: TbtString;
  LFile: TFile;
  LIndex: integer;
  LList: TDStringList;
begin
  if ASource = '' then
  begin
    printf('Please specify the source file.'#13#10);
    Exit;
  end;
  if ADestination = '' then
  begin
    printf('Please specify the output file.'#13#10);
    Exit;
  end;
  if strupper(TDelphiRoutines.fexpand(ASource)) = strupper(TDelphiRoutines.fexpand(ADestination)) then
  begin
    printf('Source file and destination file can not be the same.'#13#10);
    Exit;
  end;
  if not fexists(ASource) then
  begin
    I_Warning('CmdCompileScript(): Source file %s not found.'#13#10, [ASource]);
    Exit;
  end;

  if not Assigned(ps_manager_ref) then
  begin
    printf('Compiler not initialized.'#13#10);
    Exit;
  end;

  LList := TDStringList.Create;
  LList.LoadFromFile(ASource);
  if PS_Manager.DoomCompiler.CompileDoomScript(TbtString(LList.Text), LData) then
  begin
    LFile := TFile.Create(ADestination, fCreate);
    for LIndex := 1 to Length(LData) do
      LFile.Write(Byte(LData[LIndex]), SizeOf(byte));
    LFile.Free;
    printf(' "%s"...success'#13#10, [ASource])
  end
  else
  begin
    I_Warning('pscomp: Can not compile script:'#13#10);
    for LIndex := 0 to LList.Count - 1 do
    begin
      I_Warning(IntToStrZfill(6, LIndex + 1) + ': ' + LList.Strings[LIndex] + #13#10);
    end;
    for LIndex := 0 to PS_Manager.DoomCompiler.MsgCount - 1 do
    begin
      I_Warning('//---------------------------------------------------------'#13#10);
      I_Warning(' Pos: ' + IntToStrZFill(6, PS_Manager.DoomCompiler.Msg[LIndex].Pos) +
                ' Compiler: ' + string(PS_Manager.DoomCompiler.Msg[LIndex].MessageToString) + #13#10);
      I_Warning(' <<' + Copy(LList.Text, PS_Manager.DoomCompiler.Msg[LIndex].Pos, 80) + '>>'#13#10);
      I_Warning('//---------------------------------------------------------'#13#10);
    end;
    I_Warning(' "%s"...failed'#13#10, [ASource]);
    I_Warning('//---------------------------------------------------------'#13#10);
  end;
  LList.Free;
end;

//==============================================================================
//
// PS_Init
//
//==============================================================================
class procedure TScriptMainRoutines.PS_Init;
begin
  PS_InitProcLists;
  PS_InitGlobals;
  PS_InitGameImport;
  ps_manager_ref := TScriptManager.Create(PS_HostServices, PS_ActorContext, PS_StateLog, ScriptOnExportCheck,
    function: Boolean
    begin
      Result := devparm;
    end);
  C_AddCmd('compile, compilescript, pscomp', @TScriptMainRoutines.CmdCompileScript);
end;

procedure PS_Init;
begin
  TScriptMainRoutines.PS_Init;
end;

//==============================================================================
//
// PS_ShutDown
//
//==============================================================================
class procedure TScriptMainRoutines.PS_ShutDown;
begin
  FreeAndNil(ps_manager_ref);
  PS_ShutDownGameImport;
  PS_ShutDownOverlay;
  PS_ShutDownGlobals;
  PS_ShutDownProcLists;
  PS_ShutDownDLLLoader;
end;

procedure PS_ShutDown;
begin
  TScriptMainRoutines.PS_ShutDown;
end;

//==============================================================================
//
// PS_AddSourceScript
//
//==============================================================================
class procedure TScriptMainRoutines.PS_AddSourceScript(const AScriptName: string; const AScript: string;
  const AScriptType: psscripttype_t);
begin
  printf('PS_AddSourceScript(): Adding script "%s"'#13#10, [AScriptName]);
  PS_Manager.AddSourceFile(AScriptName, AScript, TScriptKind(Ord(AScriptType)));
end;

procedure PS_AddSourceScript(const AScriptName: string; const AScript: string;
  const AScriptType: psscripttype_t);
begin
  TScriptMainRoutines.PS_AddSourceScript(AScriptName, AScript, AScriptType);
end;

//==============================================================================
//
// PS_AddCompiledScript
//
//==============================================================================
class procedure TScriptMainRoutines.PS_AddCompiledScript(const AScriptName: string; const AScript: string);
var
  LStream: TPakStream;
  LData: string;
  LBytes: PByteArray;
  LSize: integer;
  LIndex: integer;
begin
  LData := '';
  LStream := TPakStream.Create(AScript, pm_short, '', FOLDER_SCRIPTS);
  if LStream.IOResult = 0 then
  begin
    printf('PS_AddCompiledScript(): Adding script "%s" (file "%s")'#13#10, [AScriptName, AScript]);
    LSize := LStream.Size;
    LBytes := malloc(LSize);
    LStream.Seek(0, sFromBeginning);
    LStream.Read(LBytes^, LSize);
    for LIndex := 0 to LSize - 1 do
      LData := LData + Chr(LBytes[LIndex]);
    memfree(pointer(LBytes), LSize);
  end;
  LStream.Free;
  PS_Manager.AddCompiledFile(AScriptName, LData);
end;

procedure PS_AddCompiledScript(const AScriptName: string; const AScript: string);
begin
  TScriptMainRoutines.PS_AddCompiledScript(AScriptName, AScript);
end;

//==============================================================================
//
// PS_CompileAllScripts
//
//==============================================================================
class procedure TScriptMainRoutines.PS_CompileAllScripts;
begin
  PS_InitOverlay;
  OVR_RegisterCommands;
  PS_Manager.CompileAllScripts;
end;

procedure PS_CompileAllScripts;
begin
  TScriptMainRoutines.PS_CompileAllScripts;
end;

//==============================================================================
//
// TScriptMainRoutines.PS_DoRunScript
//
//==============================================================================
class procedure TScriptMainRoutines.PS_DoRunScript(AActor: Pmobj_t; const AScriptId: integer);
begin
  PS_Manager.RunScript(AActor, AScriptId);
end;

//==============================================================================
//
// TScriptMainRoutines.PS_GetScriptIDFromName
//
//==============================================================================
class function TScriptMainRoutines.PS_GetScriptIDFromName(const AScriptName: string): integer;
begin
  result := PS_Manager.IndexOf(AScriptName);
end;

//==============================================================================
//
// PS_NewWorld
//
//==============================================================================
class procedure TScriptMainRoutines.PS_NewWorld;
begin
  worldvars.Clear;
  mapvars.Clear;
  overlay.Clear;
  PS_Manager.Events.Clear;
end;

procedure PS_NewWorld;
begin
  TScriptMainRoutines.PS_NewWorld;
end;

//==============================================================================
//
// PS_NewMap
//
//==============================================================================
class procedure TScriptMainRoutines.PS_NewMap;
begin
  mapvars.Clear;
  overlay.Clear;
  PS_Manager.Events.Clear;
end;

procedure PS_NewMap;
begin
  TScriptMainRoutines.PS_NewMap;
end;

//==============================================================================
//
// PS_LinkScriptEvents
//
//==============================================================================
class procedure TScriptMainRoutines.PS_LinkScriptEvents(const AMapName: string);
begin
  PS_Manager.LinkScriptEvents(AMapName);
end;

procedure PS_LinkScriptEvents(const AMapName: string);
begin
  TScriptMainRoutines.PS_LinkScriptEvents(AMapName);
end;

// Events

//==============================================================================
//
// PS_EventActorDied
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventActorDied(AActor: Pmobj_t; AKiller: Pmobj_t);
begin
  PS_ActorContext.Enter(AActor);
  PS_Manager.Events.ProcActorDied(PS_KeyFromMobj(AActor), PS_KeyFromMobj(AKiller));
  PS_ActorContext.Leave;
end;

procedure PS_EventActorDied(AActor: Pmobj_t; AKiller: Pmobj_t);
begin
  TScriptMainRoutines.PS_EventActorDied(AActor, AKiller);
end;

//==============================================================================
//
// PS_EventPlayerEnter
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventPlayerEnter(APlayerNumber: Integer);
begin
  PS_ActorContext.Enter(TGameSession.Players[APlayerNumber].mo);
  PS_Manager.Events.ProcPlayerEnter(APlayerNumber);
  PS_ActorContext.Leave;
end;

procedure PS_EventPlayerEnter(APlayerNumber: Integer);
begin
  TScriptMainRoutines.PS_EventPlayerEnter(APlayerNumber);
end;

//==============================================================================
//
// PS_EventPlayerDied
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventPlayerDied(APlayerNumber: Integer; AKiller: Pmobj_t);
begin
  PS_ActorContext.Enter(TGameSession.Players[APlayerNumber].mo);
  PS_Manager.Events.ProcPlayerDied(APlayerNumber, PS_KeyFromMobj(AKiller));
  PS_ActorContext.Leave;
end;

procedure PS_EventPlayerDied(APlayerNumber: Integer; AKiller: Pmobj_t);
begin
  TScriptMainRoutines.PS_EventPlayerDied(APlayerNumber, AKiller);
end;

//==============================================================================
//
// PS_EventCrossLine
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventCrossLine(AActor: Pmobj_t; ALine: Integer; AOldside: Integer);
begin
  PS_ActorContext.Enter(AActor);
  PS_Manager.Events.ProcCrossLine(PS_KeyFromMobj(AActor), ALine, AOldside);
  PS_ActorContext.Leave;
end;

procedure PS_EventCrossLine(AActor: Pmobj_t; ALine: Integer; AOldside: Integer);
begin
  TScriptMainRoutines.PS_EventCrossLine(AActor, ALine, AOldside);
end;

//==============================================================================
//
// PS_EventShootLine
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventShootLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);
begin
  PS_ActorContext.Enter(AActor);
  PS_Manager.Events.ProcShootLine(PS_KeyFromMobj(AActor), ALine, ASide);
  PS_ActorContext.Leave;
end;

procedure PS_EventShootLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);
begin
  TScriptMainRoutines.PS_EventShootLine(AActor, ALine, ASide);
end;

//==============================================================================
//
// PS_EventUseLine
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventUseLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);
begin
  PS_ActorContext.Enter(AActor);
  PS_Manager.Events.ProcUseLine(PS_KeyFromMobj(AActor), ALine, ASide);
  PS_ActorContext.Leave;
end;

procedure PS_EventUseLine(AActor: Pmobj_t; ALine: Integer; ASide: Integer);
begin
  TScriptMainRoutines.PS_EventUseLine(AActor, ALine, ASide);
end;

//==============================================================================
//
// PS_EventTick
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventTick(ATick: integer);
begin
  PS_Manager.Events.ProcTick(ATick);
end;

procedure PS_EventTick(ATick: integer);
begin
  TScriptMainRoutines.PS_EventTick(ATick);
end;

//==============================================================================
//
// PS_EventTimerEverySecond
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventTimerEverySecond(ASecond: integer);
begin
  PS_Manager.Events.ProcTimerEverySecond(ASecond);
end;

procedure PS_EventTimerEverySecond(ASecond: integer);
begin
  TScriptMainRoutines.PS_EventTimerEverySecond(ASecond);
end;

//==============================================================================
//
// PS_EventTimerEveryMinute
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventTimerEveryMinute(AMinute: integer);
begin
  PS_Manager.Events.ProcTimerEveryMinute(AMinute);
end;

procedure PS_EventTimerEveryMinute(AMinute: integer);
begin
  TScriptMainRoutines.PS_EventTimerEveryMinute(AMinute);
end;

//==============================================================================
//
// PS_EventMapStart
//
//==============================================================================
class procedure TScriptMainRoutines.PS_EventMapStart;
begin
  PS_Manager.Events.ProcMapStart;
end;

procedure PS_EventMapStart;
begin
  TScriptMainRoutines.PS_EventMapStart;
end;

//-------------------- Map Script Serialization --------------------------------

//==============================================================================
//
// PS_MapScriptSaveToFile
//
//==============================================================================
class function TScriptMainRoutines.PS_MapScriptSaveToFile(const AFileName: string): boolean;
var
  LSerializer: IScriptSerializer;
begin
  LSerializer := TScriptHostFactory.CreateSerializer(PS_Manager.EventsExec, PS_StateLog);
  result := LSerializer.SaveToFile(AFileName);
end;

function PS_MapScriptSaveToFile(const AFileName: string): boolean;
begin
  Result := TScriptMainRoutines.PS_MapScriptSaveToFile(AFileName);
end;

//==============================================================================
//
// PS_MapScriptSaveSize
//
//==============================================================================
class function TScriptMainRoutines.PS_MapScriptSaveSize: integer;
var
  LSerializer: IScriptSerializer;
begin
  LSerializer := TScriptHostFactory.CreateSerializer(PS_Manager.EventsExec, PS_StateLog);
  Result := LSerializer.SaveSize;
end;

function PS_MapScriptSaveSize: integer;
begin
  Result := TScriptMainRoutines.PS_MapScriptSaveSize;
end;

//==============================================================================
//
// PS_MapScriptLoadFromFile
//
//==============================================================================
class function TScriptMainRoutines.PS_MapScriptLoadFromFile(const AFileName: string): boolean;
var
  LSerializer: IScriptSerializer;
begin
  LSerializer := TScriptHostFactory.CreateSerializer(PS_Manager.EventsExec, PS_StateLog);
  result := LSerializer.LoadFromFile(AFileName);
end;

function PS_MapScriptLoadFromFile(const AFileName: string): boolean;
begin
  Result := TScriptMainRoutines.PS_MapScriptLoadFromFile(AFileName);
end;

//==============================================================================
//
// A_RunScript
//
//==============================================================================
class procedure TScriptMainRoutines.A_RunScript(AActor: Pmobj_t);
var
  LScriptId: integer;
  LIndex: integer;
begin
  if AActor.flags2_ex and MF2_EX_DONTRUNSCRIPTS <> 0 then
    Exit;

  if not TCommonStateParamActions.P_CheckStateParams(AActor) then
    Exit;

  for LIndex := 0 to AActor.state.params.Count - 1 do
  begin
    if not AActor.state.params.IsComputed[LIndex] then
      AActor.state.params.IntVal[LIndex] := PS_GetScriptIDFromName(AActor.state.params.StrVal[LIndex]);

    LScriptId := AActor.state.params.IntVal[LIndex];
    if LScriptId > -1 then
      PS_DoRunScript(AActor, LScriptId);
  end;
end;

procedure A_RunScript(AActor: Pmobj_t);
begin
  TScriptMainRoutines.A_RunScript(AActor);
end;

end.

