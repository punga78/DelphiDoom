{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the heartbeat of the      }
{  server to the masters: the cases of Tests\Data\Q3Host\heartbeat.cases.txt   }
{  against the answers of the real sv_main.c (Tools\Verifica\254\hbgen.c),     }
{  with a master that is a fake in memory (no socket)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Tests.Q3Host.MasterHeartbeat;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf, DelphiDoom.Q3Host.MasterHeartbeat,
  DelphiDoom.Tests.Q3Host.HeartbeatSettingsFake, DelphiDoom.Tests.Q3Host.MasterResolverFake;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3MasterHeartbeat = class
  strict private
    FOutput: TStringList;
    FSettings: TQ3FakeHeartbeatSettings;
    FSettingsIntf: IQ3HeartbeatSettings;
    FResolver: TQ3FakeMasterResolver;
    FResolverIntf: IQ3MasterResolver;
    FHeartbeat: TQ3MasterHeartbeat;
    FTime: Integer;
    // the IPv6 way of the masters: names with an IPv6 address, and whether the send works
    FNames6: TStringList;
    FSendWorks6: Boolean;
    procedure Escaped(const APrefix: string; const AText: AnsiString);
    procedure RunLine(const ALine: string);
    procedure Dump;
    function SentCount: Integer;
    procedure UseIpv6;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ICasiDovrebberoDareLeRisposteDelCVero;
    [Test]
    procedure UnServerNonDedicato2NonDovrebbeInviareNulla;
    [Test]
    procedure IlSecondoBattitoDovrebbeAspettareCentoTrecentoSecondi;
    [Test]
    procedure LaPortaScrittaNelNomeDovrebbeEssereIgnorata;
    [Test]
    procedure UnNomeNonRisoltoDovrebbeEssereCancellatoENonRiprovato;
    [Test]
    procedure LaRichiestaDovrebbeFarInviareAlFotogrammaSeguente;
    [Test]
    procedure LaChiusuraDovrebbeInviareDueVolte;
    [Test]
    procedure UnaDipendenzaMancanteDovrebbeSollevareEccezione;
    [Test]
    procedure UnMasterConEntrambiGliIndirizziDovrebbeRicevereIlBattitoSuEntrambi;
    [Test]
    procedure UnMasterSoloIpv6DovrebbeRestareEPrendereIlBattitoSoloSuIpv6;
    [Test]
    procedure UnInvioIpv6FallitoDovrebbeEssereDettoSenzaTogliereQuelloIpv4;
  end;

implementation

uses
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Tests.Shared.Files;

{ TTestQ3MasterHeartbeat }

procedure TTestQ3MasterHeartbeat.Setup;
begin
  FOutput := TStringList.Create;
  FSettings := TQ3FakeHeartbeatSettings.Create;
  FSettingsIntf := FSettings;
  FResolver := TQ3FakeMasterResolver.Create(FOutput);
  FResolverIntf := FResolver;
  FTime := 0;
  FNames6 := TStringList.Create;
  FSendWorks6 := True;
  FHeartbeat := TQ3MasterHeartbeat.Create(FSettingsIntf, FResolverIntf,
    procedure(const AAddress: TQ3NetAddress; const AText: AnsiString)
    begin
      Escaped(Format('send type=%d ip=%d.%d.%d.%d port=%d ', [AAddress.AddressType, AAddress.Ip[0], AAddress.Ip[1],
        AAddress.Ip[2], AAddress.Ip[3], Swap(AAddress.Port)]), AText);
    end,
    procedure(AText: AnsiString)
    begin
      Escaped('print: ', AText);
    end);
end;

procedure TTestQ3MasterHeartbeat.TearDown;
begin
  FreeAndNil(FHeartbeat);
  FResolverIntf := nil;
  FSettingsIntf := nil;
  FNames6.Free;
  FOutput.Free;
end;

// the escapes of hbgen.c
procedure TTestQ3MasterHeartbeat.Escaped(const APrefix: string; const AText: AnsiString);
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

function TTestQ3MasterHeartbeat.SentCount: Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FOutput do
    if LLine.StartsWith('send ') then
      Inc(Result);
end;

procedure TTestQ3MasterHeartbeat.Dump;
var
  LIndex: Integer;
begin
  FOutput.Add(Format('state next=%d', [FHeartbeat.NextHeartbeatTime]));
  for LIndex := 0 to Q3_MAX_MASTER_SERVERS - 1 do
    FOutput.Add(Format('cvar sv_master%d=[%s] modified=%d', [LIndex + 1, string(FSettings.MasterName(LIndex)),
      Ord(FSettings.MasterModified(LIndex))]));
end;

procedure TTestQ3MasterHeartbeat.RunLine(const ALine: string);
var
  LParts: TArray<string>;
begin
  FOutput.Add('> ' + ALine);
  LParts := ALine.Split([' '], TStringSplitOptions.ExcludeEmpty);
  if LParts[0] = 'dedicated' then
    FSettings.SetDedicated(StrToInt(LParts[1]))
  else if LParts[0] = 'time' then
    FTime := StrToInt(LParts[1])
  else if LParts[0] = 'master' then
  begin
    if LParts[2] = '-' then
      FSettings.SetMaster(StrToInt(LParts[1]) - 1, '')
    else
      FSettings.SetMaster(StrToInt(LParts[1]) - 1, AnsiString(LParts[2]));
  end
  else if LParts[0] = 'resolve' then
    FResolver.Define(LParts[1], LParts[2])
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

procedure TTestQ3MasterHeartbeat.ICasiDovrebberoDareLeRisposteDelCVero;
var
  LCases, LGolden: TStringList;
  LLine: string;
  LIndex: Integer;
begin
  LCases := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'heartbeat.cases.txt'), TEncoding.ASCII);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'heartbeat.golden.txt'), TEncoding.ASCII);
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

