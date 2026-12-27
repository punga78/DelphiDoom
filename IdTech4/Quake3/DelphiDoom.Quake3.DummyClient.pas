{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - a client with no screen                     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_Connect_f,   }
{  CL_CheckForResend, CL_WritePacket (cl_main.c, cl_input.c). Copyright (C)    }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version. The legacy         }
{  protocol and the client challenge of CL_Connect_f are based on ioquake3     }
{  (GPL v2 or later).                                                          }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Quake3.DummyClient;
{$I DelphiDoom.Quake3.inc}

// Overflow and range checks are off: the time and the angle are 32 bit ints of the C.

interface

uses
  System.SysUtils, DelphiDoom.Net.Transport.Intf, DelphiDoom.Console.Q3.Intf, DelphiDoom.Net.Q3.Intf,
  DelphiDoom.Net.Q3.EntityStateCodec, DelphiDoom.Net.Q3.PlayerStateCodec, DelphiDoom.Net.Q3.ServerMessageParser,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientPacketWriter,
  DelphiDoom.Q3Host.ClientNetwork, DelphiDoom.Q3Host.Server, DelphiDoom.Q3Host.ClientDemo.Intf,
  DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.ServerLink.Intf, DelphiDoom.Q3Host.Pak.Intf,
  DelphiDoom.Q3Host.PureClient.Intf, DelphiDoom.Q3Host.Download.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>Where the dummy client is on its way into the game</summary>
  TQ3DummyClientPhase = (
    /// <summary>The server has no level yet</summary>
    Waiting,
    /// <summary>getchallenge and connect are going back and forth</summary>
    Connecting,
    /// <summary>Connected: the first packet is out, the gamestate (in fragments) is on its way</summary>
    Loading,
    /// <summary>The gamestate is in: a packet with a command goes every frame and the snapshots come</summary>
    Playing,
    /// <summary>A download failed (the server refused the file, or it arrived damaged): the client left the server</summary>
    Failed);

  /// <summary>
  ///   The client of a server, without a screen, a sound or a cgame: it joins over the network of the process
  ///   (the netchan of both sides on a wire in memory) or over a transport to a server elsewhere, takes the gamestate and the
  ///   snapshots through the parser of the messages and every frame sends a user command: the one of the source it
  ///   is given (the keyboard and mouse of the window), otherwise one that walks forward and turns, so the player
  ///   is in the game and the bots have somebody to see. What the C does in CL_Frame splits in two calls to be put
  ///   around the frame of the server: SendFrame before it and ReceiveFrame after. It also records what a server
  ///   sends in a demo, and plays one in place of a server (clc.demoplaying)
  /// </summary>
  TQ3DummyClient = class
  strict private
    const
      // PROTOCOL_VERSION of Quake III 1.32, until the composition root gives com_protocol
      DEFAULT_PROTOCOL = 68;
      // RETRANSMIT_TIMEOUT of getchallenge and connect
      RETRANSMIT_MILLISECONDS = 3000;
      // CL_ReadyToSendPacket: before the gamestate one packet a second; cl_maxpackets is held in these limits
      LOADING_PACKET_MILLISECONDS = 1000;
      DOWNLOAD_PACKET_MILLISECONDS = 50;
      MINIMUM_PACKETS = 15;
      MAXIMUM_PACKETS = 125;
    var
      FLink: IQ3ServerLink;
      FProtocol: Integer;
      FLegacyProtocol: Integer;
      FClientChallenge: Integer;
      FWaitingAnswer: Integer;
      FSilent: Integer;
      FState: TQ3ClientState;
      FStateIntf: IQ3HostClientState;
      FSink: IInterface;
      FEntityCodec: TQ3EntityStateCodec;
      FPlayerCodec: TQ3PlayerStateCodec;
      FCoder: IQ3HuffmanCoder;
      FArguments: IQ3CommandArguments;
      FParser: TQ3ServerMessageParser;
      FWriter: TQ3ClientPacketWriter;
      FNetwork: TQ3ClientNetwork;
      FPhase: TQ3DummyClientPhase;
      FFrames: Integer;
      FSnapshots: Integer;
      FLastSnapshot: Integer;
      FEntities: Integer;
      FCommands: IQ3UserCmdSource;
      // ps.delta_angles[PITCH] of the last snapshot and the gamestate it came with
      FDeltaPitch: Integer;
      FDeltaGamestate: Integer;
    FTimeWentBack: Boolean;
      // set for a client that goes faster than its server
      FMaxPackets: TFunc<Integer>;
      FTimeNudge: TFunc<Integer>;
      FLoopback: Boolean;
      FSinceLastPacket: Integer;
      FRecorder: IQ3ClientDemoRecorder;
      FDemo: IQ3ClientDemoPlayback;
      FPaks: IQ3PakChecksums;
      FPure: IQ3PureClient;
      FPakGamestate: Integer;
      FDownloads: IQ3ClientDownloads;
      FFileSystemRestarter: IQ3FileSystemRestarter;
      FOnSystemInfo: TProc<AnsiString>;
    procedure AddPureChecksums;
    function HasServer: Boolean;
    procedure SetDownloads(const ADownloads: IQ3ClientDownloads);
    procedure CheckDownloads;
    procedure SendPureChecksums;
    procedure SetRecorder(const ARecorder: IQ3ClientDemoRecorder);
    function CommandTime(AMilliseconds: Integer): Integer;
    function CreateLocalLink(const AServer: TQ3Server): IQ3ServerLink;
    function IsReadyToSend(APrimed: Boolean): Boolean;
    procedure SendPacket;
    procedure AddWalkCommand(AMilliseconds: Integer);
    procedure AddSourceCommand(AMilliseconds: Integer);
    procedure CountSnapshot;
    function GetServerMessageSequence: Integer;
    procedure CreateConnection(const ATransport: INetTransport; ALoopback: Boolean);
    procedure FreeConnection;
    function GetIsDropped: Boolean;
    function GetPrints: TArray<AnsiString>;
  public
    /// <summary>
    ///   The client speaks on ATransport (node 1 is the server) with the coder the server uses; it asks the server
    ///   only for its time. The arguments are the console's (the C has one tokenizer for everybody). Without
    ///   ACommands the player walks forward and turns. AMaxPackets (cl_maxpackets) is given for a client that goes
    ///   faster than its server: the time of a server of this process is then cl.serverTime (with ATimeNudge,
    ///   cl_timeNudge) and the packets to a server elsewhere are limited
    /// </summary>
    constructor Create(const AServer: TQ3Server; const ATransport: INetTransport;
      const AArguments: IQ3CommandArguments; const ACoder: IQ3HuffmanCoder;
      const ACommands: IQ3UserCmdSource = nil; const AMaxPackets: TFunc<Integer> = nil;
      const ATimeNudge: TFunc<Integer> = nil);
    destructor Destroy; override;
    /// <summary>CL_Disconnect: the connection goes, the state is cleared and the client waits for a server again</summary>
    procedure Disconnect;
    /// <summary>After Disconnect: the server the client joins when it runs, and the wire to it</summary>
    procedure Connect(const AServer: TQ3Server; const ATransport: INetTransport);
    /// <summary>
    ///   The connection starts again with another server: ATransport reaches it (node 1), ALoopback says if that
    ///   is a wire in memory
    /// </summary>
    procedure ConnectLink(const ALink: IQ3ServerLink; const ATransport: INetTransport; ALoopback: Boolean);
    /// <summary>
    ///   CL_Disconnect of a connected client: "disconnect", sent three times as a datagram may be lost
    /// </summary>
    procedure LeaveServer;
    /// <summary>The recorder of the demos; nil (the default): the client records nothing</summary>
    property Recorder: IQ3ClientDemoRecorder read FRecorder write SetRecorder;
    /// <summary>The protocol put in the userinfo of "connect" (com_protocol; 68 until it is given)</summary>
    property Protocol: Integer read FProtocol write FProtocol;
    /// <summary>com_legacyprotocol of ioquake3 (0, the default: 1.32 and OpenArena); see TQ3ClientNetwork</summary>
    property LegacyProtocol: Integer read FLegacyProtocol write FLegacyProtocol;
    /// <summary>clc.challenge that CL_Connect_f of ioquake3 draws at random: the composition root gives it</summary>
    property ClientChallenge: Integer read FClientChallenge write FClientChallenge;
    /// <summary>clc.compat: the connection is on the channel of 1.32 (True without network)</summary>
    function Compat: Boolean;
    /// <summary>cls.state is CA_ACTIVE on a server and there is a recorder: "record" may start</summary>
    function CanRecord: Boolean;
    /// <summary>The demo starts with the gamestate of now; False when the file cannot be opened</summary>
    function StartRecording(const AFileName: string): Boolean;
    /// <summary>The demo being recorded is closed; nothing without one. Disconnect does it too</summary>
    procedure StopRecording;
    /// <summary>clc.demorecording</summary>
    function IsRecording: Boolean;
    /// <summary>
    ///   The client leaves its server and plays the demo until the next Disconnect. False when the demo ends before
    ///   its gamestate
    /// </summary>
    function PlayDemo(const ADemo: IQ3ClientDemoPlayback): Boolean;
    /// <summary>
    ///   The checksums of the paks: with them the client tells every server it joins what it loaded (CL_SendPureChecksums,
    ///   after each gamestate). nil (the default): no "cp" is sent. A client with no screen has no cgame and no ui that
    ///   load their qvm: the two files are marked as read from the paks that hold them, as the C does when they load
    /// </summary>
    property Paks: IQ3PakChecksums read FPaks write FPaks;
    /// <summary>
    ///   What a gamestate says about the paks of the server (CL_SystemInfoChanged): the search list is limited to
    ///   them when the server is pure. nil (the default): the client is never pure. Used with <c>Paks</c>
    /// </summary>
    property PureClient: IQ3PureClient read FPure write FPure;
    /// <summary>
    ///   The downloads (CL_InitDownloads): after a gamestate the paks the server referenced and the client lacks are
    ///   asked for, and the client neither plays nor sends "cp" until the server sends the gamestate again. nil (the
    ///   default): no file is ever asked for
    /// </summary>
    property Downloads: IQ3ClientDownloads read FDownloads write SetDownloads;
    /// <summary>
    ///   FS_ConditionalRestart after a gamestate: with it a new checksum feed starts the file system again
    ///   (FS_Restart); nil (the default): the new feed only forgets the references and puts the paks of a pure server
    ///   first
    /// </summary>
    property FileSystemRestarter: IQ3FileSystemRestarter read FFileSystemRestarter write FFileSystemRestarter;
    /// <summary>
    ///   CL_SystemInfoChanged, the part about the variables: called with the systeminfo of every gamestate, before
    ///   FS_ConditionalRestart; the program follows the fs_game of a server with it. nil (the default): nothing
    /// </summary>
    property OnSystemInfo: TProc<AnsiString> read FOnSystemInfo write FOnSystemInfo;
    /// <summary>CL_ResetPureClientAtServer: "vdr" to the server; nothing in a demo or without a connection</summary>
    procedure ResetPureAtServer;
    /// <summary>
    ///   CL_SendPureChecksums out of the turn of a gamestate (vid_restart): "cp" to the server; nothing in a demo,
    ///   without a connection, without Paks or before the systeminfo
    /// </summary>
    procedure SendPureChecksumsNow;
    /// <summary>The demo being played; nil on a server</summary>
    property Demo: IQ3ClientDemoPlayback read FDemo;
    /// <summary>CL_SetCGameTime found the time of the snapshots going back (the ERR_DROP of the C)</summary>
    property TimeWentBack: Boolean read FTimeWentBack;
    /// <summary>The server has said "disconnect"</summary>
    property IsDropped: Boolean read GetIsDropped;
    /// <summary>The texts the server sent out of band (why it refuses, "disconnect")</summary>
    property Prints: TArray<AnsiString> read GetPrints;
    /// <summary>The milliseconds since the last datagram of the server</summary>
    property SilentMilliseconds: Integer read FSilent;
    /// <summary>The first half of the frame: the connection goes on, or a packet with a command goes to the server</summary>
    procedure SendFrame(AMilliseconds: Integer = 0);
    /// <summary>The second half of the frame: what the server sent is read</summary>
    procedure ReceiveFrame;
    /// <summary>Where the client is on its way into the game</summary>
    property Phase: TQ3DummyClientPhase read FPhase;
    /// <summary>The state the parser of the messages fills</summary>
    property State: TQ3ClientState read FState;
    /// <summary>The number of the last message of the server that was read</summary>
    property ServerMessageSequence: Integer read GetServerMessageSequence;
    /// <summary>The frames with a command that were sent</summary>
    property Frames: Integer read FFrames;
    /// <summary>The snapshots that came (each snapshot number counts once)</summary>
    property Snapshots: Integer read FSnapshots;
    /// <summary>The entities in the last snapshot</summary>
    property Entities: Integer read FEntities;
  end;

