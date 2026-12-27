{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_info                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadInfo;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_info: kind of container, number of lumps, total size of the lumps and maps</summary>
  TMcpWadInfoTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Opens the WAD and describes it</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_info</summary>
    function GetName: string; override;
    /// <summary>What wad_info does</summary>
    function GetDescription: string; override;
    /// <summary>{ path }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.LevelChecker;

const
  SCHEMA = '{"type":"object","properties":{"path":{"type":"string","description":' +
    '"WAD, PAK, PK3 or folder, relative to the workspace (or absolute in a read-only folder)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Describes a WAD (or PAK, PK3, folder): kind, number of lumps, total size of ' +
    'the lumps and the names of its maps.';

{ TMcpWadInfoTool }

function TMcpWadInfoTool.GetName: string;
begin
  Result := 'wad_info';
end;

function TMcpWadInfoTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadInfoTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadInfoTool.Run(const AArguments: TJSONObject): TJSONObject;
const
  KIND_NAMES: array[TWadSourceKind] of string = ('wad', 'pak', 'zip', 'folder', 'file');
var
  LFullPath: string;
  LSource: IWadSource;
  LTotal: Int64;
  LIndex: Integer;
  LMaps: TJSONArray;
  LMap: string;
begin
  LSource := OpenForRead(AArguments, LFullPath);
  LTotal := 0;
  for LIndex := 0 to LSource.Count - 1 do
    Inc(LTotal, LSource.Entries[LIndex].Size);
  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('container', KIND_NAMES[LSource.Kind]);
    Result.AddPair('lumpCount', TJSONNumber.Create(LSource.Count));
    Result.AddPair('lumpBytes', TJSONNumber.Create(LTotal));
    LMaps := TJSONArray.Create;
    Result.AddPair('maps', LMaps);
    for LMap in TMcpLevelChecker.ListMaps(LSource) do
      LMaps.Add(LMap);
  except
    Result.Free;
    raise;
  end;
end;

end.
