{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the IPv6 peers of the server           }
{                                                                              }
{  The server and the netchan keep the 20 byte address of 1.32 (netadr_t       }
{  without ip6). A peer that is reached over IPv6 gets, in that address, a     }
{  number of this table: the type natIp6Peer, the number in Ip, the port in    }
{  the order of the network. Written from the description of ioquake3 (its     }
{  source is not in the repository): there is no answer of the C.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PeerAddressTable;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>
  ///   The IPv6 addresses (address and scope, not the port) of the peers that sent something, each with a number
  ///   that is never used again. When the table is full the peer that was seen least recently goes (as a NAT
  ///   forgets a silent one): a client that is still playing is seen at every packet and stays; a flood of
  ///   packets with made up addresses only pushes out the made up ones. Two addresses are the same peer when
  ///   <c>TQ3NetAddressesEx.SameBase</c> says so
  /// </summary>
  TQ3PeerAddressTable = class
  strict private
    type
      TEntry = record
        Address: TQ3NetAddressEx;
        Number: Cardinal;
        LastSeen: Int64;
      end;
    var
      FByKey: TDictionary<string, Cardinal>;
      FByNumber: TDictionary<Cardinal, TEntry>;
      FCapacity: Integer;
      FNextNumber: Cardinal;
      FClock: Int64;
    class function KeyOf(const AAddress: TQ3NetAddressEx): string; static;
    procedure DropOldest;
  public
    const
      /// <summary>The peers kept at the same time</summary>
      DEFAULT_CAPACITY = 4096;
    /// <summary>ACapacity peers at most (at least 2)</summary>
    constructor Create(ACapacity: Integer = DEFAULT_CAPACITY);
    destructor Destroy; override;
    /// <summary>
    ///   The address of 1.32 of an IPv6 peer (the port in AAddress is in the order of the host): the number of the
    ///   peer is made if it is new. False for an address that is not IPv6
    /// </summary>
    function Map(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean;
    /// <summary>
    ///   The IPv6 address (port in the order of the host) behind an address <c>natIp6Peer</c>; False when the
    ///   address is another type or its peer was forgotten
    /// </summary>
    function TryResolve(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean;
    /// <summary>
    ///   NET_AdrToString of a peer: "[address]:port"; "unknown" for an address that is not a peer of the table
    /// </summary>
    function Text(const ALegacy: TQ3NetAddress): AnsiString;
    /// <summary>The peers in the table</summary>
    function Count: Integer;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetAddressEx;

resourcestring
  SUnknownPeer = 'unknown';

constructor TQ3PeerAddressTable.Create(ACapacity: Integer);
begin
  inherited Create;
  if ACapacity < 2 then
    ACapacity := 2;
  FCapacity := ACapacity;
  FByKey := TDictionary<string, Cardinal>.Create;
  FByNumber := TDictionary<Cardinal, TEntry>.Create;
end;

destructor TQ3PeerAddressTable.Destroy;
begin
  FByNumber.Free;
  FByKey.Free;
  inherited Destroy;
end;

class function TQ3PeerAddressTable.KeyOf(const AAddress: TQ3NetAddressEx): string;
var
  LIndex: Integer;
begin
  // the 16 bytes and the scope as characters: the table compares by value
  SetLength(Result, SizeOf(AAddress.Ip6) + SizeOf(AAddress.ScopeId));
  for LIndex := 0 to High(AAddress.Ip6) do
    Result[LIndex + 1] := Char(AAddress.Ip6[LIndex]);
  for LIndex := 0 to 3 do
    Result[SizeOf(AAddress.Ip6) + LIndex + 1] := Char((AAddress.ScopeId shr (LIndex * 8)) and $FF);
end;

procedure TQ3PeerAddressTable.DropOldest;
var
  LPair: TPair<Cardinal, TEntry>;
  LOldest: TEntry;
  LFound: Boolean;
begin
  LFound := False;
  LOldest := Default(TEntry);
  for LPair in FByNumber do
    if not LFound or (LPair.Value.LastSeen < LOldest.LastSeen) then
    begin
      LOldest := LPair.Value;
      LFound := True;
    end;
  if LFound then
  begin
    FByKey.Remove(KeyOf(LOldest.Address));
    FByNumber.Remove(LOldest.Number);
  end;
end;

function TQ3PeerAddressTable.Map(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean;
var
  LKey: string;
  LNumber: Cardinal;
  LEntry: TEntry;
begin
  ALegacy := Default(TQ3NetAddress);
  ALegacy.AddressType := Ord(natBad);
  Result := TQ3NetAddressesEx.TypeOf(AAddress) = naxIp6;
  if not Result then
    Exit;
  Inc(FClock);
  LKey := KeyOf(AAddress);
  if FByKey.TryGetValue(LKey, LNumber) then
  begin
    LEntry := FByNumber[LNumber];
    LEntry.LastSeen := FClock;
    FByNumber[LNumber] := LEntry;
  end
  else
  begin
    if FByNumber.Count >= FCapacity then
      DropOldest;
    // 0 is never a number: an address with all zero bytes is a "no peer"
    Inc(FNextNumber);
    if FNextNumber = 0 then
      Inc(FNextNumber);
    LNumber := FNextNumber;
    LEntry.Address := AAddress;
    LEntry.Address.Port := 0;
    LEntry.Number := LNumber;
    LEntry.LastSeen := FClock;
    FByKey.Add(LKey, LNumber);
    FByNumber.Add(LNumber, LEntry);
  end;
  ALegacy.AddressType := Ord(natIp6Peer);
  ALegacy.Ip[0] := Byte(LNumber);
  ALegacy.Ip[1] := Byte(LNumber shr 8);
  ALegacy.Ip[2] := Byte(LNumber shr 16);
  ALegacy.Ip[3] := Byte(LNumber shr 24);
  ALegacy.Port := Swap(AAddress.Port);
end;

function TQ3PeerAddressTable.TryResolve(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean;
var
  LNumber: Cardinal;
  LEntry: TEntry;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxBad);
  Result := ALegacy.AddressType = Ord(natIp6Peer);
  if not Result then
    Exit;
  LNumber := Cardinal(ALegacy.Ip[0]) or (Cardinal(ALegacy.Ip[1]) shl 8) or (Cardinal(ALegacy.Ip[2]) shl 16) or
    (Cardinal(ALegacy.Ip[3]) shl 24);
  Result := FByNumber.TryGetValue(LNumber, LEntry);
  if not Result then
    Exit;
  AAddress := LEntry.Address;
  AAddress.Port := Swap(ALegacy.Port);
end;

function TQ3PeerAddressTable.Text(const ALegacy: TQ3NetAddress): AnsiString;
var
  LAddress: TQ3NetAddressEx;
begin
  if TryResolve(ALegacy, LAddress) then
    Result := TQ3NetAddressesEx.ToText(LAddress)
  else
    Result := AnsiString(SUnknownPeer);
end;

function TQ3PeerAddressTable.Count: Integer;
begin
  Result := FByNumber.Count;
end;

end.
