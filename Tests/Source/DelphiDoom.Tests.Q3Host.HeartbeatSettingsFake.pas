{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - com_dedicated and         }
{  sv_master1..5 (a fake that keeps them as Cvar_Set2 does)                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.HeartbeatSettingsFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>The settings of the heartbeat in memory: every variable starts modified, as after Cvar_Get</summary>
  TQ3FakeHeartbeatSettings = class(TInterfacedObject, IQ3HeartbeatSettings)
  strict private
    FDedicatedValue: Integer;
    FNames: array[0..Q3_MAX_MASTER_SERVERS - 1] of AnsiString;
    FModified: array[0..Q3_MAX_MASTER_SERVERS - 1] of Boolean;
  public
    /// <summary>sv_master1 holds master.quake3arena.com, the others are empty</summary>
    constructor Create;
    /// <summary>Sets com_dedicated</summary>
    procedure SetDedicated(AValue: Integer);
    /// <summary>Cvar_Set2: an equal value changes nothing, a different one sets modified</summary>
    procedure SetMaster(AIndex: Integer; const AName: AnsiString);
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

constructor TQ3FakeHeartbeatSettings.Create;
var
  LIndex: Integer;
begin
  inherited Create;
  FNames[0] := 'master.quake3arena.com';
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
    FModified[LIndex] := True;
end;

procedure TQ3FakeHeartbeatSettings.SetDedicated(AValue: Integer);
begin
  FDedicatedValue := AValue;
end;

procedure TQ3FakeHeartbeatSettings.SetMaster(AIndex: Integer; const AName: AnsiString);
begin
  if FNames[AIndex] = AName then
    Exit;
  FNames[AIndex] := AName;
  FModified[AIndex] := True;
end;

function TQ3FakeHeartbeatSettings.Dedicated: Integer;
begin
  Result := FDedicatedValue;
end;

function TQ3FakeHeartbeatSettings.MasterName(AIndex: Integer): AnsiString;
begin
  Result := FNames[AIndex];
end;

function TQ3FakeHeartbeatSettings.MasterModified(AIndex: Integer): Boolean;
begin
  Result := FModified[AIndex];
end;

procedure TQ3FakeHeartbeatSettings.ClearMasterModified(AIndex: Integer);
begin
  FModified[AIndex] := False;
end;

procedure TQ3FakeHeartbeatSettings.ClearMaster(AIndex: Integer);
begin
  SetMaster(AIndex, '');
end;

end.
