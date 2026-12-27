{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - byte dei lump in JSON (DUnitX)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LumpData;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LumpData;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLumpData = class
  strict private
    class function Decode(const AJson: string; AMaximum: Integer = 1024): TBytes; static;
    class procedure AssertRefused(const AJson: string; AMaximum: Integer = 1024); static;
  public
    [Test]
    procedure DovrebbeDareNilSenzaDati;
    [Test]
    procedure DovrebbeLeggereIlTestoUnByteACarattere;
    [Test]
    procedure DovrebbeLeggereHexMaiuscoloEMinuscolo;
    [Test]
    procedure DovrebbeLeggereBase64;
    [TestCase('due formati', '{"text":"a","hex":"00"}', '|')]
    [TestCase('hex dispari', '{"hex":"0"}', '|')]
    [TestCase('hex non esadecimale', '{"hex":"zz"}', '|')]
    [TestCase('testo oltre 255', '{"text":"\u0100"}', '|')]
    [TestCase('non stringa', '{"hex":12}', '|')]
    procedure DovrebbeRifiutare(const AJson: string);
    [Test]
    procedure DovrebbeRifiutareTroppiByte;
    [Test]
    procedure DovrebbeTornareAgliStessiByte;
  end;

implementation

{ TTestMcpLumpData }

class function TTestMcpLumpData.Decode(const AJson: string; AMaximum: Integer): TBytes;
var
  LObject: TJSONObject;
begin
  LObject := TJSONObject.ParseJSONValue(AJson) as TJSONObject;
  try
    Result := TMcpLumpData.Decode(LObject, AMaximum);
  finally
    LObject.Free;
  end;
end;

class procedure TTestMcpLumpData.AssertRefused(const AJson: string; AMaximum: Integer);
begin
  Assert.WillRaise(
    procedure
    begin
      Decode(AJson, AMaximum);
    end, EMcpToolException, AJson);
end;

procedure TTestMcpLumpData.DovrebbeDareNilSenzaDati;
begin
  Assert.AreEqual(0, Integer(Length(Decode('{"name":"F_START"}'))));
  Assert.AreEqual(0, Integer(Length(Decode('{"text":null}'))));
end;

procedure TTestMcpLumpData.DovrebbeLeggereIlTestoUnByteACarattere;
var
  LBytes: TBytes;
begin
  LBytes := Decode('{"text":"A\u00ff\u0000"}');
  Assert.AreEqual(3, Integer(Length(LBytes)));
  Assert.AreEqual(65, Integer(LBytes[0]));
  Assert.AreEqual(255, Integer(LBytes[1]));
  Assert.AreEqual(0, Integer(LBytes[2]));
end;

procedure TTestMcpLumpData.DovrebbeLeggereHexMaiuscoloEMinuscolo;
var
  LBytes: TBytes;
begin
  LBytes := Decode('{"hex":"0aFf"}');
  Assert.AreEqual(2, Integer(Length(LBytes)));
  Assert.AreEqual(10, Integer(LBytes[0]));
  Assert.AreEqual(255, Integer(LBytes[1]));
end;

procedure TTestMcpLumpData.DovrebbeLeggereBase64;
var
  LBytes: TBytes;
begin
  LBytes := Decode('{"base64":"SGk="}');
  Assert.AreEqual(2, Integer(Length(LBytes)));
  Assert.AreEqual(Ord('H'), Integer(LBytes[0]));
end;

procedure TTestMcpLumpData.DovrebbeRifiutare(const AJson: string);
begin
  AssertRefused(AJson);
end;

procedure TTestMcpLumpData.DovrebbeRifiutareTroppiByte;
begin
  AssertRefused('{"hex":"000102"}', 2);
end;

procedure TTestMcpLumpData.DovrebbeTornareAgliStessiByte;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  SetLength(LBytes, 256 * 3 + 1);
  for LIndex := 0 to High(LBytes) do
    LBytes[LIndex] := Byte(LIndex * 7);
  Assert.AreEqual(TMcpLumpData.Encode(LBytes, 'hex'),
    TMcpLumpData.Encode(Decode('{"hex":"' + TMcpLumpData.Encode(LBytes, 'hex') + '"}', MaxInt), 'hex'));
  Assert.AreEqual(TMcpLumpData.Encode(LBytes, 'hex'),
    TMcpLumpData.Encode(Decode('{"base64":"' + TMcpLumpData.Encode(LBytes, 'base64') + '"}', MaxInt), 'hex'));
  Assert.IsFalse(TMcpLumpData.Encode(LBytes, 'base64').Contains(#10));
  Assert.WillRaise(
    procedure
    begin
      TMcpLumpData.Encode(LBytes, 'binario');
    end, EMcpToolException);
end;

end.
