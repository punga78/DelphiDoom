{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - servercache.dat: the      }
{  lists of the menus written and read against the answers of the real         }
{  LAN_LoadCachedServers and LAN_SaveServersToCache of cl_ui.c                }
{  (Tools\Verifica\254\cachegen.c), and the store on the disk                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerCache;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Q3Host.UiLanServers,
  DelphiDoom.Q3Host.ServerCache.Intf;

type
  /// <summary>The file of the oracle: a buffer in memory that can be there or not</summary>
  TQ3MemoryCacheStore = class(TInterfacedObject, IQ3ServerCacheStore)
  public
    Data: TBytes;
    Present: Boolean;
    /// <summary>IQ3ServerCacheStore.TryRead</summary>
    function TryRead(out AData: TBytes): Boolean;
    /// <summary>IQ3ServerCacheStore.Write</summary>
    procedure Write(const AData: TBytes);
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ServerCache = class // stile-ok: S05 il file in memoria serve solo a questa fixture
  strict private
    FGolden: TStringList;
    FStore: TQ3MemoryCacheStore;
    FKeeper: IQ3ServerCacheStore;
    FHome: string;
    FBase: string;
    procedure Fill(const ALan: TQ3LanServers; ASource, AList, AIndex: Integer);
    function Line(const AName: string; const ALan: TQ3LanServers): string;
    function Saved(const ALan: TQ3LanServers; const AName: string): string;
    function Filled: TQ3LanServers;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ScritturaELetturaDovrebberoDareIByteDelC;
    [Test]
    procedure SenzaUnDepositoLaLetturaDovrebbeAzzerareIConteggi;
    [Test]
    procedure LaListaLocaleNonDovrebbeEssereToccata;
    [Test]
    procedure UnFileTroncatoDovrebbeEssereRifiutato;
    [Test]
    procedure UnConteggioFuoriListaDovrebbeEssereRiportatoDentro;
    [Test]
    procedure IlDepositoSuDiscoDovrebbeScrivereInCasaELeggereAncheDaiDati;
    [Test]
    procedure SenzaCartellaDaScrivereIlDepositoDovrebbeSollevare;
    [Test]
    procedure GliIndirizziIpv6NonDovrebberoEssereScrittiNelFile;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.UiNetAddress,
  DelphiDoom.Q3Host.UiLanServers.Types, DelphiDoom.Q3Host.ServerCache.Codec,
  DelphiDoom.Q3Host.ServerCache.DiskStore, DelphiDoom.Tests.Shared.Fnv, DelphiDoom.Tests.Shared.Files;

const
  RECORD_SIZE = 152;
  HEADER_SIZE = 16;

function TQ3MemoryCacheStore.TryRead(out AData: TBytes): Boolean;
begin
  AData := nil;
  if Present then
    AData := Copy(Data);
  Result := Present;
end;

procedure TQ3MemoryCacheStore.Write(const AData: TBytes);
begin
  Data := Copy(AData);
  Present := True;
end;

procedure TTestQ3ServerCache.Setup;
begin
  FGolden := TTestFiles.Lines(TTestFiles.DataFile('Q3Host', 'servercache.golden.txt'), TEncoding.ASCII);
  FStore := TQ3MemoryCacheStore.Create;
  FKeeper := FStore;
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3cache_' + TGUID.NewGuid.ToString.Substring(1, 8));
  FBase := FHome + '_base';
end;

procedure TTestQ3ServerCache.TearDown;
begin
  FreeAndNil(FGolden);
  FKeeper := nil;
  FStore := nil;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
  if TDirectory.Exists(FBase) then
    TDirectory.Delete(FBase, True);
end;

// the rule of Fill in cachegen.c
procedure TTestQ3ServerCache.Fill(const ALan: TQ3LanServers; ASource, AList, AIndex: Integer);
var
  LServer: TQ3LanServer;
  LName: string;
begin
  LServer := Default(TQ3LanServer);
  LServer.Address.AddressType := NaIp;
  LServer.Address.Ip[0] := 10;
  LServer.Address.Ip[1] := Byte(AList);
  LServer.Address.Ip[2] := Byte(AIndex shr 8);
  LServer.Address.Ip[3] := Byte(AIndex and $FF);
  LServer.Address.Port := 27960 + AIndex;
  if AIndex = 1 then
    LName := Format('a very long server name that does not fit %d_%d', [AList, AIndex])
  else
    LName := Format('host %d_%d', [AList, AIndex]);
  LServer.HostName := AnsiString(Copy(LName, 1, 31));
  LServer.MapName := AnsiString('q3dm' + IntToStr(AIndex));
  LServer.Game := AnsiString('mod' + IntToStr(AList));
  LServer.NetType := 1;
  LServer.GameType := AIndex mod 5;
  LServer.Clients := AIndex mod 16;
  LServer.MaxClients := 16;
  LServer.MinPing := 3 + AIndex;
  LServer.MaxPing := 500 + AIndex;
  LServer.Ping := AIndex * 7 - 1;
  LServer.Visible := Odd(AIndex);
  LServer.PunkBuster := AList;
  ALan.SetServer(ASource, AIndex, LServer);
end;

function TTestQ3ServerCache.Filled: TQ3LanServers;
var
  LIndex: Integer;
begin
  Result := TQ3LanServers.Create(nil, FKeeper);
  for LIndex := 0 to 2 do
    Fill(Result, Q3_AS_GLOBAL, 0, LIndex);
  Fill(Result, Q3_AS_GLOBAL, 0, 200);
  Fill(Result, Q3_AS_MPLAYER, 1, 0);
  for LIndex := 0 to 1 do
    Fill(Result, Q3_AS_FAVORITES, 2, LIndex);
  Fill(Result, Q3_AS_FAVORITES, 2, 127);
  Result.SetServerCount(Q3_AS_GLOBAL, 3);
  Result.SetServerCount(Q3_AS_MPLAYER, 1);
  Result.SetServerCount(Q3_AS_FAVORITES, 2);
end;

function TTestQ3ServerCache.Line(const AName: string; const ALan: TQ3LanServers): string;
begin
  Result := Format('%s: global %d mplayer %d favorites %d additional %d size %d fnv %s', [AName,
    ALan.GetServerCount(Q3_AS_GLOBAL), ALan.GetServerCount(Q3_AS_MPLAYER), ALan.GetServerCount(Q3_AS_FAVORITES),
    ALan.GlobalAddressCount, Length(FStore.Data), LowerCase(IntToHex(TTestFnv.Hash32(FStore.Data), 8))]);
end;

function TTestQ3ServerCache.Saved(const ALan: TQ3LanServers; const AName: string): string;
begin
  ALan.SaveCachedServers;
  Result := Line(AName, ALan);
end;

procedure TTestQ3ServerCache.ScritturaELetturaDovrebberoDareIByteDelC;
var
  LLan: TQ3LanServers;
  LKeep: IInterface;
  LRecord: string;
  LIndex: Integer;
begin
  LLan := Filled;
  LKeep := LLan;
  Assert.AreEqual(FGolden[1], Saved(LLan, 'saved'));
  LRecord := 'record ';
  for LIndex := 0 to RECORD_SIZE - 1 do
    LRecord := LRecord + LowerCase(IntToHex(FStore.Data[HEADER_SIZE + RECORD_SIZE + LIndex], 2));
  Assert.AreEqual(FGolden[2], LRecord);

  LLan := TQ3LanServers.Create(nil, FKeeper);
  LKeep := LLan;
  LLan.LoadCachedServers;
  Assert.AreEqual(FGolden[3], Saved(LLan, 'loaded'));

  LLan.BeginMasterRequest(0);
  Assert.AreEqual(FGolden[4], Saved(LLan, 'waiting'));
  LLan.SetServerCount(Q3_AS_GLOBAL, 3);
  LLan.LoadCachedServers;
  Assert.AreEqual(FGolden[5], Line('waiting loaded', LLan));

  FStore.Data[12] := FStore.Data[12] xor 1;
  LLan.SetServerCount(Q3_AS_FAVORITES, 9);
  LLan.LoadCachedServers;
  Assert.AreEqual(FGolden[6], Line('bad size', LLan));

  FStore.Present := False;
  LLan.SetServerCount(Q3_AS_FAVORITES, 9);
  LLan.LoadCachedServers;
  Assert.AreEqual(FGolden[7], Line('absent', LLan));
end;

procedure TTestQ3ServerCache.SenzaUnDepositoLaLetturaDovrebbeAzzerareIConteggi;
var
  LLan: TQ3LanServers;
  LKeep: IInterface;
begin
  LLan := TQ3LanServers.Create;
  LKeep := LLan;
  LLan.SetServerCount(Q3_AS_FAVORITES, 4);
  LLan.SaveCachedServers;
  LLan.LoadCachedServers;
  Assert.AreEqual(0, LLan.GetServerCount(Q3_AS_FAVORITES));
end;

procedure TTestQ3ServerCache.LaListaLocaleNonDovrebbeEssereToccata;
var
  LLan: TQ3LanServers;
  LKeep: IInterface;
begin
  LLan := Filled;
  LKeep := LLan;
  LLan.SaveCachedServers;
  Fill(LLan, Q3_AS_LOCAL, 3, 0);
  LLan.SetServerCount(Q3_AS_LOCAL, 1);
  LLan.LoadCachedServers;
  Assert.AreEqual(1, LLan.GetServerCount(Q3_AS_LOCAL));
  Assert.AreEqual('host 3_0', string(LLan.GetServer(Q3_AS_LOCAL, 0).HostName));
  Assert.AreEqual('host 2_0', string(LLan.GetServer(Q3_AS_FAVORITES, 0).HostName));
end;

procedure TTestQ3ServerCache.UnFileTroncatoDovrebbeEssereRifiutato;
var
  LContent: TQ3ServerCacheContent;
  LData: TBytes;
begin
  LData := TQ3ServerCacheCodec.Encode(Default(TQ3ServerCacheContent));
  Assert.IsTrue(TQ3ServerCacheCodec.TryDecode(LData, LContent));
  SetLength(LData, Length(LData) - 1);
  Assert.IsFalse(TQ3ServerCacheCodec.TryDecode(LData, LContent));
  Assert.IsFalse(TQ3ServerCacheCodec.TryDecode(nil, LContent));
end;

procedure TTestQ3ServerCache.UnConteggioFuoriListaDovrebbeEssereRiportatoDentro;
var
  LContent, LRead: TQ3ServerCacheContent;
begin
  LContent := Default(TQ3ServerCacheContent);
  LContent.GlobalCount := MaxInt;
  LContent.MPlayerCount := -5;
  LContent.FavoriteCount := -1;
  Assert.IsTrue(TQ3ServerCacheCodec.TryDecode(TQ3ServerCacheCodec.Encode(LContent), LRead));
  Assert.AreEqual<Integer>(Q3_MAX_GLOBAL_SERVERS, LRead.GlobalCount);
  Assert.AreEqual(0, LRead.MPlayerCount);
  Assert.AreEqual(-1, LRead.FavoriteCount);
end;

procedure TTestQ3ServerCache.IlDepositoSuDiscoDovrebbeScrivereInCasaELeggereAncheDaiDati;
var
  LStore: IQ3ServerCacheStore;
  LData: TBytes;
begin
  TDirectory.CreateDirectory(FBase);
  TFile.WriteAllBytes(TPath.Combine(FBase, 'servercache.dat'), TBytes.Create(1, 2));
  LStore := TQ3ServerCacheDiskStore.Create(FHome, FBase, nil);
  Assert.IsTrue(LStore.TryRead(LData));
  Assert.AreEqual<Integer>(2, Length(LData));
  LStore.Write(TBytes.Create(3, 4, 5));
  Assert.IsTrue(LStore.TryRead(LData));
  Assert.AreEqual<Integer>(3, Length(LData));
  Assert.IsTrue(TFile.Exists(TPath.Combine(FHome, 'servercache.dat')));
  Assert.AreEqual<Integer>(2, Length(TFile.ReadAllBytes(TPath.Combine(FBase, 'servercache.dat'))));
end;

procedure TTestQ3ServerCache.SenzaCartellaDaScrivereIlDepositoDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerCacheDiskStore.Create('', FBase, nil);
    end, EArgumentException);
end;

// servercache.dat of 1.32 has no room for an IPv6 address
procedure TTestQ3ServerCache.GliIndirizziIpv6NonDovrebberoEssereScrittiNelFile;
var
  LLan: TQ3LanServers;
  LKeep: IInterface;
begin
  LLan := TQ3LanServers.Create(nil, FKeeper);
  LKeep := LLan;
  LLan.AddServer(Q3_AS_FAVORITES, 'sei', '[fd00::7]:27961');
  LLan.AddServer(Q3_AS_FAVORITES, 'quattro', '10.0.0.1:27960');
  LLan.SaveCachedServers;
  LLan := TQ3LanServers.Create(nil, FKeeper);
  LKeep := LLan;
  LLan.LoadCachedServers;
  Assert.AreEqual(1, LLan.GetServerCount(Q3_AS_FAVORITES));
  Assert.AreEqual('10.0.0.1:27960', string(LLan.GetServerAddressString(Q3_AS_FAVORITES, 0)));
end;

end.
