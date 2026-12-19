{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - com_dedicated and sv_master1..5 of     }
{  the server, read from its console                                           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_main.c and   }
{  sv_init.c (sv_master[], com_dedicated). Copyright (C) 1999-2005 Id          }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerHeartbeatSettings;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.CVar, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>
  ///   The settings of the heartbeat as variables of the console of the server: "dedicated" (com_dedicated) and
  ///   "sv_master1" to "sv_master5". The variables are read at every call, never copied, so a change from the console
  ///   is seen at the next heartbeat; the modified flag is the one of the variable (Cvar_Set2 sets it when the string
  ///   changes)
  /// </summary>
  TQ3ServerHeartbeatSettings = class(TInterfacedObject, IQ3HeartbeatSettings)
  strict private
    FCVars: IQ3CVarSystem;
    function MasterVariable(AIndex: Integer): TQ3CVar;
    class function MasterVariableName(AIndex: Integer): AnsiString; static;
  public
    const
      /// <summary>The name of com_dedicated</summary>
      DEDICATED_NAME: AnsiString = 'dedicated';
    /// <summary>EArgumentNilException when the variables are missing</summary>
    constructor Create(const ACVars: IQ3CVarSystem);
    /// <inheritdoc/>
    function Dedicated: Integer;
    /// <inheritdoc/>
    function MasterName(AIndex: Integer): AnsiString;
    /// <inheritdoc/>
    function MasterModified(AIndex: Integer): Boolean;
    /// <inheritdoc/>
    procedure ClearMasterModified(AIndex: Integer);
    /// <inheritdoc/>
    procedure ClearMaster(AIndex: Integer);
  end;

implementation

{ TQ3ServerHeartbeatSettings }

constructor TQ3ServerHeartbeatSettings.Create(const ACVars: IQ3CVarSystem);
begin
  inherited Create;
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FCVars := ACVars;
end;

class function TQ3ServerHeartbeatSettings.MasterVariableName(AIndex: Integer): AnsiString;
begin
  Result := AnsiString('sv_master' + IntToStr(AIndex + 1));
end;

function TQ3ServerHeartbeatSettings.MasterVariable(AIndex: Integer): TQ3CVar;
begin
  Result := FCVars.Find(MasterVariableName(AIndex));
end;

function TQ3ServerHeartbeatSettings.Dedicated: Integer;
begin
  Result := FCVars.VariableIntegerValue(DEDICATED_NAME);
end;

function TQ3ServerHeartbeatSettings.MasterName(AIndex: Integer): AnsiString;
begin
  Result := FCVars.VariableString(MasterVariableName(AIndex));
end;

function TQ3ServerHeartbeatSettings.MasterModified(AIndex: Integer): Boolean;
var
  LVariable: TQ3CVar;
begin
  LVariable := MasterVariable(AIndex);
  Result := Assigned(LVariable) and LVariable.Modified;
end;

procedure TQ3ServerHeartbeatSettings.ClearMasterModified(AIndex: Integer);
var
  LVariable: TQ3CVar;
begin
  LVariable := MasterVariable(AIndex);
  if Assigned(LVariable) then
    LVariable.Modified := False;
end;

procedure TQ3ServerHeartbeatSettings.ClearMaster(AIndex: Integer);
begin
  // Cvar_Set( sv_master[i]->name, "" )
  FCVars.Set2(MasterVariableName(AIndex), '', True);
end;

end.
