{******************************************************************************}
{                                                                              }
{  DelphiDoom: Gui library - the messages of the parser go to the Gui log      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.IdLibLog;

interface

uses
  System.SysUtils, DelphiDoom.Gui.Intf, DelphiDoom.IdLib.Core.Intf;

type
  /// <summary>The log that idParser writes to (file, line and text are already in its message), as an IGuiLog line</summary>
  TGuiIdLibLog = class(TInterfacedObject, IIdLibLog)
  strict private
    FLog: IGuiLog;
  public
    /// <summary>Wraps <c>ALog</c>, which may be nil: every message is then dropped.</summary>
    constructor Create(const ALog: IGuiLog);
    /// <summary>
    ///   Sends the message of the parser to the log as an information line; dropped if there is no log.
    /// </summary>
    procedure Printf(const AMessage: string);
    /// <summary>
    ///   Sends the warning of the parser to the log as an information line (<c>IGuiLog</c> has no separate
    ///   level for warnings); dropped if there is no log.
    /// </summary>
    procedure Warning(const AMessage: string);
  end;

implementation

constructor TGuiIdLibLog.Create(const ALog: IGuiLog);
begin
  inherited Create;
  FLog := ALog;
end;

procedure TGuiIdLibLog.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Info(AMessage);
end;

procedure TGuiIdLibLog.Warning(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Info(AMessage);
end;

end.
