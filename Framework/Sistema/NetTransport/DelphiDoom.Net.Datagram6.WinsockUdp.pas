{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the IPv6 network of Windows             }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.WinsockUdp;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf;

type
  /// <summary>INetUdp6 on Winsock</summary>
  TWinsockUdp6 = class(TInterfacedObject, INetUdp6)
  public
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
    /// <summary>
    ///   A number in the text form of IPv6 is read here; any other name goes to getaddrinfo (AF_INET6 only)
    /// </summary>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
  end;

implementation

uses
  Winapi.Winsock2, DelphiDoom.Net.Datagram6.WinsockSocket, DelphiDoom.Net.Datagram6.WinsockTypes,
  DelphiDoom.Net.Ip6.Text;

function TWinsockUdp6.Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
begin
  Result := TWinsockDatagramSocket6.Create(ALocal);
end;

function TWinsockUdp6.Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
var
  LData: TWSAData;
  LText: AnsiString;
  LHints: addrinfo;
  LList, LItem: Paddrinfo;
  LHasPort: Boolean;
begin
  Result := False;
  AAddress := Default(TNetDatagramAddress6);
  if AHost = '' then
    Exit;
  if TNetIp6Text.TryParseEndpoint(AHost, AAddress, LHasPort) and not LHasPort then
    Exit(True);
  AAddress := Default(TNetDatagramAddress6);
  if WSAStartup($0202, LData) <> 0 then
    Exit;
  try
    LText := AnsiString(AHost);
    LHints := Default(addrinfo);
    LHints.ai_family := AF_INET6;
    LHints.ai_socktype := SOCK_DGRAM;
    LList := nil;
    if getaddrinfo(MarshaledAString(PAnsiChar(LText)), nil, LHints, LList) <> 0 then
      Exit;
    try
      LItem := LList;
      while Assigned(LItem) do
      begin
        if (LItem^.ai_family = AF_INET6) and Assigned(LItem^.ai_addr) and
          (LItem^.ai_addrlen >= SizeOf(TWinsockSockAddrIn6)) then
        begin
          AAddress.Ip := PWinsockSockAddrIn6(LItem^.ai_addr)^.Address;
          AAddress.ScopeId := PWinsockSockAddrIn6(LItem^.ai_addr)^.ScopeId;
          Result := True;
          Break;
        end;
        LItem := LItem^.ai_next;
      end;
    finally
      freeaddrinfo(LList^);
    end;
  finally
    WSACleanup;
  end;
end;

end.
