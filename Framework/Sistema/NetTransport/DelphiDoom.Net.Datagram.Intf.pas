{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the contract of a datagram socket       }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram.Intf;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram.Types;

type
  /// <summary>
  ///   A UDP socket that talks to whoever it wants: unlike <c>INetTransport</c> it has no list of nodes, so a
  ///   server can hear computers it does not know. Nothing blocks
  /// </summary>
  INetDatagramSocket = interface
    ['{E3A7B1C9-4D52-4F18-9B06-72C8A5E1D340}']
    /// <summary>One datagram; a failure of the socket is an ENetException</summary>
    procedure Send(const AAddress: TNetDatagramAddress; const AData: TBytes);
    /// <summary>The next datagram and who sent it, if there is one</summary>
    function Receive(out AAddress: TNetDatagramAddress; out AData: TBytes): Boolean;
    /// <summary>The port the socket is bound to</summary>
    function LocalPort: Word;
  end;

  /// <summary>The network of the machine as a program is given it: without one, nothing can open a socket</summary>
  // stile-ok: S05 il socket e chi lo apre sono un solo contratto
  INetUdp = interface
    ['{5F0C2D86-A91B-4E73-8C45-1B9D7E3A0F62}']
    /// <summary>
    ///   A socket bound to the address (port 0: the system chooses one). ENetException when it cannot, for
    ///   instance when the port is taken
    /// </summary>
    function Open(const ALocal: TNetDatagramAddress): INetDatagramSocket;
    /// <summary>The address of a name or of "a.b.c.d" (the port of AAddress is 0); False when there is none</summary>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress): Boolean;
  end;

implementation

end.
