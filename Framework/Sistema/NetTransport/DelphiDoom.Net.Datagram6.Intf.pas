{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the contract of an IPv6 datagram socket }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.Intf;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Types;

type
  /// <summary>
  ///   The IPv6 twin of <c>INetDatagramSocket</c>: a UDP socket that talks to whoever it wants, nothing blocks.
  ///   IPv4 and IPv6 are two transports that the owner is given, as the two sockets of net_ip.c of ioquake3
  /// </summary>
  INetDatagramSocket6 = interface
    ['{B6D1E2A4-7C39-4E5F-A810-3D94C7F2B561}']
    /// <summary>One datagram; a failure of the socket is an ENetException</summary>
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    /// <summary>The next datagram and who sent it, if there is one</summary>
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    /// <summary>The port the socket is bound to</summary>
    function LocalPort: Word;
  end;

  /// <summary>The IPv6 network of the machine as a program is given it: without one, no socket can be opened</summary>
  // stile-ok: S05 il socket e chi lo apre sono un solo contratto
  INetUdp6 = interface
    ['{4A8E0C73-D215-4B96-93F7-5E1A6B2C8D04}']
    /// <summary>
    ///   A socket bound to the address (port 0: the system chooses one). ENetException when it cannot, for
    ///   instance when the port is taken or the machine has no IPv6
    /// </summary>
    function Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
    /// <summary>
    ///   The address of a name or of a number in the text form of IPv6 (the port of AAddress is 0); False when
    ///   there is none
    /// </summary>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
  end;

implementation

end.
