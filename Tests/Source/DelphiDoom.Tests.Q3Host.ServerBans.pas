{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the bans of an ioquake3   }
{  server: the cases of Tests\Data\Q3Host\bans.cases.txt against the answers  }
{  of the real sv_ccmds.c, sv_client.c, net_chan.c and net_ip.c of ioquake3    }
{  (Tools\Verifica\295\bansgen.c), with a server, a console and a disk that   }
{  are fakes in memory                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerBans;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ServerAdmin.Intf,
  DelphiDoom.Q3Host.ServerBans.Intf, DelphiDoom.Q3Host.ServerBans;

type
  /// <summary>The server, the console and the disk of the oracle, in memory</summary>
  TQ3BanScript = class(TInterfacedObject, IQ3HostConsole, IQ3ServerAdmin, IQ3BanFile)
  strict private
    FOutput: TStringList;
  public
    Running: Boolean;
    Clients: array[0..7] of TQ3AdminClient;
    // the IPv6 addresses of the slots, by the number of their peer
    Peers: TDictionary<Cardinal, TQ3NetAddressEx>;
    Files: TDictionary<string, TBytes>;
    /// <summary>The lines go to AOutput</summary>
    constructor Create(const AOutput: TStringList);
    destructor Destroy; override;
    /// <summary>One line with the bytes that are not printable written as the oracle does</summary>
    procedure Escaped(const APrefix: string; const AText: AnsiString);
    /// <summary>IQ3HostConsole</summary>
    procedure Print(const AText: AnsiString);
    /// <summary>com_sv_running</summary>
    function IsRunning: Boolean;
    /// <summary>Not read by the bans</summary>
    function MapName: AnsiString;
    /// <summary>sv_maxclients of the oracle</summary>
    function MaxClients: Integer;
    /// <summary>Not read by the bans</summary>
    function Time: Integer;
    /// <summary>The slot of the case</summary>
    function Client(ASlot: Integer): TQ3AdminClient;
    /// <summary>Not read by the bans</summary>
    function InfoString(ABit: Integer): AnsiString;
    /// <summary>Not read by the bans</summary>
    function SectorEntityCounts: TArray<Integer>;
    /// <summary>Not called by the bans</summary>
    procedure Kick(ASlot: Integer);
    /// <summary>Not called by the bans</summary>
    procedure Broadcast(const AText: AnsiString);
    /// <summary>An "open" line, as FS_BaseDir_FOpenFileRead of the oracle</summary>
    function Read(const APath: AnsiString; out AData: TBytes): Boolean;
    /// <summary>A "write" line</summary>
    function Write(const APath: AnsiString; const AData: TBytes): Boolean;
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ServerBans = class // stile-ok: S05 il finto del server serve solo a questa fixture
  strict private
    FOutput: TStringList;
    FScript: TQ3BanScript;
    FScriptIntf: IQ3HostConsole;
    FConsole: TQ3Console;
    FBans: TQ3ServerBans;
    FBansIntf: IQ3BanCheck;
    FNetEnabled: Integer;
    FGameFolder: AnsiString;
    FBanFile: AnsiString;
    procedure RunLine(const ALine: string);
    procedure SetClient(ASlot, AState: Integer; const AText: string);
    procedure Dump;
    procedure Run(const ALines: array of string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICasiDovrebberoDareLeRisposteDelCVeroDiIoquake3;
    [Test]
    procedure UnClienteIpv4BandidoNonDovrebbeEntrare;
    [Test]
    procedure UnaEccezioneDovrebbeVincereSulBan;
    [Test]
    procedure UnPeerIpv6DovrebbeEssereBanditoComeIlSuoIndirizzo;
    [Test]
    procedure UnaRigaSenzaACapoNonDovrebbeContare;
    [Test]
    procedure SenzaArgomentiOStampaNonDovrebbeNascere;
  end;

implementation

uses
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Tests.Shared.Files;

const
  // the numbers of netadrtype_t of ioquake3
  C_TYPES: array[TQ3NetAddressExType] of Integer = (1, 0, 2, 3, 4, 5, 6, 7);

function Unescape(const AText: string): TBytes;
var
  LIndex: Integer;
begin
  Result := nil;
  LIndex := 1;
  while LIndex <= Length(AText) do
  begin
    if (AText[LIndex] = '\') and (LIndex < Length(AText)) then
    begin
      Inc(LIndex);
      case AText[LIndex] of
        'n':
          Result := Result + [10];
        'r':
          Result := Result + [13];
        '0':
          Result := Result + [0];
        's':
          Result := Result + [32];
        'x':
          begin
            Result := Result + [Byte(StrToInt('$' + Copy(AText, LIndex + 1, 2)))];
            Inc(LIndex, 2);
          end;
      else
        Result := Result + [Byte(Ord(AText[LIndex]))];
      end;
    end
    else
      Result := Result + [Byte(Ord(AText[LIndex]))];
    Inc(LIndex);
  end;
end;

function BytesText(const AData: TBytes): AnsiString;
begin
  SetLength(Result, Length(AData));
  if Length(AData) > 0 then
    Move(AData[0], Result[1], Length(AData));
end;

{ TQ3BanScript }

constructor TQ3BanScript.Create(const AOutput: TStringList);
begin
  inherited Create;
  FOutput := AOutput;
  Running := True;
  Peers := TDictionary<Cardinal, TQ3NetAddressEx>.Create;
  Files := TDictionary<string, TBytes>.Create;
end;

destructor TQ3BanScript.Destroy;
begin
  Files.Free;
  Peers.Free;
  inherited Destroy;
end;

procedure TQ3BanScript.Escaped(const APrefix: string; const AText: AnsiString);
var
  LText: string;
  LIndex: Integer;
begin
  LText := APrefix;
  for LIndex := 1 to Length(AText) do
    if AText[LIndex] = #10 then
      LText := LText + '\n'
    else if (AText[LIndex] < ' ') or (AText[LIndex] > '~') or (AText[LIndex] = '\') then
      LText := LText + '\x' + LowerCase(IntToHex(Ord(AText[LIndex]), 2))
    else
      LText := LText + Char(AText[LIndex]);
  FOutput.Add(LText);
end;

procedure TQ3BanScript.Print(const AText: AnsiString);
begin
  Escaped('print: ', AText);
end;

function TQ3BanScript.IsRunning: Boolean;
begin
  Result := Running;
end;

function TQ3BanScript.MapName: AnsiString;
begin
  Result := '';
end;

function TQ3BanScript.MaxClients: Integer;
begin
  Result := Length(Clients);
end;

function TQ3BanScript.Time: Integer;
begin
  Result := 0;
end;

function TQ3BanScript.Client(ASlot: Integer): TQ3AdminClient;
begin
  Result := Clients[ASlot];
end;

function TQ3BanScript.InfoString(ABit: Integer): AnsiString;
begin
  Result := '';
end;

function TQ3BanScript.SectorEntityCounts: TArray<Integer>;
begin
  Result := nil;
end;

procedure TQ3BanScript.Kick(ASlot: Integer);
begin
  Assert.Fail('kick');
end;

procedure TQ3BanScript.Broadcast(const AText: AnsiString);
begin
  Assert.Fail('broadcast');
end;

function TQ3BanScript.Read(const APath: AnsiString; out AData: TBytes): Boolean;
begin
  FOutput.Add('open ' + string(APath));
  Result := Files.TryGetValue(string(APath), AData);
  // the parser writes into the buffer: a copy, as the C reads into a buffer of its own
  AData := Copy(AData);
end;

function TQ3BanScript.Write(const APath: AnsiString; const AData: TBytes): Boolean;
begin
  Files.AddOrSetValue(string(APath), Copy(AData));
  Escaped('write ' + string(APath) + ': ', BytesText(AData));
  Result := True;
end;

{ TTestQ3ServerBans }

procedure TTestQ3ServerBans.Setup;
var
  LSettings: TQ3ServerBansSettings;
begin
  FOutput := TStringList.Create;
  FScript := TQ3BanScript.Create(FOutput);
  FScriptIntf := FScript;
  FConsole := TQ3Console.Create(nil);
  FNetEnabled := 3;
  FGameFolder := 'baseoa';
  FBanFile := 'serverbans.dat';
  LSettings := Default(TQ3ServerBansSettings);
  LSettings.Server := FScript;
  LSettings.Arguments := FConsole.Arguments;
  LSettings.Print := FScript;
  LSettings.Files := FScript;
  LSettings.BanFileName :=
    function: AnsiString
    begin
      Result := FBanFile;
    end;
  LSettings.GameFolder :=
    function: AnsiString
    begin
      Result := FGameFolder;
    end;
  LSettings.NetEnabled :=
    function: Integer
    begin
      Result := FNetEnabled;
    end;
  LSettings.PeerAddress :=
    function(const AAddress: TQ3NetAddress; out AFull: TQ3NetAddressEx): Boolean
    var
      LNumber: Cardinal;
    begin
      Move(AAddress.Ip[0], LNumber, SizeOf(LNumber));
      Result := (AAddress.AddressType = Ord(natIp6Peer)) and FScript.Peers.TryGetValue(LNumber, AFull);
    end;
  FBans := TQ3ServerBans.Create(LSettings);
  FBansIntf := FBans;
end;

procedure TTestQ3ServerBans.TearDown;
begin
  FBansIntf := nil;
  FBans := nil;
  FreeAndNil(FConsole);
  FScriptIntf := nil;
  FScript := nil;
  FreeAndNil(FOutput);
end;

// a slot with netchan.remoteAddress: IPv4 as netadr_t, IPv6 as a peer of the table (the number is the slot)
procedure TTestQ3ServerBans.SetClient(ASlot, AState: Integer; const AText: string);
var
  LFull: TQ3NetAddressEx;
  LAddress: TQ3NetAddress;
  LNumber: Cardinal;
begin
  LAddress := Default(TQ3NetAddress);
  if AText = 'bot' then
    LAddress.AddressType := Ord(natBot)
  else if AText = 'loopback' then
    LAddress.AddressType := Ord(natLoopback)
  else
  begin
    Assert.IsTrue(TQ3NetAddressesEx.TryParse(AnsiString(AText), LFull), AText);
    if TQ3NetAddressesEx.TypeOf(LFull) = naxIp then
    begin
      LAddress.AddressType := Ord(natIp);
      Move(LFull.Ip[0], LAddress.Ip[0], SizeOf(LFull.Ip));
      LAddress.Port := Swap(LFull.Port);
    end
    else
    begin
      LNumber := ASlot + 1;
      LAddress.AddressType := Ord(natIp6Peer);
      Move(LNumber, LAddress.Ip[0], SizeOf(LNumber));
      LAddress.Port := Swap(LFull.Port);
      FScript.Peers.AddOrSetValue(LNumber, LFull);
    end;
  end;
  FScript.Clients[ASlot] := Default(TQ3AdminClient);
  FScript.Clients[ASlot].Address := LAddress;
  if AState = 0 then
    FScript.Clients[ASlot].Phase := TQ3ServerClientPhase.Free
  else
    FScript.Clients[ASlot].Phase := TQ3ServerClientPhase.Active;
end;

procedure TTestQ3ServerBans.Dump;
var
  LIndex, LSubnet: Integer;
  LAddress: TQ3NetAddressEx;
  LException: Boolean;
begin
  FOutput.Add(Format('bans count=%d', [FBans.Count]));
  for LIndex := 0 to FBans.Count - 1 do
  begin
    FBans.Entry(LIndex, LAddress, LSubnet, LException);
    FOutput.Add(Format('ban %d type=%d text=%s subnet=%d exception=%d', [LIndex,
      C_TYPES[TQ3NetAddressesEx.TypeOf(LAddress)], string(FBans.EntryText(LIndex)), LSubnet, Ord(LException)]));
  end;
end;

procedure TTestQ3ServerBans.RunLine(const ALine: string);
var
  LParts: TArray<string>;
  LName: string;
  LAddress: TQ3NetAddressEx;
  LData: TBytes;
begin
  FOutput.Add('> ' + ALine);
  LParts := ALine.Split([' '], TStringSplitOptions.ExcludeEmpty);
  LName := LParts[0];
  if LName = 'running' then
    FScript.Running := LParts[1] <> '0'
  else if LName = 'netenabled' then
    FNetEnabled := StrToInt(LParts[1])
  else if LName = 'gamedir' then
    FGameFolder := AnsiString(LParts[1])
  else if LName = 'banfile' then
  begin
    if LParts[1] = '-' then
      FBanFile := ''
    else
      FBanFile := AnsiString(LParts[1]);
  end
  else if LName = 'file' then
  begin
    if LParts[2] = '-' then
      FScript.Files.Remove(LParts[1])
    else
      FScript.Files.AddOrSetValue(LParts[1], Unescape(LParts[2]));
  end
  else if LName = 'client' then
    SetClient(StrToInt(LParts[1]), StrToInt(LParts[2]), LParts[3])
  else if LName = 'isbanned' then
  begin
    Assert.IsTrue(TQ3NetAddressesEx.TryParse(AnsiString(LParts[1]), LAddress), LParts[1]);
    FOutput.Add(Format('banned=%d', [Ord(FBans.IsBanned(LAddress))]));
  end
  else if LName = 'dump' then
    Dump
  else if LName = 'show' then
  begin
    if FScript.Files.TryGetValue(LParts[1], LData) then
      FScript.Escaped('show: ', BytesText(LData))
    else
      FOutput.Add('show: none');
  end
  else
  begin
    FConsole.Arguments.Tokenize(AnsiString(ALine));
    if LName = 'rehashbans' then
      FBans.RehashBans
    else if LName = 'listbans' then
      FBans.ListBans
    else if LName = 'banaddr' then
      FBans.BanAddress
    else if LName = 'exceptaddr' then
      FBans.ExceptAddress
    else if LName = 'bandel' then
      FBans.BanDelete
    else if LName = 'exceptdel' then
      FBans.ExceptDelete
    else if LName = 'flushbans' then
      FBans.FlushBans
    else
      Assert.Fail('bad line ' + ALine);
  end;
end;

procedure TTestQ3ServerBans.Run(const ALines: array of string);
var
  LLine: string;
begin
  for LLine in ALines do
    RunLine(LLine);
end;

procedure TTestQ3ServerBans.ICasiDovrebberoDareLeRisposteDelCVeroDiIoquake3;
var
  LCases, LGolden: TStringList;
  LLine: string;
  LIndex: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'bans.cases.txt'), TEncoding.ASCII);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'bans.golden.txt'), TEncoding.ASCII);
  try
    for LLine in LCases do
      if (LLine <> '') and not LLine.StartsWith('#') then
        RunLine(LLine);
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

