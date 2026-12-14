{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - datagrams by address                    }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Datagram.Types;
{$I DelphiDoom.Net.Transport.inc}

interface

type
  /// <summary>Where a datagram goes or comes from: an IPv4 address and a port (in the order of the host)</summary>
  TNetDatagramAddress = record
    Ip: array[0..3] of Byte;
    Port: Word;
    /// <summary>Takes its parts from the caller</summary>
    class function Create(AFirst, ASecond, AThird, AFourth: Byte; APort: Word): TNetDatagramAddress; static;
    /// <summary>0.0.0.0: every address of the machine, for a socket that binds</summary>
    class function AnyHost(APort: Word): TNetDatagramAddress; static;
    /// <summary>255.255.255.255: every computer of the local network</summary>
    class function Broadcast(APort: Word): TNetDatagramAddress; static;
    /// <summary>The same address and the same port</summary>
    function Same(const AOther: TNetDatagramAddress): Boolean;
    /// <summary>"a.b.c.d:port"</summary>
    function ToText: string;
  end;

implementation

uses
  System.SysUtils;

class function TNetDatagramAddress.Create(AFirst, ASecond, AThird, AFourth: Byte; APort: Word): TNetDatagramAddress;
begin
  Result.Ip[0] := AFirst;
  Result.Ip[1] := ASecond;
  Result.Ip[2] := AThird;
  Result.Ip[3] := AFourth;
  Result.Port := APort;
end;

class function TNetDatagramAddress.AnyHost(APort: Word): TNetDatagramAddress;
begin
  Result := Create(0, 0, 0, 0, APort);
end;

class function TNetDatagramAddress.Broadcast(APort: Word): TNetDatagramAddress;
begin
  Result := Create(255, 255, 255, 255, APort);
end;

function TNetDatagramAddress.Same(const AOther: TNetDatagramAddress): Boolean;
begin
  Result := (Ip[0] = AOther.Ip[0]) and (Ip[1] = AOther.Ip[1]) and (Ip[2] = AOther.Ip[2]) and
    (Ip[3] = AOther.Ip[3]) and (Port = AOther.Port);
end;

function TNetDatagramAddress.ToText: string;
begin
  Result := Format('%d.%d.%d.%d:%d', [Ip[0], Ip[1], Ip[2], Ip[3], Port]);
end;

end.
