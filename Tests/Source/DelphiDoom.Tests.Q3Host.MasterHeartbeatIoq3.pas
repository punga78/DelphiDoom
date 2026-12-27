{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the heartbeat of an       }
{  ioquake3 server to the masters: the cases of                                }
{  Tests\Data\Q3Host\heartbeat-ioq3.cases.txt against the answers of the real  }
{  sv_main.c and net_chan.c of ioquake3 (Tools\Verifica\295\hbgen295.c), with  }
{  a resolver and a master that are fakes in memory (no socket, no name)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Tests.Q3Host.MasterHeartbeatIoq3;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Net.Q3.AddressEx.Types,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf, DelphiDoom.Q3Host.MasterHeartbeat.Ioquake3,
  DelphiDoom.Tests.Q3Host.HeartbeatSettingsFake;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3Ioq3MasterHeartbeat = class
  strict private
    FOutput: TStringList;
    // "host family" -> number, or "fail"
    FTable: TStringList;
    FSettings: TQ3FakeHeartbeatSettings;
    FSettingsIntf: IQ3HeartbeatSettings;
    FHeartbeat: TQ3Ioq3MasterHeartbeat;
    FHeartbeatIntf: IQ3MasterHeartbeat;
    FNetEnabled: Integer;
    FGameName: AnsiString;
    FTime: Integer;
    procedure Escaped(const APrefix: string; const AText: AnsiString);
    procedure RunLine(const ALine: string);
    procedure Dump;
    function SentCount: Integer;
    function NewSettings: TQ3Ioq3HeartbeatSettings;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICasiDovrebberoDareLeRisposteDelCVeroDiIoquake3;
    [Test]
    procedure UnServerSenzaReteNonDovrebbeInviareNulla;
    [Test]
    procedure UnNomeSenzaIndirizziNonDovrebbeEssereCancellato;
    [Test]
    procedure LaPortaScrittaNelNomeDovrebbeEssereTenuta;
    [Test]
    procedure UnNomeDiGiocoDiversoDovrebbeMandareDarkPlaces;
    [Test]
    procedure LaChiusuraDovrebbeInviareDueVolteSuEntrambeLeFamiglie;
    [Test]
    procedure IlMotoreDiOpenArenaDovrebbeMandareSvHeartbeatESvFlatline;
    [Test]
    procedure UnaDipendenzaMancanteDovrebbeSollevareEccezione;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Tests.Shared.Files;

const
  // the numbers of netadrtype_t of ioquake3, as hbgen295.c prints them
  C_TYPES: array[TQ3NetAddressExType] of Integer = (1, 0, 2, 3, 4, 5, 6, 7);

{ TTestQ3Ioq3MasterHeartbeat }

function TTestQ3Ioq3MasterHeartbeat.NewSettings: TQ3Ioq3HeartbeatSettings;
begin
  Result := Default(TQ3Ioq3HeartbeatSettings);
  Result.Settings := FSettingsIntf;
  Result.NetEnabled :=
    function: Integer
    begin
      Result := FNetEnabled;
    end;
  Result.GameName :=
    function: AnsiString
    begin
      Result := FGameName;
    end;
  Result.Resolve :=
    function(const AHost: AnsiString; AFamily: TQ3NetAddressExType; out AAddress: TQ3NetAddressEx): Boolean
    var
      LFamily: Integer;
      LNumber: string;
    begin
      if AFamily = naxIp then
        LFamily := 4
      else
        LFamily := 6;
      FOutput.Add(Format('resolve %s %d', [string(AHost), LFamily]));
      AAddress := TQ3NetAddressesEx.OfType(naxBad);
      LNumber := FTable.Values[string(AHost) + ' ' + IntToStr(LFamily)];
      Result := (LNumber <> '') and (LNumber <> 'fail') and TQ3NetAddressesEx.TryParse(AnsiString(LNumber), AAddress);
    end;
  Result.Send :=
    function(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean
    begin
      Escaped(Format('send type=%d to=%s ', [C_TYPES[TQ3NetAddressesEx.TypeOf(AAddress)],
        string(TQ3NetAddressesEx.ToText(AAddress))]), AText);
      Result := True;
    end;
  Result.Print :=
    procedure(AText: AnsiString)
    begin
      Escaped('print: ', AText);
    end;
end;

procedure TTestQ3Ioq3MasterHeartbeat.Setup;
begin
  FOutput := TStringList.Create;
  FTable := TStringList.Create;
  FSettings := TQ3FakeHeartbeatSettings.Create;
  FSettingsIntf := FSettings;
  // the default of sv_master1 for the protocols of ioquake3; the variable is still modified, as after Cvar_Get
  FSettings.SetMaster(0, 'dpmaster.deathmask.net');
  FNetEnabled := 3;
  FGameName := 'Quake3Arena';
  FTime := 0;
  FHeartbeat := TQ3Ioq3MasterHeartbeat.Create(NewSettings);
  FHeartbeatIntf := FHeartbeat;
end;

procedure TTestQ3Ioq3MasterHeartbeat.TearDown;
begin
  FHeartbeatIntf := nil;
  FHeartbeat := nil;
  FSettingsIntf := nil;
  FTable.Free;
  FOutput.Free;
end;

// the escapes of hbgen295.c
procedure TTestQ3Ioq3MasterHeartbeat.Escaped(const APrefix: string; const AText: AnsiString);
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
      LText := LText + LowerCase(Format('\x%.2x', [LByte]))
    else
      LText := LText + Char(LByte);
  end;
  FOutput.Add(LText);
end;

function TTestQ3Ioq3MasterHeartbeat.SentCount: Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FOutput do
    if LLine.StartsWith('send ') then
      Inc(Result);
end;

procedure TTestQ3Ioq3MasterHeartbeat.Dump;
var
  LIndex: Integer;
begin
  FOutput.Add(Format('state next=%d', [FHeartbeat.NextHeartbeatTime]));
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
    FOutput.Add(Format('cvar sv_master%d=[%s] modified=%d resolvetime=%d', [LIndex + 1,
      string(FSettings.MasterName(LIndex)), Ord(FSettings.MasterModified(LIndex)),
      FHeartbeat.MasterResolveTime(LIndex)]));
end;

procedure TTestQ3Ioq3MasterHeartbeat.RunLine(const ALine: string);
var
  LParts: TArray<string>;
  LText: string;
begin
  FOutput.Add('> ' + ALine);
  LParts := ALine.Split([' '], TStringSplitOptions.ExcludeEmpty);
  if LParts[0] = 'dedicated' then
    FSettings.SetDedicated(StrToInt(LParts[1]))
  else if LParts[0] = 'netenabled' then
    FNetEnabled := StrToInt(LParts[1])
  else if LParts[0] = 'gamename' then
    FGameName := AnsiString(LParts[1])
  else if LParts[0] = 'time' then
    FTime := StrToInt(LParts[1])
  else if LParts[0] = 'master' then
  begin
    LText := Copy(ALine, Length('master ') + Length(LParts[1]) + 2, MaxInt);
    if LText = '-' then
      LText := '';
    FSettings.SetMaster(StrToInt(LParts[1]) - 1, AnsiString(LText));
  end
  else if LParts[0] = 'resolve' then
    FTable.Values[LParts[1] + ' ' + LParts[2]] := LParts[3]
  else if LParts[0] = 'beat' then
    FHeartbeat.Frame(FTime)
  else if LParts[0] = 'shutdown' then
    FHeartbeat.Shutdown(FTime)
  else if LParts[0] = 'heartbeatf' then
    FHeartbeat.Request
  else if LParts[0] = 'dump' then
    Dump
  else
    Assert.Fail('bad line ' + ALine);
end;

procedure TTestQ3Ioq3MasterHeartbeat.ICasiDovrebberoDareLeRisposteDelCVeroDiIoquake3;
var
  LCases, LGolden: TStringList;
  LLine: string;
  LIndex: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'heartbeat-ioq3.cases.txt'), TEncoding.ASCII);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'heartbeat-ioq3.golden.txt'), TEncoding.ASCII);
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

