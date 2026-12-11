{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the log of the libraries              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Host.Printer, DelphiDoom.D3Host.Diagnostics;

type
  /// <summary>
  ///   <c>common->Printf</c> and <c>Warning</c> as the libraries see them. Until <c>Attach</c> and after
  ///   <c>Detach</c> the messages are lost, as the ones of the original before the console exists.
  /// </summary>
  TD3EngineLog = class(TInterfacedObject, IIdLibLog)
  strict private
    FPrinter: TD3Printer;
    FDiagnostics: TD3Diagnostics;
  public
    /// <summary>The printer and the warnings of <c>idCommon</c>, not owned</summary>
    procedure Attach(const APrinter: TD3Printer; const ADiagnostics: TD3Diagnostics);
    /// <summary>Forgets the printer and the warnings</summary>
    procedure Detach;
    /// <summary><c>common->Printf</c></summary>
    procedure Printf(const AMessage: string);
    /// <summary><c>common->Warning</c></summary>
    procedure Warning(const AMessage: string);
  end;

implementation

procedure TD3EngineLog.Attach(const APrinter: TD3Printer; const ADiagnostics: TD3Diagnostics);
begin
  FPrinter := APrinter;
  FDiagnostics := ADiagnostics;
end;

procedure TD3EngineLog.Detach;
begin
  FPrinter := nil;
  FDiagnostics := nil;
end;

procedure TD3EngineLog.Printf(const AMessage: string);
begin
  if Assigned(FPrinter) then
    FPrinter.Printf(AnsiString(AMessage));
end;

procedure TD3EngineLog.Warning(const AMessage: string);
begin
  if Assigned(FDiagnostics) then
    FDiagnostics.Warning(AnsiString(AMessage));
end;

end.
