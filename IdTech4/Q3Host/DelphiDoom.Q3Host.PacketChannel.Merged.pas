{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - loopback and network together          }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Merged;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf;

type
  /// <summary>
  ///   A server with a player of its own process and players of the network: the loopback addresses go to the
  ///   first channel, all the others to the second one
  /// </summary>
  TQ3MergedPacketChannel = class(TInterfacedObject, IQ3PacketChannel)
  strict private
    FLocal: IQ3PacketChannel;
    FRemote: IQ3PacketChannel;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const ALocal, ARemote: IQ3PacketChannel);
    /// <inheritdoc/>
    procedure Send(const AAddress: TQ3NetAddress; const AData: TBytes);
    /// <inheritdoc/>
    function Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
  end;

implementation

constructor TQ3MergedPacketChannel.Create(const ALocal, ARemote: IQ3PacketChannel);
begin
  inherited Create;
  if not Assigned(ALocal) then
    raise EArgumentNilException.Create('ALocal');
  if not Assigned(ARemote) then
    raise EArgumentNilException.Create('ARemote');
  FLocal := ALocal;
  FRemote := ARemote;
end;

procedure TQ3MergedPacketChannel.Send(const AAddress: TQ3NetAddress; const AData: TBytes);
begin
  if AAddress.AddressType = Ord(natLoopback) then
    FLocal.Send(AAddress, AData)
  else
    FRemote.Send(AAddress, AData);
end;

function TQ3MergedPacketChannel.Receive(out AAddress: TQ3NetAddress; out AData: TBytes): Boolean;
begin
  // the loopback first, as NET_GetLoopPacket
  Result := FLocal.Receive(AAddress, AData);
  if not Result then
    Result := FRemote.Receive(AAddress, AData);
end;

end.
