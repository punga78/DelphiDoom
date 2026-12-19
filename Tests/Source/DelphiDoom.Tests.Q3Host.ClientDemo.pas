{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the demos of the client (record, playback, time)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientDemo;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, System.Generics.Collections,
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.EntityStateCodec,
  DelphiDoom.Net.Q3.PlayerStateCodec, DelphiDoom.Net.Q3.ServerMessageParser,
  DelphiDoom.Net.Q3.ServerMessage.Intf, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientServerTime, DelphiDoom.Q3Host.ClientDemo.Intf;

type
  /// <summary>Keeps the bytes of the files written</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3DemoDisk = class(TInterfacedObject, IGameFileWriter)
  strict private
    FFiles: TDictionary<string, TBytesStream>;
  public
    /// <summary>Starts with no file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The bytes of a file, nil when it was never opened</summary>
    function Bytes(const AName: string): TBytes;
    /// <inheritdoc/>
    function OpenFileWrite(const ARelativePath: string;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): IGameWriteFile;
    /// <inheritdoc/>
    function OpenFileAppend(const ARelativePath: string; ASync: Boolean = False;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): IGameWriteFile;
    /// <inheritdoc/>
    function WriteFile(const ARelativePath: string; const AData: TBytes;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): Integer;
    /// <inheritdoc/>
    procedure RemoveFile(const ARelativePath: string);
    /// <inheritdoc/>
    function RelativePathToOSPath(const ARelativePath: string; ABase: TGameWriteBase = TGameWriteBase.SavePath): string;
  end;

  [TestFixture]
  [Category('Q3Host')]
  // stile-ok: S05 il disco finto serve solo a questa fixture
  TTestQ3ClientDemo = class
  strict private
    FArguments: IQ3CommandArguments;
    FCoder: IQ3HuffmanCoder;
    FDisk: TQ3DemoDisk;
    FDiskKeeper: IGameFileWriter;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FPlayed: TQ3ClientState;
    FPlayedKeeper: IQ3HostClientState;
    FEntityCodec: TQ3EntityStateCodec;
    FPlayerCodec: TQ3PlayerStateCodec;
    FParser: TQ3ServerMessageParser;
    FRecorder: IQ3ClientDemoRecorder;
    FPending: TQueue<Integer>;
    FMessage: Integer;
    FTimedemo: Boolean;
    function CommandMessage(ASequence: Integer; const AText: AnsiString): TBytes;
    function NewPlayer: IQ3ClientDemoPlayback;
    function ReadPending: Boolean;
    procedure GiveSnapshot(AServerTime: Integer);
    function NewDemoTime: TQ3ClientServerTime;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaDemoRegistrataDovrebbeRidareIlGamestate;
    [Test]
    procedure IMessaggiPrimaDiUnoSnapshotSenzaDeltaNonDovrebberoEssereScritti;
    [Test]
    procedure LaRiproduzioneDovrebbeSaltareIlPrimoFrameELeggereFinoAllaFine;
    [Test]
    procedure UnFileSenzaGamestateNonDovrebbePartire;
    [Test]
    procedure IlTempoDiUnaDemoDovrebbeLeggereFinoAUnoSnapshotPiuAvanti;
    [Test]
    procedure DovrebbeRifiutareLoStatoDelClientNil;
    [Test]
    procedure DovrebbeRifiutareIlFileSystemNil;
    [Test]
    procedure DovrebbeRifiutareIlCodificatoreHuffmanNil;
    [Test]
    procedure IlTimedemoDovrebbeAvanzareDiCinquantaMillisecondiAFrame;
  end;

implementation

uses
  DelphiDoom.Console.Q3.CommandArguments, DelphiDoom.Net.Q3.Factory, DelphiDoom.Net.Q3.Message,
  DelphiDoom.Q3Host.ClientDemoRecorder, DelphiDoom.Q3Host.ClientDemoPlayer, DelphiDoom.Q3Host.ClientMessageSink;

type
  TQ3DemoDiskFile = class(TInterfacedObject, IGameWriteFile)
  strict private
    FStream: TBytesStream;
  public
    constructor Create(const AStream: TBytesStream);
    function GetName: string;
    function GetFullPath: string;
    function GetLength: Int64;
    function GetIsAppend: Boolean;
    function Write(const ABytes: TBytes): Integer;
    function WriteText(const AText: AnsiString): Integer;
    procedure Flush;
  end;

constructor TQ3DemoDiskFile.Create(const AStream: TBytesStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TQ3DemoDiskFile.GetName: string;
begin
  Result := '';
end;

function TQ3DemoDiskFile.GetFullPath: string;
begin
  Result := '';
end;

function TQ3DemoDiskFile.GetLength: Int64;
begin
  Result := FStream.Size;
end;

function TQ3DemoDiskFile.GetIsAppend: Boolean;
begin
  Result := False;
end;

function TQ3DemoDiskFile.Write(const ABytes: TBytes): Integer;
begin
  Result := Length(ABytes);
  if Result > 0 then
    FStream.WriteBuffer(ABytes[0], Result);
end;

function TQ3DemoDiskFile.WriteText(const AText: AnsiString): Integer;
begin
  Result := 0;
end;

procedure TQ3DemoDiskFile.Flush;
begin
end;

{ TQ3DemoDisk }

constructor TQ3DemoDisk.Create;
begin
  inherited Create;
  FFiles := TObjectDictionary<string, TBytesStream>.Create([doOwnsValues]);
end;

destructor TQ3DemoDisk.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

function TQ3DemoDisk.Bytes(const AName: string): TBytes;
var
  LStream: TBytesStream;
begin
  Result := nil;
  if FFiles.TryGetValue(AName, LStream) then
    Result := Copy(LStream.Bytes, 0, LStream.Size);
end;

function TQ3DemoDisk.OpenFileWrite(const ARelativePath: string; ABase: TGameWriteBase): IGameWriteFile;
var
  LStream: TBytesStream;
begin
  LStream := TBytesStream.Create;
  FFiles.AddOrSetValue(ARelativePath, LStream);
  Result := TQ3DemoDiskFile.Create(LStream);
end;

function TQ3DemoDisk.OpenFileAppend(const ARelativePath: string; ASync: Boolean;
  ABase: TGameWriteBase): IGameWriteFile;
begin
  Result := nil;
end;

function TQ3DemoDisk.WriteFile(const ARelativePath: string; const AData: TBytes; ABase: TGameWriteBase): Integer;
begin
  Result := -1;
end;

procedure TQ3DemoDisk.RemoveFile(const ARelativePath: string);
begin
  FFiles.Remove(ARelativePath);
end;

function TQ3DemoDisk.RelativePathToOSPath(const ARelativePath: string; ABase: TGameWriteBase): string;
begin
  Result := ARelativePath;
end;

{ TTestQ3ClientDemo }

procedure TTestQ3ClientDemo.Setup;
var
  LSink: IQ3ServerMessageSink;
begin
  FArguments := TQ3CommandArguments.Create;
  FCoder := TQ3NetFactory.CreateMessageHuffman;
  FDisk := TQ3DemoDisk.Create;
  FDiskKeeper := FDisk;
  FState := TQ3ClientState.Create(FArguments);
  FStateKeeper := FState;
  FPlayed := TQ3ClientState.Create(FArguments);
  FPlayedKeeper := FPlayed;
  FState.GamestateConfigString(0, '\mapname\oa_dm1');
  FState.GamestateConfigString(5, '');
  FState.GamestateConfigString(20, 'twenty');
  FState.SetServerCommandSequence(7);
  FState.GamestateEnd(3, 12345);
  FEntityCodec := TQ3NetFactory.CreateEntityStateCodec;
  FPlayerCodec := TQ3NetFactory.CreatePlayerStateCodec;
  LSink := TQ3ClientMessageSink.Create(FState);
  FParser := TQ3NetFactory.CreateServerMessageParser(FCoder, FEntityCodec, FPlayerCodec, LSink);
  FRecorder := TQ3ClientDemoRecorder.Create(FState, FDisk, FCoder);
  FPending := TQueue<Integer>.Create;
  FMessage := 0;
  FTimedemo := False;
end;

procedure TTestQ3ClientDemo.TearDown;
begin
  FRecorder := nil;
  FPending.Free;
  FParser.Free;
  FEntityCodec.Free;
  FPlayerCodec.Free;
  FStateKeeper := nil;
  FPlayedKeeper := nil;
  FDiskKeeper := nil;
  FCoder := nil;
  FArguments := nil;
end;

function TTestQ3ClientDemo.CommandMessage(ASequence: Integer; const AText: AnsiString): TBytes;
var
  LBuffer: TBytes;
  LMessage: TQ3Message;
begin
  SetLength(LBuffer, Q3_MAX_MSGLEN);
  LMessage := TQ3NetFactory.CreateMessage(FCoder);
  try
    LMessage.Init(LBuffer, Length(LBuffer));
    LMessage.Bitstream;
    LMessage.WriteLong(0);
    LMessage.WriteByte(Q3_SVC_SERVERCOMMAND);
    LMessage.WriteLong(ASequence);
    LMessage.WriteString(AText);
    LMessage.WriteByte(Q3_SVC_EOF);
    Result := Copy(LMessage.Data, 0, LMessage.CurSize);
  finally
    LMessage.Free;
  end;
end;

function TTestQ3ClientDemo.NewPlayer: IQ3ClientDemoPlayback;
begin
  Result := TQ3ClientDemoPlayer.Create(FPlayed, FCoder, FDisk.Bytes('demos/a.dm_68'),
    function: Integer
    begin
      Result := 0;
    end);
end;

procedure TTestQ3ClientDemo.LaDemoRegistrataDovrebbeRidareIlGamestate;
var
  LPlayer: IQ3ClientDemoPlayback;
  LText: AnsiString;
begin
  Assert.IsTrue(FRecorder.Start('demos/a.dm_68', FParser, 100));
  FRecorder.Stop;
  LPlayer := NewPlayer;
  Assert.IsTrue(LPlayer.Start);
  Assert.IsTrue(FPlayed.DemoPlaying);
  Assert.AreEqual<Integer>(99, LPlayer.ServerMessageSequence);
  Assert.AreEqual<Integer>(3, FPlayed.ConnectedClientNumber);
  Assert.AreEqual<Integer>(12345, FPlayed.ChecksumFeed);
  Assert.AreEqual<Integer>(7, FPlayed.ServerCommandSequence);
  Assert.IsTrue(FPlayed.TryGetConfigString(0, LText));
  Assert.AreEqual('\mapname\oa_dm1', string(LText));
  // empty but set, as in the gamestate it came from; never set stays unset
  Assert.IsTrue(FPlayed.TryGetConfigString(5, LText));
  Assert.IsFalse(FPlayed.TryGetConfigString(6, LText));
  Assert.AreEqual('twenty', string(FPlayed.ConfigString(20)));
end;

procedure TTestQ3ClientDemo.IMessaggiPrimaDiUnoSnapshotSenzaDeltaNonDovrebberoEssereScritti;
var
  LOnlyGamestate: Integer;
begin
  Assert.IsTrue(FRecorder.Start('demos/a.dm_68', FParser, 100));
  Assert.IsTrue(FRecorder.IsWaiting);
  LOnlyGamestate := Length(FDisk.Bytes('demos/a.dm_68'));
  FRecorder.MessageReceived(100, CommandMessage(8, 'print "before"'), False);
  Assert.AreEqual<Integer>(LOnlyGamestate, Length(FDisk.Bytes('demos/a.dm_68')));
  FRecorder.MessageReceived(101, CommandMessage(8, 'print "full"'), True);
  Assert.IsFalse(FRecorder.IsWaiting);
  Assert.IsTrue(Length(FDisk.Bytes('demos/a.dm_68')) > LOnlyGamestate);
end;

procedure TTestQ3ClientDemo.LaRiproduzioneDovrebbeSaltareIlPrimoFrameELeggereFinoAllaFine;
var
  LPlayer: IQ3ClientDemoPlayback;
begin
  Assert.IsTrue(FRecorder.Start('demos/a.dm_68', FParser, 100));
  FRecorder.MessageReceived(100, CommandMessage(8, 'print "x"'), True);
  FRecorder.Stop;
  LPlayer := NewPlayer;
  Assert.IsTrue(LPlayer.Start);
  LPlayer.Frame;
  Assert.AreEqual<Integer>(7, FPlayed.ServerCommandSequence);
  LPlayer.Frame;
  Assert.AreEqual<Integer>(8, FPlayed.ServerCommandSequence);
  Assert.AreEqual<Integer>(100, LPlayer.ServerMessageSequence);
  Assert.IsFalse(LPlayer.IsFinished);
  LPlayer.Frame;
  Assert.IsTrue(LPlayer.IsFinished);
  Assert.IsFalse(LPlayer.IsTruncated);
end;

procedure TTestQ3ClientDemo.UnFileSenzaGamestateNonDovrebbePartire;
var
  LPlayer: IQ3ClientDemoPlayback;
begin
  LPlayer := NewPlayer;
  Assert.IsFalse(LPlayer.Start);
  Assert.IsTrue(LPlayer.IsFinished);
end;

procedure TTestQ3ClientDemo.GiveSnapshot(AServerTime: Integer);
var
  LSnapshot: TQ3ClientSnapshot;
begin
  Inc(FMessage);
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := FMessage;
  LSnapshot.ServerTime := AServerTime;
  FState.AddSnapshot(LSnapshot, nil);
end;

function TTestQ3ClientDemo.ReadPending: Boolean;
begin
  Result := FPending.Count > 0;
  if Result then
    GiveSnapshot(FPending.Dequeue);
end;

function TTestQ3ClientDemo.NewDemoTime: TQ3ClientServerTime;
var
  LTime: Integer;
begin
  for LTime := 0 to 4 do
    FPending.Enqueue(5000 + LTime * 50);
  Result := TQ3ClientServerTime.Create(FState);
  Result.DemoRead := ReadPending;
  Result.Timedemo :=
    function: Boolean
    begin
      Result := FTimedemo;
    end;
end;

procedure TTestQ3ClientDemo.IlTempoDiUnaDemoDovrebbeLeggereFinoAUnoSnapshotPiuAvanti;
var
  LTime: TQ3ClientServerTime;
begin
  LTime := NewDemoTime;
  try
    LTime.AddRealTime(1000);
    Assert.IsTrue(LTime.SetGameTime);
    Assert.IsFalse(LTime.IsActive);
    Assert.AreEqual<Integer>(5, FPending.Count);
    LTime.AddRealTime(1000);
    Assert.IsTrue(LTime.SetGameTime);
    Assert.IsTrue(LTime.IsActive);
    Assert.AreEqual<Integer>(5000, FState.ServerTime);
    // 5000 made the client active, 5050 is after cl.serverTime
    Assert.AreEqual<Integer>(3, FPending.Count);
    LTime.AddRealTime(16);
    Assert.IsTrue(LTime.SetGameTime);
    Assert.AreEqual<Integer>(3, FPending.Count);
    LTime.AddRealTime(50);
    Assert.IsTrue(LTime.SetGameTime);
    Assert.AreEqual<Integer>(5066, FState.ServerTime);
    Assert.AreEqual<Integer>(2, FPending.Count);
    // the delta never drifts
    Assert.AreEqual<Integer>(3000, LTime.ServerTimeDelta);
  finally
    LTime.Free;
  end;
end;

procedure TTestQ3ClientDemo.IlTimedemoDovrebbeAvanzareDiCinquantaMillisecondiAFrame;
var
  LTime: TQ3ClientServerTime;
begin
  FTimedemo := True;
  LTime := NewDemoTime;
  try
    LTime.SetGameTime;
    LTime.SetGameTime;
    Assert.AreEqual<Integer>(5050, FState.ServerTime);
    Assert.AreEqual<Integer>(1, LTime.TimedemoFrames);
    Assert.AreEqual<Integer>(2, FPending.Count);
    LTime.SetGameTime;
    Assert.AreEqual<Integer>(5100, FState.ServerTime);
    Assert.AreEqual<Integer>(1, FPending.Count);
  finally
    LTime.Free;
  end;
end;

procedure TTestQ3ClientDemo.DovrebbeRifiutareLoStatoDelClientNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientDemoRecorder.Create(nil, FDisk, FCoder);
    end, EArgumentNilException);
end;

procedure TTestQ3ClientDemo.DovrebbeRifiutareIlFileSystemNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientDemoRecorder.Create(FState, nil, FCoder);
    end, EArgumentNilException);
end;

procedure TTestQ3ClientDemo.DovrebbeRifiutareIlCodificatoreHuffmanNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientDemoRecorder.Create(FState, FDisk, nil);
    end, EArgumentNilException);
end;

initialization  TDUnitX.RegisterTestFixture(TTestQ3ClientDemo);

end.
