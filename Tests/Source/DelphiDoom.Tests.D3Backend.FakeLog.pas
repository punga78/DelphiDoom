{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a log that keeps the warnings     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeLog;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   ILog for the tests: the warnings stay in a list that the test reads and clears; the rest is dropped
  /// </summary>
  TTestD3BackendLog = class(TInterfacedObject, ILog)
  strict private
    FWarnings: TStringList;
  public
    /// <summary>A log without warnings</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Dropped</summary>
    procedure Info(const AText: string);
    /// <summary>Added to Warnings</summary>
    procedure Warning(const AText: string);
    /// <summary>Dropped</summary>
    procedure DevWarning(const AText: string);
    /// <summary>Dropped</summary>
    procedure Error(const AText: string);
    /// <summary>The texts of the warnings</summary>
    function Warnings: TStringList;
  end;

implementation

{ TTestD3BackendLog }

constructor TTestD3BackendLog.Create;
begin
  inherited Create;
  FWarnings := TStringList.Create;
end;

destructor TTestD3BackendLog.Destroy;
begin
  FWarnings.Free;
  inherited Destroy;
end;

procedure TTestD3BackendLog.Info(const AText: string);
begin
  // not asked by the tests
end;

procedure TTestD3BackendLog.Warning(const AText: string);
begin
  FWarnings.Add(AText);
end;

procedure TTestD3BackendLog.DevWarning(const AText: string);
begin
  // not asked by the tests
end;

procedure TTestD3BackendLog.Error(const AText: string);
begin
  // not asked by the tests
end;

function TTestD3BackendLog.Warnings: TStringList;
begin
  Result := FWarnings;
end;

end.
