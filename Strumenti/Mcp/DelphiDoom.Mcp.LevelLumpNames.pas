{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the lumps of a map in a WAD                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LevelLumpNames;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Wad.Intf;

type
  /// <summary>The names of the lumps that follow the marker of a map, and where a map is in a WAD</summary>
  TMcpLevelLumpNames = class sealed
  public
    /// <summary>
    ///   True for the lumps of a map in the binary format (THINGS ... BLOCKMAP, BEHAVIOR, SCRIPTS,
    ///   ZNODES, DIALOGUE)
    /// </summary>
    class function IsLevelLump(const AName: string): Boolean; static;
    /// <summary>The index of the last marker AMapName followed by THINGS, -1 when there is none</summary>
    class function FindMap(const ABuilder: IWadBuilder; const AMapName: string): Integer; static;
    /// <summary>The index of the lump AName among the level lumps of the map at AMarker, -1 if absent</summary>
    class function FindMapLump(const ABuilder: IWadBuilder; AMarker: Integer; const AName: string): Integer; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Wad.Level.Types;

const
  MAP_LUMP_NAMES: array[0..13] of string = ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS',
    'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS', 'ZNODES', 'DIALOGUE');

{ TMcpLevelLumpNames }

class function TMcpLevelLumpNames.IsLevelLump(const AName: string): Boolean;
var
  LName: string;
begin
  for LName in MAP_LUMP_NAMES do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

class function TMcpLevelLumpNames.FindMap(const ABuilder: IWadBuilder; const AMapName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := ABuilder.Count - 2 downto 0 do
    if SameText(ABuilder.LumpNames[LIndex], AMapName) and
      SameText(ABuilder.LumpNames[LIndex + 1], LEVEL_LUMP_THINGS) then
      Exit(LIndex);
  Result := -1;
end;

class function TMcpLevelLumpNames.FindMapLump(const ABuilder: IWadBuilder; AMarker: Integer;
  const AName: string): Integer;
begin
  Result := AMarker + 1;
  while (Result < ABuilder.Count) and IsLevelLump(ABuilder.LumpNames[Result]) do
  begin
    if SameText(ABuilder.LumpNames[Result], AName) then
      Exit;
    Inc(Result);
  end;
  Result := -1;
end;

end.
