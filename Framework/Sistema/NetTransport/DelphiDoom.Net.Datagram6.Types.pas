{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - datagrams by IPv6 address               }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram6.Types;
{$I DelphiDoom.Net.Transport.inc}

interface

type
  /// <summary>The 16 bytes of an IPv6 address, in the order of the network</summary>
  TNetIp6Bytes = array[0..15] of Byte;

  /// <summary>
  ///   Where a datagram goes or comes from on an IPv6 socket: the address, the scope of a link local address
  ///   (the index of the interface, 0 when none) and a port (in the order of the host). It is the IPv6 twin of
  ///   <c>TNetDatagramAddress</c>, which stays IPv4 only
  /// </summary>
  TNetDatagramAddress6 = record
    Ip: TNetIp6Bytes;
    ScopeId: Cardinal;
    Port: Word;
    /// <summary>:: with the given port: every address of the machine, for a socket that binds</summary>
    class function AnyHost(APort: Word): TNetDatagramAddress6; static;
    /// <summary>::1 with the given port</summary>
    class function Loopback(APort: Word): TNetDatagramAddress6; static;
    /// <summary>ff02::1 (every node of the link) with the scope and the port: the broadcast of IPv6</summary>
    class function AllNodes(AScopeId: Cardinal; APort: Word): TNetDatagramAddress6; static;
    /// <summary>The same address, the same scope and the same port</summary>
    function Same(const AOther: TNetDatagramAddress6): Boolean;
  end;

implementation

uses
  System.SysUtils;

class function TNetDatagramAddress6.AnyHost(APort: Word): TNetDatagramAddress6;
begin
  Result := Default(TNetDatagramAddress6);
  Result.Port := APort;
end;

class function TNetDatagramAddress6.Loopback(APort: Word): TNetDatagramAddress6;
begin
  Result := AnyHost(APort);
  Result.Ip[15] := 1;
end;

class function TNetDatagramAddress6.AllNodes(AScopeId: Cardinal; APort: Word): TNetDatagramAddress6;
begin
  Result := AnyHost(APort);
  Result.Ip[0] := $FF;
  Result.Ip[1] := $02;
  Result.Ip[15] := 1;
  Result.ScopeId := AScopeId;
end;

function TNetDatagramAddress6.Same(const AOther: TNetDatagramAddress6): Boolean;
begin
  Result := CompareMem(@Ip[0], @AOther.Ip[0], SizeOf(Ip)) and (ScopeId = AOther.ScopeId) and
    (Port = AOther.Port);
end;

end.
