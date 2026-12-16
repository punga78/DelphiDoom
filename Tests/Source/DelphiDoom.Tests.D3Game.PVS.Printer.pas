{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPVS (the printer)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PVS.Printer;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Game.Intf;

type
  /// <summary>A printer that keeps what it is given</summary>
  TD3PVSTestPrinter = class(TInterfacedObject, ID3GamePrinter)
  strict private
    FText: TStringBuilder;
    FWarnings: TStringBuilder;
    FLines: TStringBuilder;
  public
    /// <summary>An empty printer</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idGameLocal::Printf</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>idGameLocal::Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>The message of idGameLocal::Error</summary>
    procedure Error(const AText: AnsiString);
    /// <summary>Everything printed, as text</summary>
    function Text: string;
    /// <summary>The warnings, as text</summary>
    function Warnings: string;
    /// <summary>PRINT and WARNING lines in the order they came, as the harness of the original writes them</summary>
    function Lines: string;
  end;

implementation

{ TD3PVSTestPrinter }

constructor TD3PVSTestPrinter.Create;
begin
  inherited Create;
  FText := TStringBuilder.Create;
  FWarnings := TStringBuilder.Create;
  FLines := TStringBuilder.Create;
end;

destructor TD3PVSTestPrinter.Destroy;
begin
  FLines.Free;
  FWarnings.Free;
  FText.Free;
  inherited Destroy;
end;

procedure TD3PVSTestPrinter.Printf(const AText: AnsiString);
var
  LLine: string;
begin
  FText.Append(string(AText));
  for LLine in string(AText).Split([#10], TStringSplitOptions.ExcludeEmpty) do
    FLines.Append('PRINT ' + LLine + #10);
end;

procedure TD3PVSTestPrinter.Warning(const AText: AnsiString);
begin
  FWarnings.Append(string(AText));
  FLines.Append('WARNING ' + Trim(string(AText)) + #10);
end;

procedure TD3PVSTestPrinter.Error(const AText: AnsiString);
begin
  FText.Append('error: ' + string(AText));
end;

function TD3PVSTestPrinter.Text: string;
begin
  Result := FText.ToString;
end;

function TD3PVSTestPrinter.Warnings: string;
begin
  Result := FWarnings.ToString;
end;

function TD3PVSTestPrinter.Lines: string;
begin
  Result := FLines.ToString;
end;

end.
