{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - a channel on an INetTransport          }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Node;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Transport.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf;

type
  /// <summary>
  ///   The nodes of an <c>INetTransport</c> as addresses (see <c>TQ3NodeAddresses</c>): the wire in memory of the
  ///   client of the process
  /// </summary>
  TQ3NodePacketChannel = class(TInterfacedObject, IQ3PacketChannel)
  strict private
    FTransport: INetTransport;
    FLoopback: Boolean;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ATransport: INetTransport; ALoopback: Boolean);
    /// <inheritdoc/>
    procedure Send(const AAddress: TQ3NetAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetTransportAdapter;

constructor TQ3NodePacketChannel.Create(const ATransport: INetTransport; ALoopback: Boolean);
begin
  inherited Create;
  if not Assigned(ATransport) then
    raise EArgumentNilException.Create('ATransport');
  FTransport := ATransport;
  FLoopback := ALoopback;
end;

procedure TQ3NodePacketChannel.Send(const AAddress: TQ3NetAddress; const AData: TBytes);
begin
  FTransport.Send(TQ3NodeAddresses.ToNode(AAddress), AData);
end;

function TQ3NodePacketChannel.Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
var
  LNode: Integer;
begin
  Result := FTransport.Receive(LNode, AData);
  if Result then
    AAddress := TQ3NodeAddresses.FromNode(LNode, FLoopback)
  else
    AAddress := Default(TQ3NetAddress);
end;

end.
