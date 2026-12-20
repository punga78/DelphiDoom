{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the pins of the server on the table    }
{  of the IPv6 peers                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PeerPins;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf, DelphiDoom.Q3Host.PeerAddressTable;

type
  /// <summary>
  ///   <c>IQ3PeerPins</c> on a <c>TQ3PeerAddressTable</c>. The table is the caller's (an object, not counted) and must
  ///   outlive this adapter and whoever holds it
  /// </summary>
  TQ3PeerTablePins = class(TInterfacedObject, IQ3PeerPins)
  strict private
    FPeers: TQ3PeerAddressTable;
  public
    /// <summary>EArgumentNilException without a table</summary>
    constructor Create(const APeers: TQ3PeerAddressTable);
    /// <inheritdoc/>
    procedure Pin(const AAddress: TQ3NetAddress);
    /// <inheritdoc/>
    procedure Release(const AAddress: TQ3NetAddress);
  end;

implementation

constructor TQ3PeerTablePins.Create(const APeers: TQ3PeerAddressTable);
begin
  inherited Create;
  if not Assigned(APeers) then
    raise EArgumentNilException.Create('APeers');
  FPeers := APeers;
end;

procedure TQ3PeerTablePins.Pin(const AAddress: TQ3NetAddress);
begin
  FPeers.Pin(AAddress);
end;

procedure TQ3PeerTablePins.Release(const AAddress: TQ3NetAddress);
begin
  FPeers.Release(AAddress);
end;

end.
