{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_list_lumps                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadListLumps;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_list_lumps: index, name and size of the lumps, a page at a time</summary>
  TMcpWadListLumpsTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Lists the lumps from offset, at most limit of them</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_list_lumps</summary>
    function GetName: string; override;
    /// <summary>What wad_list_lumps does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, offset, limit }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD relative to the workspace"},' +
    '"offset":{"type":"integer","minimum":0,"description":"First lump index (default 0)"},' +
    '"limit":{"type":"integer","minimum":1,"maximum":5000,"description":"Most lumps (default 500)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Lists the lumps of a WAD (index, name, size), a page at a time: give offset ' +
    'and limit to see the next page. "total" is the number of lumps of the WAD.';

{ TMcpWadListLumpsTool }

function TMcpWadListLumpsTool.GetName: string;
begin
  Result := 'wad_list_lumps';
end;

function TMcpWadListLumpsTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadListLumpsTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadListLumpsTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LSource: IWadSource;
  LOffset: Integer;
  LLimit: Integer;
  LIndex: Integer;
  LLumps: TJSONArray;
  LLump: TJSONObject;
  LEntry: TWadEntry;
begin
  LOffset := TMcpArguments.OptionalInteger(AArguments, 'offset', 0, 0, MaxInt);
  LLimit := TMcpArguments.OptionalInteger(AArguments, 'limit', MCP_DEFAULT_LIST_LUMPS, 1,
    MCP_MAX_LIST_LUMPS);
  LSource := OpenForRead(AArguments, LFullPath);
  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('total', TJSONNumber.Create(LSource.Count));
    Result.AddPair('offset', TJSONNumber.Create(LOffset));
    LLumps := TJSONArray.Create;
    Result.AddPair('lumps', LLumps);
    LIndex := LOffset;
    while (LIndex < LSource.Count) and (LIndex - LOffset < LLimit) do
    begin
      LEntry := LSource.Entries[LIndex];
      LLump := TJSONObject.Create;
      LLumps.AddElement(LLump);
      LLump.AddPair('index', TJSONNumber.Create(LIndex));
      LLump.AddPair('name', LEntry.Name);
      LLump.AddPair('size', TJSONNumber.Create(LEntry.Size));
      Inc(LIndex);
    end;
    Result.AddPair('more', TJSONBool.Create(LIndex < LSource.Count));
  except
    Result.Free;
    raise;
  end;
end;

end.
