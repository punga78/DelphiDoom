{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the network of Windows                  }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram.WinsockUdp;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, Winapi.Winsock, DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf;

type
  /// <summary>INetUdp on Winsock</summary>
  TWinsockUdp = class(TInterfacedObject, INetUdp)
  public
    /// <inheritdoc/>
    function Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
    /// <inheritdoc/>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.WinsockSocket;

function TWinsockUdp.Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
begin
  Result := TWinsockDatagramSocket.Create(ALocal);
end;

function TWinsockUdp.Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
var
  LData: TWSAData;
  LText: AnsiString;
  LNumber: u_long;
  LEntry: PHostEnt;
begin
  Result := False;
  AAddress := Default(TNetDatagramAddress);
  if (AHost = '') or (WSAStartup($0101, LData) <> 0) then
    Exit;
  try
    LText := AnsiString(AHost);
    LNumber := inet_addr(PAnsiChar(LText));
    if LNumber = u_long(INADDR_NONE) then
    begin
      LEntry := gethostbyname(PAnsiChar(LText));
      if not Assigned(LEntry) then
        Exit;
      Move(LEntry.h_addr_list^^, AAddress.Ip[0], SizeOf(AAddress.Ip));
    end
    else
      Move(LNumber, AAddress.Ip[0], SizeOf(AAddress.Ip));
    Result := True;
  finally
    WSACleanup;
  end;
end;

end.
