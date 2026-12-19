{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - a channel on an IPv4 and an IPv6       }
{  socket                                                                      }
{                                                                              }
{  The two sockets of net_ip.c of ioquake3 behind the address of 1.32: an      }
{  IPv4 peer is a NA_IP address as before, an IPv6 one an address of          }
{  natIp6Peer that the table of peers maps. Written from the description of    }
{  ioquake3 (its source is not in the repository).                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Dual;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf, DelphiDoom.Q3Host.DualDatagramSocket,
  DelphiDoom.Q3Host.PeerAddressTable;

type
  /// <summary>
  ///   The datagrams of a <c>TQ3DualDatagramSocket</c> for the server: what arrives from an IPv4 peer has the
  ///   address NA_IP (port in the order of the network, as <c>TQ3UdpPacketChannel</c>), what arrives from an IPv6
  ///   one the address that the table gives it. A datagram goes back by the family it came from. Nothing goes to
  ///   a bot, a bad address or a peer that the table has forgotten. The socket and the table are the caller's
  /// </summary>
  TQ3DualPacketChannel = class(TInterfacedObject, IQ3PacketChannel)
  strict private
    FSocket: TQ3DualDatagramSocket;
    FPeers: TQ3PeerAddressTable;
  public
    /// <summary>EArgumentNilException when something is missing</summary>
    constructor Create(const ASocket: TQ3DualDatagramSocket; const APeers: TQ3PeerAddressTable);
    /// <inheritdoc/>
    procedure Send(const AAddress: TQ3NetAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.NetAddressEx;

constructor TQ3DualPacketChannel.Create(const ASocket: TQ3DualDatagramSocket; const APeers: TQ3PeerAddressTable);
begin
  inherited Create;
  if not Assigned(ASocket) then
    raise EArgumentNilException.Create('ASocket');
  if not Assigned(APeers) then
    raise EArgumentNilException.Create('APeers');
  FSocket := ASocket;
  FPeers := APeers;
end;

procedure TQ3DualPacketChannel.Send(const AAddress: TQ3NetAddress; const AData: TBytes);
var
  LAddress: TQ3NetAddressEx;
begin
  if AAddress.AddressType = Ord(natIp6Peer) then
  begin
    if not FPeers.TryResolve(AAddress, LAddress) then
      Exit;
  end
  else if AAddress.AddressType = Ord(natIp) then
  begin
    if not TQ3NetAddressesEx.FromLegacy(AAddress, LAddress) then
      Exit;
    // the port of netadr_t is in the order of the network, the one of the socket in the order of the host
    LAddress.Port := Swap(AAddress.Port);
  end
  else
    // NET_SendPacket: nothing is sent to a bot or to a bad address
    Exit;
  FSocket.Send(LAddress, AData);
end;

function TQ3DualPacketChannel.Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
var
  LFrom: TQ3NetAddressEx;
begin
  AAddress := Default(TQ3NetAddress);
  AAddress.AddressType := Ord(natBad);
  while FSocket.Receive(LFrom, AData) do
    case TQ3NetAddressesEx.TypeOf(LFrom) of
      naxIp:
        begin
          TQ3NetAddressesEx.TryToLegacy(LFrom, AAddress);
          AAddress.Port := Swap(LFrom.Port);
          Exit(True);
        end;
      naxIp6:
        if FPeers.Map(LFrom, AAddress) then
          Exit(True);
    end;
  Result := False;
end;

end.
