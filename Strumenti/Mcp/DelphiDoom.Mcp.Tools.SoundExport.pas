{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool sound_export                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.SoundExport;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.SoundConverter.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>sound_export: a DMX sound lump of a WAD (also of an IWAD) as a WAV file</summary>
  TMcpSoundExportTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpSoundConverter;
  strict protected
    /// <summary>Reads the lump and writes the WAV</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the sound converter</summary>
    /// <exception cref="EArgumentNilException">AConverter is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpSoundConverter);
    /// <summary>sound_export</summary>
    function GetName: string; override;
    /// <summary>What sound_export does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name | index, output, returnData }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Resource.Types;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD to read (workspace or read-only folder)"},' +
    '"name":{"type":"string","description":"The last lump with this name"},' +
    '"index":{"type":"integer","minimum":0},' +
    '"output":{"type":"string","description":"WAV file of the workspace to write"},' +
    '"returnData":{"type":"boolean","description":"Also give the WAV in base64 (at most 1 MiB)"}},' +
    '"required":["path"],"additionalProperties":false}';

resourcestring
  SDescription = 'Writes a DMX sound lump of a WAD as a WAV file (16 bit mono, the rate of the lump), to ' +
    'listen to it or to check sound_import. Give "output" or "returnData".';

{ TMcpSoundExportTool }

constructor TMcpSoundExportTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpSoundConverter);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TMcpSoundExportTool.GetName: string;
begin
  Result := 'sound_export';
end;

function TMcpSoundExportTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpSoundExportTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpSoundExportTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LLumpName: string;
  LSound: TMcpExportedSound;
begin
  LSound := FConverter.ExportToWav(ReadSourceLump(AArguments, LLumpName));
  Result := TJSONObject.Create;
  try
    Result.AddPair('name', LLumpName);
    Result.AddPair('sampleRate', TJSONNumber.Create(LSound.SampleRate));
    Result.AddPair('samples', TJSONNumber.Create(LSound.SampleCount));
    WriteOutput(AArguments, LSound.Wav, Result);
  except
    Result.Free;
    raise;
  end;
end;

end.
