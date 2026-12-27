{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - report of the check of a map                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelCheck.Types;

{$I DelphiDoom.Mcp.inc}

interface

{$SCOPEDENUMS ON}

type
  /// <summary>How bad a problem of a map is: an error stops the engine or the game</summary>
  TMcpLevelSeverity = (Error, Warning);

  /// <summary>The binary format of the map lumps</summary>
  TMcpLevelFormat = (Unknown, Doom, Hexen, Udmf);

  /// <summary>One problem of a map</summary>
  TMcpLevelIssue = record
    /// <summary>Error or warning</summary>
    Severity: TMcpLevelSeverity;
    /// <summary>Stable code (NO_PLAYER_START, LINEDEF_VERTEX ...) for the model and the tests</summary>
    Code: string;
    /// <summary>What is wrong and where, in words</summary>
    Message: string;
    /// <summary>Index of the object (thing, linedef, sidedef, sector), -1 for the whole map</summary>
    ObjectIndex: Integer;
  end;

  /// <summary>Counts and problems of a map</summary>
  TMcpLevelReport = record
    /// <summary>The marker of the map (MAP01, E1M1 ...)</summary>
    MapName: string;
    /// <summary>Doom/Heretic/Strife, Hexen (with BEHAVIOR) or UDMF (TEXTMAP, not checked)</summary>
    Format: TMcpLevelFormat;
    ThingCount: Integer;
    LinedefCount: Integer;
    SidedefCount: Integer;
    VertexCount: Integer;
    SectorCount: Integer;
    /// <summary>True when SEGS, SSECTORS and NODES are all there and not empty</summary>
    HasNodes: Boolean;
    /// <summary>The game profile the map was checked with (doom, heretic, hexen, strife)</summary>
    Game: string;
    /// <summary>Sectors the player can reach from the start; -1 when the walk was not done</summary>
    ReachableSectors: Integer;
    ErrorCount: Integer;
    WarningCount: Integer;
    /// <summary>The first MCP_MAX_LEVEL_ISSUES problems; the counts above are of all of them</summary>
    Issues: TArray<TMcpLevelIssue>;
  end;

  /// <summary>Where the player can go from the start of a map</summary>
  TMcpReachability = record
    /// <summary>The sector of the player 1 start, -1 when there is no start or it is in no sector</summary>
    StartSector: Integer;
    /// <summary>One flag per sector</summary>
    Reachable: TArray<Boolean>;
    /// <summary>How many sectors are reachable</summary>
    ReachableCount: Integer;
    /// <summary>True when the map has a line that ends the level</summary>
    HasExit: Boolean;
    /// <summary>True when one of the lines that end the level is reachable</summary>
    ExitReachable: Boolean;
    /// <summary>Things that are keys and lie in sectors that cannot be reached</summary>
    UnreachableKeys: TArray<Integer>;
    /// <summary>Reachable lines with a locked special whose key is never picked up</summary>
    LockedLines: TArray<Integer>;
  end;

implementation

end.
