{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the server of the operator commands    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): client_t as     }
{  sv_ccmds.c reads it. Copyright (C) 1999-2005 Id Software, Inc. This unit    }
{  is derived from the Quake III Arena source code and is therefore available  }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerAdmin;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Server, DelphiDoom.Q3Host.ServerAdmin.Intf;

type
  /// <summary>IQ3ServerAdmin on a TQ3Server, which is not owned</summary>
  TQ3ServerAdmin = class(TInterfacedObject, IQ3ServerAdmin)
  strict private
    FServer: TQ3Server;
    FCVars: IQ3CVarSystem;
  public
    /// <summary>ACVars holds the variables of the server; EArgumentNilException when something is missing</summary>
    constructor Create(const AServer: TQ3Server; const ACVars: IQ3CVarSystem);
    /// <summary>com_sv_running</summary>
    function IsRunning: Boolean;
    /// <summary>The level that runs</summary>
    function MapName: AnsiString;
    /// <summary>sv_maxclients, at most 64</summary>
    function MaxClients: Integer;
    /// <summary>svs.time</summary>
    function Time: Integer;
    /// <summary>The slot; only the phase when it is free</summary>
    function Client(ASlot: Integer): TQ3AdminClient;
    /// <summary>Cvar_InfoString</summary>
    function InfoString(ABit: Integer): AnsiString;
    /// <summary>IQ3ServerAdmin.SectorEntityCounts</summary>
    function SectorEntityCounts: TArray<Integer>;
    /// <summary>IQ3ServerAdmin.Kick</summary>
    procedure Kick(ASlot: Integer);
    /// <summary>IQ3ServerAdmin.Broadcast</summary>
    procedure Broadcast(const AText: AnsiString);
  end;

implementation

uses
  System.Math, DelphiDoom.Q3Host.ServerSnapshots;

const
  // MAX_CLIENTS of the server
  MAX_CLIENTS = 64;

constructor TQ3ServerAdmin.Create(const AServer: TQ3Server; const ACVars: IQ3CVarSystem);
begin
  inherited Create;
  if not Assigned(AServer) then
    raise EArgumentNilException.Create('AServer');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FServer := AServer;
  FCVars := ACVars;
end;

function TQ3ServerAdmin.InfoString(ABit: Integer): AnsiString;
begin
  Result := FCVars.InfoString(ABit);
end;

function TQ3ServerAdmin.IsRunning: Boolean;
begin
  Result := FServer.IsRunning;
end;

function TQ3ServerAdmin.MapName: AnsiString;
begin
  Result := FServer.MapName;
end;

function TQ3ServerAdmin.MaxClients: Integer;
begin
  Result := Min(MAX_CLIENTS, FServer.CVarInteger('sv_maxclients'));
end;

function TQ3ServerAdmin.Time: Integer;
begin
  Result := FServer.Time;
end;

function TQ3ServerAdmin.Client(ASlot: Integer): TQ3AdminClient;
begin
  Result := Default(TQ3AdminClient);
  Result.Phase := FServer.ClientPhase[ASlot];
  if Result.Phase = TQ3ServerClientPhase.Free then
    Exit;
  Result.Name := FServer.ClientName(ASlot);
  Result.Score := FServer.ClientScore(ASlot);
  Result.Ping := FServer.ClientPing[ASlot];
  Result.QPort := FServer.ClientQPort(ASlot);
  Result.Rate := FServer.ClientRate(ASlot);
  Result.LastPacketTime := FServer.ClientLastPacketTime(ASlot);
  Result.AddressText := FServer.ClientAddressText(ASlot);
  Result.Address := FServer.ClientAddress(ASlot);
  Result.IsBot := FServer.ClientIsBot[ASlot];
  Result.IsHost := FServer.ClientIsLocal[ASlot];
  Result.Userinfo := FServer.ServerState.GetUserinfo(ASlot);
end;

function TQ3ServerAdmin.SectorEntityCounts: TArray<Integer>;
begin
  Result := FServer.SectorEntityCounts;
end;

procedure TQ3ServerAdmin.Kick(ASlot: Integer);
begin
  FServer.Kick(ASlot);
end;

procedure TQ3ServerAdmin.Broadcast(const AText: AnsiString);
begin
  FServer.Broadcast(AText);
end;

end.
