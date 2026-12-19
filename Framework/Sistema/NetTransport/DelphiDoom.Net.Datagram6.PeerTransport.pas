{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - one peer of an IPv6 datagram socket     }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.PeerTransport;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Transport.Intf, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>
  ///   The IPv6 twin of <c>TNetDatagramPeerTransport</c>: node 1 is one server reached through an IPv6 socket.
  ///   What anybody else sends to the socket is thrown away
  /// </summary>
  TNetDatagramPeerTransport6 = class(TInterfacedObject, INetTransport)
  strict private
    FSocket: INetDatagramSocket6;
    FPeer: TNetDatagramAddress6;
  public
    /// <summary>EArgumentNilException when the socket is nil</summary>
    constructor Create(const ASocket: INetDatagramSocket6; const APeer: TNetDatagramAddress6);
    /// <inheritdoc/>
    function NodeCount: Integer;
    /// <inheritdoc/>
    procedure Send(ANode: Integer; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out ANode: Integer; out AData: TBytes): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types;

resourcestring
  SBadNode = 'Peer transport: node %d is not the server (only node 1 is)';

constructor TNetDatagramPeerTransport6.Create(const ASocket: INetDatagramSocket6;
  const APeer: TNetDatagramAddress6);
begin
  inherited Create;
  if not Assigned(ASocket) then
    raise EArgumentNilException.Create('ASocket');
  FSocket := ASocket;
  FPeer := APeer;
end;

function TNetDatagramPeerTransport6.NodeCount: Integer;
begin
  Result := 2;
end;

procedure TNetDatagramPeerTransport6.Send(ANode: Integer; const AData: TBytes);
begin
  if ANode <> 1 then
    raise ENetException.CreateFmt(SBadNode, [ANode]);
  FSocket.Send(FPeer, AData);
end;

function TNetDatagramPeerTransport6.Receive(out ANode: Integer; out AData: TBytes): Boolean;
var
  LFrom: TNetDatagramAddress6;
begin
  while FSocket.Receive(LFrom, AData) do
    if LFrom.Same(FPeer) then
    begin
      ANode := 1;
      Exit(True);
    end;
  ANode := 0;
  AData := nil;
  Result := False;
end;

end.
