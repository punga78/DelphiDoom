{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the lines of the console          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ConsolePrinter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendConsolePrinter = class(TObject)
  public
    [Test]
    procedure DovrebbeRifiutareIlLogNil;
    [Test]
    procedure DovrebbeDareUnaRigaPerOgniAcapo;
    [Test]
    procedure DovrebbeTenereIlPezzoSenzaAcapoFinoAFlush;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Backend.ConsolePrinter,
  DelphiDoom.Tests.D3Backend.LineLog;

{ TTestD3BackendConsolePrinter }

procedure TTestD3BackendConsolePrinter.DovrebbeRifiutareIlLogNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ConsolePrinter.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendConsolePrinter.DovrebbeDareUnaRigaPerOgniAcapo;
var
  LLines: TStringList;
  LPrinter: TD3ConsolePrinter;
begin
  LLines := TStringList.Create;
  try
    LPrinter := TD3ConsolePrinter.Create(TTestD3BackendLineLog.Create(LLines));
    try
      LPrinter.Print('a');
      LPrinter.Print(': b'#10#10'c'#13#10);
      Assert.AreEqual(3, LLines.Count);
      Assert.AreEqual('PRINTF a: b', LLines[0]);
      Assert.AreEqual('PRINTF ', LLines[1]);
      Assert.AreEqual('PRINTF c'#13, LLines[2]);
    finally
      LPrinter.Free;
    end;
  finally
    LLines.Free;
  end;
end;

procedure TTestD3BackendConsolePrinter.DovrebbeTenereIlPezzoSenzaAcapoFinoAFlush;
var
  LLines: TStringList;
  LPrinter: TD3ConsolePrinter;
begin
  LLines := TStringList.Create;
  try
    LPrinter := TD3ConsolePrinter.Create(TTestD3BackendLineLog.Create(LLines));
    try
      LPrinter.Print('pending');
      Assert.AreEqual(0, LLines.Count);
      LPrinter.Flush;
      Assert.AreEqual(1, LLines.Count);
      LPrinter.Flush;
      Assert.AreEqual(1, LLines.Count);
      LPrinter.Print('at the end');
    finally
      // the destructor gives what is pending
      LPrinter.Free;
    end;
    Assert.AreEqual(2, LLines.Count);
    Assert.AreEqual('PRINTF at the end', LLines[1]);
  finally
    LLines.Free;
  end;
end;

end.
