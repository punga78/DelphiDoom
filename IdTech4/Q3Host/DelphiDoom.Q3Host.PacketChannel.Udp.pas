{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - a channel on a UDP socket              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Udp;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf;

type
  /// <summary>
  ///   The datagrams of a UDP socket: the addresses are NA_IP, with the port in the order of the network as
  ///   netadr_t keeps it
  /// </summary>
  TQ3UdpPacketChannel = class(TInterfacedObject, IQ3PacketChannel)
  strict private
    FSocket: INetDatagramSocket;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ASocket: INetDatagramSocket);
    /// <inheritdoc/>
    procedure Send(const AAddress: TQ3NetAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types;

constructor TQ3UdpPacketChannel.Create(const ASocket: INetDatagramSocket);
begin
  inherited Create;
  if not Assigned(ASocket) then
    raise EArgumentNilException.Create('ASocket');
  FSocket := ASocket;
end;

procedure TQ3UdpPacketChannel.Send(const AAddress: TQ3NetAddress; const AData: TBytes);
var
  LAddress: TNetDatagramAddress;
begin
  // NET_SendPacket: nothing is sent to a bot or to a bad address
  if AAddress.AddressType <> Ord(natIp) then
    Exit;
  LAddress := TNetDatagramAddress.Create(AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3],
    Swap(AAddress.Port));
  FSocket.Send(LAddress, AData);
end;

function TQ3UdpPacketChannel.Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
var
  LFrom: TNetDatagramAddress;
begin
  AAddress := Default(TQ3NetAddress);
  Result := FSocket.Receive(LFrom, AData);
  if not Result then
    Exit;
  AAddress.AddressType := Ord(natIp);
  Move(LFrom.Ip[0], AAddress.Ip[0], SizeOf(LFrom.Ip));
  AAddress.Port := Swap(LFrom.Port);
end;

end.
