{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_remove_lump                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadRemoveLump;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_remove_lump: removes one lump of a WAD of the workspace, by index or by name</summary>
  TMcpWadRemoveLumpTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Removes the lump and writes the WAD again</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_remove_lump</summary>
    function GetName: string; override;
    /// <summary>What wad_remove_lump does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, index | name }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Arguments;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"Existing WAD in the workspace"},' +
    '"index":{"type":"integer","minimum":0,"description":"The lump to remove"},' +
    '"name":{"type":"string","maxLength":8,"description":"Without index: the last lump with this name"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Removes one lump of a WAD of the workspace, chosen by index or, without index, the ' +
    'last lump with the name; the lumps after it move down by one.';

{ TMcpWadRemoveLumpTool }

function TMcpWadRemoveLumpTool.GetName: string;
begin
  Result := 'wad_remove_lump';
end;

function TMcpWadRemoveLumpTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadRemoveLumpTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadRemoveLumpTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LBuilder: IWadBuilder;
  LIndex: Integer;
  LName: string;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LBuilder := LoadForChange(LFullPath);
  LIndex := SelectLump(LBuilder, AArguments);
  LName := LBuilder.LumpNames[LIndex];
  LBuilder.DeleteLump(LIndex);
  LBuilder.SaveToFile(LFullPath);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('removed', LName);
    Result.AddPair('index', TJSONNumber.Create(LIndex));
    Result.AddPair('lumpCount', TJSONNumber.Create(LBuilder.Count));
  except
    Result.Free;
    raise;
  end;
end;

end.
