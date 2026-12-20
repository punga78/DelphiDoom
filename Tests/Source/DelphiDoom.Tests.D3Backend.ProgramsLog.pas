{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the console of the programs       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ProgramsLog;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   ILog of the scenarios of the programs: a line of the console is PRINTF and its text (a carriage return
  ///   written as \r, as harness_programs.cpp writes it), in the list of the GL lines
  /// </summary>
  TTestD3ProgramsLog = class(TInterfacedObject, ILog)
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

uses
  System.SysUtils;

{ TTestD3ProgramsLog }

constructor TTestD3ProgramsLog.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestD3ProgramsLog.Info(const AText: string);
begin
  FLines.Add('PRINTF ' + AText.Replace(#13, '\r'));
end;

procedure TTestD3ProgramsLog.Warning(const AText: string);
begin
  FLines.Add('WARNING ' + AText);
end;

procedure TTestD3ProgramsLog.DevWarning(const AText: string);
begin
  FLines.Add('DEVWARNING ' + AText);
end;

procedure TTestD3ProgramsLog.Error(const AText: string);
begin
  FLines.Add('ERROR ' + AText);
end;

end.
