{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the text of common->Printf as lines            }
{                                                                              }
{  The console of id Tech 4 prints pieces of a line (R_LoadARBProgram prints   }
{  the name, then ": File not found\n"): the printer keeps the pieces and      }
{  gives every complete line to the log. Written for the repository.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ConsolePrinter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   common->Printf over an ILog: the text is cut at every line feed and each line (without the line feed, with a
  ///   carriage return if the text had one) goes to ILog.Info; what is after the last line feed waits for the next
  ///   text or for Flush
  /// </summary>
  TD3ConsolePrinter = class
  strict private
    FLog: ILog;
    FPending: AnsiString;
  public
    /// <summary>The lines go to the log; EArgumentNilException if it is nil</summary>
    constructor Create(const ALog: ILog);
    /// <summary>Flushes what is pending</summary>
    destructor Destroy; override;
    /// <summary>common->Printf of an already formatted text</summary>
    procedure Print(const AText: AnsiString);
    /// <summary>The pending piece, if any, as a line</summary>
    procedure Flush;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SConsolePrinterLogNil = 'The console printer needs a log';

{ TD3ConsolePrinter }

constructor TD3ConsolePrinter.Create(const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SConsolePrinterLogNil);
  FLog := ALog;
end;

destructor TD3ConsolePrinter.Destroy;
begin
  if Assigned(FLog) then
    Flush;
  inherited Destroy;
end;

procedure TD3ConsolePrinter.Print(const AText: AnsiString);
var
  LText: AnsiString;
  LBreak: Integer;
begin
  LText := FPending + AText;
  LBreak := Pos(AnsiChar(#10), LText);
  while LBreak > 0 do
  begin
    FLog.Info(string(Copy(LText, 1, LBreak - 1)));
    Delete(LText, 1, LBreak);
    LBreak := Pos(AnsiChar(#10), LText);
  end;
  FPending := LText;
end;

procedure TD3ConsolePrinter.Flush;
begin
  if FPending <> '' then
  begin
    FLog.Info(string(FPending));
    FPending := '';
  end;
end;

end.
