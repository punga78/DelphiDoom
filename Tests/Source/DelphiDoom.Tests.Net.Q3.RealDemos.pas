{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the demo reader and of the server message parser of    }
{  Quake III on the real demos of OpenArena 0.8.8 (.dm_68, .dm_70, .dm_71),    }
{  read where they are; ignored if they are not there                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Net.Q3.RealDemos;
{$I DelphiDoom.Tests.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Net.Q3.Intf, DelphiDoom.Net.Q3.EntityStateCodec,
  DelphiDoom.Net.Q3.PlayerStateCodec;

type
  /// <summary>
  ///   Parity with the real <c>cl_parse.c</c> of Quake III 1.32 on the eleven demos that OpenArena 0.8.8 carries in
  ///   its .pk3 (<c>missionpack\mp-pak0.pk3</c>: boomtest.dm_68; <c>baseoa\pak6-misc.pk3</c>: nine .dm_70 of
  ///   OpenArena 0.8.0; <c>baseoa\pak6-patch088.pk3</c>: demo088-test1.dm_71). The golden of every demo
  ///   (Tests\Data\Net\demos, Tools\Verifica\254\build-demoread.sh) has one line every 64 messages, the last one and
  ///   the FNV-1a chain of all the lines: the test builds the same line after each message (client state, as in
  ///   q3demo-golden.txt) and compares the checkpoints. DELPHIDOOM_OPENARENA = the folder of OpenArena, its baseoa or a
  ///   pk3 in baseoa; otherwise Reference\openarena\openarena-0.8.8 above the folder of the program. Nothing of
  ///   OpenArena is in the repository
  /// </summary>
  [TestFixture]
  [Category('net')]
  [Category('OpenArena')]
  TTestQ3RealDemos = class
  strict private
    FCoder: IQ3HuffmanCoder;
    FEntityCodec: TQ3EntityStateCodec;
    FPlayerCodec: TQ3PlayerStateCodec;
    class function GameFolder: string; static;
    class function ReadDemo(const AName: string): TBytes; static;
    class function GoldenFile(const AName: string): string; static;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [TestCase('dm_68 boomtest', 'boomtest.dm_68,68')]
    [TestCase('dm_71 demo088-test1', 'demo088-test1.dm_71,71')]
    [TestCase('dm_70 flyby_compromise', 'flyby_compromise.dm_70,70')]
    [TestCase('dm_70 flyby_hydronex', 'flyby_hydronex.dm_70,70')]
    [TestCase('dm_70 flyby_oa_dm3', 'flyby_oa_dm3.dm_70,70')]
    [TestCase('dm_70 flyby_oaspirit', 'flyby_oaspirit.dm_70,70')]
    [TestCase('dm_70 flyby_suspended', 'flyby_suspended.dm_70,70')]
    [TestCase('dm_70 stress_bases3', 'stress_bases3.dm_70,70')]
    [TestCase('dm_70 stress_q3dm6ishv2', 'stress_q3dm6ishv2.dm_70,70')]
    [TestCase('dm_70 stress_sago', 'stress_sago.dm_70,70')]
    [TestCase('dm_70 stress_schism', 'stress_schism.dm_70,70')]
    procedure DovrebbeDareLoStessoDelCSullaDemoVera(const AName: string; AProtocol: Integer);
  end;

implementation

uses
  System.IOUtils, System.Zip, System.Generics.Collections, DUnitX.Exceptions, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Net.Q3.MessageHuffman, DelphiDoom.Net.Q3.NetFieldTable, DelphiDoom.Net.Q3.ServerMessage.Intf,
  DelphiDoom.Net.Q3.ServerMessageParser, DelphiDoom.Net.Q3.DemoReader, DelphiDoom.Net.Q3.InfoString,
  DelphiDoom.Tests.Net.Q3Fakes;

const
  FNV_START = 2166136261;
  FNV_PRIME = 16777619;
  /// <summary>The .pk3 that hold the demos, relative to the folder of OpenArena</summary>
  DEMO_PAKS: array[0..2] of string = ('missionpack\mp-pak0.pk3', 'baseoa\pak6-misc.pk3', 'baseoa\pak6-patch088.pk3');
  SNoOpenArena = 'OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena): prova ignorata';
  SNoDemo = 'La demo %s non e'' in nessun pk3 di OpenArena: prova ignorata';

function HashBytes(AHash: Cardinal; const AData; ALength: Integer): Cardinal;
var
  LBytes: PByte;
  LIndex: Integer;
begin
  Result := AHash;
  LBytes := @AData;
  for LIndex := 0 to ALength - 1 do
  begin
    Result := (Result xor LBytes^) * FNV_PRIME;
    Inc(LBytes);
  end;
end;

function HashText(AHash: Cardinal; const AText: AnsiString): Cardinal;
begin
  Result := AHash;
  if AText <> '' then
    Result := HashBytes(AHash, AText[1], Length(AText));
end;

// printf("%08x") of the C: lower case, so that the chain of the lines is the same
function Hex8(AValue: Cardinal): string;
begin
  Result := LowerCase(IntToHex(AValue, 8));
end;

{ TTestQ3RealDemos }

procedure TTestQ3RealDemos.SetupFixture;
begin
  FCoder := TQ3MessageHuffman.Create;
  FEntityCodec := TQ3EntityStateCodec.Create(TQ3NetFieldTable.ForEntityState);
  FPlayerCodec := TQ3PlayerStateCodec.Create(TQ3NetFieldTable.ForPlayerState);
end;

procedure TTestQ3RealDemos.TearDownFixture;
begin
  FPlayerCodec.Free;
  FEntityCodec.Free;
  FCoder := nil;
end;

class function TTestQ3RealDemos.GameFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result <> '') and TFile.Exists(Result) then
    Result := TPath.GetDirectoryName(Result);
  // the folder of OpenArena (as the tests of Quake3) or its baseoa (as the tests of Aas)
  if (Result <> '') and TDirectory.Exists(TPath.Combine(Result, 'baseoa')) then
    Exit;
  if (Result <> '') and TDirectory.Exists(Result) then
    Exit(TPath.GetDirectoryName(ExcludeTrailingPathDelimiter(Result)));
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)),
    '..\..\..\..\Reference\openarena\openarena-0.8.8'));
  if not TDirectory.Exists(Result) then
    raise ETestIgnored.Create(SNoOpenArena);