procedure TTestQ3Ioq3MasterHeartbeat.UnServerSenzaReteNonDovrebbeInviareNulla;
begin
  FTable.Values['dpmaster.deathmask.net 4'] := '192.0.2.10';
  FSettings.SetDedicated(2);
  FNetEnabled := 8;
  FHeartbeat.Frame(0);
  FHeartbeat.Shutdown(0);
  Assert.AreEqual(0, FOutput.Count);
  Assert.AreEqual(-9999, FHeartbeat.NextHeartbeatTime);
end;

procedure TTestQ3Ioq3MasterHeartbeat.UnNomeSenzaIndirizziNonDovrebbeEssereCancellato;
begin
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.AreEqual(0, SentCount);
  Assert.AreEqual('dpmaster.deathmask.net', string(FSettings.MasterName(0)));
  Assert.IsTrue(FOutput.IndexOf('print: dpmaster.deathmask.net has no IPv6 address.\n') >= 0, FOutput.Text);
end;

procedure TTestQ3Ioq3MasterHeartbeat.LaPortaScrittaNelNomeDovrebbeEssereTenuta;
begin
  FTable.Values['dpmaster.deathmask.net 4'] := '192.0.2.10';
  FSettings.SetMaster(0, 'dpmaster.deathmask.net:1234');
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.IsTrue(FOutput.IndexOf('send type=4 to=192.0.2.10:1234 heartbeat QuakeArena-1\n') >= 0, FOutput.Text);
end;

