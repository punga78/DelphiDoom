{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the ping queue of the client           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c       }
{  (CL_GetFreePing, CL_Ping_f, CL_ServerInfoPacket, CL_GetPing, CL_ClearPing, }
{  CL_GetPingInfo, CL_GetPingQueueCount). Copyright (C) 1999-2005 Id           }
{  Software, Inc. This unit is derived from the Quake III Arena source code    }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.UiPingList;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the times are 32 bit ints of the C.

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.UiNetAddress;

type
  /// <summary>ping_t: a server that was asked how far it is</summary>
  TQ3Ping = record
    Used: Boolean;
    Address: TQ3NetAddress;
    Start: Integer;
    /// <summary>The milliseconds of the answer, 0 while there is none</summary>
    Time: Integer;
    Info: AnsiString;
  end;

  /// <summary>cl_pinglist: the 32 pings the menus of the server browser wait for</summary>
  // stile-ok: S05 record di uno slot usato solo da questa classe
  TQ3PingList = class
  public
    const
      /// <summary>MAX_PINGREQUESTS: the slots of the queue</summary>
      MAX_PINGREQUESTS = 32;
  strict private
    const
      // a ping that waits less than this, or is not read yet, keeps its slot
      KEEP_MILLISECONDS = 500;
      MIN_MAX_PING = 100;
    var
      FPings: array[0..MAX_PINGREQUESTS - 1] of TQ3Ping;
      FNow: TFunc<Integer>;
      FMaxPing: TFunc<Integer>;
    function FreeSlot: Integer;
    class function Valid(AIndex: Integer): Boolean; static;
  public
    /// <summary>ANow is cls.realtime; AMaxPing is cl_maxPing</summary>
    constructor Create(const ANow, AMaxPing: TFunc<Integer>);
    /// <summary>CL_Ping_f: a slot for a ping that is being sent</summary>
    procedure Add(const AAddress: TQ3NetAddress);
    /// <summary>
    ///   CL_UpdateVisiblePings_f: a ping in the first free slot; nothing is thrown out, False when all are in use
    /// </summary>
    function AddIfFree(const AAddress: TQ3NetAddress): Boolean;
    /// <summary>True when a ping to the address is in the queue</summary>
    function Contains(const AAddress: TQ3NetAddress): Boolean;
    /// <summary>
    ///   CL_ServerInfoPacket: True when a ping was waiting for the address; its time is in ATime and the info
    ///   (with "nettype") is kept
    /// </summary>
    function Answer(const AFrom: TQ3NetAddress; const AInfo: AnsiString; out ATime: Integer): Boolean;
    /// <summary>CL_ClearPing; an index outside the queue does nothing</summary>
    procedure Clear(AIndex: Integer);
    /// <summary>
    ///   CL_GetPing: the slot; ATime is 0 while the answer may still come. False for an empty slot
    /// </summary>
    function TryGet(AIndex: Integer; out APing: TQ3Ping; out ATime: Integer): Boolean;
    /// <summary>CL_GetPingInfo ("" for an empty slot)</summary>
    function Info(AIndex: Integer): AnsiString;
    /// <summary>CL_GetPingQueueCount: the slots in use</summary>
    function Count: Integer;
  end;

implementation

uses
  DelphiDoom.Net.Q3.InfoString;

constructor TQ3PingList.Create(const ANow, AMaxPing: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(ANow) then
    raise EArgumentNilException.Create('ANow');
  if not Assigned(AMaxPing) then
    raise EArgumentNilException.Create('AMaxPing');
  FNow := ANow;
  FMaxPing := AMaxPing;
end;

class function TQ3PingList.Valid(AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < MAX_PINGREQUESTS);
end;

// CL_GetFreePing: a free slot, or one whose ping is over, or the oldest
function TQ3PingList.FreeSlot: Integer;
var
  LIndex, LAge, LOldest: Integer;
begin
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
  begin
    if FPings[LIndex].Used then
    begin
      if FPings[LIndex].Time = 0 then
      begin
        if FNow() - FPings[LIndex].Start < KEEP_MILLISECONDS then
          Continue;
      end
      else if FPings[LIndex].Time < KEEP_MILLISECONDS then
        Continue;
    end;
    Exit(LIndex);
  end;
  Result := 0;
  LOldest := Low(Integer);
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
  begin
    LAge := FNow() - FPings[LIndex].Start;
    if LAge > LOldest then
    begin
      LOldest := LAge;
      Result := LIndex;
    end;
  end;
end;

procedure TQ3PingList.Add(const AAddress: TQ3NetAddress);
var
  LSlot: Integer;
begin
  LSlot := FreeSlot;
  FPings[LSlot] := Default(TQ3Ping);
  FPings[LSlot].Used := True;
  FPings[LSlot].Address := AAddress;
  FPings[LSlot].Start := FNow();
end;

function TQ3PingList.AddIfFree(const AAddress: TQ3NetAddress): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
    if not FPings[LIndex].Used then
    begin
      FPings[LIndex] := Default(TQ3Ping);
      FPings[LIndex].Used := True;
      FPings[LIndex].Address := AAddress;
      FPings[LIndex].Start := FNow();
      Exit(True);
    end;
  Result := False;
end;

function TQ3PingList.Contains(const AAddress: TQ3NetAddress): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
    if FPings[LIndex].Used and TQ3NetAddresses.Same(AAddress, FPings[LIndex].Address) then
      Exit(True);
  Result := False;
end;

function TQ3PingList.Answer(const AFrom: TQ3NetAddress; const AInfo: AnsiString; out ATime: Integer): Boolean;
var
  LIndex: Integer;
  LType: AnsiString;
begin
  ATime := 0;
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
    if FPings[LIndex].Used and (FPings[LIndex].Time = 0) and TQ3NetAddresses.Same(AFrom, FPings[LIndex].Address) then
    begin
      ATime := FNow() - FPings[LIndex].Start + 1;
      FPings[LIndex].Time := ATime;
      FPings[LIndex].Info := AInfo;
      // 1 udp, 2 ipx: the names of the menus. IPv6 is udp too: the menus of 1.32 have no third name
      LType := '0';
      if AFrom.AddressType in [NaBroadcast, NaIp, NaIp6] then
        LType := '1';
      TQ3InfoString.SetValueForKey(FPings[LIndex].Info, 'nettype', LType);
      Exit(True);
    end;
  Result := False;
end;

procedure TQ3PingList.Clear(AIndex: Integer);
begin
  if Valid(AIndex) then
    FPings[AIndex].Used := False;
end;

function TQ3PingList.TryGet(AIndex: Integer; out APing: TQ3Ping; out ATime: Integer): Boolean;
var
  LMaxPing: Integer;
begin
  APing := Default(TQ3Ping);
  ATime := 0;
  Result := Valid(AIndex) and FPings[AIndex].Used;
  if not Result then
    Exit;
  APing := FPings[AIndex];
  ATime := APing.Time;
  if ATime = 0 then
  begin
    // check for timeout
    ATime := FNow() - APing.Start;
    LMaxPing := FMaxPing();
    if LMaxPing < MIN_MAX_PING then
      LMaxPing := MIN_MAX_PING;
    if ATime < LMaxPing then
      ATime := 0;
  end;
end;

function TQ3PingList.Info(AIndex: Integer): AnsiString;
begin
  Result := '';
  if Valid(AIndex) and FPings[AIndex].Used then
    Result := FPings[AIndex].Info;
end;

function TQ3PingList.Count: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to MAX_PINGREQUESTS - 1 do
    if FPings[LIndex].Used then
      Inc(Result);
end;

end.
