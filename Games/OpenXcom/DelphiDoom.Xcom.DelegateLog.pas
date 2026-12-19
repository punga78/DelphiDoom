{******************************************************************************}
{                                                                              }
{  DelphiDoom: Xcom32 - the log of the program Derived from OpenXcom (the      }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.DelegateLog;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>Receives a line of the log, already with its level in front ("[WARN] ...")</summary>
  TXcomLogLine = reference to procedure(const ALine: string);

  /// <summary>IXcomLog that gives every line to a procedure of the program (the standard output of Xcom32)</summary>
  TXcomDelegateLog = class(TInterfacedObject, IXcomLog)
  strict private
    FOnLine: TXcomLogLine;
  public
    /// <summary>Creates a log that forwards every line to the given callback.</summary>
    constructor Create(const AOnLine: TXcomLogLine);
    /// <summary>Forwards the message with its level to the callback.</summary>
    procedure Write(const ALevel, AMessage: string);
  end;

implementation

constructor TXcomDelegateLog.Create(const AOnLine: TXcomLogLine);
begin
  inherited Create;
  if not Assigned(AOnLine) then
    raise EArgumentNilException.Create('AOnLine');
  FOnLine := AOnLine;
end;

procedure TXcomDelegateLog.Write(const ALevel, AMessage: string);
begin
  FOnLine(Format('[%s] %s', [ALevel, AMessage]));
end;

end.
