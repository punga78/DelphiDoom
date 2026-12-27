{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_move_lump                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadMoveLump;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_move_lump: moves a lump of a WAD of the workspace to another index</summary>
  TMcpWadMoveLumpTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Moves the lump and writes the WAD again</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_move_lump</summary>
    function GetName: string; override;
    /// <summary>What wad_move_lump does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, index | name, to }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"Existing WAD in the workspace"},' +
    '"index":{"type":"integer","minimum":0,"description":"The lump to move"},' +
    '"name":{"type":"string","maxLength":8,"description":"Without index: the last lump with this name"},' +
    '"to":{"type":"integer","minimum":0,"description":"The index the lump has after the move"}},' +
    '"required":["path","to"],"additionalProperties":false}';

resourcestring
  SDescription = 'Moves one lump of a WAD of the workspace, chosen by index or, without index, the ' +
    'last lump with the name, so that it ends at index "to"; the lumps in between shift by one.';
  SBadTarget = 'The WAD has %d lumps: "to" must be from 0 to %d';

{ TMcpWadMoveLumpTool }

function TMcpWadMoveLumpTool.GetName: string;
begin
  Result := 'wad_move_lump';
end;

function TMcpWadMoveLumpTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadMoveLumpTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadMoveLumpTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LBuilder: IWadBuilder;
  LIndex: Integer;
  LTarget: Integer;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LBuilder := LoadForChange(LFullPath);
  LIndex := SelectLump(LBuilder, AArguments);
  LTarget := TMcpArguments.RequireInteger(AArguments, 'to', 0, MaxInt);
  if LTarget >= LBuilder.Count then
    raise EMcpToolException.CreateFmt(SBadTarget, [LBuilder.Count, LBuilder.Count - 1]);
  LBuilder.MoveLump(LIndex, LTarget);
  LBuilder.SaveToFile(LFullPath);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('name', LBuilder.LumpNames[LTarget]);
    Result.AddPair('from', TJSONNumber.Create(LIndex));
    Result.AddPair('to', TJSONNumber.Create(LTarget));
  except
    Result.Free;
    raise;
  end;
end;

end.
