{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the standard error of the process                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.System.StandardError;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The standard error of the process. The games are programs with a window: their standard error exists
  ///   only when whoever starts them redirects it (Start-Process -RedirectStandardError, a pipe of another
  ///   program). A run without a window (-nowindow, issue #47) writes there what goes to the file of the errors,
  ///   so the caller reads the reason of a failure next to the exit code
  /// </summary>
  TEngineStandardError = class sealed
  public
    /// <summary>
    ///   Writes AText, as it is, to the standard error as UTF-8; nothing when the process has no standard error.
    ///   A failed write is not an error: the same text is in the file of the errors (DATA\LOGS)
    /// </summary>
    class procedure Write(const AText: string); static;
  end;

implementation

uses
  System.SysUtils,
  Winapi.Windows;

{ TEngineStandardError }

class procedure TEngineStandardError.Write(const AText: string);
var
  LHandle: THandle;
  LBytes: TBytes;
  LWritten: DWORD;
begin
  LHandle := GetStdHandle(STD_ERROR_HANDLE);
  if (LHandle = 0) or (LHandle = INVALID_HANDLE_VALUE) then
    Exit;
  LBytes := TEncoding.UTF8.GetBytes(AText);
  if Length(LBytes) > 0 then
    WriteFile(LHandle, LBytes[0], Length(LBytes), LWritten, nil);
end;

end.
