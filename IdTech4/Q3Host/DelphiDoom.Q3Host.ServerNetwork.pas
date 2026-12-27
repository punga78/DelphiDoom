{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the server on a network transport      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_main.c       }
{  (SV_PacketEvent, SV_ConnectionlessPacket, SVC_Status, SVC_Info),            }
{  sv_net_chan.c (SV_Netchan_Transmit, SV_Netchan_TransmitNextFragment,        }
{  SV_Netchan_Process), net_chan.c (NET_OutOfBandPrint). Copyright (C)         }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version. The channel of    }
{  protocol 71 (the xor only for compat clients, the challenge of the netchan, }
{  the arguments of getchallenge) is based on ioquake3 (GPL v2 or later).      }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.ServerNetwork;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Logging.Intf, DelphiDoom.Net.Transport.Intf,
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.Message, DelphiDoom.Net.Q3.Netchan,
  DelphiDoom.Q3Host.Server.Intf, DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Q3Host.Server,
  DelphiDoom.Q3Host.PacketChannel.Intf, DelphiDoom.Q3Host.RemoteConsole.Intf;

type
  /// <summary>
  ///   Gives a <c>TQ3Server</c> a network: the datagrams that arrive on the channel (SV_PacketEvent: the
  ///   connectionless ones are answered, a sequenced one goes through the netchan of its client, is decoded and
  ///   reaches the server), and what the server sends (a netchan for each client slot, the xor encoding, the
  ///   fragments of the messages that are too long and the queue of the messages that wait for them). It is the
  ///   output of the server. Nothing here opens a socket: the channel is whatever the owner passes. While no level
  ///   runs the datagrams are thrown away; a broken one of the network is logged and dropped
  /// </summary>
  TQ3ServerNetwork = class(TInterfacedObject, IQ3ServerOutput)
  strict private
    const
      MAX_CLIENTS = 64;
    var
      FChannel: IQ3PacketChannel;
      FNetTransport: IQ3NetTransport;
      FServer: TQ3Server;
      FArguments: IQ3CommandArguments;
      FCoder: IQ3HuffmanCoder;
      FLog: ILog;
      FRemoteConsole: IQ3RemoteConsole;
      FNetchans: array[0..MAX_CLIENTS - 1] of TQ3Netchan;
      FQueues: array[0..MAX_CLIENTS - 1] of TQueue<TBytes>;
    class function SamePeer(const AFirst, ASecond: TQ3NetAddress): Boolean; static;
    procedure PacketEvent(const AFrom: TQ3NetAddress; const AData: TBytes);
    procedure ConnectionlessPacket(const AFrom: TQ3NetAddress; AMessage: TQ3Message);
    procedure SequencedPacket(const AFrom: TQ3NetAddress; AMessage: TQ3Message);
    procedure TransmitEncoded(AClient: Integer; const AMessage: TBytes);
  public
    /// <summary>
    ///   The server, the transport and the coder are not owned. ALoopback: the nodes of the transport are on the
    ///   LAN (a wire in memory). The log gets what showpackets and showdrop would print (nil: silence)
    /// </summary>
    constructor Create(const AServer: TQ3Server; const ATransport: INetTransport; const AArguments: IQ3CommandArguments;
      const ACoder: IQ3HuffmanCoder; ALoopback: Boolean; const ALog: ILog = nil);
    /// <summary>The same on a channel of addresses (UDP, or a wire and UDP together)</summary>
    constructor CreateOnChannel(const AServer: TQ3Server; const AChannel: IQ3PacketChannel;
      const AArguments: IQ3CommandArguments; const ACoder: IQ3HuffmanCoder; const ALog: ILog = nil);
    destructor Destroy; override;
    /// <summary>The datagrams that are waiting on the channel, one after the other; the number of them</summary>
    function Poll: Integer;
    /// <summary>
    ///   The server goes: "disconnect" (twice, a datagram may be lost) to every client that is not the one of the
    ///   process
    /// </summary>
    procedure Farewell;
    { IQ3ServerOutput }
    /// <inheritdoc/>
    procedure SendMessage(AClient: Integer; const AMessage: TBytes; ASequence: Integer);
    /// <inheritdoc/>
    procedure SendOutOfBand(const AAddress: TQ3NetAddress; const AText: AnsiString);
    /// <inheritdoc/>
    function HasUnsentFragments(AClient: Integer): Boolean;
    /// <inheritdoc/>
    procedure TransmitNextFragment(AClient: Integer);
    /// <summary>The channel of a client slot (nil if the slot never had one)</summary>
    function Netchan(AClient: Integer): TQ3Netchan;
    /// <summary>What answers "rcon"; nil (the default): the datagrams are ignored</summary>
    property RemoteConsole: IQ3RemoteConsole read FRemoteConsole write FRemoteConsole;
  end;

