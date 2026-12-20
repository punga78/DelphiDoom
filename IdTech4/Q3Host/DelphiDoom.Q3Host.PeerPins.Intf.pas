{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the peers a channel must keep          }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PeerPins.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Net.Q3.Types;

type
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

implementation

end.
