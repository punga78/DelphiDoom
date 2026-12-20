{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - datagrams with their netadr_t          }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types;

type
  /// <summary>
  ///   NET_AdrToString for an address that the server cannot print by itself (a peer of the IPv6 table); the text
  ///   of an address of 1.32 is the server's own
  /// </summary>
  TQ3NetAddressText = reference to function(const AAddress: TQ3NetAddress): AnsiString;

  /// <summary>NET_SendPacket and Sys_GetPacket: the datagrams of the server, each with its address</summary>
  IQ3PacketChannel = interface
    ['{8A4D1E73-6B29-4C05-A8F1-3E97B0C5D218}']
    /// <summary>One datagram to an address</summary>
    procedure Send(const AAddress: TQ3NetAddress; const AData: TBytes);
    /// <summary>The next datagram and where it came from, if there is one</summary>
    function Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
  end;

implementation

end.
