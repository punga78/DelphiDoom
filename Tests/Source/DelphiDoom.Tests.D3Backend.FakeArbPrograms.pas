{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a fake table of the ARB programs  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeArbPrograms;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.ArbPrograms.Intf;

type
  /// <summary>ID3ArbPrograms of the tests: FindProgram gives 100 + the number of the request, kept as a line</summary>
  TTestD3BackendArbPrograms = class(TInterfacedObject, ID3ArbPrograms)
  strict private
    FRequests: TStringList;
  public
    /// <summary>No request</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>"&lt;target&gt; &lt;name&gt;" in Requests, 100 + its index</summary>
    function FindProgram(const ATarget: Cardinal; const AProgram: AnsiString): Cardinal;
    /// <summary>Nothing</summary>
    procedure LoadProgram(const AIndex: Integer);
    /// <summary>Nothing</summary>
    procedure ReloadPrograms;
    /// <summary>True</summary>
    function InitArb2Path: Boolean;
    /// <summary>True</summary>
    function AllowArb2Path: Boolean;
    /// <summary>0</summary>
    function Count: Integer;
    /// <summary>An empty entry</summary>
    function Entry(const AIndex: Integer): TD3ProgramEntry;
    /// <summary>The requests, in order</summary>
    property Requests: TStringList read FRequests;
  end;

implementation

uses
  System.SysUtils;

{ TTestD3BackendArbPrograms }

constructor TTestD3BackendArbPrograms.Create;
begin
  inherited Create;
  FRequests := TStringList.Create;
end;

destructor TTestD3BackendArbPrograms.Destroy;
begin
  FRequests.Free;
  inherited Destroy;
end;

function TTestD3BackendArbPrograms.FindProgram(const ATarget: Cardinal; const AProgram: AnsiString): Cardinal;
begin
  Result := 100 + Cardinal(FRequests.Count);
  FRequests.Add(Format('%.4X %s', [ATarget, string(AProgram)]));
end;

procedure TTestD3BackendArbPrograms.LoadProgram(const AIndex: Integer);
begin
end;

procedure TTestD3BackendArbPrograms.ReloadPrograms;
begin
end;

function TTestD3BackendArbPrograms.InitArb2Path: Boolean;
begin
  Result := True;
end;

function TTestD3BackendArbPrograms.AllowArb2Path: Boolean;
begin
  Result := True;
end;

function TTestD3BackendArbPrograms.Count: Integer;
begin
  Result := 0;
end;

function TTestD3BackendArbPrograms.Entry(const AIndex: Integer): TD3ProgramEntry;
begin
  Result := Default(TD3ProgramEntry);
end;

end.
