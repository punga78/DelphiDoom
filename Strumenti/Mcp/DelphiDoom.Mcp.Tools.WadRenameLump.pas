{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_rename_lump                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadRenameLump;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_rename_lump: gives a lump of a WAD of the workspace a new name</summary>
  TMcpWadRenameLumpTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Renames the lump and writes the WAD again</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_rename_lump</summary>
    function GetName: string; override;
    /// <summary>What wad_rename_lump does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, index | name, newName }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Arguments;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"Existing WAD in the workspace"},' +
    '"index":{"type":"integer","minimum":0,"description":"The lump to rename"},' +
    '"name":{"type":"string","maxLength":8,"description":"Without index: the last lump with this name"},' +
    '"newName":{"type":"string","maxLength":8}},' +
    '"required":["path","newName"],"additionalProperties":false}';

resourcestring
  SDescription = 'Renames one lump of a WAD of the workspace, chosen by index or, without index, the ' +
    'last lump with the name (for instance a map marker MAP01 -> MAP02).';

{ TMcpWadRenameLumpTool }

function TMcpWadRenameLumpTool.GetName: string;
begin
  Result := 'wad_rename_lump';
end;

function TMcpWadRenameLumpTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadRenameLumpTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadRenameLumpTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LBuilder: IWadBuilder;
  LIndex: Integer;
  LOldName: string;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LBuilder := LoadForChange(LFullPath);
  LIndex := SelectLump(LBuilder, AArguments);
  LOldName := LBuilder.LumpNames[LIndex];
  LBuilder.RenameLump(LIndex, TMcpArguments.RequireString(AArguments, 'newName'));
  LBuilder.SaveToFile(LFullPath);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('index', TJSONNumber.Create(LIndex));
    Result.AddPair('oldName', LOldName);
    Result.AddPair('name', LBuilder.LumpNames[LIndex]);
  except
    Result.Free;
    raise;
  end;
end;

end.
