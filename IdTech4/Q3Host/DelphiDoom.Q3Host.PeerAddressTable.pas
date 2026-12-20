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
  ///   The IPv6 addresses (address and scope, not the port) of the peers that sent something, each with a number of
  ///   32 bits. A peer that the server pins (a connected client) never leaves the table until it is released. When
  ///   the table is full a new address pushes out the peer that was seen least recently among those that are not
  ///   pinned (as a NAT forgets a silent one); when every peer is pinned the new address is not mapped and its
  ///   datagram is dropped. A flood of packets with made up addresses therefore only pushes out made up addresses
  ///   and the peers nobody pinned. Every operation costs the same whatever the size of the table. Two addresses are
  ///   the same peer when <c>TQ3NetAddressesEx.SameBase</c> says so
  /// </summary>
  TQ3PeerAddressTable = class
  strict private
    const
      NO_NODE = -1;
    type
      // the 16 bytes and the scope: the dictionary compares and hashes them as bytes
      TPeerKey = packed record
        Ip6: array[0..15] of Byte;
        ScopeId: Cardinal;
      end;
      TNode = record
        Key: TPeerKey;
        Address: TQ3NetAddressEx;
        Number: Cardinal;
        Pins: Integer;
        Previous: Integer;
        Next: Integer;
      end;
    var
      FNodes: TArray<TNode>;
      FByKey: TDictionary<TPeerKey, Integer>;
      FByNumber: TDictionary<Cardinal, Integer>;
      // the peers that are not pinned, from the one seen least recently (FOldest) to the last one seen (FNewest)
      FOldest: Integer;
      FNewest: Integer;
      // the nodes that hold no peer, linked by Next
      FFree: Integer;
      FCount: Integer;
      FPinnedCount: Integer;
      FCounter: UInt64;
      FOperations: Int64;
    class function KeyOf(const AAddress: TQ3NetAddressEx): TPeerKey; static;
    class function NumberOf(const ALegacy: TQ3NetAddress): Cardinal; static;
    procedure Unlink(ANode: Integer);
    procedure LinkNewest(ANode: Integer);
    function TakeNode(out ANode: Integer): Boolean;
    function NextNumber: Cardinal;
    function TryFindNode(const ALegacy: TQ3NetAddress; out ANode: Integer): Boolean;
  public
    const
      /// <summary>The peers kept at the same time</summary>
      DEFAULT_CAPACITY = 4096;
    /// <summary>ACapacity peers at most (at least 2)</summary>
    constructor Create(ACapacity: Integer = DEFAULT_CAPACITY);
    destructor Destroy; override;
    /// <summary>
    ///   The address of 1.32 of an IPv6 peer (the port in AAddress is in the order of the host): the number of the
    ///   peer is made if it is new. False for an address that is not IPv6, and for a new address when every peer of
    ///   the full table is pinned (nothing is allocated)
    /// </summary>
    function Map(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean;
    /// <summary>
    ///   The IPv6 address (port in the order of the host) behind an address <c>natIp6Peer</c>; False when the
    ///   address is another type or its peer was forgotten
    /// </summary>
    function TryResolve(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean;
    /// <summary>
    ///   The peer of the address stays in the table until it is released as many times as it was pinned (two clients
    ///   behind one address are one peer). Nothing for an address that is not a peer of the table
    /// </summary>
    procedure Pin(const ALegacy: TQ3NetAddress);
    /// <summary>
    ///   One pin of the peer goes; with the last one the peer may leave the table again, as the peer seen last.
    ///   Nothing for a peer that is not pinned or not in the table
    /// </summary>
    procedure Release(const ALegacy: TQ3NetAddress);
    /// <summary>
    ///   NET_AdrToString of a peer: "[address]:port"; "unknown" for an address that is not a peer of the table
    /// </summary>
    function Text(const ALegacy: TQ3NetAddress): AnsiString;
    /// <summary>The peers in the table</summary>
    function Count: Integer;
    /// <summary>The peers in the table that are pinned</summary>
    function PinnedCount: Integer;
    /// <summary>
    ///   The peers looked at to choose the one that leaves, since the table was made: one for each peer pushed out
    ///   (the tests measure the cost this way)
    /// </summary>
    function Operations: Int64;
    /// <summary>
    ///   The counter of the numbers goes on as if ACount addresses had come and gone (a test reaches the end of the
    ///   32 bits of the number this way)
    /// </summary>
    procedure SkipNumbers(ACount: UInt64);
  end;

implementation

uses
  DelphiDoom.Q3Host.NetAddressEx;

resourcestring
  SUnknownPeer = 'unknown';

constructor TQ3PeerAddressTable.Create(ACapacity: Integer);
var
  LIndex: Integer;
begin
  inherited Create;
  if ACapacity < 2 then
    ACapacity := 2;
  SetLength(FNodes, ACapacity);
  for LIndex := 0 to ACapacity - 1 do
    if LIndex < ACapacity - 1 then
      FNodes[LIndex].Next := LIndex + 1
    else
      FNodes[LIndex].Next := NO_NODE;
  FFree := 0;
  FOldest := NO_NODE;
  FNewest := NO_NODE;
  FByKey := TDictionary<TPeerKey, Integer>.Create(ACapacity);
  FByNumber := TDictionary<Cardinal, Integer>.Create(ACapacity);
end;

destructor TQ3PeerAddressTable.Destroy;
begin
  FByNumber.Free;
  FByKey.Free;
  inherited Destroy;
end;

class function TQ3PeerAddressTable.KeyOf(const AAddress: TQ3NetAddressEx): TPeerKey;
begin
  Move(AAddress.Ip6[0], Result.Ip6[0], SizeOf(Result.Ip6));
  Result.ScopeId := AAddress.ScopeId;
end;

class function TQ3PeerAddressTable.NumberOf(const ALegacy: TQ3NetAddress): Cardinal;
begin
  Result := Cardinal(ALegacy.Ip[0]) or (Cardinal(ALegacy.Ip[1]) shl 8) or (Cardinal(ALegacy.Ip[2]) shl 16) or
    (Cardinal(ALegacy.Ip[3]) shl 24);
end;

procedure TQ3PeerAddressTable.Unlink(ANode: Integer);
begin
  if FNodes[ANode].Previous <> NO_NODE then
    FNodes[FNodes[ANode].Previous].Next := FNodes[ANode].Next
  else
    FOldest := FNodes[ANode].Next;
  if FNodes[ANode].Next <> NO_NODE then
    FNodes[FNodes[ANode].Next].Previous := FNodes[ANode].Previous
  else
    FNewest := FNodes[ANode].Previous;
  FNodes[ANode].Previous := NO_NODE;
  FNodes[ANode].Next := NO_NODE;
end;

procedure TQ3PeerAddressTable.LinkNewest(ANode: Integer);
begin
  FNodes[ANode].Previous := FNewest;
  FNodes[ANode].Next := NO_NODE;
  if FNewest <> NO_NODE then
    FNodes[FNewest].Next := ANode
  else
    FOldest := ANode;
  FNewest := ANode;
end;

// a node for a new peer: a free one, or the one of the peer not pinned that was seen least recently
function TQ3PeerAddressTable.TakeNode(out ANode: Integer): Boolean;
begin
  ANode := FFree;
  if ANode <> NO_NODE then
  begin
    FFree := FNodes[ANode].Next;
    Exit(True);
  end;
  ANode := FOldest;
  Result := ANode <> NO_NODE;
  if not Result then
    Exit;
  Inc(FOperations);
  Unlink(ANode);
  FByKey.Remove(FNodes[ANode].Key);
  FByNumber.Remove(FNodes[ANode].Number);
  Dec(FCount);
end;

// the Ip of the address has 32 bits: after 2^32 numbers they come round again, and a number that a peer of the table
// still has is skipped, so two peers never share one (0 is never a number: an address of zero bytes is "no peer")
function TQ3PeerAddressTable.NextNumber: Cardinal;
begin
  repeat
    Inc(FCounter);
    Result := Cardinal(FCounter and $FFFFFFFF);
  until (Result <> 0) and not FByNumber.ContainsKey(Result);
end;

function TQ3PeerAddressTable.TryFindNode(const ALegacy: TQ3NetAddress; out ANode: Integer): Boolean;
begin
  ANode := NO_NODE;
  Result := (ALegacy.AddressType = Ord(natIp6Peer)) and FByNumber.TryGetValue(NumberOf(ALegacy), ANode);
end;

function TQ3PeerAddressTable.Map(const AAddress: TQ3NetAddressEx; out ALegacy: TQ3NetAddress): Boolean;
var
  LKey: TPeerKey;
  LNode: Integer;
  LNumber: Cardinal;
begin
  ALegacy := Default(TQ3NetAddress);
  ALegacy.AddressType := Ord(natBad);
  Result := TQ3NetAddressesEx.TypeOf(AAddress) = naxIp6;
  if not Result then
    Exit;
  LKey := KeyOf(AAddress);
  if FByKey.TryGetValue(LKey, LNode) then
  begin
    // a pinned peer is not in the list of those that can leave
    if FNodes[LNode].Pins = 0 then
    begin
      Unlink(LNode);
      LinkNewest(LNode);
    end;
  end
  else
  begin
    Result := TakeNode(LNode);
    if not Result then
      Exit;
    LNumber := NextNumber;
    FNodes[LNode].Key := LKey;
    FNodes[LNode].Address := AAddress;
    FNodes[LNode].Address.Port := 0;
    FNodes[LNode].Number := LNumber;
    FNodes[LNode].Pins := 0;
    // both maps or neither: an address must never be left with a number of another peer
    FByNumber.Add(LNumber, LNode);
    try
      FByKey.Add(LKey, LNode);
    except
      FByNumber.Remove(LNumber);
      FNodes[LNode].Next := FFree;
      FFree := LNode;
      raise;
    end;
    LinkNewest(LNode);
    Inc(FCount);
  end;
  LNumber := FNodes[LNode].Number;
  ALegacy.AddressType := Ord(natIp6Peer);
  ALegacy.Ip[0] := Byte(LNumber);
  ALegacy.Ip[1] := Byte(LNumber shr 8);
  ALegacy.Ip[2] := Byte(LNumber shr 16);
  ALegacy.Ip[3] := Byte(LNumber shr 24);
  ALegacy.Port := Swap(AAddress.Port);
end;

function TQ3PeerAddressTable.TryResolve(const ALegacy: TQ3NetAddress; out AAddress: TQ3NetAddressEx): Boolean;
var
  LNode: Integer;
begin
  AAddress := TQ3NetAddressesEx.OfType(naxBad);
  Result := TryFindNode(ALegacy, LNode);
  if not Result then
    Exit;
  AAddress := FNodes[LNode].Address;
  AAddress.Port := Swap(ALegacy.Port);
end;

procedure TQ3PeerAddressTable.Pin(const ALegacy: TQ3NetAddress);
var
  LNode: Integer;
begin
  if not TryFindNode(ALegacy, LNode) then
    Exit;
  if FNodes[LNode].Pins = 0 then
  begin
    Unlink(LNode);
    Inc(FPinnedCount);
  end;
  Inc(FNodes[LNode].Pins);
end;

procedure TQ3PeerAddressTable.Release(const ALegacy: TQ3NetAddress);
var
  LNode: Integer;
begin
  if not TryFindNode(ALegacy, LNode) or (FNodes[LNode].Pins = 0) then
    Exit;
  Dec(FNodes[LNode].Pins);
  if FNodes[LNode].Pins = 0 then
  begin
    Dec(FPinnedCount);
    LinkNewest(LNode);
  end;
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
  Result := FCount;
end;

function TQ3PeerAddressTable.PinnedCount: Integer;
begin
  Result := FPinnedCount;
end;

function TQ3PeerAddressTable.Operations: Int64;
begin
  Result := FOperations;
end;

procedure TQ3PeerAddressTable.SkipNumbers(ACount: UInt64);
begin
  FCounter := FCounter + ACount;
end;

end.
