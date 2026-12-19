{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - sockaddr_in6 for Winsock                }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.WinsockTypes;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  DelphiDoom.Net.Datagram6.Types;

type
  /// <summary>
  ///   sockaddr_in6 of the C: 28 bytes, the same at 32 and 64 bit (Winapi.Winsock2 does not declare it). The port
  ///   is in the order of the network
  /// </summary>
  TWinsockSockAddrIn6 = packed record
    Family: Word;
    Port: Word;
    FlowInfo: Cardinal;
    Address: TNetIp6Bytes;
    ScopeId: Cardinal;
  end;

  PWinsockSockAddrIn6 = ^TWinsockSockAddrIn6;

implementation

end.