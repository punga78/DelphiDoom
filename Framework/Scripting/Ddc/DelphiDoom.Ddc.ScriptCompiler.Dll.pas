{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the compiler that lives in the DLL of a game              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.ScriptCompiler.Dll;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

uses
  DelphiDoom.Ddc.ScriptCompiler.Intf;

type
  /// <summary>IDdcScriptCompiler on the ddc_*.dll of the games (ddc_base).</summary>
  TDdcLibraryScriptCompiler = class(TInterfacedObject, IDdcScriptCompiler)
  public
    /// <summary>Compiles the code with the compiler of the game; gives false if it fails.</summary>
    function Compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
  end;

implementation

uses
  ddc_base;

{ TDdcLibraryScriptCompiler }

function TDdcLibraryScriptCompiler.Compile(const AGame: string; const ACode: string; var APCode: string;
  var AMessages: string): Boolean;
begin
  Result := TDdcLibraryRoutines.dll_compile(AGame, ACode, APCode, AMessages);
end;

end.
