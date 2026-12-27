{******************************************************************************}
{                                                                              }
{  DelphiDoom: parity of the netchan of protocol 71 of ioquake3 (checksum,     }
{  compat) with the real net_chan.c of ioquake3                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Q3NetchanIoq3;
{$I DelphiDoom.Tests.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, System.Math, System.IOUtils,
  DUnitX.TestFramework,
  DelphiDoom.Logging.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.Message,
  DelphiDoom.Net.Q3.MessageHuffman, DelphiDoom.Net.Q3.Netchan, DelphiDoom.Tests.Net.Q3Fakes;

type
  /// <summary>
  ///   Runs the scenarios of Tools\Verifica\288\netchan288.c with TQ3Netchan and compares every line with
  ///   Tests\Data\Net\q3netchan-ioq3-golden.txt, written by the real Netchan_* of ioquake3 (LEGACY_PROTOCOL):
  ///   the legacy channel and the one of protocol 71 with the checksum, for eight challenges
  /// </summary>
  [TestFixture]
  [Category('Net')]
  TTestQ3NetchanIoq3 = class
  strict private
    FCoder: IQ3HuffmanCoder;
    FLines: TStringList;
    FTransport: TFakeQ3Transport;
    FTransportIntf: IQ3NetTransport;
    FProcessBuffer: TBytes;
    FMode: string;
    function Hex(const AData: TBytes; ACount: Integer): string;
    function Fnv(const AData: TBytes; ACount: Integer): string;
    procedure PrintCaptured(const ATag: string);
    procedure ProcessPacket(const ATag: string; AChannel: TQ3Netchan; AIndex: Integer);
    procedure SendAll(AChannel: TQ3Netchan; ALength, ASeed: Integer);
    procedure FlipByte(AIndex, AOffset: Integer);
    procedure Scenario(ACompat: Boolean; AChallenge: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereEControllareLaSommaComeIoquake3;
    [Test]
    procedure IlCanaleDi132DovrebbeEssereSenzaSomma;
    [Test]
    [TestCase('zero', '0,5,0')]
    [TestCase('semplice', '12345,2,20555')]
    [TestCase('traboccante', '2147483647,2,-2147483647')]
    [TestCase('negativa', '-1,7,6')]
    procedure LaSommaDovrebbeTraboccareComeIlC(AChallenge, ASequence, AExpected: Integer);
  end;

implementation

const
  SGoldenPath = '..\..\..\..\Tests\Data\Net\q3netchan-ioq3-golden.txt';
  CHALLENGES: array[0..7] of Integer = (0, 12345, 0, 12345, -1, 2147483647, Integer($80000001), -987654321);

procedure TTestQ3NetchanIoq3.Setup;
begin
  FCoder := TQ3MessageHuffman.Create;
  FLines := TStringList.Create;
  FTransport := TFakeQ3Transport.Create;
  FTransportIntf := FTransport;
  SetLength(FProcessBuffer, Q3_MAX_MSGLEN + 16);
end;

procedure TTestQ3NetchanIoq3.TearDown;
begin
  FTransportIntf := nil;
  FLines.Free;
  FCoder := nil;
end;

function TTestQ3NetchanIoq3.Hex(const AData: TBytes; ACount: Integer): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to ACount - 1 do
    Result := Result + LowerCase(IntToHex(AData[LIndex], 2));
end;

function TTestQ3NetchanIoq3.Fnv(const AData: TBytes; ACount: Integer): string;
var
  LIndex: Integer;
  LHash: Cardinal;
begin
  LHash := 2166136261;
  for LIndex := 0 to ACount - 1 do
  begin
    LHash := LHash xor AData[LIndex];
    LHash := LHash * 16777619;
  end;
  Result := LowerCase(IntToHex(LHash, 8));
end;

procedure TTestQ3NetchanIoq3.PrintCaptured(const ATag: string);
var
  LIndex: Integer;
  LPacket: TFakeQ3Packet;
begin
  for LIndex := 0 to FTransport.Packets.Count - 1 do
  begin
    LPacket := FTransport.Packets[LIndex];
    FLines.Add(Format('%s %s packet %d sock=%d len=%d fnv=%s head=%s', [FMode, ATag, LIndex, Ord(LPacket.Source),
      Length(LPacket.Data), Fnv(LPacket.Data, Length(LPacket.Data)), Hex(LPacket.Data,
      Min(Length(LPacket.Data), 16))]));
  end;
end;

procedure TTestQ3NetchanIoq3.ProcessPacket(const ATag: string; AChannel: TQ3Netchan; AIndex: Integer);
var
  LMessage: TQ3Message;
  LPacket: TFakeQ3Packet;
  LResult: Boolean;
begin
  FillChar(FProcessBuffer[0], Length(FProcessBuffer), 0);
  LMessage := TQ3Message.Create(FCoder);
  try
    LMessage.Init(FProcessBuffer, Q3_MAX_MSGLEN);
    LPacket := FTransport.Packets[AIndex];
    Move(LPacket.Data[0], FProcessBuffer[0], Length(LPacket.Data));
    LMessage.CurSize := Length(LPacket.Data);
    LResult := AChannel.Process(LMessage);
    FLines.Add(Format('%s %s process %d -> %d dropped=%d in=%d fragseq=%d fraglen=%d size=%d readcount=%d fnv=%s',
      [FMode, ATag, AIndex, Ord(LResult), AChannel.Dropped, AChannel.IncomingSequence, AChannel.FragmentSequence,
      AChannel.FragmentLength, LMessage.CurSize, LMessage.ReadCount, Fnv(FProcessBuffer, LMessage.CurSize)]));
  finally
    LMessage.Free;
  end;
end;

procedure TTestQ3NetchanIoq3.SendAll(AChannel: TQ3Netchan; ALength, ASeed: Integer);
var
  LPayload: TBytes;
  LIndex: Integer;
begin
  SetLength(LPayload, Q3_MAX_MSGLEN + 100);
  for LIndex := 0 to ALength - 1 do
    LPayload[LIndex] := Byte(ASeed * 31 + LIndex * 7 + (LIndex shr 8));
  AChannel.Transmit(LPayload, ALength);
  while AChannel.UnsentFragments do
    AChannel.TransmitNextFragment;
end;

procedure TTestQ3NetchanIoq3.FlipByte(AIndex, AOffset: Integer);
var
  LPacket: TFakeQ3Packet;
begin
  LPacket := FTransport.Packets[AIndex];
  LPacket.Data[AOffset] := LPacket.Data[AOffset] xor 1;
end;

procedure TTestQ3NetchanIoq3.Scenario(ACompat: Boolean; AChallenge: Integer);
var
  LAddress: TQ3NetAddress;
  LClient, LServer, LOther: TQ3Netchan;
  LIndex: Integer;
begin
  FMode := Format('c%d.k%d', [Ord(ACompat), AChallenge]);
  FillChar(LAddress, SizeOf(LAddress), 0);
  LAddress.AddressType := Ord(natIp);
  LAddress.Ip[0] := 127;
  LAddress.Ip[3] := 1;
  LAddress.Port := 27960;
  LClient := TQ3Netchan.Create(FTransportIntf);
  LServer := TQ3Netchan.Create(FTransportIntf);
  LOther := TQ3Netchan.Create(FTransportIntf);
  try
    LClient.Setup(nsClient, LAddress, 4242, AChallenge, ACompat);
    LServer.Setup(nsServer, LAddress, 0, AChallenge, ACompat);
    FLines.Add(Format('%s setup sock=%d qport=%d in=%d out=%d challenge=%d compat=%d', [FMode, Ord(LClient.Source),
      LClient.QPort, LClient.IncomingSequence, LClient.OutgoingSequence, LClient.Challenge, Ord(LClient.Compat)]));

    // small messages in order, a duplicate, an empty one
    FTransport.Packets.Clear;
    SendAll(LClient, 100, 1);
    SendAll(LClient, 0, 2);
    SendAll(LClient, 1299, 3);
    PrintCaptured('small');
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('small', LServer, LIndex);
    ProcessPacket('small.dup', LServer, 1);

    // a big message in fragments and an exact multiple of the fragment size
    FTransport.Packets.Clear;
    SendAll(LClient, 3000, 7);
    PrintCaptured('big');
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('big', LServer, LIndex);
    FTransport.Packets.Clear;
    SendAll(LClient, 2600, 8);
    PrintCaptured('exact');
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('exact', LServer, LIndex);

    // the server sends to the client: no qport
    FTransport.Packets.Clear;
    SendAll(LServer, 50, 15);
    SendAll(LServer, 2000, 16);
    PrintCaptured('server');
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('client', LClient, LIndex);

    // another challenge on the server side, then a checksum byte changed on the right one
    FTransport.Packets.Clear;
    SendAll(LClient, 20, 20);
    SendAll(LClient, 1500, 21);
    LOther.Setup(nsServer, LAddress, 0, AChallenge + 1, ACompat);
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('spoof', LOther, LIndex);
    LOther.Setup(nsServer, LAddress, 0, AChallenge, ACompat);
    FlipByte(0, 6);
    ProcessPacket('tamper', LOther, 0);
    FlipByte(0, 6);
    ProcessPacket('tamper.fixed', LOther, 0);

    // sequences at the top of the range: the product overflows
    LServer.IncomingSequence := 2147483645;
    FTransport.Packets.Clear;
    LClient.OutgoingSequence := 2147483646;
    SendAll(LClient, 5, 17);
    SendAll(LClient, 5, 18);
    PrintCaptured('wrap');
    for LIndex := 0 to FTransport.Packets.Count - 1 do
      ProcessPacket('wrap', LServer, LIndex);
  finally
    LOther.Free;
    LServer.Free;
    LClient.Free;
  end;
end;

procedure TTestQ3NetchanIoq3.DovrebbeScrivereEControllareLaSommaComeIoquake3;
var
  LExpected: TArray<string>;
  LIndex: Integer;
begin
  for LIndex := 0 to High(CHALLENGES) do
    Scenario(LIndex < 2, CHALLENGES[LIndex]);
  LExpected := TFile.ReadAllLines(TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)),
    SGoldenPath)));
  for LIndex := 0 to High(LExpected) do
  begin
    Assert.IsTrue(LIndex < FLines.Count, 'mancano righe dopo la ' + IntToStr(LIndex) + ': ' + LExpected[LIndex]);
    Assert.AreEqual(LExpected[LIndex], FLines[LIndex], 'riga ' + IntToStr(LIndex + 1));
  end;
  Assert.AreEqual<Integer>(Length(LExpected), FLines.Count, 'righe in piu'' di quelle del golden');
