{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the heartbeat of an ioquake3 server    }
{  to the master servers                                                       }
{                                                                              }
{  Port of SV_MasterHeartbeat and SV_MasterShutdown (code/server/sv_main.c)    }
{  and SV_Heartbeat_f (code/server/sv_ccmds.c) of ioquake3. Based on the       }
{  ioquake3 source code (https://ioquake3.org), itself based on the Quake III  }
{  Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc. and the    }
{  ioquake3 contributors. This unit is derived from that source and is         }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.MasterHeartbeat.Ioquake3;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: svs.time, nextHeartbeatTime and masterResolveTime are 32 bit ints of the C.

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.MasterHeartbeat.Intf,
  DelphiDoom.Q3Host.MasterAddress.Types, DelphiDoom.Q3Host.NetStringToAdr;

type
  /// <summary>What the heartbeat of ioquake3 reads and calls</summary>
  TQ3Ioq3HeartbeatSettings = record
    /// <summary>com_dedicated and sv_master1..5 with their modified flag</summary>
    Settings: IQ3HeartbeatSettings;
    /// <summary>Cvar_VariableIntegerValue( "net_enabled" ): bit 1 IPv4, bit 2 IPv6 (0 without the variable)</summary>
    NetEnabled: TFunc<Integer>;
    /// <summary>
    ///   com_gamename: "Quake3Arena" (any case) is the master protocol of Quake III, else dpmaster. Not read with
    ///   Heartbeat and Flatline
    /// </summary>
    GameName: TFunc<AnsiString>;
    /// <summary>
    ///   The engine of OpenArena 0.8.8 (protocols 70 and 71): no com_gamename, the text of the heartbeat is the
    ///   variable sv_heartbeat and the one of the shutdown sv_flatline (the names and "Resolving %s (IPv4)" are in
    ///   the strings of its oa_ded.exe; its source is not in Reference). nil (both): the rule of com_gamename
    /// </summary>
    Heartbeat: TFunc<AnsiString>;
    Flatline: TFunc<AnsiString>;
    /// <summary>Sys_StringToAdr of the host of a master name, in the family naxIp or naxIp6</summary>
    Resolve: TQ3SystemAddressResolve;
    /// <summary>NET_OutOfBandPrint( NS_SERVER, address, text ); the answer is not read (the C has none)</summary>
    Send: TQ3MasterAddressSend;
    /// <summary>Com_Printf</summary>
    Print: TProc<AnsiString>;
  end;

  /// <summary>
  ///   The heartbeat of a dedicated internet server of ioquake3 (com_dedicated 2 and net_enabled with IPv4 or IPv6) to
  ///   sv_master1..5, byte for byte as the real sv_main.c of ioquake3 (Tools\Verifica\295\hbgen295.c,
  ///   Tests\Data\Q3Host\heartbeat-ioq3.golden.txt): every 300 seconds, "heartbeat DarkPlaces" (or "heartbeat
  ///   QuakeArena-1" when com_gamename is Quake3Arena) to the IPv4 and to the IPv6 address of each master; a name is
  ///   resolved again when its variable changes or 24 hours after the last time; the port written in the name is
  ///   kept (PORT_MASTER when there is none); a name without addresses is skipped, not erased. ioquake3 (1.36) has
  ///   no "flatline": its shutdown sends the same heartbeat twice; the engine of OpenArena has one (sv_flatline,
  ///   TQ3Ioq3HeartbeatSettings.Flatline)
  /// </summary>
  // stile-ok: S05 record dei parametri usato solo da questa classe
  TQ3Ioq3MasterHeartbeat = class(TInterfacedObject, IQ3MasterHeartbeat)
  strict private
    const
      HEARTBEAT_MSEC = 300 * 1000;
      MASTERDNS_MSEC = 24 * 60 * 60 * 1000;
      HEARTBEAT_FOR_MASTER = 'DarkPlaces';
      LEGACY_MASTER_GAMENAME = 'Quake3Arena';
      LEGACY_HEARTBEAT_FOR_MASTER = 'QuakeArena-1';
      PORT_MASTER = 27950;
      NET_ENABLEV4 = $01;
      NET_ENABLEV6 = $02;
    type
      TFamilyAddresses = array[0..1] of TQ3NetAddressEx;
    var
      FSettings: TQ3Ioq3HeartbeatSettings;
      FNextHeartbeatTime: Integer;
      FMasterResolveTime: array[0..Q3_MAX_MASTER_SERVERS - 1] of Integer;
      // static in the C: [2] for v4 and v6 address for the same address string; NA_BAD (0) at the start
      FAddresses: array[0..Q3_MAX_MASTER_SERVERS - 1] of TFamilyAddresses;
    procedure ResolveFamily(AIndex, AFamilyIndex: Integer; const AName: AnsiString);
    procedure Beat(ATime: Integer; const AMessage: AnsiString);
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ASettings: TQ3Ioq3HeartbeatSettings);
    /// <summary>SV_MasterHeartbeat( HEARTBEAT_FOR_MASTER ): ATime is svs.time</summary>
    procedure Frame(ATime: Integer);
    /// <summary>SV_MasterShutdown: two heartbeats now, whatever the time</summary>
    procedure Shutdown(ATime: Integer);
    /// <summary>SV_Heartbeat_f: the next frame sends</summary>
    procedure Request;
    /// <summary>svs.nextHeartbeatTime</summary>
    function NextHeartbeatTime: Integer;
    /// <summary>svs.masterResolveTime[AIndex]: when the name of sv_master1 + AIndex is resolved again</summary>
    function MasterResolveTime(AIndex: Integer): Integer;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetAddressEx;

constructor TQ3Ioq3MasterHeartbeat.Create(const ASettings: TQ3Ioq3HeartbeatSettings);
var
  LIndex: Integer;
begin
  inherited Create;
  if not Assigned(ASettings.Settings) then
    raise EArgumentNilException.Create('ASettings.Settings');
  if not Assigned(ASettings.NetEnabled) then
    raise EArgumentNilException.Create('ASettings.NetEnabled');
  if not Assigned(ASettings.GameName) and not (Assigned(ASettings.Heartbeat) and Assigned(ASettings.Flatline)) then
    raise EArgumentNilException.Create('ASettings.GameName');
  if not Assigned(ASettings.Resolve) then
    raise EArgumentNilException.Create('ASettings.Resolve');
  if not Assigned(ASettings.Send) then
    raise EArgumentNilException.Create('ASettings.Send');
  if not Assigned(ASettings.Print) then
    raise EArgumentNilException.Create('ASettings.Print');
  FSettings := ASettings;
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
  begin
    FAddresses[LIndex][0] := TQ3NetAddressesEx.OfType(naxBad);
    FAddresses[LIndex][1] := TQ3NetAddressesEx.OfType(naxBad);
  end;
end;

procedure TQ3Ioq3MasterHeartbeat.Request;
begin
  FNextHeartbeatTime := -9999999;
end;

function TQ3Ioq3MasterHeartbeat.NextHeartbeatTime: Integer;
begin
  Result := FNextHeartbeatTime;
end;

function TQ3Ioq3MasterHeartbeat.MasterResolveTime(AIndex: Integer): Integer;
begin
  Result := FMasterResolveTime[AIndex];
end;

// one family of a master: res == 2 is a name without a port, which gets the port of the masters
procedure TQ3Ioq3MasterHeartbeat.ResolveFamily(AIndex, AFamilyIndex: Integer; const AName: AnsiString);
const
  FAMILIES: array[0..1] of TQ3NetAddressExType = (naxIp, naxIp6);
  FAMILY_NAMES: array[0..1] of string = ('IPv4', 'IPv6');
var
  LResult: Integer;
begin
  FSettings.Print(AnsiString(Format('Resolving %s (%s)'#10, [string(AName), FAMILY_NAMES[AFamilyIndex]])));
  LResult := TQ3NetStringToAdr.Resolve(AName, FAMILIES[AFamilyIndex], FSettings.Resolve,
    FAddresses[AIndex][AFamilyIndex]);
  if LResult = TQ3NetStringToAdr.FOUND_WITHOUT_PORT then
    // if no port was specified, use the default master port
    FAddresses[AIndex][AFamilyIndex].Port := PORT_MASTER;
  if LResult <> TQ3NetStringToAdr.NOT_FOUND then
    FSettings.Print(AnsiString(Format('%s resolved to %s'#10, [string(AName),
      string(TQ3NetAddressesEx.ToText(FAddresses[AIndex][AFamilyIndex]))])))
  else
    FSettings.Print(AnsiString(Format('%s has no %s address.'#10, [string(AName), FAMILY_NAMES[AFamilyIndex]])));
end;

procedure TQ3Ioq3MasterHeartbeat.Beat(ATime: Integer; const AMessage: AnsiString);
var
  LIndex, LNetEnabled: Integer;
  LName, LMessage, LText: AnsiString;
begin
  LNetEnabled := FSettings.NetEnabled();
  // "dedicated 1" is for lan play, "dedicated 2" is for inet public play
  if (FSettings.Settings.Dedicated <> 2) or (LNetEnabled and (NET_ENABLEV4 or NET_ENABLEV6) = 0) then
    Exit;
  // if not time yet, don't send anything
  if ATime < FNextHeartbeatTime then
    Exit;
  LMessage := AMessage;
  if not Assigned(FSettings.Heartbeat) and SameText(string(FSettings.GameName()), LEGACY_MASTER_GAMENAME) then
    LMessage := LEGACY_HEARTBEAT_FOR_MASTER;
  FNextHeartbeatTime := ATime + HEARTBEAT_MSEC;
  // send to group masters
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
  begin
    LName := FSettings.Settings.MasterName(LIndex);
    if LName = '' then
      Continue;
    // see if we haven't already resolved the name or if it's been over 24 hours
    if FSettings.Settings.MasterModified(LIndex) or (ATime > FMasterResolveTime[LIndex]) then
    begin
      FSettings.Settings.ClearMasterModified(LIndex);
      FMasterResolveTime[LIndex] := ATime + MASTERDNS_MSEC;
      if LNetEnabled and NET_ENABLEV4 <> 0 then
        ResolveFamily(LIndex, 0, LName);
      if LNetEnabled and NET_ENABLEV6 <> 0 then
        ResolveFamily(LIndex, 1, LName);
    end;
    if (TQ3NetAddressesEx.TypeOf(FAddresses[LIndex][0]) = naxBad) and
      (TQ3NetAddressesEx.TypeOf(FAddresses[LIndex][1]) = naxBad) then
      Continue;
    FSettings.Print(AnsiString('Sending heartbeat to ' + string(LName) + #10));
    // this command should be changed if the server info / status format ever incompatably changes
    LText := 'heartbeat ' + LMessage + #10;
    if TQ3NetAddressesEx.TypeOf(FAddresses[LIndex][0]) <> naxBad then
      FSettings.Send(FAddresses[LIndex][0], LText);
    if TQ3NetAddressesEx.TypeOf(FAddresses[LIndex][1]) <> naxBad then
      FSettings.Send(FAddresses[LIndex][1], LText);
  end;
end;

procedure TQ3Ioq3MasterHeartbeat.Frame(ATime: Integer);
begin
  if Assigned(FSettings.Heartbeat) then
    Beat(ATime, FSettings.Heartbeat())
  else
    Beat(ATime, HEARTBEAT_FOR_MASTER);
end;

procedure TQ3Ioq3MasterHeartbeat.Shutdown(ATime: Integer);
var
  LMessage: AnsiString;
begin
  if Assigned(FSettings.Flatline) then
    LMessage := FSettings.Flatline()
  else
    LMessage := HEARTBEAT_FOR_MASTER;
  // send a heartbeat right now
  FNextHeartbeatTime := -9999;
  Beat(ATime, LMessage);
  // send it again to minimize chance of drops
  FNextHeartbeatTime := -9999;
  Beat(ATime, LMessage);
end;

end.
