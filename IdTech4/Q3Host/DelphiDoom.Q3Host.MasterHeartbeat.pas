{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the heartbeat of the server to the     }
{  master servers                                                              }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_main.c       }
{  (SV_MasterHeartbeat, SV_MasterShutdown) and sv_ccmds.c (SV_Heartbeat_f).    }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.MasterHeartbeat;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: svs.time and nextHeartbeatTime are 32 bit ints of the C that may wrap.

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  /// <summary>
  ///   The heartbeat of a dedicated internet server (com_dedicated 2) of 1.32 to sv_master1..5: "heartbeat
  ///   QuakeArena-1" every 300 seconds of server time, when asked (Request) and twice at the shutdown. Byte for byte
  ///   as the real sv_main.c (Tools\Verifica\254\hbgen.c, Tests\Data\Q3Host\heartbeat.golden.txt). Names are resolved
  ///   by the resolver the owner gives, only when the variable changed; a name that does not resolve is erased. Kept
  ///   defects of the C: the port written in a master name is ignored (strstr( ":", name ) has its arguments swapped,
  ///   so only the name ":" keeps its port), and the port is printed as a signed short. 1.32 has no IPv6: the
  ///   heartbeat of ioquake3, with its two families, is TQ3Ioq3MasterHeartbeat
  /// </summary>
  TQ3MasterHeartbeat = class(TInterfacedObject, IQ3MasterHeartbeat)
  strict private
    const
      HEARTBEAT_MSEC = 300 * 1000;
      HEARTBEAT_GAME = 'QuakeArena-1';
      PORT_MASTER = 27950;
    var
      FSettings: IQ3HeartbeatSettings;
      FResolver: IQ3MasterResolver;
      FSend: TQ3HeartbeatSend;
      FPrint: TProc<AnsiString>;
      FNextHeartbeatTime: Integer;
      // static in the C: the resolved addresses stay between two calls
      FAddresses: array[0..Q3_MAX_MASTER_SERVERS - 1] of TQ3NetAddress;
    function ResolveMaster(AIndex: Integer; const AName: AnsiString): Boolean;
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ASettings: IQ3HeartbeatSettings; const AResolver: IQ3MasterResolver;
      const ASend: TQ3HeartbeatSend; const APrint: TProc<AnsiString>);
    /// <summary>SV_MasterHeartbeat: ATime is svs.time</summary>
    procedure Frame(ATime: Integer);
    /// <summary>SV_MasterShutdown: two heartbeats now, whatever the time</summary>
    procedure Shutdown(ATime: Integer);
    /// <summary>
    ///   SV_Heartbeat_f: the next frame sends. The C calls it when a map is spawned, when a client connects to an empty
    ///   server (SV_DirectConnect) and when one leaves (SV_DropClient)
    /// </summary>
    procedure Request;
    /// <summary>svs.nextHeartbeatTime</summary>
    function NextHeartbeatTime: Integer;
  end;

implementation

constructor TQ3MasterHeartbeat.Create(const ASettings: IQ3HeartbeatSettings; const AResolver: IQ3MasterResolver;
  const ASend: TQ3HeartbeatSend; const APrint: TProc<AnsiString>);
begin
  inherited Create;
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create('ASettings');
  if not Assigned(AResolver) then
    raise EArgumentNilException.Create('AResolver');
  if not Assigned(ASend) then
    raise EArgumentNilException.Create('ASend');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FSettings := ASettings;
  FResolver := AResolver;
  FSend := ASend;
  FPrint := APrint;
end;

procedure TQ3MasterHeartbeat.Request;
begin
  FNextHeartbeatTime := -9999999;
end;

function TQ3MasterHeartbeat.NextHeartbeatTime: Integer;
begin
  Result := FNextHeartbeatTime;
end;

// the address of one master; False (and the cvar is erased) when the name has none
function TQ3MasterHeartbeat.ResolveMaster(AIndex: Integer; const AName: AnsiString): Boolean;
var
  LPort: SmallInt;
begin
  FPrint(AnsiString('Resolving ' + string(AName) + #10));
  Result := FResolver.Resolve(AName, FAddresses[AIndex]);
  if not Result then
  begin
    // if the address failed to resolve, clear it so we don't take repeated dns hits
    FPrint(AnsiString('Couldn''t resolve address: ' + string(AName) + #10));
    FSettings.ClearMaster(AIndex);
    FSettings.ClearMasterModified(AIndex);
    Exit;
  end;
  // strstr( ":", name ) of the C: not null only for the name ":" itself
  if AName <> ':' then
    FAddresses[AIndex].Port := Swap(Word(PORT_MASTER));
  LPort := SmallInt(Swap(FAddresses[AIndex].Port));
  FPrint(AnsiString(Format('%s resolved to %d.%d.%d.%d:%d'#10, [string(AName), FAddresses[AIndex].Ip[0],
    FAddresses[AIndex].Ip[1], FAddresses[AIndex].Ip[2], FAddresses[AIndex].Ip[3], LPort])));
end;

procedure TQ3MasterHeartbeat.Frame(ATime: Integer);
var
  LIndex: Integer;
  LName: AnsiString;
begin
  // "dedicated 1" is for lan play, "dedicated 2" is for inet public play
  if FSettings.Dedicated <> 2 then
    Exit;
  // if not time yet, don't send anything
  if ATime < FNextHeartbeatTime then
    Exit;
  FNextHeartbeatTime := ATime + HEARTBEAT_MSEC;
  // send to group masters
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
  begin
    LName := FSettings.MasterName(LIndex);
    if LName = '' then
      Continue;
    // resolving only when the variable changed
    if FSettings.MasterModified(LIndex) then
    begin
      FSettings.ClearMasterModified(LIndex);
      if not ResolveMaster(LIndex, LName) then
        Continue;
    end;
    FPrint(AnsiString('Sending heartbeat to ' + string(LName) + #10));
    // this command should be changed if the server info / status format ever incompatably changes
    FSend(FAddresses[LIndex], AnsiString('heartbeat ' + HEARTBEAT_GAME + #10));
  end;
end;

procedure TQ3MasterHeartbeat.Shutdown(ATime: Integer);
begin
  // send a heartbeat right now
  FNextHeartbeatTime := -9999;
  Frame(ATime);
  // send it again to minimize chance of drops
  FNextHeartbeatTime := -9999;
  Frame(ATime);
end;

end.
