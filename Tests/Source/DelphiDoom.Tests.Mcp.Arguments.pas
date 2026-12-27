{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - argomenti degli strumenti (DUnitX)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.Arguments;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpArguments = class
  strict private
    FArguments: TJSONObject;
    procedure AssertRefused(const AProcedure: TProc);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereGliArgomentiGiusti;
    [Test]
    procedure DovrebbeDareIlPredefinitoSeMancanoONull;
    [Test]
    procedure DovrebbeAccettareArgomentiNil;
    [Test]
    procedure DovrebbeRifiutareUnNumeroAlPostoDiUnaStringa;
    [Test]
    procedure DovrebbeRifiutareUnaStringaRichiestaVuota;
    [Test]
    procedure DovrebbeRifiutareUnInteroConDecimaliOFuoriIntervallo;
    [Test]
    procedure DovrebbeRifiutareUnBooleanoSbagliato;
  end;

implementation

{ TTestMcpArguments }

procedure TTestMcpArguments.Setup;
begin
  FArguments := TJSONObject.ParseJSONValue('{"s":"testo","vuota":"","n":12,"f":1.5,"b":true,' +
    '"a":[1],"nulla":null}') as TJSONObject;
end;

procedure TTestMcpArguments.TearDown;
begin
  FArguments.Free;
end;

procedure TTestMcpArguments.AssertRefused(const AProcedure: TProc);
begin
  Assert.WillRaise(AProcedure, EMcpToolException);
end;

procedure TTestMcpArguments.DovrebbeLeggereGliArgomentiGiusti;
begin
  Assert.AreEqual('testo', TMcpArguments.RequireString(FArguments, 's'));
  Assert.AreEqual(12, TMcpArguments.OptionalInteger(FArguments, 'n', 0, 0, 100));
  Assert.IsTrue(TMcpArguments.OptionalBoolean(FArguments, 'b', False));
  Assert.AreEqual(1, TMcpArguments.OptionalArray(FArguments, 'a').Count);
end;

procedure TTestMcpArguments.DovrebbeDareIlPredefinitoSeMancanoONull;
begin
  Assert.AreEqual('x', TMcpArguments.OptionalString(FArguments, 'manca', 'x'));
  Assert.AreEqual('x', TMcpArguments.OptionalString(FArguments, 'nulla', 'x'));
  Assert.AreEqual(7, TMcpArguments.OptionalInteger(FArguments, 'nulla', 7, 0, 10));
  Assert.IsNull(TMcpArguments.OptionalArray(FArguments, 'manca'));
  Assert.IsFalse(TMcpArguments.Has(FArguments, 'nulla'));
end;

procedure TTestMcpArguments.DovrebbeAccettareArgomentiNil;
begin
  Assert.IsFalse(TMcpArguments.Has(nil, 's'));
  Assert.AreEqual(3, TMcpArguments.OptionalInteger(nil, 'n', 3, 0, 10));
  AssertRefused(
    procedure
    begin
      TMcpArguments.RequireString(nil, 's');
    end);
end;

procedure TTestMcpArguments.DovrebbeRifiutareUnNumeroAlPostoDiUnaStringa;
begin
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalString(FArguments, 'n', '');
    end);
end;

procedure TTestMcpArguments.DovrebbeRifiutareUnaStringaRichiestaVuota;
begin
  AssertRefused(
    procedure
    begin
      TMcpArguments.RequireString(FArguments, 'vuota');
    end);
end;

procedure TTestMcpArguments.DovrebbeRifiutareUnInteroConDecimaliOFuoriIntervallo;
begin
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalInteger(FArguments, 'f', 0, 0, 10);
    end);
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalInteger(FArguments, 'n', 0, 0, 10);
    end);
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalInteger(FArguments, 's', 0, 0, 10);
    end);
end;

procedure TTestMcpArguments.DovrebbeRifiutareUnBooleanoSbagliato;
begin
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalBoolean(FArguments, 'n', False);
    end);
  AssertRefused(
    procedure
    begin
      TMcpArguments.OptionalArray(FArguments, 's');
    end);
end;

end.
