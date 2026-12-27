{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what the level tools need of a node builder        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.NodeBuilder.Intf;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.LevelMap.Types;

type
  /// <summary>Builds the nodes, the REJECT and the BLOCKMAP of one map</summary>
  IMcpNodeBuilder = interface
    ['{8E2C5A71-3D49-4B06-A1F8-6C0B9E7D2F53}']
    /// <summary>
    ///   The lumps of the map AMapName with its nodes. ALumps are the lumps after the marker
    ///   (THINGS, LINEDEFS, SIDEDEFS, VERTEXES, SECTORS, BEHAVIOR ...); old nodes in them are
    ///   built again. With AGlNodes the GL nodes are given too. EMcpToolException when the map
    ///   cannot be built
    /// </summary>
    function Build(const AMapName: string; const ALumps: TArray<TMcpLump>; AGlNodes: Boolean): TMcpNodeBuildResult;
  end;

implementation

end.