implementation

uses
  DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.Types,
  DelphiDoom.Q3Host.ClientMessageSink, DelphiDoom.Q3Host.PureClientCommand, DelphiDoom.Net.Q3.InfoString,
  DelphiDoom.Net.Q3.ServerMessage.Intf, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.ServerLink.Local;

{ TQ3DummyClient }

constructor TQ3DummyClient.Create(const AServer: TQ3Server; const ATransport: INetTransport;
  const AArguments: IQ3CommandArguments; const ACoder: IQ3HuffmanCoder; const ACommands: IQ3UserCmdSource;
  const AMaxPackets, ATimeNudge: TFunc<Integer>);
begin
  inherited Create;
  FCommands := ACommands;
  FMaxPackets := AMaxPackets;
  FTimeNudge := ATimeNudge;
  FCoder := ACoder;
  FArguments := AArguments;
  FState := TQ3ClientState.Create(AArguments);
  FStateIntf := FState;
  FLink := CreateLocalLink(AServer);
  CreateConnection(ATransport, True);
  FProtocol := DEFAULT_PROTOCOL;
  FLastSnapshot := -1;
  FPhase := TQ3DummyClientPhase.Waiting;
end;

procedure TQ3DummyClient.CreateConnection(const ATransport: INetTransport; ALoopback: Boolean);
begin
  FLoopback := ALoopback;
  FSinceLastPacket := 0;
  FSink := TQ3ClientMessageSink.Create(FState);
  (FSink as TQ3ClientMessageSink).Downloads := FDownloads;
  FEntityCodec := TQ3NetFactory.CreateEntityStateCodec;
  FPlayerCodec := TQ3NetFactory.CreatePlayerStateCodec;
  FParser := TQ3NetFactory.CreateServerMessageParser(FCoder, FEntityCodec, FPlayerCodec,
    FSink as IQ3ServerMessageSink);
  FWriter := TQ3ClientPacketWriter.Create(FState, FCoder);
  FNetwork := TQ3ClientNetwork.Create(ATransport, 1, ALoopback, FState, FParser, FWriter, FArguments, FCoder);
  FNetwork.Recorder := FRecorder;
