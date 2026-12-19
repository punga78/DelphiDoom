{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - interpreter of the scripts                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  It was the part of ps_import.pas that does not name the engine: the         }
{  functions, classes and constants come from the IScriptHostServices.         }
{                                                                              }
{******************************************************************************}

{$I PascalScriptCodegen.inc}

unit DelphiDoom.ScriptHost.Exec;
{$I PascalScript.inc}

interface

uses
  ps_defs,
  ps_runtime,
  DelphiDoom.ScriptHost.Services.Intf;

type
  /// <summary>The interpreter of Pascal Script that loads the compiled scripts of the game</summary>
  TDoomExec = class(TPSExec)
  private
    FServices: IScriptHostServices;
  public
    /// <summary>
    ///   The services are the ones of the importer (TPSDoomRuntimeClassImporter) or, if AServices is nil,
    ///   the ones of the importer; with another importer AServices is needed
    /// </summary>
    /// <exception cref="EArgumentNilException">If there are no services</exception>
    constructor CreateDoomExec(const AAImporter: TPSRuntimeClassImporter;
      const AServices: IScriptHostServices = nil); virtual;
    /// <summary>
    /// Services of the script host this interpreter was created with.
    /// </summary>
    property Services: IScriptHostServices read FServices;
    function LoadData(const APcode: TbtString): Boolean; override;
  end;

implementation

uses
  System.SysUtils,
  Classes,
  uPSR_dateutils,
  uPSR_dll,
  DelphiDoom.Logging.Intf,
  DelphiDoom.ScriptHost.ClassImporter,
  DelphiDoom.ScriptHost.Compiled;

//==============================================================================
//
// TDoomExec.CreateDoomExec
//
//==============================================================================
constructor TDoomExec.CreateDoomExec(const AAImporter: TPSRuntimeClassImporter;
  const AServices: IScriptHostServices);
begin
  inherited Create;
  FServices := AServices;
  if not Assigned(FServices) then
    if AAImporter is TPSDoomRuntimeClassImporter then
      FServices := TPSDoomRuntimeClassImporter(AAImporter).Services
    else
      raise EArgumentNilException.Create('AServices');
  AllowNullClasses := True;
  RegisterDLLRuntime(Self);
  RegisterClassLibraryRuntime(Self, AAImporter);
  RegisterDateTimeLibrary_R(Self);
end;

//==============================================================================
//
// TDoomExec.LoadData
//
//==============================================================================
function TDoomExec.LoadData(const APcode: TbtString): Boolean;
var
  LDta: TbtString;
  LUnitstr: TbtString;
  LLen: integer;
  LVer: integer;
  LI, LX: integer;
  LLst: TStringList;

  procedure Warn(const AText: string);
  begin
    if Assigned(FServices.Log) then
      FServices.Log.Warning(AText);
  end;

  function RegisterRTLUnit(const AText: string): boolean;
  begin
    if FServices.Registry.RegisterExecutor(AText, Self) then
    begin
      Result := True;
    end
    else if AText = 'ALL' then
    begin
      FServices.Registry.RegisterExecutorForAll(Self);
      Result := True;
    end
    else
    begin
      Warn(Format('RegisterRTLUnit(): Unknown RTL unit %s'#13#10, [AText]));
      Result := False;
    end;
  end;

begin
  LLen := Length(APcode);
  if LLen < 4 then
  begin
    Result := False;
    Exit;
  end;

  if PCardinal(@APcode[1])^ <> SCRIPT_COMPILED_ID then
  begin
    RegisterRTLUnit('SYSTEM');
    Result := inherited LoadData(APcode);
    Exit;
  end;

  if LLen < 16 then
  begin
    Result := False;
    Exit;
  end;

  LVer := PCardinal(@APcode[5])^;
  if LVer <> SCRIPT_COMPILED_VERSION then
  begin
    Result := False;
    Exit;
  end;

  LX := PCardinal(@APcode[9])^;
  if LLen < 12 + LX then
  begin
    Result := False;
    Exit;
  end;

  SetLength(LUnitstr, LX);
  for LI := 1 to LX do
    LUnitstr[LI] := APcode[LI + 12];

  LLst := TStringList.Create;
  LLst.Text := string(LUnitstr);

  if LLst.Count < 2 then
  begin
    LLst.Free;
    Result := False;
    Exit;
  end;

  if LLst.Strings[0] <> FServices.GameName then
  begin
    Warn(Format('TDoomExec.LoadData(): Can not load "%s" compiled script while playing "%s"'#13#10,
      [LLst.Strings[0], FServices.GameName]));
    LLst.Free;
    Result := False;
    Exit;
  end;

  for LI := 1 to LLst.Count - 1 do
    RegisterRTLUnit(LLst.Strings[LI]);
  LLst.Free;

  LDta := Copy(APcode, LX + 13, LLen - LX - 12);
  Result := inherited LoadData(LDta);

  if Result then
  begin
    // JVAL: Must be called after TPSExec.LoadData()
    FServices.Classes.BindVariables(Self);
  end;
end;

end.