end;

class function TTestQ3RealDemos.ReadDemo(const AName: string): TBytes;
var
  LFolder: string;
  LPak: string;
  LZip: TZipFile;
  LEntry: string;
begin
  LFolder := GameFolder;
  for LPak in DEMO_PAKS do
  begin
    if not TFile.Exists(TPath.Combine(LFolder, LPak)) then
      Continue;
    LZip := TZipFile.Create;
    try
      LZip.Open(TPath.Combine(LFolder, LPak), zmRead);
      LEntry := 'demos/' + AName;
      if LZip.IndexOf(LEntry) >= 0 then
      begin
        LZip.Read(LEntry, Result);
        Exit;
      end;
    finally
      LZip.Free;
    end;
  end;
  raise ETestIgnored.CreateFmt(SNoDemo, [AName]);
end;

class function TTestQ3RealDemos.GoldenFile(const AName: string): string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)),
    '..\..\..\..\Tests\Data\Net\demos\' + AName + '.golden.txt'));
end;

procedure TTestQ3RealDemos.DovrebbeDareLoStessoDelCSullaDemoVera(const AName: string; AProtocol: Integer);
var
  LGolden: TDictionary<Integer, string>;
  LGoldenLine: string;
  LEndLine: string;
  LStream: TBytesStream;
  LReader: TQ3DemoReader;
  LSinkObject: TFakeQ3ServerSink;
  LSink: IQ3ServerMessageSink;
  LLogObject: TFakeQ3Log;
  LLog: IInterface;
  LParser: TQ3ServerMessageParser;
  LSequence: Integer;
  LData: TBytes;
  LIndex: Integer;
  LLastChecked: Integer;
  LFailed: Boolean;
  LPrints: string;
  LText: string;
  LKeys: TList<Integer>;
  LKey: Integer;
  LConfigHash: Cardinal;
  LTerminator: Byte;
  LBaselineHash: Cardinal;
  LBaselineCount: Integer;
  LState: TQ3EntityState;
  LZero: TQ3EntityState;
  LSnapshot: TQ3Snapshot;
  LEntity: TQ3EntityState;
  LEntityHash: Cardinal;
  LLine: string;
  LChain: Cardinal;
  LServerInfoProtocol: Integer;
  LResult: TQ3DemoReadResult;