procedure TTestQ3Ioq3MasterHeartbeat.UnNomeDiGiocoDiversoDovrebbeMandareDarkPlaces;
begin
  FTable.Values['dpmaster.deathmask.net 6'] := '2001:db8::10';
  FGameName := 'baseoa';
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.IsTrue(FOutput.IndexOf('send type=5 to=[2001:db8::10]:27950 heartbeat DarkPlaces\n') >= 0, FOutput.Text);
end;

procedure TTestQ3Ioq3MasterHeartbeat.LaChiusuraDovrebbeInviareDueVolteSuEntrambeLeFamiglie;
begin
  FTable.Values['dpmaster.deathmask.net 4'] := '192.0.2.10';
  FTable.Values['dpmaster.deathmask.net 6'] := '2001:db8::10';
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  FHeartbeat.Shutdown(5);
  Assert.AreEqual(6, SentCount, FOutput.Text);
end;

procedure TTestQ3Ioq3MasterHeartbeat.IlMotoreDiOpenArenaDovrebbeMandareSvHeartbeatESvFlatline;
var
  LSettings: TQ3Ioq3HeartbeatSettings;
begin
  FTable.Values['dpmaster.deathmask.net 4'] := '192.0.2.10';
  LSettings := NewSettings;
  LSettings.GameName := nil;
  LSettings.Heartbeat :=
    function: AnsiString
    begin
      Result := 'Beat-1';
    end;
  LSettings.Flatline :=
    function: AnsiString
    begin
      Result := 'Flat-1';
    end;
  FHeartbeatIntf := nil;
  FHeartbeat := TQ3Ioq3MasterHeartbeat.Create(LSettings);
  FHeartbeatIntf := FHeartbeat;
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  FHeartbeat.Shutdown(5);
  Assert.AreEqual(3, SentCount, FOutput.Text);
  Assert.IsTrue(FOutput.IndexOf('send type=4 to=192.0.2.10:27950 heartbeat Beat-1\n') >= 0, FOutput.Text);
  Assert.IsTrue(FOutput.IndexOf('send type=4 to=192.0.2.10:27950 heartbeat Flat-1\n') >= 0, FOutput.Text);
end;

procedure TTestQ3Ioq3MasterHeartbeat.UnaDipendenzaMancanteDovrebbeSollevareEccezione;
var
  LSettings: TQ3Ioq3HeartbeatSettings;
begin
  LSettings := NewSettings;
  LSettings.Resolve := nil;
  Assert.WillRaise(
    procedure
    begin
      TQ3Ioq3MasterHeartbeat.Create(LSettings).Free;
    end, EArgumentNilException);
  LSettings := NewSettings;
  LSettings.Settings := nil;
  Assert.WillRaise(
    procedure
    begin
      TQ3Ioq3MasterHeartbeat.Create(LSettings).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Ioq3MasterHeartbeat);

end.
