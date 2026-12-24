{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - "globalservers" for an    }
{  IPv4 or an IPv6 master (no source of ioquake3 here: no answer of the C)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Tests.Q3Host.MasterDualServers;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Net.Q3.AddressEx.Types,
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.UiLanServers, DelphiDoom.Q3Host.MasterServers,
  DelphiDoom.Q3Host.MasterExtServers,
  DelphiDoom.Q3Host.MasterDualServers;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3MasterDualServers = class
  strict private
    FLan: TQ3LanServers;
    FLanIntf: IInterface;
    FIpv4: TQ3MasterServers;
    FExt: TQ3MasterExtServers;
    FDual: TQ3MasterDualServers;
    FOutput: TStringList;
    // what the fakes did
    FSentByName: TStringList;
    FSentByAddress: TStringList;
    FLastAddress: TQ3NetAddressEx;
    FMasterIsIpv6: Boolean;
    FResolves: Boolean;
    FSendWorks6: Boolean;
    function Header(const AName: AnsiString): TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnMasterIpv4DovrebbeUsareIlGetserversDi132PerNome;
    [Test]
    procedure UnMasterIpv6DovrebbeRicevereUnGetserversExtConPortaDelMaster;
    [Test]
    procedure UnMasterIpv6DovrebbeAzzerareLaListaInAttesaDellaRisposta;
    [Test]
    procedure LeParoleChiaveEDemoDovrebberoEssereNellaRichiestaExt;
    [Test]
    procedure UnNomeSenzaIndirizzoDovrebbeSeguireLaStradaDi132;
    [Test]
    procedure SenzaArgomentiDovrebbeDareLUsoDi132SenzaInviare;
    [Test]
    procedure LeRisposteDiEntrambiIFormatiDovrebberoEssereLette;
    [Test]
    procedure UnDatagrammaDiAltroTipoNonDovrebbeEssereLetto;
    [Test]
    procedure ILegamiMancantiDovrebberoDareEccezione;
    [Test]
    procedure UnMasterIpv6NonRaggiungibileDovrebbeRipiegareSulGetserversIpv4;
  end;

implementation

procedure TTestQ3MasterDualServers.Setup;
begin
  FOutput := TStringList.Create;
  FSentByName := TStringList.Create;
  FSentByAddress := TStringList.Create;
  FMasterIsIpv6 := False;
  FResolves := True;
  FSendWorks6 := True;
  FLan := TQ3LanServers.Create(nil);
  FLanIntf := FLan;
  FIpv4 := TQ3MasterServers.Create(FLan,
    procedure(AText: AnsiString)
    begin
      FOutput.Add(string(AText));
    end,
    procedure(const AMasterName: string; APort: Word; const AText: AnsiString)
    begin
      FSentByName.Add(Format('%s:%d %s', [AMasterName, APort, string(AText)]));
    end);
  FExt := TQ3MasterExtServers.Create(FLan,
    procedure(AText: AnsiString)
    begin
      FOutput.Add(string(AText));
    end);
  FDual := TQ3MasterDualServers.Create(FLan,
    procedure(AText: AnsiString)
    begin
      FOutput.Add(string(AText));
    end, FIpv4, FExt,
    function(const AName: AnsiString; out AAddress: TQ3NetAddressEx): Boolean
    begin
      AAddress := Default(TQ3NetAddressEx);
      Result := FResolves;
      if FMasterIsIpv6 then
      begin
        AAddress.AddressType := Ord(naxIp6);
        AAddress.Ip6[0] := $20;
        AAddress.Ip6[15] := 1;
      end
      else
      begin
        AAddress.AddressType := Ord(naxIp);
        AAddress.Ip[0] := 10;
      end;
    end,
    function(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean
    begin
      FLastAddress := AAddress;
      FSentByAddress.Add(string(AText));
      Result := FSendWorks6;
    end, 'Quake3Arena');
end;

procedure TTestQ3MasterDualServers.TearDown;
begin
  FreeAndNil(FDual);
  FreeAndNil(FExt);
  FreeAndNil(FIpv4);
  FLanIntf := nil;
  FSentByAddress.Free;
  FSentByName.Free;
  FOutput.Free;
end;

function TTestQ3MasterDualServers.Header(const AName: AnsiString): TBytes;
begin
  Result := TBytes.Create($FF, $FF, $FF, $FF) + TEncoding.ASCII.GetBytes(string(AName));
end;

procedure TTestQ3MasterDualServers.UnMasterIpv4DovrebbeUsareIlGetserversDi132PerNome;
begin
  FDual.GlobalServers(['globalservers', '0', '68', 'full'], False);
  Assert.AreEqual<Integer>(1, FSentByName.Count);
  Assert.AreEqual('master.quake3arena.com:27950 getservers 68 full', FSentByName[0]);
  Assert.AreEqual<Integer>(0, FSentByAddress.Count);
end;

procedure TTestQ3MasterDualServers.UnMasterIpv6DovrebbeRicevereUnGetserversExtConPortaDelMaster;
begin
  FMasterIsIpv6 := True;
  FDual.GlobalServers(['globalservers', '0', '68', 'ipv6'], False);
  Assert.AreEqual<Integer>(0, FSentByName.Count);
  Assert.AreEqual<Integer>(1, FSentByAddress.Count);
  Assert.AreEqual('getserversExt Quake3Arena 68 ipv6', FSentByAddress[0]);
  Assert.AreEqual<Integer>(Ord(naxIp6), FLastAddress.AddressType);
  Assert.AreEqual<Integer>(27950, FLastAddress.Port);
  Assert.AreEqual<Integer>(1, FLastAddress.Ip6[15]);
  Assert.AreEqual('Requesting servers from the master...'#10, FOutput[0]);
end;

procedure TTestQ3MasterDualServers.UnMasterIpv6DovrebbeAzzerareLaListaInAttesaDellaRisposta;
begin
  FMasterIsIpv6 := True;
  FDual.GlobalServers(['globalservers', '0', '68'], False);
  Assert.AreEqual(-1, FLan.GetServerCount(Q3_AS_GLOBAL), 'in attesa');
end;

procedure TTestQ3MasterDualServers.LeParoleChiaveEDemoDovrebberoEssereNellaRichiestaExt;
begin
  FMasterIsIpv6 := True;
  FDual.GlobalServers(['globalservers', '0', '68', 'empty', 'full'], True);
  Assert.AreEqual('getserversExt Quake3Arena 68 empty full demo', FSentByAddress[0]);
end;

procedure TTestQ3MasterDualServers.UnNomeSenzaIndirizzoDovrebbeSeguireLaStradaDi132;
begin
  FResolves := False;
  FDual.GlobalServers(['globalservers', '0', '68'], False);
  Assert.AreEqual<Integer>(1, FSentByName.Count);
  Assert.AreEqual<Integer>(0, FSentByAddress.Count);
end;

procedure TTestQ3MasterDualServers.SenzaArgomentiDovrebbeDareLUsoDi132SenzaInviare;
begin
  FMasterIsIpv6 := True;
  FDual.GlobalServers(['globalservers', '0'], False);
  Assert.AreEqual<Integer>(0, FSentByName.Count + FSentByAddress.Count);
  Assert.AreEqual('usage: globalservers <master# 0-1> <protocol> [keywords]'#10, FOutput[0]);
end;

procedure TTestQ3MasterDualServers.LeRisposteDiEntrambiIFormatiDovrebberoEssereLette;
begin
  FLan.BeginMasterRequest(0);
  // getserversResponse: \ + 4 bytes + port + \EOT
  Assert.IsTrue(FDual.TryResponse(Header('getserversResponse') +
    TBytes.Create(Ord('\'), 10, 1, 2, 3, $6D, $38, Ord('\'), Ord('E'), Ord('O'), Ord('T'), 0, 0, 0)));
  Assert.AreEqual(1, FLan.GetServerCount(Q3_AS_GLOBAL));
  // getserversExtResponse with an IPv4 server
  Assert.IsTrue(FDual.TryResponse(Header('getserversExtResponse') +
    TBytes.Create(Ord('\'), 10, 1, 2, 4, $6D, $38, Ord('\'), Ord('E'), Ord('O'), Ord('T'), 0, 0, 0)));
  Assert.AreEqual(2, FLan.GetServerCount(Q3_AS_GLOBAL));
end;

procedure TTestQ3MasterDualServers.UnDatagrammaDiAltroTipoNonDovrebbeEssereLetto;
begin
  Assert.IsFalse(FDual.TryResponse(Header('infoResponse') + TBytes.Create(1, 2, 3)));
  Assert.IsFalse(FDual.TryResponse(nil));
end;

procedure TTestQ3MasterDualServers.ILegamiMancantiDovrebberoDareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3MasterDualServers.Create(nil, nil, nil, nil, nil, nil, '').Free;
    end, EArgumentNilException);
end;

procedure TTestQ3MasterDualServers.UnMasterIpv6NonRaggiungibileDovrebbeRipiegareSulGetserversIpv4;
begin
  FMasterIsIpv6 := True;
  FSendWorks6 := False;
  FDual.GlobalServers(['globalservers', '0', '68', 'full'], False);
  Assert.AreEqual<Integer>(1, FSentByName.Count);
  Assert.AreEqual('master.quake3arena.com:27950 getservers 68 full', FSentByName[0]);
  Assert.AreEqual('Requesting servers from the master...'#10, FOutput[0]);
  Assert.AreEqual<Integer>(1, FOutput.Count, 'announced once');
end;

end.
