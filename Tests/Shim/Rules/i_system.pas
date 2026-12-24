{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of i_system for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real i_system in DelphiDoom.Tests.Rules only: I_Error, raised as an exception so that a test sees the error.
{$I Doom32.inc}
unit i_system;

interface

uses
  SysUtils;

procedure I_Error(const AError: string; const AArgs: array of const); overload;

procedure I_Error(const AError: string); overload;

procedure I_DevError(const AError: string; const AArgs: array of const); overload;

procedure I_DevError(const AError: string); overload;

procedure I_Warning(const AError: string; const AArgs: array of const); overload;

procedure I_Warning(const AError: string); overload;

procedure I_DevWarning(const AError: string; const AArgs: array of const); overload;

procedure I_DevWarning(const AError: string); overload;

implementation

const
  SIError = 'I_Error ';
  SIDevError = 'I_DevError ';
  SIWarning = 'I_Warning ';
  SIDevWarning = 'I_DevWarning ';

procedure I_Error(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(SIError + AError, AArgs);
end;

procedure I_Error(const AError: string);
begin
  raise Exception.Create(SIError + AError);
end;

procedure I_DevError(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(SIDevError + AError, AArgs);
end;

procedure I_DevError(const AError: string);
begin
  raise Exception.Create(SIDevError + AError);
end;

procedure I_Warning(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(SIWarning + AError, AArgs);
end;

procedure I_Warning(const AError: string);
begin
  raise Exception.Create(SIWarning + AError);
end;

procedure I_DevWarning(const AError: string; const AArgs: array of const);
begin
  raise Exception.CreateFmt(SIDevWarning + AError, AArgs);
end;

procedure I_DevWarning(const AError: string);
begin
  raise Exception.Create(SIDevWarning + AError);
end;

end.