end;

procedure TTestQ3NetchanIoq3.IlCanaleDi132DovrebbeEssereSenzaSomma;
var
  LAddress: TQ3NetAddress;
  LChannel: TQ3Netchan;
  LPayload: TBytes;
begin
  FillChar(LAddress, SizeOf(LAddress), 0);
  LChannel := TQ3Netchan.Create(FTransportIntf);
  try
    LChannel.Setup(nsServer, LAddress, 0);
    Assert.IsTrue(LChannel.Compat);
    Assert.AreEqual(0, LChannel.Challenge);
    SetLength(LPayload, 3);
    LChannel.Transmit(LPayload, 3);
    // sequence (4) + data (3): no checksum
    Assert.AreEqual<Integer>(7, Length(FTransport.Packets[0].Data));
    LChannel.Setup(nsServer, LAddress, 0, 99, False);
    LChannel.Transmit(LPayload, 3);
    Assert.AreEqual<Integer>(11, Length(FTransport.Packets[1].Data));
  finally
    LChannel.Free;
  end;
end;

procedure TTestQ3NetchanIoq3.LaSommaDovrebbeTraboccareComeIlC(AChallenge, ASequence, AExpected: Integer);
begin
  Assert.AreEqual(AExpected, TQ3Netchan.Checksum(AChallenge, ASequence));
end;

end.
