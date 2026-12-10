{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the warnings of the libraries  }
{  on the console                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConsoleLogSink;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Logging.Intf, DelphiDoom.Q3Host.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ConsoleLogSink = class
  strict private
    FWritten: string;
    function CreateLog: ILog;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure UnAvvisoDovrebbeUscireUnaVoltaSolaConLaSuaRiga;
    [Test]
    procedure UnErroreDovrebbeUscireUnaVoltaSolaConUnSoloACapo;
    [Test]
    procedure SenzaConsoleDovrebbeSollevare;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Logging.Factory, DelphiDoom.Quake3.ConsoleLogSink;

type
  TFakeConsole = class(TInterfacedObject, IQ3HostConsole)
  strict private
    FWriter: TProc<string>;
  public
    constructor Create(const AWriter: TProc<string>);
    procedure Print(const AText: AnsiString);
  end;

{ TFakeConsole }

constructor TFakeConsole.Create(const AWriter: TProc<string>);
begin
  inherited Create;
  FWriter := AWriter;
end;

procedure TFakeConsole.Print(const AText: AnsiString);
begin
  FWriter(string(AText));
end;

{ TTestQ3ConsoleLogSink }

procedure TTestQ3ConsoleLogSink.Setup;
begin
  FWritten := '';
end;

function TTestQ3ConsoleLogSink.CreateLog: ILog;
var
  LConsole: IQ3HostConsole;
begin
  LConsole := TFakeConsole.Create(
    procedure(AText: string)
    begin
      FWritten := FWritten + AText;
    end);
  Result := TLogFactory.CreateLog([TQ3ConsoleLogSink.Create(LConsole)], nil);
end;

procedure TTestQ3ConsoleLogSink.UnAvvisoDovrebbeUscireUnaVoltaSolaConLaSuaRiga;
begin
  CreateLog.Warning('manca il mondo');
  Assert.AreEqual('I_Warning: manca il mondo'#10, FWritten);
end;

procedure TTestQ3ConsoleLogSink.UnErroreDovrebbeUscireUnaVoltaSolaConUnSoloACapo;
begin
  CreateLog.Error('rotto');
  Assert.AreEqual('I_Error: rotto'#10, FWritten);
end;

procedure TTestQ3ConsoleLogSink.SenzaConsoleDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ConsoleLogSink.Create(nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConsoleLogSink);

end.
