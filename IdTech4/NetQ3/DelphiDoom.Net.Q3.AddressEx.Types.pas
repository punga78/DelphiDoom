{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III net library - the network address with IPv6           }
{                                                                              }
{  The shape of netadr_t of ioquake3 (NA_IP6, NA_MULTICAST6, ip6, scope_id).   }
{  There is no source of ioquake3 in the repository, so nothing here was       }
{  compared with the C: see Q3Host\CLAUDE.md.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Q3.AddressEx.Types;
{$I DelphiDoom.Net.Q3.inc}

interface

type
  /// <summary>
  ///   netadrtype_t of ioquake3, in its order (no IPX): the values are not the ones of <c>TQ3NetAddressType</c>
  ///   of Quake III 1.32, which the netchan still uses
  /// </summary>
  TQ3NetAddressExType = (
    naxBot = 0,
    naxBad = 1,
    naxLoopback = 2,
    naxBroadcast = 3,
    naxIp = 4,
    naxIp6 = 5,
    naxMulticast6 = 6,
    naxUnspec = 7
  );

  /// <summary>
  ///   netadr_t of ioquake3: an IPv4 or IPv6 address with the port (host order) and the scope of the IPv6 one. 30
  ///   bytes, packed, with no pointers, the same at 32 and 64 bit (the C pads it to 32 and keeps the port in network
  ///   order). It is a separate type on purpose: <c>TQ3NetAddress</c> of <c>Net.Q3.Types</c> is 20 bytes, copied
  ///   by the netchan, the channels, the server and the tests, and keeps the layout of 1.32
  /// </summary>
  TQ3NetAddressEx = packed record
    /// <summary>A <c>TQ3NetAddressExType</c>, four bytes as the enum of the C</summary>
    AddressType: Integer;
    Ip: array[0..3] of Byte;
    Ip6: array[0..15] of Byte;
    Port: Word;
    ScopeId: Cardinal;
  end;

implementation

end.
