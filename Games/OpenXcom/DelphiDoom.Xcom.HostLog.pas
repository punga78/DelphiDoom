{******************************************************************************}
{                                                                              }
{  DelphiDoom: Xcom32 - the log of the game for the game host library Derived  }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.HostLog;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Intf, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>
  ///   ILog of Framework\Base\Logging on the log of the game: what Framework\Sistema\GameHost says goes there with the levels of OpenXcom
  ///   (INFO, WARN and ERROR). An error is only written: nothing ends the program here
  /// </summary>
  TXcomHostLog = class(TInterfacedObject, ILog)
  strict private
    FLog: IXcomLog;
  public
    /// <summary>Creates a host log that writes to the given game log.</summary>
    constructor Create(const ALog: IXcomLog);
    /// <summary>Writes an informational line.</summary>
    procedure Info(const AText: string);
    /// <summary>Writes a warning line.</summary>
    procedure Warning(const AText: string);
    /// <summary>Writes a development warning line.</summary>
    procedure DevWarning(const AText: string);
    /// <summary>Writes an error line.</summary>
    procedure Error(const AText: string);
  end;

implementation

const
  SLogInfo = 'INFO';
  SLogWarning = 'WARN';
  SLogError = 'ERROR';

constructor TXcomHostLog.Create(const ALog: IXcomLog);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FLog := ALog;
end;

procedure TXcomHostLog.Info(const AText: string);
begin
  FLog.Write(SLogInfo, AText);
end;

procedure TXcomHostLog.Warning(const AText: string);
begin
  FLog.Write(SLogWarning, AText);
end;

procedure TXcomHostLog.DevWarning(const AText: string);
begin
  FLog.Write(SLogWarning, AText);
end;

procedure TXcomHostLog.Error(const AText: string);
begin
  FLog.Write(SLogError, AText);
end;

end.
