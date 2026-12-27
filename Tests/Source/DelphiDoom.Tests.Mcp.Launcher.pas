{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - il programma su tre stream (DUnitX)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.Launcher;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Launcher;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLauncher = class
  strict private
    FFolder: string;
    FOutput: TStringList;
    FErrors: string;
    function Run(const AArguments: TArray<string>; const AInput: string): Integer;
    function RunBytes(const AArguments: TArray<string>; const AInput: TBytes): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFareUnaSessioneCompletaECreareIlWad;
    [Test]
    procedure DovrebbeScrivereSoloProtocolloSuStdout;
    [Test]
    procedure DovrebbeRispondereParseErrorAUnaRigaNonUtf8EContinuare;
    [Test]
    procedure DovrebbeUscireConDueSenzaCartellaDiLavoro;
    [Test]
    procedure DovrebbeUscireConDueSeLaCartellaNonEsiste;
    [Test]
    procedure DovrebbeMostrareLAiutoSuStderr;
    [Test]
    procedure DovrebbeNonPerdereMemoriaRipetendoLaSessione;
  end;

implementation

{ TTestMcpLauncher }

procedure TTestMcpLauncher.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'mcp-launcher-' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
  FOutput := TStringList.Create;
end;

procedure TTestMcpLauncher.TearDown;
begin
  FOutput.Free;
  TDirectory.Delete(FFolder, True);
end;

function TTestMcpLauncher.Run(const AArguments: TArray<string>; const AInput: string): Integer;
begin
  Result := RunBytes(AArguments, TEncoding.UTF8.GetBytes(AInput));
end;

function TTestMcpLauncher.RunBytes(const AArguments: TArray<string>; const AInput: TBytes): Integer;
var
  LInput: TBytesStream;
  LOutput: TBytesStream;
  LErrors: TBytesStream;
begin
  LInput := TBytesStream.Create(AInput);
  LOutput := TBytesStream.Create;
  LErrors := TBytesStream.Create;
  try
    Result := TMcpLauncher.Run(AArguments, LInput, LOutput, LErrors);
    FOutput.Text := TEncoding.UTF8.GetString(LOutput.Bytes, 0, LOutput.Size);
    FErrors := TEncoding.UTF8.GetString(LErrors.Bytes, 0, LErrors.Size);
  finally
    LErrors.Free;
    LOutput.Free;
    LInput.Free;
  end;
end;

procedure TTestMcpLauncher.DovrebbeFareUnaSessioneCompletaECreareIlWad;
begin
  Assert.AreEqual(0, Run(['--workspace', FFolder],
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}'#10 +
    '{"jsonrpc":"2.0","method":"notifications/initialized"}'#10 +
    '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'#13#10 +
    '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"wad_create",' +
    '"arguments":{"path":"citt' + #$00E0 + '.wad","lumps":[{"name":"MAP01"}]}}}'#10));
  Assert.AreEqual(3, FOutput.Count);
  Assert.Contains(FOutput[0], '"protocolVersion":"2025-06-18"');
  Assert.Contains(FOutput[1], '"wad_create"');
  Assert.Contains(FOutput[2], '"isError":false');
  Assert.IsTrue(TFile.Exists(TPath.Combine(FFolder, 'citt' + #$00E0 + '.wad')));
  Assert.AreEqual('', FErrors);
end;

procedure TTestMcpLauncher.DovrebbeScrivereSoloProtocolloSuStdout;
var
  LLine: string;
begin
  Run(['--workspace', FFolder], 'non json'#10'{"jsonrpc":"2.0","id":1,"method":"ping"}');
  Assert.AreEqual(2, FOutput.Count);
  for LLine in FOutput do
    Assert.StartsWith('{"jsonrpc":"2.0"', LLine);
end;

procedure TTestMcpLauncher.DovrebbeRispondereParseErrorAUnaRigaNonUtf8EContinuare;
var
  LInput: TBytes;
begin
  LInput := TBytes.Create($FF, 10) + TEncoding.UTF8.GetBytes('{"jsonrpc":"2.0","id":2,"method":"ping"}'#10);
  Assert.AreEqual(0, RunBytes(['--workspace', FFolder], LInput));
  Assert.AreEqual(2, FOutput.Count);
  Assert.Contains(FOutput[0], '"code":-32700');
  Assert.Contains(FOutput[0], '"id":null');
  Assert.Contains(FOutput[1], '"id":2');
end;

procedure TTestMcpLauncher.DovrebbeUscireConDueSenzaCartellaDiLavoro;
begin
  Assert.AreEqual(2, Run([], ''));
  Assert.AreEqual(0, FOutput.Count);
  Assert.Contains(FErrors, '--workspace');
end;

procedure TTestMcpLauncher.DovrebbeUscireConDueSeLaCartellaNonEsiste;
begin
  Assert.AreEqual(2, Run(['--workspace', TPath.Combine(FFolder, 'manca')], ''));
  Assert.AreEqual(0, FOutput.Count);
end;

{$WARN SYMBOL_PLATFORM OFF}
function AllocatedBytes: Int64;
var
  LState: TMemoryManagerState;
  LIndex: Integer;
begin
  // the state of the memory manager of the RTL (FastMM): not on every platform, enough on Windows
  GetMemoryManagerState(LState);
  Result := LState.TotalAllocatedMediumBlockSize + LState.TotalAllocatedLargeBlockSize;
  for LIndex := Low(LState.SmallBlockTypeStates) to High(LState.SmallBlockTypeStates) do
    Inc(Result, Int64(LState.SmallBlockTypeStates[LIndex].AllocatedBlockCount) *
      LState.SmallBlockTypeStates[LIndex].UseableBlockSize);
end;
{$WARN SYMBOL_PLATFORM ON}

procedure TTestMcpLauncher.DovrebbeNonPerdereMemoriaRipetendoLaSessione;
const
  SESSION =
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'#10 +
    '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'#10 +
    '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"wad_create",' +
    '"arguments":{"path":"m.wad","overwrite":true,"lumps":[{"name":"MAP01"},{"name":"X","hex":"0102"}]}}}'#10 +
    '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"wad_put_lump",' +
    '"arguments":{"path":"m.wad","name":"X","text":"abc"}}}'#10 +
    '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"wad_read_lump",' +
    '"arguments":{"path":"m.wad","name":"X"}}}'#10 +
    '{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"level_check",' +
    '"arguments":{"path":"m.wad","map":"MAP01"}}}'#10 +
    '{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"wad_info",' +
    '"arguments":{"path":"..\\fuori.wad"}}}'#10 +
    'non json'#10;
var
  LBefore: Int64;
  LIndex: Integer;
begin
  // il primo giro carica le cose create una volta sola (stringhe di risorsa, RTTI, codifiche)
  Run(['--workspace', FFolder], SESSION);
  Assert.AreEqual(8, FOutput.Count);
  LBefore := AllocatedBytes;
  for LIndex := 1 to 50 do
    Run(['--workspace', FFolder], SESSION);
  // 50 sessioni intere: una perdita anche di un solo blocco piccolo per sessione supera il margine
  Assert.IsTrue(AllocatedBytes - LBefore < 256, IntToStr(AllocatedBytes - LBefore));
end;

procedure TTestMcpLauncher.DovrebbeMostrareLAiutoSuStderr;
begin
  Assert.AreEqual(0, Run(['--help'], ''));
  Assert.AreEqual(0, FOutput.Count);
  Assert.Contains(FErrors, 'DDMcp');
end;

end.
