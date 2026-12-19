{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a log that writes into the lines  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.LineLog;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   ILog for the parity tests: every message becomes a line of the list the GL calls go to, as the driver of the
  ///   harness writes common->Printf (PRINTF) and common->Warning (WARNING) between its GL lines
  /// </summary>
  TTestD3BackendLineLog = class(TInterfacedObject, ILog)
  strict private
    FLines: TStrings;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>PRINTF and the text</summary>
    procedure Info(const AText: string);
    /// <summary>WARNING and the text</summary>
    procedure Warning(const AText: string);
    /// <summary>DEVWARNING and the text</summary>
    procedure DevWarning(const AText: string);
    /// <summary>ERROR and the text</summary>
    procedure Error(const AText: string);
  end;

implementation

{ TTestD3BackendLineLog }

constructor TTestD3BackendLineLog.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestD3BackendLineLog.Info(const AText: string);
begin
  FLines.Add('PRINTF ' + AText);
end;

procedure TTestD3BackendLineLog.Warning(const AText: string);
begin
  FLines.Add('WARNING ' + AText);
end;

procedure TTestD3BackendLineLog.DevWarning(const AText: string);
begin
  FLines.Add('DEVWARNING ' + AText);
end;

procedure TTestD3BackendLineLog.Error(const AText: string);
begin
  FLines.Add('ERROR ' + AText);
end;

end.
