{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - an IPv6 network that remembers the address of      }
{  the last socket it opened (the real network of Windows underneath)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Udp6Recording;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>An <c>INetUdp6</c> that opens its sockets on another one and tells where the last was bound</summary>
  IRecordingUdp6 = interface(INetUdp6)
    ['{7B1C94E2-3A5D-4F60-8E27-C0D9A4B61F35}']
    /// <summary>The local address given to the last <c>Open</c></summary>
    function Opened: TNetDatagramAddress6;
  end;

  /// <summary>The implementation of <c>IRecordingUdp6</c></summary>
  // stile-ok: S05 il finto e la sua interfaccia di prova sono un solo contratto
  TRecordingUdp6 = class(TInterfacedObject, IRecordingUdp6, INetUdp6)
  strict private
    FInner: INetUdp6;
    FOpened: TNetDatagramAddress6;
  public
    /// <summary>Takes its parts from the caller; EArgumentNilException when AInner is nil</summary>
    constructor Create(const AInner: INetUdp6);
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
    /// <inheritdoc/>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
    /// <inheritdoc/>
    function Opened: TNetDatagramAddress6;
  end;

implementation

constructor TRecordingUdp6.Create(const AInner: INetUdp6);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  FInner := AInner;
end;

function TRecordingUdp6.Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
begin
  FOpened := ALocal;
  Result := FInner.Open(ALocal);
end;

function TRecordingUdp6.Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
begin
  Result := FInner.Resolve(AHost, AAddress);
end;

function TRecordingUdp6.Opened: TNetDatagramAddress6;
begin
  Result := FOpened;
end;

end.
