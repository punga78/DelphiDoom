{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the compiler seen by the command line                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.ScriptCompiler.Intf;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

type
  /// <summary>The compiler of the scripts of a game.</summary>
  IDdcScriptCompiler = interface
    ['{91D4B7A2-6E05-4C39-A8F1-3B5C20E9D746}']
    /// <summary>Compiles the code with the compiler of the game; gives false if it fails.</summary>
    function Compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
  end;

implementation

end.
