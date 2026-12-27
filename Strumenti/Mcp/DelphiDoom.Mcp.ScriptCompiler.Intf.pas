{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the script compilers of script_compile             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ScriptCompiler.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ScriptIncludes.Intf;

type
  /// <summary>
  ///   The compiler of one script language. A script that does not compile is a result with
  ///   Compiled false and its messages, not an exception; EMcpToolException is for bad arguments
  /// </summary>
  IMcpScriptCompiler = interface
    ['{C2F08B61-4E7D-4A39-95D2-7B1E3A60C8F4}']
    /// <summary>The name of the language in the arguments of script_compile (acs, ddscript)</summary>
    function GetLanguage: string;
    /// <summary>The games the language compiles for; empty when the game does not matter</summary>
    function GetGames: TArray<string>;
    /// <summary>
    ///   Compiles ASource (the text of the script, 8 bit) named ASourceName in the messages, for
    ///   AGame (one of GetGames, or empty when they are none); AIncludes gives the included files
    /// </summary>
    function Compile(const ASourceName: string; const ASource: TBytes; const AGame: string;
      const AIncludes: IMcpScriptIncludes): TMcpScriptResult;
    /// <summary>The name of the language</summary>
    property Language: string read GetLanguage;
  end;

implementation

end.
