{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the description of a level made by level_create   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelDescription.Types;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.LevelMap.Types,
  DelphiDoom.Mcp.GameProfile.Types;

type
  /// <summary>A point of the map, in map units</summary>
  TMcpPoint = record
    X: Integer;
    Y: Integer;
    /// <summary>The point (AX, AY)</summary>
    class function Create(AX, AY: Integer): TMcpPoint; static;
  end;

  /// <summary>
  ///   A room: a polygon and what the sector inside it looks like. A void polygon makes no sector:
  ///   it is a hole (a pillar) in the room around it
  /// </summary>
  TMcpRoomDescription = record
    /// <summary>The name the messages use (the index when the description gives none)</summary>
    Id: string;
    /// <summary>The corners in order, either way round; the last one joins the first</summary>
    Points: TArray<TMcpPoint>;
    /// <summary>True for a hole without a sector</summary>
    Void: Boolean;
    /// <summary>The sector of the room (unused for a void polygon)</summary>
    Sector: TMcpMapSector;
    /// <summary>The texture of the walls whose front faces this room</summary>
    WallTexture: string;
  end;

  /// <summary>What a line of the description changes on one side of the lines it covers</summary>
  TMcpSideDescription = record
    HasUpper: Boolean;
    Upper: string;
    HasMiddle: Boolean;
    Middle: string;
    HasLower: Boolean;
    Lower: string;
    HasOffsetX: Boolean;
    OffsetX: Integer;
    HasOffsetY: Boolean;
    OffsetY: Integer;
  end;

  /// <summary>
  ///   Properties of the lines on a segment: every made line that lies on it gets them. Front is
  ///   the side to the right going from StartPoint to EndPoint ("from" and "to" in the JSON)
  /// </summary>
  TMcpLineDescription = record
    StartPoint: TMcpPoint;
    EndPoint: TMcpPoint;
    HasSpecial: Boolean;
    Special: Integer;
    HasTag: Boolean;
    Tag: Integer;
    HasArguments: Boolean;
    Arguments: TMcpSpecialArguments;
    HasFlags: Boolean;
    Flags: Integer;
    Front: TMcpSideDescription;
    Back: TMcpSideDescription;
  end;

  /// <summary>The whole description of a level</summary>
  TMcpLevelDescription = record
    /// <summary>The game: its format, default flags and textures</summary>
    Profile: TMcpGameProfile;
    Rooms: TArray<TMcpRoomDescription>;
    Lines: TArray<TMcpLineDescription>;
    /// <summary>The things, with the defaults of the profile already applied</summary>
    Things: TArray<TMcpMapThing>;
    /// <summary>The BEHAVIOR of a Hexen map; empty means a valid object code with no scripts</summary>
    Behavior: TBytes;
  end;

implementation

{ TMcpPoint }

class function TMcpPoint.Create(AX, AY: Integer): TMcpPoint;
begin
  Result.X := AX;
  Result.Y := AY;
end;

end.
