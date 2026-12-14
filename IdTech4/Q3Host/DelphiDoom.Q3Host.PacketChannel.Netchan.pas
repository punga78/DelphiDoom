{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the netchan on a channel               }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PacketChannel.Netchan;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.Intf, DelphiDoom.Q3Host.PacketChannel.Intf;

type
  /// <summary>NET_SendPacket of the netchans of the server</summary>
  TQ3ChannelNetTransport = class(TInterfacedObject, IQ3NetTransport)
  strict private
    FChannel: IQ3PacketChannel;
  public
    /// <summary>Takes its parts from the caller</summary>
    constructor Create(const AChannel: IQ3PacketChannel);
    /// <inheritdoc/>
    procedure SendPacket(ASource: TQ3NetSource; const AAddress: TQ3NetAddress; const AData: TBytes);
  end;

implementation

constructor TQ3ChannelNetTransport.Create(const AChannel: IQ3PacketChannel);
begin
  inherited Create;
  if not Assigned(AChannel) then
    raise EArgumentNilException.Create('AChannel');
  FChannel := AChannel;
end;

procedure TQ3ChannelNetTransport.SendPacket(ASource: TQ3NetSource; const AAddress: TQ3NetAddress;
  const AData: TBytes);
begin
  FChannel.Send(AAddress, AData);
end;

end.
