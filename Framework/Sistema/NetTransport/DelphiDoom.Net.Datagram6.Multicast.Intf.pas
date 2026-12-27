{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the multicast groups of an IPv6 socket  }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.Multicast.Intf;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  DelphiDoom.Net.Datagram6.Types;

type
  /// <summary>
  ///   What an IPv6 socket that can take part in multicast groups also is (asked with Supports): setsockopt with
  ///   IPV6_MULTICAST_IF, IPV6_JOIN_GROUP and IPV6_LEAVE_GROUP. AInterface is the number of the network interface
  ///   (0: the one the system chooses). The answers are False with the text of the error, never an exception
  /// </summary>
  INetMulticast6 = interface
    ['{8A3F61C2-04D7-4B95-9E28-C15D7A40B6E3}']
    /// <summary>IPV6_MULTICAST_IF: the interface the datagrams to a group leave from</summary>
    function SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>IPV6_JOIN_GROUP: the socket receives the datagrams sent to the group</summary>
    function JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>IPV6_LEAVE_GROUP</summary>
    procedure LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
  end;

implementation

end.
