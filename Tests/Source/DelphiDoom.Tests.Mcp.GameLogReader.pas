{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - log degli errori del gioco (DUnitX)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.GameLogReader;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.GameLogReader;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpGameLogReader = class
  public
    [Test]
    procedure DovrebbeDareVuotoUnLogVuoto;
    [Test]
    procedure DovrebbeLeggereErroriEAvvisi;
    [Test]
    procedure DovrebbeSepararGliIFileMancantiDagliAvvisi;
    [Test]
    procedure DovrebbeLeggereRigheConSoloLineFeed;
  end;

implementation

const
  // the lines of a real run (docs\PARITA_MOTORE.md, 2 ter) with a PWAD that is not there
  REAL_LOG = 'I_Warning: D_AddSystemWAD(): System WAD Doom32.swd not found.'#13#10 +
    'I_Warning: TWadReader.OpenWadFile(): Can not find WAD file C:\WORK\NONCE.WAD'#13#10 +
    'I_Warning: W_AddFile(): File C:\WORK\NONCE.WAD does not exist'#13#10 +
    'I_Warning: DEH_ParseLumpName(): GAMEDEF lump not found, using defaults.'#13#10 +
    'I_Error: W_GetNumForName(): FOGMAP not found!'#13#10;

{ TTestMcpGameLogReader }

procedure TTestMcpGameLogReader.DovrebbeDareVuotoUnLogVuoto;
var
  LLog: TMcpGameLog;
begin
  LLog := TMcpGameLogReader.Read('');
  Assert.AreEqual(0, Integer(Length(LLog.Errors)));
  Assert.AreEqual(0, Integer(Length(LLog.Warnings)));
  Assert.AreEqual(0, Integer(Length(LLog.MissingFiles)));
end;

procedure TTestMcpGameLogReader.DovrebbeLeggereErroriEAvvisi;
var
  LLog: TMcpGameLog;
begin
  LLog := TMcpGameLogReader.Read(REAL_LOG);
  Assert.AreEqual(1, Integer(Length(LLog.Errors)));
  Assert.AreEqual('I_Error: W_GetNumForName(): FOGMAP not found!', LLog.Errors[0]);
  Assert.AreEqual(3, Integer(Length(LLog.Warnings)));
  Assert.StartsWith('I_Warning: D_AddSystemWAD()', LLog.Warnings[0]);
end;

procedure TTestMcpGameLogReader.DovrebbeSepararGliIFileMancantiDagliAvvisi;
var
  LLog: TMcpGameLog;
begin
  LLog := TMcpGameLogReader.Read(REAL_LOG);
  Assert.AreEqual(1, Integer(Length(LLog.MissingFiles)));
  Assert.AreEqual('C:\WORK\NONCE.WAD', LLog.MissingFiles[0]);
end;

procedure TTestMcpGameLogReader.DovrebbeLeggereRigheConSoloLineFeed;
var
  LLog: TMcpGameLog;
begin
  LLog := TMcpGameLogReader.Read('testo'#10'  I_Error: P_LoadBlockMap(): no vertexes  '#10'I_Warning: x'#10);
  Assert.AreEqual(1, Integer(Length(LLog.Errors)));
  Assert.AreEqual('I_Error: P_LoadBlockMap(): no vertexes', LLog.Errors[0]);
  Assert.AreEqual(1, Integer(Length(LLog.Warnings)));
end;

end.
