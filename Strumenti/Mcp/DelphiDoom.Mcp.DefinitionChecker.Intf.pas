{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the check of a lump of definitions                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DefinitionChecker.Intf;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>
  ///   Checks the text of a lump of definitions (DEHACKED, UMAPINFO, ACTORDEF, DECORATE) before
  ///   defs_edit writes it: the warnings are those the engine would write, or those of a lighter
  ///   check where the parser of the engine needs the whole game
  /// </summary>
  IMcpDefinitionChecker = interface
    ['{5F0C3B82-9A47-4E16-B2D8-7C61E9A04F35}']
    /// <summary>The kind of defs_edit: dehacked, umapinfo, actordef, decorate</summary>
    function GetKind: string;
    /// <summary>The name of the lump in the WAD</summary>
    function GetLumpName: string;
    /// <summary>The games this kind is for</summary>
    function GetGames: TArray<string>;
    /// <summary>
    ///   The warnings of the text for AGame (one of GetGames); ALumps are the names of the lumps the
    ///   game will have (for the musics and the pictures a text names). None: the text is good
    /// </summary>
    function Check(const AText, AGame: string; const ALumps: TArray<string>): TArray<string>;
  end;

implementation

end.
