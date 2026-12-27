{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - lump dei suoni DMX                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.DmxSound;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpDmxSound = class
  public
    [Test]
    procedure DovrebbeScrivereIntestazioneERiempimento;
    [Test]
    procedure DovrebbeRileggereICampioniSenzaRiempimento;
    [Test]
    procedure DovrebbeLeggereUnSuonoSenzaRiempimento;
    [Test]
    procedure DovrebbeRifiutareUnFormatoDiverso;
    [Test]
    procedure DovrebbeRifiutareUnNumeroDiCampioniOltreIlLump;
    [TestCase('zero', '0')]
    [TestCase('troppo alta', '65536')]
    procedure DovrebbeRifiutareUnaFrequenzaFuoriDalFormato(ARate: Integer);
    [Test]
    procedure DovrebbeRifiutareUnSuonoVuoto;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.DmxSound;

{ TTestMcpDmxSound }

procedure TTestMcpDmxSound.DovrebbeScrivereIntestazioneERiempimento;
var
  LLump: TBytes;
  LIndex: Integer;
begin
  LLump := TMcpDmxSound.Encode(TBytes.Create(10, 20, 30), 11025);
  Assert.AreEqual(8 + 3 + 32, Integer(Length(LLump)));
  Assert.AreEqual(3, Integer(LLump[0]));
  Assert.AreEqual(0, Integer(LLump[1]));
  Assert.AreEqual(11025, Integer(LLump[2]) or (Integer(LLump[3]) shl 8));
  Assert.AreEqual(35, Integer(LLump[4]) or (Integer(LLump[5]) shl 8) or (Integer(LLump[6]) shl 16) or
    (Integer(LLump[7]) shl 24));
  for LIndex := 0 to 15 do
  begin
    Assert.AreEqual(10, Integer(LLump[8 + LIndex]));
    Assert.AreEqual(30, Integer(LLump[Length(LLump) - 1 - LIndex]));
  end;
  Assert.AreEqual(20, Integer(LLump[8 + 16 + 1]));
end;

procedure TTestMcpDmxSound.DovrebbeRileggereICampioniSenzaRiempimento;
var
  LSamples: TBytes;
  LRate: Integer;
begin
  Assert.IsTrue(TMcpDmxSound.TryDecode(TMcpDmxSound.Encode(TBytes.Create(1, 2, 3, 4), 22050), LSamples, LRate));
  Assert.AreEqual(22050, LRate);
  Assert.AreEqual(4, Integer(Length(LSamples)));
  Assert.AreEqual(4, Integer(LSamples[3]));
end;

procedure TTestMcpDmxSound.DovrebbeLeggereUnSuonoSenzaRiempimento;
var
  LSamples: TBytes;
  LRate: Integer;
begin
  // some tools write the number of samples without the 32 bytes of padding
  Assert.IsTrue(TMcpDmxSound.TryDecode(TBytes.Create(3, 0, $11, $2B, 2, 0, 0, 0, 7, 9), LSamples, LRate));
  Assert.AreEqual(2, Integer(Length(LSamples)));
  Assert.AreEqual(9, Integer(LSamples[1]));
end;

procedure TTestMcpDmxSound.DovrebbeRifiutareUnFormatoDiverso;
var
  LSamples: TBytes;
  LRate: Integer;
begin
  Assert.IsFalse(TMcpDmxSound.TryDecode(TBytes.Create(2, 0, $11, $2B, 2, 0, 0, 0, 7, 9), LSamples, LRate));
  Assert.IsFalse(TMcpDmxSound.TryDecode(TBytes.Create(3, 0), LSamples, LRate));
end;

procedure TTestMcpDmxSound.DovrebbeRifiutareUnNumeroDiCampioniOltreIlLump;
var
  LSamples: TBytes;
  LRate: Integer;
begin
  Assert.IsFalse(TMcpDmxSound.TryDecode(TBytes.Create(3, 0, $11, $2B, 3, 0, 0, 0, 7, 9), LSamples, LRate));
  Assert.IsFalse(TMcpDmxSound.TryDecode(TBytes.Create(3, 0, $11, $2B, $FF, $FF, $FF, $FF, 7, 9), LSamples, LRate));
end;

procedure TTestMcpDmxSound.DovrebbeRifiutareUnaFrequenzaFuoriDalFormato(ARate: Integer);
begin
  Assert.WillRaise(
    procedure
    begin
      Assert.AreEqual(0, Integer(Length(TMcpDmxSound.Encode(TBytes.Create(1), ARate))));
    end, EMcpToolException);
end;

procedure TTestMcpDmxSound.DovrebbeRifiutareUnSuonoVuoto;
begin
  Assert.WillRaise(
    procedure
    begin
      Assert.AreEqual(0, Integer(Length(TMcpDmxSound.Encode(nil, 11025))));
    end, EMcpToolException);
end;

end.