procedure TTestQ3MasterHeartbeat.UnServerNonDedicato2NonDovrebbeInviareNulla;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FSettings.SetDedicated(1);
  FHeartbeat.Frame(0);
  FHeartbeat.Shutdown(0);
  Assert.AreEqual(0, FOutput.Count);
  // the time did not move either
  Assert.AreEqual(-9999, FHeartbeat.NextHeartbeatTime);
end;

procedure TTestQ3MasterHeartbeat.IlSecondoBattitoDovrebbeAspettareCentoTrecentoSecondi;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(1000);
  Assert.AreEqual(1, SentCount);
  Assert.AreEqual(301000, FHeartbeat.NextHeartbeatTime);
  FHeartbeat.Frame(300999);
  Assert.AreEqual(1, SentCount);
  FHeartbeat.Frame(301000);
  Assert.AreEqual(2, SentCount);
end;

procedure TTestQ3MasterHeartbeat.LaPortaScrittaNelNomeDovrebbeEssereIgnorata;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10:1234');
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.IsTrue(FOutput.IndexOf('print: master.quake3arena.com resolved to 192.0.2.10:27950\n') >= 0);
end;

procedure TTestQ3MasterHeartbeat.UnNomeNonRisoltoDovrebbeEssereCancellatoENonRiprovato;
begin
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.AreEqual(0, SentCount);
  Assert.AreEqual('', string(FSettings.MasterName(0)));
  FOutput.Clear;
  FHeartbeat.Frame(300000);
  Assert.AreEqual(0, FOutput.Count, 'no new resolution and no heartbeat');
end;

procedure TTestQ3MasterHeartbeat.LaRichiestaDovrebbeFarInviareAlFotogrammaSeguente;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  FHeartbeat.Frame(10);
  Assert.AreEqual(1, SentCount);
  FHeartbeat.Request;
  Assert.AreEqual(-9999999, FHeartbeat.NextHeartbeatTime);
  FHeartbeat.Frame(11);
  Assert.AreEqual(2, SentCount);
end;

procedure TTestQ3MasterHeartbeat.LaChiusuraDovrebbeInviareDueVolte;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  FHeartbeat.Shutdown(5);
  Assert.AreEqual(3, SentCount);
end;

procedure TTestQ3MasterHeartbeat.UnaDipendenzaMancanteDovrebbeSollevareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3MasterHeartbeat.Create(nil, FResolverIntf, nil, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3MasterHeartbeat.Create(FSettingsIntf, nil, nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3MasterHeartbeat.UseIpv6;
begin
  FHeartbeat.UseIpv6(
    function(const AName: AnsiString; out AAddress: TQ3NetAddressEx): Boolean
    begin
      AAddress := TQ3NetAddressesEx.OfType(naxIp6);
      AAddress.Ip6[15] := 1;
      Result := FNames6.IndexOf(string(AName)) >= 0;
    end,
    function(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean
    begin
      Escaped(Format('send6 %s ', [string(TQ3NetAddressesEx.ToText(AAddress))]), AText);
      Result := FSendWorks6;
    end);
end;

procedure TTestQ3MasterHeartbeat.UnMasterConEntrambiGliIndirizziDovrebbeRicevereIlBattitoSuEntrambi;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FNames6.Add('master.quake3arena.com');
  UseIpv6;
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.AreEqual(1, SentCount, FOutput.Text);
  Assert.IsTrue(FOutput.IndexOf('send6 [::1]:27950 heartbeat QuakeArena-1\n') >= 0, FOutput.Text);
  Assert.IsTrue(FOutput.IndexOf('print: master.quake3arena.com resolved to [::1]:27950\n') >= 0, FOutput.Text);
end;

procedure TTestQ3MasterHeartbeat.UnMasterSoloIpv6DovrebbeRestareEPrendereIlBattitoSoloSuIpv6;
begin
  FNames6.Add('master.quake3arena.com');
  UseIpv6;
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.AreEqual(0, SentCount, FOutput.Text);
  Assert.AreEqual('master.quake3arena.com', string(FSettings.MasterName(0)));
  FHeartbeat.Frame(300000);
  Assert.IsTrue(FOutput.IndexOf('send6 [::1]:27950 heartbeat QuakeArena-1\n') >= 0, FOutput.Text);
  Assert.AreEqual(0, SentCount, 'never on IPv4');
end;

procedure TTestQ3MasterHeartbeat.UnInvioIpv6FallitoDovrebbeEssereDettoSenzaTogliereQuelloIpv4;
begin
  FResolver.Define('master.quake3arena.com', '192.0.2.10');
  FNames6.Add('master.quake3arena.com');
  FSendWorks6 := False;
  UseIpv6;
  FSettings.SetDedicated(2);
  FHeartbeat.Frame(0);
  Assert.AreEqual(1, SentCount, FOutput.Text);
  Assert.IsTrue(FOutput.IndexOf('print: Couldn''t send the heartbeat over IPv6 to master.quake3arena.com\n') >= 0,
    FOutput.Text);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MasterHeartbeat);

end.
