{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_create                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadCreate;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>wad_create: writes a new WAD in the workspace from a list of lumps</summary>
  TMcpWadCreateTool = class(TMcpWadToolBase)
  strict protected
    /// <summary>Builds and saves the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_create</summary>
    function GetName: string; override;
    /// <summary>What wad_create does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, type, lumps, overwrite }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.IOUtils,
  System.Generics.Collections,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpData;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"New WAD, relative to the workspace"},' +
    '"type":{"type":"string","enum":["PWAD","IWAD"],"description":"Default PWAD"},' +
    '"lumps":{"type":"array","description":"Lumps in order; a lump without data is a marker",' +
    '"items":{"type":"object","properties":{"name":{"type":"string","maxLength":8},' +
    '"text":{"type":"string"},"hex":{"type":"string"},"base64":{"type":"string"}},' +
    '"required":["name"]}},' +
    '"overwrite":{"type":"boolean","description":"Replace an existing file (default false)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Creates a WAD in the workspace from a list of lumps (name and data as text, ' +
    'hex or base64; no data makes a marker such as MAP01 or F_START). Files are written only ' +
    'inside the workspace; an existing file is replaced only with overwrite true.';
  SExists = 'The file "%s" exists: pass overwrite true to replace it';
  SBadType = 'Unknown WAD type "%s": use PWAD or IWAD';
  SLumpNotObject = 'Lump %d must be an object with name and data';
  STooLarge = 'The lumps together are larger than %d bytes';

{ TMcpWadCreateTool }

function TMcpWadCreateTool.GetName: string;
begin
  Result := 'wad_create';
end;

function TMcpWadCreateTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadCreateTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpWadCreateTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LTypeName: string;
  LKind: TWadKind;
  LLumps: TJSONArray;
  LBuilder: IWadBuilder;
  LIndex: Integer;
  LLump: TJSONObject;
  LData: TBytes;
  LTotal: Int64;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LTypeName := UpperCase(TMcpArguments.OptionalString(AArguments, 'type', 'PWAD'));
  if LTypeName = 'PWAD' then
    LKind := TWadKind.PWad
  else if LTypeName = 'IWAD' then
    LKind := TWadKind.IWad
  else
    raise EMcpToolException.CreateFmt(SBadType, [LTypeName]);
  if TFile.Exists(LFullPath) and not TMcpArguments.OptionalBoolean(AArguments, 'overwrite', False) then
    raise EMcpToolException.CreateFmt(SExists, [Workspace.DisplayPath(LFullPath)]);

  LBuilder := WadLibrary.CreateBuilder(LKind);
  LLumps := TMcpArguments.OptionalArray(AArguments, 'lumps');
  LTotal := 0;
  if Assigned(LLumps) then
    for LIndex := 0 to LLumps.Count - 1 do
    begin
      if not (LLumps.Items[LIndex] is TJSONObject) then
        raise EMcpToolException.CreateFmt(SLumpNotObject, [LIndex]);
      LLump := TJSONObject(LLumps.Items[LIndex]);
      LData := TMcpLumpData.Decode(LLump, MCP_MAX_WRITE_BYTES);
      Inc(LTotal, Length(LData));
      if LTotal > MCP_MAX_WRITE_BYTES then
        raise EMcpToolException.CreateFmt(STooLarge, [MCP_MAX_WRITE_BYTES]);
      LBuilder.AddLump(TMcpArguments.RequireString(LLump, 'name'), LData);
    end;
  TDirectory.CreateDirectory(ExtractFileDir(LFullPath));
  LBuilder.SaveToFile(LFullPath);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('type', KindName(LKind));
    Result.AddPair('lumpCount', TJSONNumber.Create(LBuilder.Count));
    Result.AddPair('fileSize', TJSONNumber.Create(TFile.GetSize(LFullPath)));
  except
    Result.Free;
    raise;
  end;
end;

end.