end;

procedure TQ3DummyClient.SetDownloads(const ADownloads: IQ3ClientDownloads);
begin
  FDownloads := ADownloads;
  if Assigned(FSink) then
    (FSink as TQ3ClientMessageSink).Downloads := ADownloads;
end;

procedure TQ3DummyClient.SetRecorder(const ARecorder: IQ3ClientDemoRecorder);
begin
  FRecorder := ARecorder;
  if Assigned(FNetwork) then
    FNetwork.Recorder := ARecorder;
end;

function TQ3DummyClient.Compat: Boolean;
begin
  Result := not Assigned(FNetwork) or FNetwork.Compat;
end;

function TQ3DummyClient.CanRecord: Boolean;
const
  SNAPFLAG_NOT_ACTIVE = 2;
begin
  Result := Assigned(FRecorder) and Assigned(FNetwork) and (FPhase = TQ3DummyClientPhase.Playing) and
    FState.SnapshotValid and (FState.SnapshotFlags and SNAPFLAG_NOT_ACTIVE = 0);
end;

function TQ3DummyClient.StartRecording(const AFileName: string): Boolean;
begin
  Result := CanRecord and FRecorder.Start(AFileName, FParser, FNetwork.ServerMessageSequence);
end;

procedure TQ3DummyClient.StopRecording;
begin
  if Assigned(FRecorder) then
    FRecorder.Stop;
