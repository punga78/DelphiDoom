{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of i_system for the WAD tests (issue #283)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real i_system where the test compiles the real w_wad: errors and warnings become exceptions.
unit i_system;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The calls of the real i_system.TSystemRoutines that w_wad makes</summary>
  TSystemRoutines = class sealed
  public
    /// <summary>The engine draws the disk icon here: nothing to draw in a test</summary>
    class procedure I_BeginDiskBusy; static;
  end;

/// <summary>Raises with the text of the error</summary>
procedure I_Error(const AError: string; const AArgs: array of const); overload;

/// <summary>Raises with the text of the error</summary>
procedure I_Error(const AError: string); overload;

/// <summary>Raises with the text of the error</summary>
procedure I_DevError(const AError: string; const AArgs: array of const); overload;

/// <summary>Raises with the text of the warning: no test expects one</summary>
procedure I_Warning(const AWarning: string; const AArgs: array of const); overload;

implementation

class procedure TSystemRoutines.I_BeginDiskBusy;
begin
end;

procedure I_Error(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(AError, AArgs);
end;

procedure I_Error(const AError: string);
begin
  raise Exception.Create(AError);
end;

procedure I_DevError(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(AError, AArgs);
end;

procedure I_Warning(const AWarning: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(AWarning, AArgs);
end;

end.
