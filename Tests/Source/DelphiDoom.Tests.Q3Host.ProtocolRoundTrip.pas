{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the protocols 68 and 71   }
{  of ioquake3 between our server and our client on a wire in memory, with a   }
{  demo recorded by the client and read back                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ProtocolRoundTrip;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, System.Generics.Collections,
  DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.ServerMessage.Intf;

type
  /// <summary>Keeps the snapshots and the configstrings of a demo that is read back</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3RoundTripSink = class(TInterfacedObject, IQ3ServerMessageSink)
  strict private
    FSnapshots: TList<TQ3Snapshot>;
    FConfigStrings: TDictionary<Integer, AnsiString>;
  public
    /// <summary>Starts empty</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure ReliableAcknowledge(AValue: Integer);
    /// <inheritdoc/>
    procedure ServerCommand(ASequence: Integer; const AText: AnsiString);
    /// <inheritdoc/>
    procedure GamestateBegin(AServerCommandSequence: Integer);
    /// <inheritdoc/>
    procedure ConfigString(AIndex: Integer; const AText: AnsiString);
    /// <inheritdoc/>
    procedure Baseline(ANumber: Integer; const AState: TQ3EntityState);
    /// <inheritdoc/>
    procedure GamestateEnd(AClientNum, AChecksumFeed: Integer);
    /// <inheritdoc/>
    procedure Snapshot(const ASnapshot: TQ3Snapshot);
    /// <inheritdoc/>
    procedure Download(ABlock, ATotalSize: Integer; const AData: TBytes);
    /// <summary>The valid snapshots, in order</summary>
    property Snapshots: TList<TQ3Snapshot> read FSnapshots;
    /// <summary>The configstrings of the last gamestate</summary>
    property ConfigStrings: TDictionary<Integer, AnsiString> read FConfigStrings;
  end;

  /// <summary>
  ///   ioquake3 against ioquake3, 1.32 and OpenArena: the server and the client of this repository connect over the
  ///   netchan (getchallenge with or without the client challenge, challengeResponse with one or three numbers,
  ///   connect, connectResponse), play, and the client records a demo; the demo read back must give the snapshots
  ///   the client had while it played. Answers worked out on cl_main.c and sv_client.c of ioquake3 (no executable of
  ///   ioquake3 was run): who speaks which channel and the name of the demo
  /// </summary>
  [TestFixture]
  [Category('Q3Host')]
  [Category('OpenArena')]
  // stile-ok: S05 il finto serve solo a questa fixture
  TTestQ3ProtocolRoundTrip = class
  public
    [TestCase('1.32 con 1.32', '68,0,68,0,True,demos/giro.dm_68')]
    [TestCase('ioquake3 con ioquake3', '71,68,71,68,False,demos/giro.dm_71')]
    [TestCase('ioquake3 verso 1.32', '68,0,71,68,True,demos/giro.dm_68')]
    [TestCase('1.32 verso ioquake3', '71,68,68,0,True,demos/giro.dm_68')]
    [TestCase('OpenArena 71', '71,0,71,0,True,demos/giro.dm_71')]
    procedure IlGiroDovrebbeGiocareERegistrareUnaDemoCheSiRilegge(AServerProtocol, AServerLegacy, AClientProtocol,
      AClientLegacy: Integer; ACompat: Boolean; const ADemoName: string);
    [Test]
    procedure UnClientIoquake3VersoOpenArenaDovrebbeEssereRifiutato;
    [Test]
    procedure OgniGetchallengeDiIoquake3DovrebbeRidareIlChallengeDelClientNuovo;
    [Test]
    procedure UnNomeDelGiocoDiversoDovrebbeEssereRifiutatoDaIoquake3;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Intf, DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.EntityStateCodec,
  DelphiDoom.Net.Q3.PlayerStateCodec, DelphiDoom.Net.Q3.ServerMessageParser, DelphiDoom.Net.Q3.DemoReader,
  DelphiDoom.Net.Q3.ProtocolProfile, DelphiDoom.Q3Host.ClientNetwork, DelphiDoom.Q3Host.ClientDemo.Intf,
  DelphiDoom.Q3Host.ClientDemoRecorder, DelphiDoom.Tests.Q3Host.LoopRig, DelphiDoom.Tests.Q3Host.ClientDemo;

const
  FRAMES = 30;

function Fingerprint(const ASnapshot: TQ3Snapshot): string;
var
  LBytes: PByte;
  LIndex: Integer;
  LHash: Cardinal;
begin
  LHash := 2166136261;
  LBytes := PByte(@ASnapshot.PlayerState);
  for LIndex := 0 to SizeOf(ASnapshot.PlayerState) - 1 do
  begin
    LHash := LHash xor LBytes[LIndex];
    LHash := LHash * 16777619;
  end;
  Result := Format('time=%d entities=%d ps=%.8x', [ASnapshot.ServerTime, ASnapshot.NumEntities, LHash]);
end;

{ TQ3RoundTripSink }

constructor TQ3RoundTripSink.Create;
begin
  inherited Create;
  FSnapshots := TList<TQ3Snapshot>.Create;
  FConfigStrings := TDictionary<Integer, AnsiString>.Create;
end;

destructor TQ3RoundTripSink.Destroy;
begin
  FConfigStrings.Free;
  FSnapshots.Free;
  inherited Destroy;
end;

procedure TQ3RoundTripSink.ReliableAcknowledge(AValue: Integer);
begin
end;

procedure TQ3RoundTripSink.ServerCommand(ASequence: Integer; const AText: AnsiString);
begin
end;

procedure TQ3RoundTripSink.GamestateBegin(AServerCommandSequence: Integer);
begin
  FConfigStrings.Clear;
end;

procedure TQ3RoundTripSink.ConfigString(AIndex: Integer; const AText: AnsiString);
begin
  FConfigStrings.AddOrSetValue(AIndex, AText);
end;

procedure TQ3RoundTripSink.Baseline(ANumber: Integer; const AState: TQ3EntityState);
begin
end;

procedure TQ3RoundTripSink.GamestateEnd(AClientNum, AChecksumFeed: Integer);
begin
end;

procedure TQ3RoundTripSink.Snapshot(const ASnapshot: TQ3Snapshot);
begin
  FSnapshots.Add(ASnapshot);
end;

procedure TQ3RoundTripSink.Download(ABlock, ATotalSize: Integer; const AData: TBytes);
begin
end;

{ TTestQ3ProtocolRoundTrip }

procedure TTestQ3ProtocolRoundTrip.IlGiroDovrebbeGiocareERegistrareUnaDemoCheSiRilegge(AServerProtocol,
  AServerLegacy, AClientProtocol, AClientLegacy: Integer; ACompat: Boolean; const ADemoName: string);
var
  LFiles: IGameFileSystem;
  LSession: TQ3LoopSession;
  LDisk: TQ3DemoDisk;
  LDiskKeeper: IInterface;
  LRecorder: IQ3ClientDemoRecorder;
  LProfile: TQ3ProtocolProfile;
  LName: string;
  LLive: TDictionary<Integer, string>;
  LSink: TQ3RoundTripSink;
  LSinkKeeper: IQ3ServerMessageSink;
  LEntityCodec: TQ3EntityStateCodec;
  LPlayerCodec: TQ3PlayerStateCodec;
  LParser: TQ3ServerMessageParser;
  LStream: TBytesStream;
  LReader: TQ3DemoReader;
  LSequence, LIndex: Integer;
  LData: TBytes;
  LSnapshot: TQ3Snapshot;
  LExpected: string;
begin
  LFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
  LSession := TQ3LoopSession.Create(LFiles, True, 0, nil, AServerProtocol, AServerLegacy);
  LLive := TDictionary<Integer, string>.Create;
  LDisk := TQ3DemoDisk.Create;
  LDiskKeeper := LDisk;
  try
    LSession.Connect('oa_dm1', AClientProtocol, AClientLegacy);
    // the two ends agree on the channel: with the checksum the packets of one would be dropped by the other
    Assert.AreEqual(ACompat, LSession.ClientNetwork.Compat, 'compat del client');
    Assert.AreEqual(ACompat, LSession.ClientNetwork.Netchan.Compat, 'canale del client');
    Assert.AreEqual(ACompat, LSession.Server.ClientCompat(LSession.Slot), 'compat del server');
    Assert.AreEqual(LSession.ClientNetwork.Challenge, LSession.Server.ClientChallenge(LSession.Slot));

    // CL_Record_f: the name follows clc.compat
    Assert.IsTrue(TQ3ProtocolProfile.TryForVersions(AClientProtocol, AClientLegacy, LProfile));
    LName := LProfile.RecordFileName('giro', LSession.ClientNetwork.Compat);
    Assert.AreEqual(ADemoName, LName);
    LRecorder := TQ3ClientDemoRecorder.Create(LSession.Client.State, LDisk, LSession.Client.Coder);
    Assert.IsTrue(LRecorder.Start(LName, LSession.Client.Parser, LSession.ClientNetwork.ServerMessageSequence));
    LSession.ClientNetwork.Recorder := LRecorder;
    for LIndex := 1 to FRAMES do
    begin
      LSession.Frame;
      LSnapshot := LSession.Client.Parser.CurrentSnapshot;
      if LSnapshot.Valid then
        LLive.AddOrSetValue(LSnapshot.MessageNum, Fingerprint(LSnapshot));
    end;
    LRecorder.Stop;
    LSession.ClientNetwork.Recorder := nil;
    Assert.IsTrue(LLive.Count >= FRAMES div 2, 'snapshot vivi: ' + IntToStr(LLive.Count));

    // the demo read back from zero, as CL_PlayDemo_f does
    LSink := TQ3RoundTripSink.Create;
    LSinkKeeper := LSink;
    LEntityCodec := TQ3NetFactory.CreateEntityStateCodec;
    LPlayerCodec := TQ3NetFactory.CreatePlayerStateCodec;
    LParser := TQ3ServerMessageParser.Create(LSession.Client.Coder, LEntityCodec, LPlayerCodec, LSinkKeeper);
    LStream := TBytesStream.Create(LDisk.Bytes(LName));
    LReader := TQ3DemoReader.Create(LStream);
    try
      LParser.SkipsVoip := LProfile.IsIoquake3;
      while LReader.ReadMessage(LSequence, LData) = drMessage do
        LParser.ParseMessage(LData, Length(LData), LSequence);
      Assert.AreEqual(LSession.Client.State.ConfigString(0), LSink.ConfigStrings[0], 'serverinfo');
      Assert.AreEqual(LSession.Client.State.ConfigString(1), LSink.ConfigStrings[1], 'systeminfo');
      Assert.IsTrue(LSink.Snapshots.Count >= FRAMES div 2, 'snapshot della demo: ' + IntToStr(LSink.Snapshots.Count));
      Assert.IsTrue(LSink.Snapshots[0].DeltaNum <= 0, 'la demo comincia senza delta');
      for LSnapshot in LSink.Snapshots do
        if LLive.TryGetValue(LSnapshot.MessageNum, LExpected) then
          Assert.AreEqual(LExpected, Fingerprint(LSnapshot), 'messaggio ' + IntToStr(LSnapshot.MessageNum))
        else
          Assert.IsTrue(LSnapshot.MessageNum < LSink.Snapshots[LSink.Snapshots.Count - 1].MessageNum,
            'snapshot della demo mai visto dal client: ' + IntToStr(LSnapshot.MessageNum));
      // the last snapshot the client had is the last of the demo
      Assert.AreEqual(Fingerprint(LSession.Client.Parser.CurrentSnapshot),
        Fingerprint(LSink.Snapshots[LSink.Snapshots.Count - 1]));
    finally
      LReader.Free;
      LStream.Free;
      LParser.Free;
      LPlayerCodec.Free;
      LEntityCodec.Free;
    end;
  finally
    LRecorder := nil;
    LDiskKeeper := nil;
    LLive.Free;
    LSession.Free;
    LFiles.Shutdown;
  end;
end;

procedure TTestQ3ProtocolRoundTrip.UnClientIoquake3VersoOpenArenaDovrebbeEssereRifiutato;
var
  LFiles: IGameFileSystem;
  LSession: TQ3LoopSession;
  LPrints: TArray<AnsiString>;
begin
  // ioquake3 71 and OpenArena 71: the server of OpenArena answers "challengeResponse n", the client falls back to
  // its legacy 68, which the server refuses (cl_main.c 2686 and the 1.32 check of SV_DirectConnect)
  LFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
  LSession := TQ3LoopSession.Create(LFiles, True, 0, nil, 71, 0);
  try
    LSession.ClientNetwork.LegacyProtocol := 68;
    LSession.ClientNetwork.ClientChallenge := 4321;
    LPrints := LSession.ConnectOnNetwork('oa_dm1', 71);
    Assert.IsTrue(LSession.ClientNetwork.Compat);
    Assert.AreEqual<Integer>(1, Length(LPrints));
    Assert.IsTrue(Pos('Server uses protocol version 71', string(LPrints[0])) > 0, string(LPrints[0]));
    Assert.AreEqual(0, LSession.Server.ConnectedCount);
  finally
    LSession.Free;
    LFiles.Shutdown;
  end;
end;

procedure TTestQ3ProtocolRoundTrip.OgniGetchallengeDiIoquake3DovrebbeRidareIlChallengeDelClientNuovo;
var
  LFiles: IGameFileSystem;
  LSession: TQ3LoopSession;
  LAddress: TQ3NetAddress;
  LFirst, LSecond: TArray<string>;
begin
  // SV_GetChallenge di ioquake3: il ciclo finisce sempre con i == MAX_CHALLENGES, ogni richiesta ha un record nuovo
  LFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
  LSession := TQ3LoopSession.Create(LFiles, False, 0, nil, 71, 68);
  try
    LAddress := Default(TQ3NetAddress);
    LAddress.AddressType := Ord(natIp);
    LAddress.Ip[0] := 10;
    LAddress.Ip[3] := 7;
    LAddress.Port := 27960;
    LSession.Server.GetChallenge(LAddress, '111', 'Quake3Arena');
    LSession.Server.GetChallenge(LAddress, '222', '');
    Assert.AreEqual(2, LSession.OutOfBandTexts.Count, LSession.OutOfBandTexts.Text);
    LFirst := LSession.OutOfBandTexts[0].Split([' ']);
    LSecond := LSession.OutOfBandTexts[1].Split([' ']);
    Assert.AreEqual('challengeResponse', LFirst[0]);
    Assert.AreEqual('111', LFirst[2]);
    Assert.AreEqual('71', Trim(LFirst[3]));
    Assert.AreEqual('222', LSecond[2]);
    Assert.AreNotEqual(LFirst[1], LSecond[1], 'challenge nuovo a ogni richiesta');
  finally
    LSession.Free;
    LFiles.Shutdown;
  end;
end;

procedure TTestQ3ProtocolRoundTrip.UnNomeDelGiocoDiversoDovrebbeEssereRifiutatoDaIoquake3;
var
  LFiles: IGameFileSystem;
  LSession: TQ3LoopSession;
  LAddress: TQ3NetAddress;
begin
  LFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
  LSession := TQ3LoopSession.Create(LFiles, False, 0, nil, 71, 68);
  try
    LAddress := Default(TQ3NetAddress);
    LAddress.AddressType := Ord(natIp);
    LSession.Server.GetChallenge(LAddress, '5', 'foobar');
    Assert.AreEqual(1, LSession.OutOfBandTexts.Count);
    Assert.Contains(LSession.OutOfBandTexts[0], 'Game mismatch: This is a Quake3Arena server');
  finally
    LSession.Free;
    LFiles.Shutdown;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ProtocolRoundTrip);

end.