implementation

uses
  System.Classes, DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.HuffmanCompressor,
  DelphiDoom.Net.Q3.PacketCrypt, DelphiDoom.Net.Transport.Types, DelphiDoom.Q3Host.PacketChannel.Node,
  DelphiDoom.Q3Host.PacketChannel.Netchan, DelphiDoom.Q3Host.ServerQueries;

resourcestring
  SBadDatagram = 'A bad datagram from %s was dropped: %s';

constructor TQ3ServerNetwork.Create(const AServer: TQ3Server; const ATransport: INetTransport;
  const AArguments: IQ3CommandArguments; const ACoder: IQ3HuffmanCoder; ALoopback: Boolean; const ALog: ILog);
begin
  CreateOnChannel(AServer, TQ3NodePacketChannel.Create(ATransport, ALoopback), AArguments, ACoder, ALog);
end;

constructor TQ3ServerNetwork.CreateOnChannel(const AServer: TQ3Server; const AChannel: IQ3PacketChannel;
  const AArguments: IQ3CommandArguments; const ACoder: IQ3HuffmanCoder; const ALog: ILog);
begin
  inherited Create;
  FServer := AServer;
  FChannel := AChannel;
  FArguments := AArguments;
  FCoder := ACoder;
  FLog := ALog;
  FNetTransport := TQ3ChannelNetTransport.Create(AChannel);
end;

destructor TQ3ServerNetwork.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to MAX_CLIENTS - 1 do
  begin
    FNetchans[LIndex].Free;
    FQueues[LIndex].Free;
  end;
  inherited Destroy;
end;

function TQ3ServerNetwork.Netchan(AClient: Integer): TQ3Netchan;
begin
  Result := FNetchans[AClient];
end;

// NET_OutOfBandPrint( NS_SERVER, adr, string )
procedure TQ3ServerNetwork.SendOutOfBand(const AAddress: TQ3NetAddress; const AText: AnsiString);
var
  LData: TBytes;
begin
  SetLength(LData, 4 + Length(AText));
  LData[0] := $FF;
  LData[1] := $FF;
  LData[2] := $FF;
  LData[3] := $FF;
  if Length(AText) > 0 then
    Move(AText[1], LData[4], Length(AText));
  FChannel.Send(AAddress, LData);
end;

// the connect command of a client that the server accepted gets its channel (Netchan_Setup in SV_DirectConnect)
procedure TQ3ServerNetwork.TransmitEncoded(AClient: Integer; const AMessage: TBytes);
var
  LMessage: TQ3Message;
  LBuffer: TBytes;
begin
  // SV_Netchan_Encode and Netchan_Transmit
  SetLength(LBuffer, Length(AMessage) + 4);
  if Length(AMessage) > 0 then
    Move(AMessage[0], LBuffer[0], Length(AMessage));
  LMessage := TQ3NetFactory.CreateMessage(FCoder);
  try
    LMessage.Init(LBuffer, Length(LBuffer));
    LMessage.CurSize := Length(AMessage);
    // ioquake3: only a client on the channel of 1.32 gets the xor
    if FNetchans[AClient].Compat then
      TQ3PacketCrypt.ServerEncode(LMessage, FServer.ClientChallenge(AClient), FNetchans[AClient].OutgoingSequence,
        FServer.ClientLastCommand(AClient));
    FNetchans[AClient].Transmit(LMessage.Data, LMessage.CurSize);
  finally
    LMessage.Free;
  end;
end;

procedure TQ3ServerNetwork.SendMessage(AClient: Integer; const AMessage: TBytes; ASequence: Integer);
begin
  // a bot may have taken the slot of a client whose channel is still there: nothing goes to NA_BOT
  if not Assigned(FNetchans[AClient]) or FServer.ClientIsBot[AClient] then
    Exit;
  if not Assigned(FQueues[AClient]) then
    FQueues[AClient] := TQueue<TBytes>.Create;
  if FNetchans[AClient].UnsentFragments then
  begin
    // the message is stored, the encoding depends on stuff we still have to finish sending
    FQueues[AClient].Enqueue(Copy(AMessage));
    FNetchans[AClient].TransmitNextFragment;
    Exit;
  end;
  TransmitEncoded(AClient, AMessage);