end;

function TQ3DummyClient.IsRecording: Boolean;
begin
  Result := Assigned(FRecorder) and FRecorder.IsRecording;
end;

function TQ3DummyClient.PlayDemo(const ADemo: IQ3ClientDemoPlayback): Boolean;
begin
  if not Assigned(ADemo) then
    raise EArgumentNilException.Create('ADemo');
  Disconnect;
  FDemo := ADemo;
  Result := FDemo.Start;
  if Result then
    FPhase := TQ3DummyClientPhase.Playing;
end;

function TQ3DummyClient.CreateLocalLink(const AServer: TQ3Server): IQ3ServerLink;
begin
  if Assigned(FMaxPackets) then
    Result := TQ3LocalServerLink.Create(AServer, FState, FTimeNudge)
  else
    Result := TQ3LocalServerLink.Create(AServer);
end;

function TQ3DummyClient.IsReadyToSend(APrimed: Boolean): Boolean;
var
  LPackets: Integer;
begin
  // a wire in memory takes every frame, and so does a client that goes at the rate of its server
  if not Assigned(FMaxPackets) or FLoopback then
    Exit(True);
  // CL_ReadyToSendPacket: when downloading, no less than 50 ms between packets and no wait of a second
  if Assigned(FDownloads) and FDownloads.IsActive then
    Exit(FSinceLastPacket >= DOWNLOAD_PACKET_MILLISECONDS);
  if not APrimed then
    Exit(FSinceLastPacket >= LOADING_PACKET_MILLISECONDS);
  LPackets := FMaxPackets();
  if LPackets < MINIMUM_PACKETS then
    LPackets := MINIMUM_PACKETS
  else if LPackets > MAXIMUM_PACKETS then
    LPackets := MAXIMUM_PACKETS;
  Result := FSinceLastPacket >= 1000 div LPackets;
