{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - a map in memory, the same for Doom and Hexen       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelMap.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.LevelCheck.Types;

const
  /// <summary>A side or sector index that means "none"</summary>
  MCP_MAP_NONE = -1;
  /// <summary>ML_BLOCKING: the line blocks players and monsters</summary>
  MCP_LINE_BLOCKING = 1;
  /// <summary>ML_TWOSIDED: the line has a back side</summary>
  MCP_LINE_TWO_SIDED = 4;
  /// <summary>The texture name that means "no texture"</summary>
  MCP_NO_TEXTURE = '-';
  /// <summary>Number of arguments of a Hexen special</summary>
  MCP_SPECIAL_ARGUMENTS = 5;

type
  /// <summary>The five arguments of a Hexen special (things and lines)</summary>
  TMcpSpecialArguments = array[0..MCP_SPECIAL_ARGUMENTS - 1] of Byte;

  /// <summary>A lump: its name and its bytes</summary>
  TMcpLump = record
    /// <summary>Upper case name, 1 to 8 characters</summary>
    Name: string;
    /// <summary>The bytes of the lump</summary>
    Data: TBytes;
    /// <summary>A lump with that name and data</summary>
    class function Create(const AName: string; const AData: TBytes): TMcpLump; static;
  end;

  /// <summary>A vertex, in map units</summary>
  TMcpMapVertex = record
    X: Integer;
    Y: Integer;
  end;

  /// <summary>A line. Doom uses Special and Tag, Hexen Special and Arguments</summary>
  TMcpMapLine = record
    Vertex1: Integer;
    Vertex2: Integer;
    Flags: Integer;
    Special: Integer;
    Tag: Integer;
    Arguments: TMcpSpecialArguments;
    /// <summary>Index of the front (right) side, MCP_MAP_NONE when there is none</summary>
    FrontSide: Integer;
    /// <summary>Index of the back (left) side, MCP_MAP_NONE when there is none</summary>
    BackSide: Integer;
  end;

  /// <summary>A side of a line: textures, offsets and the sector it faces</summary>
  TMcpMapSide = record
    OffsetX: Integer;
    OffsetY: Integer;
    UpperTexture: string;
    LowerTexture: string;
    MiddleTexture: string;
    Sector: Integer;
  end;

  /// <summary>A sector: heights, flats, light, special and tag</summary>
  TMcpMapSector = record
    FloorHeight: Integer;
    CeilingHeight: Integer;
    FloorTexture: string;
    CeilingTexture: string;
    LightLevel: Integer;
    Special: Integer;
    Tag: Integer;
  end;

  /// <summary>A thing. Tid, Z, Special and Arguments are only written for Hexen</summary>
  TMcpMapThing = record
    Tid: Integer;
    X: Integer;
    Y: Integer;
    Z: Integer;
    Angle: Integer;
    ThingType: Integer;
    Flags: Integer;
    Special: Integer;
    Arguments: TMcpSpecialArguments;
  end;

  /// <summary>
  ///   The geometry and things of a map without nodes: what level_create makes, level_edit
  ///   changes and the analysis of level_check reads
  /// </summary>
  TMcpLevelMap = record
    /// <summary>Doom (also Heretic and Strife) or Hexen</summary>
    Format: TMcpLevelFormat;
    Vertices: TArray<TMcpMapVertex>;
    Lines: TArray<TMcpMapLine>;
    Sides: TArray<TMcpMapSide>;
    Sectors: TArray<TMcpMapSector>;
    Things: TArray<TMcpMapThing>;
    /// <summary>The BEHAVIOR lump of a Hexen map (empty for Doom)</summary>
    Behavior: TBytes;
  end;

  /// <summary>What a node builder gives for one map</summary>
  TMcpNodeBuildResult = record
    /// <summary>The lumps after the marker, nodes, REJECT and BLOCKMAP included, in the order of the WAD</summary>
    MapLumps: TArray<TMcpLump>;
    /// <summary>The GL nodes: the GL_ marker and its lumps (empty when they were not asked for)</summary>
    GlLumps: TArray<TMcpLump>;
    /// <summary>The warnings of the builder, one per line</summary>
    Messages: TArray<string>;
  end;

implementation

{ TMcpLump }

class function TMcpLump.Create(const AName: string; const AData: TBytes): TMcpLump;
begin
  Result.Name := AName;
  Result.Data := AData;
end;

end.