procedure TTestQ3ServerBans.UnClienteIpv4BandidoNonDovrebbeEntrare;
var
  LAddress: TQ3NetAddress;
begin
  Run(['banaddr 10.0.0.0/8']);
  LAddress := Default(TQ3NetAddress);
  LAddress.AddressType := Ord(natIp);
  LAddress.Ip[0] := 10;
  LAddress.Ip[3] := 7;
  Assert.IsTrue(FBansIntf.IsBanned(LAddress));
  LAddress.Ip[0] := 11;
  Assert.IsFalse(FBansIntf.IsBanned(LAddress));
end;

procedure TTestQ3ServerBans.UnaEccezioneDovrebbeVincereSulBan;
var
  LAddress: TQ3NetAddressEx;
begin
  Run(['banaddr 10.0.0.0/8', 'exceptaddr 10.1.0.0/16']);
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('10.1.2.3', LAddress));
  Assert.IsFalse(FBans.IsBanned(LAddress));
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('10.2.2.3', LAddress));
  Assert.IsTrue(FBans.IsBanned(LAddress));
end;

procedure TTestQ3ServerBans.UnPeerIpv6DovrebbeEssereBanditoComeIlSuoIndirizzo;
begin
  SetClient(0, 4, '[2001:db8::7]:27960');
  Run(['banaddr 2001:db8::/32']);
  Assert.IsTrue(FBansIntf.IsBanned(FScript.Clients[0].Address));
  // a peer the table forgot is no address: nobody bans it
  FScript.Peers.Clear;
  Assert.IsFalse(FBansIntf.IsBanned(FScript.Clients[0].Address));
end;

procedure TTestQ3ServerBans.UnaRigaSenzaACapoNonDovrebbeContare;
begin
  FScript.Files.AddOrSetValue('baseoa/serverbans.dat', Unescape('0\s1.2.3.4\s24\n0\s5.6.7.8\s8'));
  Run(['rehashbans']);
  Assert.AreEqual(1, FBans.Count);
  Assert.AreEqual('1.2.3.4', string(FBans.EntryText(0)));
end;

procedure TTestQ3ServerBans.SenzaArgomentiOStampaNonDovrebbeNascere;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerBans.Create(Default(TQ3ServerBansSettings)).Free;
    end, EArgumentNilException);
  // without a server the commands say that it does not run
  FBans.SetServer(nil);
  Run(['banaddr 1.2.3.4']);
  Assert.AreEqual('print: Server is not running.\n', FOutput[FOutput.Count - 1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerBans);

end.