end;

procedure TQ3DummyClient.SendPacket;
begin
  FSinceLastPacket := 0;
  FNetwork.SendPacket;
end;

procedure TQ3DummyClient.FreeConnection;
begin
  FreeAndNil(FNetwork);
  FreeAndNil(FWriter);
  FreeAndNil(FParser);
  FreeAndNil(FEntityCodec);
  FreeAndNil(FPlayerCodec);
  FSink := nil;
end;

procedure TQ3DummyClient.Disconnect;
begin
  // CL_Disconnect: the demo being recorded ends, the one being played is closed
  StopRecording;
  FDemo := nil;
  // the file that was coming is dropped
  if Assigned(FDownloads) then
    FDownloads.Cancel;
  FreeConnection;
  FState.ResetConnection;
  FPhase := TQ3DummyClientPhase.Waiting;
  FFrames := 0;
  FSnapshots := 0;
  FEntities := 0;
  FLastSnapshot := -1;
  FDeltaPitch := 0;
  FDeltaGamestate := 0;
  FPakGamestate := 0;
  FTimeWentBack := False;
  FWaitingAnswer := 0;
  FSilent := 0;
  if Assigned(FPure) then
    FPure.Disconnected;
end;

procedure TQ3DummyClient.Connect(const AServer: TQ3Server; const ATransport: INetTransport);
begin
  ConnectLink(CreateLocalLink(AServer), ATransport, True);
end;

procedure TQ3DummyClient.ConnectLink(const ALink: IQ3ServerLink; const ATransport: INetTransport;
  ALoopback: Boolean);
begin
  if not Assigned(ALink) then
    raise EArgumentNilException.Create('ALink');
  Disconnect;
  FLink := ALink;
  CreateConnection(ATransport, ALoopback);
end;

procedure TQ3DummyClient.LeaveServer;
var
  LTime: Integer;
begin
  if not Assigned(FNetwork) or (FNetwork.Connection <> TQ3ClientConnection.Connected) then
    Exit;
  FState.AddReliableCommand('disconnect');
  for LTime := 1 to 3 do
    FNetwork.SendPacket;
end;

function TQ3DummyClient.GetIsDropped: Boolean;
begin
  Result := Assigned(FNetwork) and (FPhase <> TQ3DummyClientPhase.Waiting) and
    (FNetwork.Connection = TQ3ClientConnection.Disconnected);
end;

function TQ3DummyClient.GetPrints: TArray<AnsiString>;
begin
  Result := nil;
  if Assigned(FNetwork) then
    Result := FNetwork.Prints;
end;

destructor TQ3DummyClient.Destroy;
begin
  StopRecording;
  FRecorder := nil;
  // it fills the state
  FDemo := nil;
  FreeConnection;
  FStateIntf := nil;
  inherited Destroy;
end;

function TQ3DummyClient.GetServerMessageSequence: Integer;
begin
  Result := 0;
  if Assigned(FDemo) then
    Result := FDemo.ServerMessageSequence
  else if Assigned(FNetwork) then
    Result := FNetwork.ServerMessageSequence;
end;

function TQ3DummyClient.CommandTime(AMilliseconds: Integer): Integer;
begin
  if Assigned(FDemo) then
    Result := FState.ServerTime
  else
    Result := FLink.CommandTime(AMilliseconds);
end;

procedure TQ3DummyClient.AddWalkCommand(AMilliseconds: Integer);
var
  LCommand: TQ3HostUserCmd;
