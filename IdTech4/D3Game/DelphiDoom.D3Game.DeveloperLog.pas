{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a log for developer messages              }
{                                                                              }
{  The log of the navigators: common->DWarning, shown as a plain line.         }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeveloperLog;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf;

type
  /// <summary>
  ///   A log whose warnings are printed lines: the original reports a navigation file that cannot be loaded with
  ///   <c>DWarning</c>, which is not a warning of the game
  /// </summary>
  TD3DeveloperLog = class(TInterfacedObject, IIdLibLog)
  strict private
    FLog: IIdLibLog;
  public
    /// <summary>A log over another</summary>
    /// <param name="ALog">where the lines go; may be nil</param>
    constructor Create(const ALog: IIdLibLog);
    /// <summary>A line</summary>
    procedure Printf(const AMessage: string);
    /// <summary>A line too</summary>
    procedure Warning(const AMessage: string);
  end;

implementation

constructor TD3DeveloperLog.Create(const ALog: IIdLibLog);
begin
  inherited Create;
  FLog := ALog;
end;

procedure TD3DeveloperLog.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Printf(AMessage);
end;

procedure TD3DeveloperLog.Warning(const AMessage: string);
begin
  Printf(AMessage + #10);
end;

end.