begin
  LTerminator := 0;
  FillChar(LZero, SizeOf(LZero), 0);
  LServerInfoProtocol := -1;
  LGolden := TDictionary<Integer, string>.Create;
  LKeys := TList<Integer>.Create;
  LStream := TBytesStream.Create(ReadDemo(AName));
  LSinkObject := TFakeQ3ServerSink.Create;
  LSink := LSinkObject; // the interface keeps the sink alive for the length of the test
  LLogObject := TFakeQ3Log.Create;
  LLog := LLogObject;
  LParser := TQ3ServerMessageParser.Create(FCoder, FEntityCodec, FPlayerCodec, LSink, LLogObject);
  LReader := TQ3DemoReader.Create(LStream);
  try
    LEndLine := '';
    for LGoldenLine in TFile.ReadAllLines(GoldenFile(AName)) do
      if LGoldenLine.StartsWith('m ') then
        LGolden.Add(StrToInt(LGoldenLine.Split([' '])[1]), LGoldenLine)
      else if LGoldenLine.StartsWith('end ') then
        LEndLine := LGoldenLine;
    Assert.AreEqual('end ok', Copy(LEndLine, 1, 6), 'il C ha letto la demo fino in fondo');

    LChain := FNV_START;
    LIndex := 0;
    LLastChecked := -1;
    repeat
      LResult := LReader.ReadMessage(LSequence, LData);
      if LResult <> drMessage then
        Break;
      LLogObject.Clear;
      LFailed := False;
      try
        LParser.ParseMessage(LData, Length(LData), LSequence);
      except
        on EQ3NetException do
          LFailed := True;
      end;
      LPrints := '';
      for LText in LLogObject.Infos do
        LPrints := LPrints + LText + '|';

      LKeys.Clear;
      for LKey in LSinkObject.ConfigStrings.Keys do
        LKeys.Add(LKey);
      LKeys.Sort;
      LConfigHash := FNV_START;
      for LKey in LKeys do
      begin
        LConfigHash := HashBytes(LConfigHash, LKey, 4);
        LConfigHash := HashText(LConfigHash, LSinkObject.ConfigStrings[LKey]);
        LConfigHash := HashBytes(LConfigHash, LTerminator, 1);
      end;
      if (LServerInfoProtocol < 0) and LSinkObject.ConfigStrings.ContainsKey(0) then
        LServerInfoProtocol := StrToIntDef(string(TQ3InfoString.ValueForKey(LSinkObject.ConfigStrings[0],
          'protocol')), -2);

      LBaselineHash := FNV_START;
      LBaselineCount := 0;
      for LKey := 0 to Q3_MAX_GENTITIES - 1 do
      begin
        LState := LSinkObject.BaselineAt(LKey);
        LBaselineHash := HashBytes(LBaselineHash, LState, SizeOf(LState));
        if not CompareMem(@LState, @LZero, SizeOf(LState)) then
          Inc(LBaselineCount);
      end;

      LSnapshot := LSinkObject.LastSnapshot;
      LEntityHash := FNV_START;
      for LEntity in LSnapshot.Entities do
        LEntityHash := HashBytes(LEntityHash, LEntity, SizeOf(LEntity));

      LLine := Format('m %d seq=%d len=%d err=%d prints=[%s] ack=%d scs=%d cmd=%s dc=%d cn=%d cf=%d pe=%d cs=%d/%s ' +
        'bl=%d/%s valid=%d flags=%d time=%d msg=%d delta=%d scn=%d ne=%d pen=%d area=%s ps=%s ents=%s ct=%d ping=%d',
        [LIndex, LSequence, Length(LData), Ord(LFailed), LPrints, LParser.ReliableAcknowledge,
        LParser.ServerCommandSequence, Hex8(HashText(FNV_START, LSinkObject.CommandAt(LParser.ServerCommandSequence))),
        LParser.GameStateChars, LParser.ClientNum, LParser.ChecksumFeed, LParser.ParseEntitiesNum, LKeys.Count,
        Hex8(LConfigHash), LBaselineCount, Hex8(LBaselineHash), Ord(LSnapshot.Valid), LSnapshot.SnapFlags,
        LSnapshot.ServerTime, LSnapshot.MessageNum, LSnapshot.DeltaNum, LSnapshot.ServerCommandNum,
        LSnapshot.NumEntities, LSnapshot.ParseEntitiesNum, Hex8(HashBytes(FNV_START, LSnapshot.AreaMask[0],
        Length(LSnapshot.AreaMask))), Hex8(HashBytes(FNV_START, LSnapshot.PlayerState, SizeOf(LSnapshot.PlayerState))),
        Hex8(LEntityHash), LSnapshot.PlayerState.CommandTime, LSnapshot.Ping]);
      LChain := HashText(LChain, AnsiString(LLine) + #10);
      if LGolden.TryGetValue(LIndex, LGoldenLine) then
      begin
        Assert.AreEqual(LGoldenLine, LLine + ' chain=' + Hex8(LChain),
          Format('%s: prima differenza tra i messaggi %d e %d', [AName, LLastChecked + 1, LIndex]));
        LLastChecked := LIndex;
      end;
      Inc(LIndex);
    until False;
    Assert.AreEqual(Ord(drEnd), Ord(LResult), 'la demo finisce con la lunghezza -1');
    Assert.AreEqual(LEndLine, 'end ok ' + IntToStr(LIndex), 'messaggi letti');
    Assert.AreEqual(LIndex - 1, LLastChecked, 'l''ultimo messaggio e'' nel golden');
    Assert.AreEqual(AProtocol, LServerInfoProtocol, 'protocollo nella serverinfo');
  finally
    LReader.Free;
    LParser.Free;
    LSink := nil;
    LLog := nil;
    LStream.Free;
    LKeys.Free;
    LGolden.Free;
  end;
end;

end.