begin
  LCommand := Default(TQ3HostUserCmd);
  // usercmd_t: serverTime, angles[3], buttons, weapon, forwardmove, rightmove, upmove
  PInteger(@LCommand[0])^ := FLink.CommandTime(AMilliseconds);
  // the yaw turns about 1.4 degrees a frame
  PInteger(@LCommand[8])^ := (FFrames * 256) and $FFFF;
  LCommand[21] := 100;
  FState.AddUserCommand(LCommand);
end;

procedure TQ3DummyClient.AddSourceCommand(AMilliseconds: Integer);
var
  LContext: TQ3CommandContext;
begin
  LContext := Default(TQ3CommandContext);
  LContext.ServerTime := CommandTime(AMilliseconds);
  LContext.Milliseconds := AMilliseconds;
  LContext.Weapon := FState.UserCmdValue;
  LContext.Sensitivity := FState.Sensitivity;
  LContext.Gamestate := FState.GamestateCount;
  // cl.snap goes away with CL_ClearState
  if FDeltaGamestate = LContext.Gamestate then
    LContext.DeltaPitch := FDeltaPitch;
  FState.AddUserCommand(FCommands.CreateCommand(LContext));
end;

procedure TQ3DummyClient.CountSnapshot;
var
  LNumber, LTime: Integer;
  LSnapshot: TQ3HostSnapshot;
  LPlayer: ^TQ3PlayerState;
begin
  FState.CurrentSnapshotNumber(LNumber, LTime);
  if (LNumber <> FLastSnapshot) and FState.TryGetSnapshot(LNumber, LSnapshot) then
  begin
    FLastSnapshot := LNumber;
    Inc(FSnapshots);
    FEntities := LSnapshot.NumEntities;
    LPlayer := @LSnapshot.PlayerState;
    FDeltaPitch := LPlayer.DeltaAngles[0];
    FDeltaGamestate := FState.GamestateCount;
  end;
end;

// CL_DownloadsComplete: FS_ConditionalRestart with the feed of the gamestate, the cgame and the ui load (and so
// reference their paks), then CL_SendPureChecksums with the serverId of the systeminfo
procedure TQ3DummyClient.SendPureChecksums;
var
  LFeedChanged: Boolean;
begin
  FPakGamestate := FState.GamestateCount;
  LFeedChanged := FPaks.ChecksumFeed <> FState.ChecksumFeed;
  // CL_SystemInfoChanged: the paks of the server limit the search list from now on
  if Assigned(FPure) then
    FPure.SystemInfoChanged(AnsiString(FState.ConfigString(1)));
  // CL_SystemInfoChanged: the variables of the server, fs_game among them
  if Assigned(FOnSystemInfo) then
    FOnSystemInfo(AnsiString(FState.ConfigString(1)));
  // FS_ConditionalRestart: the new feed starts the file system again, with the paks in the order of the server
  if Assigned(FFileSystemRestarter) then
    FFileSystemRestarter.ConditionalRestart(FState.ChecksumFeed)
  else
  begin
    FPaks.ChecksumFeed := FState.ChecksumFeed;
    if Assigned(FPure) and LFeedChanged then
      FPure.FileSystemRestarted;
  end;
  // CL_InitDownloads: the paks the server referenced and the client lacks come first; nothing is loaded (and no "cp"
  // goes) until the server sends the gamestate again
  if Assigned(FDownloads) and FDownloads.Start then
    Exit;
  AddPureChecksums;
end;

// CL_SendPureChecksums with the serverId of the systeminfo
procedure TQ3DummyClient.AddPureChecksums;
var
  LServerId: Integer;
begin
  FPaks.Touch('vm/cgame.qvm');
  FPaks.Touch('vm/ui.qvm');
  LServerId := StrToIntDef(string(TQ3InfoString.ValueForKey(FState.ConfigString(1), 'sv_serverid')), 0);
  FState.AddReliableCommand(TQ3PureClientCommand.Checksums(FPaks, LServerId));
end;

function TQ3DummyClient.HasServer: Boolean;
begin
  Result := not Assigned(FDemo) and Assigned(FNetwork) and (FNetwork.Connection = TQ3ClientConnection.Connected);
end;

procedure TQ3DummyClient.ResetPureAtServer;
begin
  if HasServer then
    FState.AddReliableCommand(TQ3PureClientCommand.ResetText);
end;

procedure TQ3DummyClient.SendPureChecksumsNow;
begin
  if HasServer and Assigned(FPaks) and (FState.ConfigString(1) <> '') then
    AddPureChecksums;
