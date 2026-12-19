{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the server addresses of a master that  }
{  speaks getserversExt (IPv4 and IPv6)                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterExt.Types;
{$I DelphiDoom.Q3Host.inc}

interface

type
  /// <summary>The kind of address a getserversExtResponse record holds (NA_IP and NA_IP6 of ioquake3)</summary>
  TQ3ExtServerFamily = (sfIp, sfIp6);

  /// <summary>
  ///   A server listed by a master that answers getserversExt: an IPv4 record has 4 bytes, an IPv6 one 16; the port is
  ///   in the order of the host. Room for IPv6 exists here only: the address of the lists and of the netchan
  ///   (<c>TQ3NetAddress</c>) is still IPv4
  /// </summary>
  TQ3ExtServerAddress = record
    Family: TQ3ExtServerFamily;
    Ip: array[0..3] of Byte;
    Ip6: array[0..15] of Byte;
    Port: Word;
  end;

implementation

end.
