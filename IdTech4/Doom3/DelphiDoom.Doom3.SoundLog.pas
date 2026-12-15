{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the log of the sound cache            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SoundLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Logging.Intf;

type
  /// <summary>
  ///   <c>ILog</c> of the sound cache over the log of the engine: a warning (a sound that does not load) is a warning
  ///   of <c>idCommon</c>, the rest is printed; there are no errors to report
  /// </summary>
  TD3SoundLog = class(TInterfacedObject, ILog)
  strict private
    FLog: IIdLibLog;
  public
    /// <summary>Over the log of the engine</summary>
    constructor Create(const ALog: IIdLibLog);
    /// <summary>Printed</summary>
    procedure Info(const AText: string);
    /// <summary>A warning of the engine</summary>
    procedure Warning(const AText: string);
    /// <summary>Not printed: developer mode is not followed</summary>
    procedure DevWarning(const AText: string);
    /// <summary>A warning of the engine (the cache never stops the program)</summary>
    procedure Error(const AText: string);
  end;

implementation

{ TD3SoundLog }

constructor TD3SoundLog.Create(const ALog: IIdLibLog);
begin
  inherited Create;
  FLog := ALog;
end;

procedure TD3SoundLog.Info(const AText: string);
begin
  FLog.Printf(AText + #10);
end;

procedure TD3SoundLog.Warning(const AText: string);
begin
  FLog.Warning(AText);
end;

procedure TD3SoundLog.DevWarning(const AText: string);
begin
end;

procedure TD3SoundLog.Error(const AText: string);
begin
  FLog.Warning(AText);
end;

end.
