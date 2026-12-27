{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - nomi dei lump e degli sprite              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.LumpNames;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpLumpNames = class
  public
    [TestCase('lettere', 'dspistol,DSPISTOL')]
    [TestCase('simboli', 'a[b]-_\^,A[B]-_\^')]
    procedure DovrebbeAccettareUnNome(const AName, AExpected: string);
    [TestCase('vuoto', '')]
    [TestCase('lungo', 'ABCDEFGHI')]
    [TestCase('spazio', 'A B')]
    [TestCase('punto', 'A.B')]
    procedure DovrebbeRifiutareUnNome(const AName: string);
    [TestCase('una rotazione', 'trooa1,TROOA1')]
    [TestCase('tutte', 'TROOA0,TROOA0')]
    [TestCase('specchiato', 'TROOA2A8,TROOA2A8')]
    procedure DovrebbeAccettareUnoSprite(const AName, AExpected: string);
    [TestCase('corto', 'TROOA')]
    [TestCase('rotazione', 'TROOA9')]
    [TestCase('fotogramma', 'TROO1A')]
    [TestCase('specchio di zero', 'TROOA0A1')]
    [TestCase('sette', 'TROOA1B')]
    procedure DovrebbeRifiutareUnoSprite(const AName: string);
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.LumpNames;

{ TTestMcpLumpNames }

procedure TTestMcpLumpNames.DovrebbeAccettareUnNome(const AName, AExpected: string);
begin
  Assert.AreEqual(AExpected, TMcpLumpNames.Check(AName));
end;

procedure TTestMcpLumpNames.DovrebbeRifiutareUnNome(const AName: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpLumpNames.Check(AName);
    end, EMcpToolException);
end;

procedure TTestMcpLumpNames.DovrebbeAccettareUnoSprite(const AName, AExpected: string);
begin
  Assert.AreEqual(AExpected, TMcpLumpNames.CheckSprite(AName));
end;

procedure TTestMcpLumpNames.DovrebbeRifiutareUnoSprite(const AName: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpLumpNames.CheckSprite(AName);
    end, EMcpToolException);
end;

end.
