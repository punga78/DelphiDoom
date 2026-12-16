{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - one peer of a datagram socket           }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram.PeerTransport;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Transport.Intf, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf;

type
  /// <summary>
  ///   The <c>INetTransport</c> of a client: node 1 is one server, reached through a datagram socket. What
  ///   anybody else sends to the socket is thrown away
  /// </summary>
  TNetDatagramPeerTransport = class(TInterfacedObject, INetTransport)
  strict private
    FSocket: INetDatagramSocket;
    FPeer: TNetDatagramAddress;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ASocket: INetDatagramSocket; const APeer: TNetDatagramAddress);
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

constructor TNetDatagramPeerTransport.Create(const ASocket: INetDatagramSocket; const APeer: TNetDatagramAddress);
begin
  inherited Create;
  if not Assigned(ASocket) then
    raise EArgumentNilException.Create('ASocket');
  FSocket := ASocket;
  FPeer := APeer;
end;

function TNetDatagramPeerTransport.NodeCount: Integer;
begin
  Result := 2;
end;

procedure TNetDatagramPeerTransport.Send(ANode: Integer; const AData: TBytes);
begin
  if ANode <> 1 then
    raise ENetException.CreateFmt(SBadNode, [ANode]);
  FSocket.Send(FPeer, AData);
end;

function TNetDatagramPeerTransport.Receive(out ANode: Integer; out AData: TBytes): Boolean;
var
  LFrom: TNetDatagramAddress;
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
