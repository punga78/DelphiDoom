{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a topic of the documentation                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Docs.Types;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>A topic of the documentation</summary>
  TMcpDocTopic = record
    /// <summary>Short name that asks for the topic</summary>
    Name: string;
    /// <summary>One line that says what it is about</summary>
    Title: string;
    /// <summary>The text</summary>
    Text: string;
  end;

implementation

end.
