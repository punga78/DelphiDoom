{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool wad_put_lump                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadPutLump;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Types,
  DelphiDoom.Mcp.Tools.WadToolBase;

type
  /// <summary>
  ///   wad_put_lump: replaces the data of a lump of a WAD of the workspace, or adds it (at the end
  ///   or before an index). The WAD is read whole, closed, and written again in its place
  /// </summary>
  TMcpWadPutLumpTool = class(TMcpWadToolBase)
  strict private
    class function HeaderKind(const AFullPath: string): TWadKind; static;
  strict protected
    /// <summary>Changes the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>wad_put_lump</summary>
    function GetName: string; override;
    /// <summary>What wad_put_lump does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name, text | hex | base64, index }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.LumpData;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"Existing WAD in the workspace"},' +
    '"name":{"type":"string","maxLength":8},' +
    '"text":{"type":"string"},"hex":{"type":"string"},"base64":{"type":"string"},' +
    '"index":{"type":"integer","minimum":0,"description":' +
    '"Insert a new lump before this index; without it the last lump with the name is replaced, ' +
    'or the lump is added at the end"}},' +
    '"required":["path","name"],"additionalProperties":false}';

resourcestring
  SDescription = 'Puts a lump in an existing WAD of the workspace: replaces the data of the ' +
    'last lump with that name, or adds it at the end; with index it inserts a new lump there.';
  SNotWad = 'The file "%s" is not a WAD';
  SBadIndex = 'The WAD has %d lumps: a lump can be inserted at an index from 0 to %d';

{ TMcpWadPutLumpTool }

function TMcpWadPutLumpTool.GetName: string;
begin
  Result := 'wad_put_lump';
end;

function TMcpWadPutLumpTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpWadPutLumpTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

class function TMcpWadPutLumpTool.HeaderKind(const AFullPath: string): TWadKind;
var
  LStream: TFileStream;
  LId: Integer;
begin
  LId := 0;
  LStream := TFileStream.Create(AFullPath, fmOpenRead or fmShareDenyWrite);
  try
    if LStream.Size >= SizeOf(LId) then
      LStream.ReadBuffer(LId, SizeOf(LId));
  finally
    LStream.Free;
  end;
  // the identification is kept: a changed IWAD stays an IWAD
  if LId = WAD_ID_IWAD then
    Result := TWadKind.IWad
  else if LId = WAD_ID_DWAD then
    Result := TWadKind.DWad
  else
    Result := TWadKind.PWad;
end;

function TMcpWadPutLumpTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LFullPath: string;
  LName: string;
  LData: TBytes;
  LSource: IWadSource;
  LBuilder: IWadBuilder;
  LIndex: Integer;
  LAction: string;
begin
  LFullPath := Workspace.ResolveForWrite(TMcpArguments.RequireString(AArguments, 'path'));
  LName := TMcpArguments.RequireString(AArguments, 'name');
  LData := TMcpLumpData.Decode(AArguments, MCP_MAX_WRITE_BYTES);

  LSource := WadLibrary.Open(LFullPath);
  if LSource.Kind <> TWadSourceKind.Wad then
    raise EMcpToolException.CreateFmt(SNotWad, [Workspace.DisplayPath(LFullPath)]);
  LBuilder := WadLibrary.CreateBuilder(HeaderKind(LFullPath));
  LBuilder.LoadFrom(LSource);
  // the source keeps the file open (share deny write): it must go before the file is written
  LSource := nil;

  if TMcpArguments.Has(AArguments, 'index') then
  begin
    LIndex := TMcpArguments.OptionalInteger(AArguments, 'index', 0, 0, MaxInt);
    if LIndex > LBuilder.Count then
      raise EMcpToolException.CreateFmt(SBadIndex, [LBuilder.Count, LBuilder.Count]);
    LBuilder.InsertLump(LIndex, LName, LData);
    LAction := 'inserted';
  end
  else
  begin
    LIndex := LBuilder.Count - 1;
    while (LIndex >= 0) and not SameText(LBuilder.LumpNames[LIndex], LName) do
      Dec(LIndex);
    if LIndex >= 0 then
    begin
      LBuilder.ReplaceLump(LIndex, LData);
      LAction := 'replaced';
    end
    else
    begin
      LIndex := LBuilder.AddLump(LName, LData);
      LAction := 'added';
    end;
  end;
  LBuilder.SaveToFile(LFullPath);

  Result := TJSONObject.Create;
  try
    Result.AddPair('path', Workspace.DisplayPath(LFullPath));
    Result.AddPair('action', LAction);
    Result.AddPair('index', TJSONNumber.Create(LIndex));
    Result.AddPair('name', LBuilder.LumpNames[LIndex]);
    Result.AddPair('size', TJSONNumber.Create(Length(LData)));
    Result.AddPair('lumpCount', TJSONNumber.Create(LBuilder.Count));
  except
    Result.Free;
    raise;
  end;
end;

end.