end;

procedure TQ3DummyClient.SendFrame(AMilliseconds: Integer);
begin
  if Assigned(FDemo) then
  begin
    FDemo.AddRealTime(AMilliseconds);
    // CL_CreateNewCommands runs in a demo too (cgame reads the commands); CL_WritePacket sends nothing
    if (FPhase = TQ3DummyClientPhase.Playing) and Assigned(FCommands) then
      AddSourceCommand(AMilliseconds);
    Exit;
  end;
  if not Assigned(FNetwork) then
    Exit;
  Inc(FSilent, AMilliseconds);
  Inc(FSinceLastPacket, AMilliseconds);
  // CL_Frame: cls.realtime goes on also while the client is loading
  FLink.AddRealTime(AMilliseconds);
  // CL_Frame: CL_cURL_PerformDownload, the bytes of a pak fetched over HTTP
  if Assigned(FDownloads) and (FPhase = TQ3DummyClientPhase.Loading) then
  begin
    FDownloads.Frame;
    CheckDownloads;
  end;
  case FPhase of
    TQ3DummyClientPhase.Waiting:
      if FLink.IsReady then
      begin
        FNetwork.LegacyProtocol := FLegacyProtocol;
        FNetwork.ClientChallenge := FClientChallenge;
        FNetwork.Connect(FLink.Userinfo, FProtocol, FLink.QPort);
        FPhase := TQ3DummyClientPhase.Connecting;
        FWaitingAnswer := 0;
        FSilent := 0;
      end;
    TQ3DummyClientPhase.Connecting:
      if FNetwork.Connection = TQ3ClientConnection.Connected then
      begin
        // the first packet has a server id that is not the server's: the gamestate comes back
        SendPacket;
        FPhase := TQ3DummyClientPhase.Loading;
      end
      else
      begin
        // CL_CheckForResend: a datagram of the network may be lost
        Inc(FWaitingAnswer, AMilliseconds);
        if FWaitingAnswer >= RETRANSMIT_MILLISECONDS then
        begin
          FWaitingAnswer := 0;
          FNetwork.Resend;
        end;
      end;
    TQ3DummyClientPhase.Loading:
      // a gamestate that is longer than a datagram comes in pieces, one for each frame of the server
      if IsReadyToSend(False) then
        SendPacket;
    TQ3DummyClientPhase.Playing:
      begin
        Inc(FFrames);
        if Assigned(FCommands) then
          AddSourceCommand(AMilliseconds)
        else
          AddWalkCommand(AMilliseconds);
        // a command that is not sent now goes with the next packet
        if IsReadyToSend(True) then
          SendPacket;
      end;
  end;
end;

// a download that failed: ERR_DROP of the C, the client leaves the server
procedure TQ3DummyClient.CheckDownloads;
begin
  if not Assigned(FDownloads) or not FDownloads.HasFailed or (FPhase = TQ3DummyClientPhase.Failed) then
    Exit;
  LeaveServer;
  FPhase := TQ3DummyClientPhase.Failed;
end;

procedure TQ3DummyClient.ReceiveFrame;
var
  LRefusal: string;
begin
  if Assigned(FDemo) then
  begin
    FDemo.Frame;
    CountSnapshot;
    Exit;
  end;
  if not Assigned(FNetwork) then
    Exit;
  if FNetwork.Poll > 0 then
    FSilent := 0;
  if Assigned(FDownloads) and (FPhase <> TQ3DummyClientPhase.Failed) and FNetwork.TakeDownloadRefusal(LRefusal) then
    FDownloads.Refused(LRefusal);
  if Assigned(FPaks) and (FPhase <> TQ3DummyClientPhase.Failed) and (FState.GamestateCount <> FPakGamestate) and
    (FState.ConfigString(1) <> '') then
    SendPureChecksums;
  CheckDownloads;
  if (FPhase = TQ3DummyClientPhase.Loading) and (FState.ConfigString(1) <> '') and
    not (Assigned(FDownloads) and FDownloads.IsActive) then
    FPhase := TQ3DummyClientPhase.Playing;
  if FPhase = TQ3DummyClientPhase.Playing then
  begin
    CountSnapshot;
    // CL_Frame: CL_SetCGameTime comes after the messages of the server and before the screen
    if not FLink.SetGameTime then
      FTimeWentBack := True;
  end;
end;

end.