end;

function TQ3ServerNetwork.HasUnsentFragments(AClient: Integer): Boolean;
begin
  Result := Assigned(FNetchans[AClient]) and FNetchans[AClient].UnsentFragments;
end;

// SV_Netchan_TransmitNextFragment
procedure TQ3ServerNetwork.TransmitNextFragment(AClient: Integer);
begin
  if not Assigned(FNetchans[AClient]) then
    Exit;
  FNetchans[AClient].TransmitNextFragment;
  if not FNetchans[AClient].UnsentFragments and Assigned(FQueues[AClient]) and (FQueues[AClient].Count > 0) then
    // the last fragment was transmitted: a queued message goes now
    TransmitEncoded(AClient, FQueues[AClient].Dequeue);
end;

// SV_ConnectionlessPacket
procedure TQ3ServerNetwork.ConnectionlessPacket(const AFrom: TQ3NetAddress; AMessage: TQ3Message);
var
  LMessage: TQ3Message;
  LText, LName, LAnswer: AnsiString;
  LClient: Integer;
begin
  LMessage := AMessage;
  LMessage.BeginReadingOOB;
  // skip the -1 marker
  LMessage.ReadLong;
  if (LMessage.CurSize >= 11) and (Copy(string(PAnsiChar(@LMessage.Data[4])), 1, 7) = 'connect') then
    TQ3HuffmanCompressor.Decompress(LMessage, 12);
  LText := LMessage.ReadStringLine;
  FArguments.Tokenize(LText);
  LName := FArguments.Argv(0);
  if SameText(string(LName), 'getstatus') then
  begin
    if TQ3ServerQueries.Status(FServer, FArguments.Argv(1), LAnswer) then
      SendOutOfBand(AFrom, LAnswer);
  end
  else if SameText(string(LName), 'getinfo') then
  begin
    if TQ3ServerQueries.Info(FServer, FArguments.Argv(1), LAnswer) then
      SendOutOfBand(AFrom, LAnswer);
  end
  else if SameText(string(LName), 'getchallenge') then
    // getchallenge <client challenge> <game name> of ioquake3; 1.32 sends neither
    FServer.GetChallenge(AFrom, FArguments.Argv(1), FArguments.Argv(2))
  else if SameText(string(LName), 'connect') then
  begin
    LClient := FServer.DirectConnect(AFrom, FArguments.Argv(1));
    if LClient >= 0 then
    begin
      // Netchan_Setup(NS_SERVER, &newcl->netchan, from, qport, challenge, compat)
      if not Assigned(FNetchans[LClient]) then
        FNetchans[LClient] := TQ3NetFactory.CreateNetchan(FNetTransport, FLog);
      FNetchans[LClient].Setup(nsServer, AFrom, FServer.ClientQPort(LClient), FServer.ClientChallenge(LClient),
        FServer.ClientCompat(LClient));
      FreeAndNil(FQueues[LClient]);
    end;
  end
  else if SameText(string(LName), 'rcon') and Assigned(FRemoteConsole) then
    FRemoteConsole.Receive(AFrom, FArguments);
  // "disconnect" and the others: nothing
end;

// NET_CompareBaseAdr; on a wire in memory the port is the node
class function TQ3ServerNetwork.SamePeer(const AFirst, ASecond: TQ3NetAddress): Boolean;
begin
  if AFirst.AddressType <> ASecond.AddressType then
    Exit(False);
  if (AFirst.AddressType = Ord(natIp)) or (AFirst.AddressType = Ord(natIp6Peer)) then
    Result := CompareMem(@AFirst.Ip[0], @ASecond.Ip[0], SizeOf(AFirst.Ip))
  else
    Result := AFirst.Port = ASecond.Port;
end;

// SV_PacketEvent for a datagram that is not connectionless
procedure TQ3ServerNetwork.SequencedPacket(const AFrom: TQ3NetAddress; AMessage: TQ3Message);
var
  LMessage: TQ3Message;
  LQPort, LIndex: Integer;
  LPayload: TBytes;
