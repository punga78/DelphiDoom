{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool sound_import                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.SoundImport;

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
  /// <summary>sound_import: a WAV (or another sound file) becomes a DMX sound lump in a WAD of the workspace</summary>
  TMcpSoundImportTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpSoundConverter;
  strict protected
    /// <summary>Converts the sound and puts the lump in the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the sound converter</summary>
    /// <exception cref="EArgumentNilException">AConverter is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpSoundConverter);
    /// <summary>sound_import</summary>
    function GetName: string; override;
    /// <summary>What sound_import does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name, source | base64 }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.LumpNames;

const
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD of the workspace to write (a new PWAD when it does not exist)"},' +
    '"name":{"type":"string","maxLength":8,"description":"Lump name, such as DSPISTOL"},' +
    '"source":{"type":"string","description":"Sound file (WAV, FLAC, OGG, AIFF, VOC, AU...) of the ' +
    'workspace or of a read-only folder"},' +
    '"base64":{"type":"string","description":"The sound file in base64, instead of source"}},' +
    '"required":["path","name"],"additionalProperties":false}';

resourcestring
  SDescription = 'Converts a sound file (WAV, FLAC, OGG Vorbis, AIFF, VOC, AU and the other formats of ' +
    'the engine) to a DMX sound lump (format 3, 8 bit mono, the sample rate of the file, at most 65535 Hz) ' +
    'and puts it in a WAD of the workspace. The channels are mixed into one; the rate is not changed.';

{ TMcpSoundImportTool }

constructor TMcpSoundImportTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpSoundConverter);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TMcpSoundImportTool.GetName: string;
begin
  Result := 'sound_import';
end;

function TMcpSoundImportTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpSoundImportTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpSoundImportTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LName: string;
  LSound: TMcpImportedSound;
begin
  LName := TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'name'));
  LSound := FConverter.ImportToDmx(ReadInput(AArguments));
  Result := TJSONObject.Create;
  try
    PutLump(AArguments, LName, LSound.Lump, TMcpLumpNamespace.None, Result);
    Result.AddPair('sampleRate', TJSONNumber.Create(LSound.SampleRate));
    Result.AddPair('samples', TJSONNumber.Create(LSound.SampleCount));
    Result.AddPair('sourceChannels', TJSONNumber.Create(LSound.SourceChannels));
  except
    Result.Free;
    raise;
  end;
end;

end.
