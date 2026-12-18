{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - "globalservers": the      }
{  cases of Tests\Data\Q3Host\globalservers.cases.txt against the answers of   }
{  the real cl_main.c (Tools\Verifica\254\gsgen.c), and the refill of the      }
{  global list in CL_UpdateVisiblePings_f (answers worked out on the C)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Tests.Q3Host.MasterServers;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.UiLanServers, DelphiDoom.Q3Host.MasterServers;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3MasterServers = class
  strict private
    FLan: TQ3LanServers;
    FLanIntf: IInterface;
    FMaster: TQ3MasterServers;
    FOutput: TStringList;
    FRestricted: Boolean;
    FPacket: TBytes;
    procedure CreateLan(AWithPings: Boolean);
    procedure Escaped(const APrefix: string; const AText: AnsiString);
    procedure Put(AByte: Byte);
    procedure PutServer(AIp: Cardinal; APort: Integer);
    function ParseIp(const AText: string; out APort: Integer): Cardinal;
    procedure RunPacket(const AItems: string);
    procedure Dump;
    procedure DumpList(const AName: string; ASource: Integer);
    procedure RunLine(const ALine: string);
    function Address(AIp0, AIp1, AIp2, AIp3: Byte; APort: Word): TQ3ServerAddress;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICasiDovrebberoDareLeRisposteDelCVero;
    [Test]
    procedure UnPingPersoDiUnServerGlobaleDovrebbeEssereSostituitoDaUnIndirizzoInPiu;
    [Test]
    procedure SenzaIndirizziInPiuUnPingPersoDovrebbeRestare;
    [Test]
    procedure UnaListaInAttesaDelMasterDovrebbeAccettareLAggiuntaDalMenu;
    [Test]
    procedure UnDatagrammaCheNonERispostaDelMasterNonDovrebbeEssereLetto;
  end;

implementation

uses
  DelphiDoom.Q3Host.UiNetAddress, DelphiDoom.Q3Host.UiPingList, DelphiDoom.Tests.Shared.Files;

procedure TTestQ3MasterServers.Setup;
begin
  FOutput := TStringList.Create;
  FRestricted := False;
  CreateLan(False);
end;

procedure TTestQ3MasterServers.TearDown;
begin
  FreeAndNil(FMaster);
  FLanIntf := nil;
  FOutput.Free;
end;

procedure TTestQ3MasterServers.CreateLan(AWithPings: Boolean);
var
  LPings: TQ3PingList;
begin
  FreeAndNil(FMaster);
  FLanIntf := nil;
  LPings := nil;
  if AWithPings then
    LPings := TQ3PingList.Create(
      function: Integer
      begin
        Result := 0;
      end,
      function: Integer
      begin
        Result := 800;
      end);
  FLan := TQ3LanServers.Create(LPings);
  FLanIntf := FLan;
  FMaster := TQ3MasterServers.Create(FLan,
    procedure(AText: AnsiString)
    begin
      Escaped('print: ', AText);
    end,
    procedure(const AMasterName: string; APort: Word; const AText: AnsiString)
    const
      NA_IP = 4;
    begin
      FOutput.Add('resolve ' + AMasterName);
      Escaped(Format('send type=%d port=%d ', [NA_IP, APort]), AText);
    end);
end;

function TTestQ3MasterServers.Address(AIp0, AIp1, AIp2, AIp3: Byte; APort: Word): TQ3ServerAddress;
begin
  Result.Ip[0] := AIp0;
  Result.Ip[1] := AIp1;
  Result.Ip[2] := AIp2;
  Result.Ip[3] := AIp3;
  Result.Port := APort;
end;

// the escapes of gsgen.c
procedure TTestQ3MasterServers.Escaped(const APrefix: string; const AText: AnsiString);
var
  LText: string;
  LIndex: Integer;
  LByte: Byte;
begin
  LText := APrefix;
  for LIndex := 1 to Length(AText) do
  begin
    LByte := Ord(AText[LIndex]);
    if LByte = 10 then
      LText := LText + '\n'
    else if (LByte < 32) or (LByte > 126) or (LByte = Ord('\')) then
      LText := LText + Format('\x%.2x', [LByte]).ToLower
    else
      LText := LText + Char(LByte);
  end;
  FOutput.Add(LText);
end;

procedure TTestQ3MasterServers.Put(AByte: Byte);
begin
  FPacket := FPacket + [AByte];
end;

procedure TTestQ3MasterServers.PutServer(AIp: Cardinal; APort: Integer);
begin
  Put(Ord('\'));
  Put(Byte(AIp shr 24));
  Put(Byte(AIp shr 16));
  Put(Byte(AIp shr 8));
  Put(Byte(AIp));
  Put(Byte(APort shr 8));
  Put(Byte(APort));
end;

function TTestQ3MasterServers.ParseIp(const AText: string; out APort: Integer): Cardinal;
var
  LParts, LOctets: TArray<string>;
begin
  LParts := AText.Split([':']);
  LOctets := LParts[0].Split(['.']);
  APort := StrToInt(LParts[1]);
  Result := (Cardinal(StrToInt(LOctets[0])) shl 24) or (Cardinal(StrToInt(LOctets[1])) shl 16) or
    (Cardinal(StrToInt(LOctets[2])) shl 8) or Cardinal(StrToInt(LOctets[3]));
end;

procedure TTestQ3MasterServers.RunPacket(const AItems: string);
var
  LItem, LRest: string;
  LPort, LCount, LIndex: Integer;
  LIp: Cardinal;
begin
  FPacket := nil;
  for LItem in AItems.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    if LItem = 'ff' then
    begin
      for LIndex := 1 to 4 do
        Put($FF);
    end
    else if LItem = 'nul' then
      Put(0)
    else if LItem = 'eot' then
    begin
      Put(Ord('\'));
      Put(Ord('E'));
      Put(Ord('O'));
      Put(Ord('T'));
    end
    else if LItem.StartsWith('s:') then
    begin
      for LIndex := 3 to Length(LItem) do
        Put(Ord(LItem[LIndex]));
    end
    else if LItem.StartsWith('b:') then
    begin
      LIndex := 3;
      while LIndex < Length(LItem) do
      begin
        Put(StrToInt('$' + Copy(LItem, LIndex, 2)));
        Inc(LIndex, 2);
      end;
    end
    else if LItem.StartsWith('srv:') then
    begin
      LIp := ParseIp(Copy(LItem, 5, MaxInt), LPort);
      PutServer(LIp, LPort);
    end
    else if LItem.StartsWith('many:') then
    begin
      LRest := Copy(LItem, 6, MaxInt);
      LCount := StrToInt(Copy(LRest, 1, Pos(':', LRest) - 1));
      LIp := ParseIp(Copy(LRest, Pos(':', LRest) + 1, MaxInt), LPort);
      for LIndex := 0 to LCount - 1 do
        PutServer(LIp + Cardinal(LIndex), LPort);
    end
    else
      Assert.Fail('bad item ' + LItem);
  Assert.IsTrue(FMaster.TryResponse(FPacket), 'the datagram is an answer of the master');
end;

procedure TTestQ3MasterServers.DumpList(const AName: string; ASource: Integer);
var
  LCount, LIndex: Integer;
  LHash: Cardinal;
  LText, LFirst, LLast: string;
  LServer: TQ3LanServer;
  LByte: Byte;
begin
  LCount := FLan.GetServerCount(ASource);
  if LCount < 0 then
    LCount := 0;
  LHash := 2166136261;
  LFirst := '-';
  LLast := '-';
  for LIndex := 0 to LCount - 1 do
  begin
    LServer := FLan.GetServer(ASource, LIndex);
    LText := Format('%d.%d.%d.%d:%d/%d/%d', [LServer.Address.Ip[0], LServer.Address.Ip[1], LServer.Address.Ip[2],
      LServer.Address.Ip[3], LServer.Address.Port, LServer.Ping, Ord(LServer.Address.AddressType)]);
    for LByte in TEncoding.ASCII.GetBytes(LText + ';') do
      LHash := (LHash xor LByte) * 16777619;
    if LIndex = 0 then
      LFirst := LText;
    LLast := LText;
  end;
  FOutput.Add(Format('list %s n=%d fnv=%s first=%s last=%s', [AName, LCount, LowerCase(IntToHex(LHash, 8)), LFirst,
    LLast]));
end;

procedure TTestQ3MasterServers.Dump;
var
  LIndex: Integer;
  LHash: Cardinal;
  LText, LFirst, LLast: string;
  LAddress: TQ3ServerAddress;
  LByte: Byte;
begin
  FOutput.Add(Format('state master=%d global=%d mplayer=%d extra=%d source=%d', [FLan.MasterNum,
    FLan.GetServerCount(Q3_AS_GLOBAL), FLan.GetServerCount(Q3_AS_MPLAYER), FLan.GlobalAddressCount,
    FLan.PingUpdateSource]));
  DumpList('global', Q3_AS_GLOBAL);
  DumpList('mplayer', Q3_AS_MPLAYER);
  LHash := 2166136261;
  LFirst := '-';
  LLast := '-';
  for LIndex := 0 to FLan.GlobalAddressCount - 1 do
  begin
    LAddress := FLan.GlobalAddresses[LIndex];
    LText := Format('%d.%d.%d.%d:%d/0/0', [LAddress.Ip[0], LAddress.Ip[1], LAddress.Ip[2], LAddress.Ip[3],
      LAddress.Port]);
    for LByte in TEncoding.ASCII.GetBytes(LText + ';') do
      LHash := (LHash xor LByte) * 16777619;
    if LIndex = 0 then
      LFirst := LText;
    LLast := LText;
  end;
  FOutput.Add(Format('list extra n=%d fnv=%s first=%s last=%s', [FLan.GlobalAddressCount,
    LowerCase(IntToHex(LHash, 8)), LFirst, LLast]));
end;

procedure TTestQ3MasterServers.RunLine(const ALine: string);
var
  LArguments: TArray<AnsiString>;
  LToken: string;
begin
  FOutput.Add('> ' + ALine);
  if ALine.StartsWith('cmd') then
  begin
    LArguments := ['globalservers'];
    for LToken in Copy(ALine, 4, MaxInt).Split([' '], TStringSplitOptions.ExcludeEmpty) do
      LArguments := LArguments + [AnsiString(LToken)];
    FMaster.GlobalServers(LArguments, FRestricted);
  end
  else if ALine.StartsWith('restrict ') then
    FRestricted := StrToInt(Copy(ALine, 10, MaxInt)) <> 0
  else if ALine.StartsWith('packet ') then
    RunPacket(Copy(ALine, 8, MaxInt))
  else if ALine = 'dump' then
    Dump
  else
    Assert.Fail('bad line ' + ALine);
end;

procedure TTestQ3MasterServers.ICasiDovrebberoDareLeRisposteDelCVero;
var
  LCases, LGolden: TStringList;
  LLine: string;
  LIndex: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'globalservers.cases.txt'), TEncoding.ASCII);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'globalservers.golden.txt'), TEncoding.ASCII);
  try
    for LLine in LCases do
      if (LLine <> '') and not LLine.StartsWith('#') then
        RunLine(LLine);
    // the line that differs first, with the case it belongs to
    for LIndex := 0 to LGolden.Count - 1 do
    begin
      Assert.IsTrue(LIndex < FOutput.Count, Format('missing line %d: %s', [LIndex + 1, LGolden[LIndex]]));
      Assert.AreEqual(LGolden[LIndex], FOutput[LIndex], Format('line %d', [LIndex + 1]));
    end;
    Assert.AreEqual(LGolden.Count, FOutput.Count, 'lines');
  finally
    LGolden.Free;
    LCases.Free;
  end;
end;

// CL_UpdateVisiblePings_f: a visible global server whose ping is 0 takes the last of the additional addresses
procedure TTestQ3MasterServers.UnPingPersoDiUnServerGlobaleDovrebbeEssereSostituitoDaUnIndirizzoInPiu;
var
  LServers: TArray<TQ3ServerAddress>;
  LIndex: Integer;
  LServer: TQ3LanServer;
begin
  CreateLan(True);
  FLan.UseGetInfo(
    procedure(AAddress: TQ3NetAddress)
    begin
    end);
  FLan.BeginMasterRequest(0);
  SetLength(LServers, Q3_MAX_GLOBAL_SERVERS + 2);
  for LIndex := 0 to High(LServers) do
    LServers[LIndex] := Address(1, 0, LIndex shr 8, LIndex and $FF, 27960);
  FLan.AddMasterServers(LServers);
  Assert.AreEqual(2, FLan.GlobalAddressCount);
  FLan.MarkServerVisible(Q3_AS_GLOBAL, -1, False);
  FLan.MarkServerVisible(Q3_AS_GLOBAL, 5, True);
  LServer := FLan.GetServer(Q3_AS_GLOBAL, 5);
  LServer.Ping := 0;
  LServer.HostName := 'lost';
  FLan.SetServer(Q3_AS_GLOBAL, 5, LServer);
  FLan.UpdateVisiblePings(Q3_AS_GLOBAL);
  LServer := FLan.GetServer(Q3_AS_GLOBAL, 5);
  // the last additional one (index 1 of 2: 1.0.16.1), with the ping to ask and the visibility kept
  Assert.AreEqual('1.0.16.1:27960', string(TQ3NetAddresses.ToText(LServer.Address)));
  Assert.AreEqual(-1, LServer.Ping);
  Assert.AreEqual('', string(LServer.HostName));
  Assert.IsTrue(LServer.Visible);
  Assert.AreEqual(1, FLan.GlobalAddressCount);
  Assert.AreEqual(Q3_AS_GLOBAL, FLan.PingUpdateSource);
end;

procedure TTestQ3MasterServers.SenzaIndirizziInPiuUnPingPersoDovrebbeRestare;
var
  LServer: TQ3LanServer;
begin
  CreateLan(True);
  FLan.UseGetInfo(
    procedure(AAddress: TQ3NetAddress)
    begin
    end);
  FLan.BeginMasterRequest(0);
  FLan.AddMasterServers([Address(2, 0, 0, 1, 27960)]);
  FLan.MarkServerVisible(Q3_AS_GLOBAL, 0, True);
  LServer := FLan.GetServer(Q3_AS_GLOBAL, 0);
  LServer.Ping := 0;
  FLan.SetServer(Q3_AS_GLOBAL, 0, LServer);
  FLan.UpdateVisiblePings(Q3_AS_GLOBAL);
  Assert.AreEqual(0, FLan.GetServer(Q3_AS_GLOBAL, 0).Ping);
end;

// LAN_AddServer on a list whose count is -1 (the C writes before the first slot)
procedure TTestQ3MasterServers.UnaListaInAttesaDelMasterDovrebbeAccettareLAggiuntaDalMenu;
begin
  FLan.BeginMasterRequest(0);
  Assert.AreEqual(-1, FLan.GetServerCount(Q3_AS_GLOBAL));
  Assert.AreEqual(1, FLan.AddServer(Q3_AS_GLOBAL, 'x', '1.2.3.4:27960'));
  Assert.AreEqual(1, FLan.GetServerCount(Q3_AS_GLOBAL));
end;

procedure TTestQ3MasterServers.UnDatagrammaCheNonERispostaDelMasterNonDovrebbeEssereLetto;
begin
  Assert.IsFalse(FMaster.TryResponse(TEncoding.ASCII.GetBytes(#$FF#$FF#$FF#$FF'infoResponse'#10)));
  Assert.IsFalse(FMaster.TryResponse(nil));
  Assert.IsFalse(FMaster.TryResponse(TEncoding.ASCII.GetBytes('getserversResponse\')));
  Assert.AreEqual(0, FOutput.Count);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MasterServers);

end.
