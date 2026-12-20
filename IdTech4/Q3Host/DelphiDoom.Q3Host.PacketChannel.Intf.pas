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

  /// <summary>
  ///   The peers that a channel must not forget while the server uses them: a client from its connect to its drop.
  ///   Only the addresses that a channel maps itself (an IPv6 peer) are concerned; any other address does nothing
  /// </summary>
  IQ3PeerPins = interface
    ['{5C1E8B47-2D93-4F6A-B0E5-71A9C3D4F826}']
    /// <summary>The peer of the address stays until it is released as many times</summary>
    procedure Pin(const AAddress: TQ3NetAddress);
    /// <summary>One pin of the peer of the address goes</summary>
    procedure Release(const AAddress: TQ3NetAddress);
  end;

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
