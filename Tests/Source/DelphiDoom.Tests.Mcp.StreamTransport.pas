{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - trasporto su stream (DUnitX)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.StreamTransport;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf,
  DelphiDoom.Mcp.StreamTransport,
  DelphiDoom.Tests.Mcp.TrickleStream;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpStreamTransport = class
  strict private
    FInput: TStream;
    FOutput: TBytesStream;
    function Transport(const AInput: TBytes; AMaxBytes: Integer = MCP_MAX_MESSAGE_BYTES): IMcpTransport;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereUnMessaggioPerRiga;
    [Test]
    procedure DovrebbeTogliereIlRitornoACapo;
    [Test]
    procedure DovrebbeLeggereLUltimaRigaSenzaAcapo;
    [Test]
    procedure DovrebbeDareFalsoSuInputVuoto;
    [Test]
    procedure DovrebbeDecodificareUtf8;
    [Test]
    procedure DovrebbeScrivereUtf8EUnAcapo;
    [Test]
    procedure DovrebbeRifiutareDiScrivereUnAcapo;
    [Test]
    procedure DovrebbeSaltareUnMessaggioTroppoLungoELeggereIlSeguente;
    [Test]
    procedure DovrebbeLeggereDaUnoStreamCheDaUnByteAllaVolta;
    [Test]
    procedure DovrebbeSaltareUnaRigaCheNonEUtf8ELeggereLaSeguente;
  end;

implementation

{ TTestMcpStreamTransport }

procedure TTestMcpStreamTransport.Setup;
begin
  FInput := nil;
  FOutput := TBytesStream.Create;
end;

procedure TTestMcpStreamTransport.TearDown;
begin
  FInput.Free;
  FOutput.Free;
end;

function TTestMcpStreamTransport.Transport(const AInput: TBytes; AMaxBytes: Integer): IMcpTransport;
begin
  FInput.Free;
  FInput := TBytesStream.Create(AInput);
  Result := TMcpStreamTransport.Create(FInput, FOutput, False, AMaxBytes);
end;

procedure TTestMcpStreamTransport.DovrebbeLeggereUnMessaggioPerRiga;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  LTransport := Transport(TEncoding.UTF8.GetBytes('{"a":1}'#10'{"b":2}'#10));
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"a":1}', LMessage);
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"b":2}', LMessage);
  Assert.IsFalse(LTransport.ReadMessage(LMessage));
end;

procedure TTestMcpStreamTransport.DovrebbeTogliereIlRitornoACapo;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  LTransport := Transport(TEncoding.UTF8.GetBytes('{"a":1}'#13#10));
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"a":1}', LMessage);
end;

procedure TTestMcpStreamTransport.DovrebbeLeggereLUltimaRigaSenzaAcapo;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  LTransport := Transport(TEncoding.UTF8.GetBytes('{"a":1}'#10'{"b":2}'));
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"b":2}', LMessage);
  Assert.IsFalse(LTransport.ReadMessage(LMessage));
end;

procedure TTestMcpStreamTransport.DovrebbeDareFalsoSuInputVuoto;
var
  LMessage: string;
begin
  Assert.IsFalse(Transport(nil).ReadMessage(LMessage));
end;

procedure TTestMcpStreamTransport.DovrebbeDecodificareUtf8;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  // "città" e un carattere fuori dal piano di base (coppia surrogata)
  LTransport := Transport(TEncoding.UTF8.GetBytes('citt' + #$00E0 + ' ' + #$D83D#$DE00 + #10));
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('citt' + #$00E0 + ' ' + #$D83D#$DE00, LMessage);
end;

procedure TTestMcpStreamTransport.DovrebbeScrivereUtf8EUnAcapo;
var
  LTransport: IMcpTransport;
  LExpected: TBytes;
begin
  LTransport := Transport(nil);
  LTransport.WriteMessage('{"t":"' + #$00E8 + '"}');
  LExpected := TBytes.Create(Ord('{'), Ord('"'), Ord('t'), Ord('"'), Ord(':'), Ord('"'), $C3, $A8,
    Ord('"'), Ord('}'), 10);
  Assert.AreEqual(Integer(Length(LExpected)), Integer(FOutput.Size));
  Assert.IsTrue(CompareMem(@LExpected[0], FOutput.Memory, Length(LExpected)));
end;

procedure TTestMcpStreamTransport.DovrebbeRifiutareDiScrivereUnAcapo;
var
  LTransport: IMcpTransport;
begin
  LTransport := Transport(nil);
  Assert.WillRaise(
    procedure
    begin
      LTransport.WriteMessage('{"a":'#10'1}');
    end, EMcpException);
  Assert.AreEqual(Int64(0), FOutput.Size);
end;

procedure TTestMcpStreamTransport.DovrebbeSaltareUnMessaggioTroppoLungoELeggereIlSeguente;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  LTransport := Transport(TEncoding.UTF8.GetBytes(StringOfChar('x', 40) + #10'{"b":2}'#10), 16);
  Assert.WillRaise(
    procedure
    var
      LIgnored: string;
    begin
      LTransport.ReadMessage(LIgnored);
    end, EMcpMessageTooLargeException);
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"b":2}', LMessage);
end;

procedure TTestMcpStreamTransport.DovrebbeSaltareUnaRigaCheNonEUtf8ELeggereLaSeguente;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  LTransport := Transport(TBytes.Create($7B, $FF, $FE, $7D, 10, Ord('o'), Ord('k'), 10));
  Assert.WillRaise(
    procedure
    var
      LIgnored: string;
    begin
      LTransport.ReadMessage(LIgnored);
    end, EMcpInvalidEncodingException);
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('ok', LMessage);
  Assert.IsFalse(LTransport.ReadMessage(LMessage));
end;

procedure TTestMcpStreamTransport.DovrebbeLeggereDaUnoStreamCheDaUnByteAllaVolta;
var
  LTransport: IMcpTransport;
  LMessage: string;
begin
  FInput := TTrickleStream.Create(TEncoding.UTF8.GetBytes('{"a":"' + #$00E0 + '"}'#10'{"b":2}'#10));
  LTransport := TMcpStreamTransport.Create(FInput, FOutput, False);
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"a":"' + #$00E0 + '"}', LMessage);
  Assert.IsTrue(LTransport.ReadMessage(LMessage));
  Assert.AreEqual('{"b":2}', LMessage);
  Assert.IsFalse(LTransport.ReadMessage(LMessage));
end;

end.