begin
  LMessage := AMessage;
  // read the qport out of the message so we can fix up stupid address translating routers
  LMessage.BeginReadingOOB;
  LMessage.ReadLong;
  LQPort := LMessage.ReadShort and $FFFF;
  for LIndex := 0 to FServer.ServerState.MaxClients - 1 do
  begin
    if (FServer.ClientPhase[LIndex] = TQ3ServerClientPhase.Free) or not Assigned(FNetchans[LIndex]) or
      FServer.ClientIsBot[LIndex] then
      Continue;
    if not SamePeer(FNetchans[LIndex].RemoteAddress, AFrom) then
      Continue;
    // clients from a single address are told apart by their qport
    if FNetchans[LIndex].QPort <> LQPort then
      Continue;
    // some address translating routers change the UDP port now and then
    if FNetchans[LIndex].RemoteAddress.Port <> AFrom.Port then
      FNetchans[LIndex].SetRemotePort(AFrom.Port);
    // make sure it is a valid, in sequence packet
    if FNetchans[LIndex].Process(LMessage) then
    begin
      if FNetchans[LIndex].Compat then
        TQ3PacketCrypt.ServerDecode(LMessage, FServer.ClientChallenge(LIndex),
          function(ASequence: Integer): AnsiString
          begin
            Result := FServer.Snapshots.ServerCommand(LIndex, ASequence);
          end);
      // zombie clients still need to do the Netchan_Process, but they do nothing else
      if FServer.ClientPhase[LIndex] <> TQ3ServerClientPhase.Zombie then
      begin
        LPayload := Copy(LMessage.Data, LMessage.ReadCount, LMessage.CurSize - LMessage.ReadCount);
        FServer.ExecuteClientMessage(LIndex, LPayload, Length(LPayload));
      end;
    end;
    Exit;
  end;
  // a sequenced packet from an address we don't recognize: tell it to go away
  SendOutOfBand(AFrom, 'disconnect');
end;

procedure TQ3ServerNetwork.PacketEvent(const AFrom: TQ3NetAddress; const AData: TBytes);
var
  LBuffer: TBytes;
  LMessage: TQ3Message;
begin
  // a buffer that can take a message put together from fragments (4 bytes for the sequence number)
  SetLength(LBuffer, Q3_MAX_MSGLEN + 4);
  if Length(AData) > Length(LBuffer) then
    Exit;
  if Length(AData) > 0 then
    Move(AData[0], LBuffer[0], Length(AData));
  LMessage := TQ3NetFactory.CreateMessage(FCoder);
  try
    LMessage.Init(LBuffer, Length(LBuffer));
    LMessage.CurSize := Length(AData);
    // check for connectionless packet (0xffffffff) first
    if (Length(AData) >= 4) and (AData[0] = $FF) and (AData[1] = $FF) and (AData[2] = $FF) and (AData[3] = $FF) then
      ConnectionlessPacket(AFrom, LMessage)
    else if Length(AData) >= 6 then
      SequencedPacket(AFrom, LMessage);
  finally
    LMessage.Free;
  end;
end;

function TQ3ServerNetwork.Poll: Integer;
var
  LData: TBytes;
  LFrom: TQ3NetAddress;
begin
  Result := 0;
  while FChannel.Receive(LFrom, LData) do
  begin
    Inc(Result);
    // SV_PacketEvent is only called while com_sv_running
    if not FServer.IsRunning then
      Continue;
    try
      PacketEvent(LFrom, LData);
    except
      // what anybody on the network sends must not stop the server
      on E: Exception do
      begin
        if (LFrom.AddressType = Ord(natLoopback)) or not ((E is EQ3NetException) or (E is ENetException)) then
          raise;
        if Assigned(FLog) then
          FLog.Info(Format(SBadDatagram, [string(FServer.AddressToText(LFrom)), E.Message]));
      end;
    end;
  end;
end;

procedure TQ3ServerNetwork.Farewell;
var
  LIndex, LTime: Integer;
begin
  for LIndex := 0 to MAX_CLIENTS - 1 do
    if Assigned(FNetchans[LIndex]) and (LIndex < FServer.ServerState.MaxClients) and
      (FServer.ClientPhase[LIndex] >= TQ3ServerClientPhase.Connected) and not FServer.ClientIsBot[LIndex] and
      (FNetchans[LIndex].RemoteAddress.AddressType <> Ord(natLoopback)) then
      for LTime := 1 to 2 do
        SendOutOfBand(FNetchans[LIndex].RemoteAddress, 'disconnect');
end;

end.
