{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - tool music_import                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.MusicImport;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf,
  DelphiDoom.Mcp.MusicConverter.Intf,
  DelphiDoom.Mcp.Tools.ResourceToolBase;

type
  /// <summary>music_import: a MIDI, MUS, XMI, CMF or SOP file becomes a music lump (MUS or MIDI) in a WAD</summary>
  TMcpMusicImportTool = class(TMcpResourceToolBase)
  strict private
    FConverter: IMcpMusicConverter;
  strict protected
    /// <summary>Converts the music and puts the lump in the WAD</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; override;
  public
    /// <summary>The WAD tool dependencies and the music converter</summary>
    /// <exception cref="EArgumentNilException">AConverter is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
      const AConverter: IMcpMusicConverter);
    /// <summary>music_import</summary>
    function GetName: string; override;
    /// <summary>What music_import does</summary>
    function GetDescription: string; override;
    /// <summary>{ path, name, source | base64, format, track }</summary>
    function GetInputSchema: string; override;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Arguments,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.LumpNames;

const
  FORMAT_NAMES: array[TMcpMusicFormat] of string = ('unknown', 'mus', 'midi', 'xmi');
  SCHEMA = '{"type":"object","properties":{' +
    '"path":{"type":"string","description":"WAD of the workspace to write (a new PWAD when it does not exist)"},' +
    '"name":{"type":"string","maxLength":8,"description":"Lump name, such as D_RUNNIN or MUS_E1M1"},' +
    '"source":{"type":"string","description":"MIDI, MUS, XMI, CMF or SOP file of the workspace or of a ' +
    'read-only folder"},' +
    '"base64":{"type":"string","description":"The music file in base64, instead of source"},' +
    '"format":{"enum":["mus","midi"],"description":"Format of the lump: mus (default, every engine) or ' +
    'midi (DelphiDoom and the newer ports)"},' +
    '"track":{"type":"integer","minimum":0,"description":"Song of an XMI with more than one (default 0)"}},' +
    '"required":["path","name"],"additionalProperties":false}';

resourcestring
  SDescription = 'Converts a music file to a music lump and puts it in a WAD of the workspace: a MIDI ' +
    'becomes MUS (or stays MIDI with format midi), a MUS stays as it is, an XMI, CMF or SOP becomes MIDI ' +
    'and then MUS. A MIDI the converter cannot write as MUS (a type 2 file, a track that is too long) is an error.';
  SBadFormat = 'The format "%s" is not mus or midi';

{ TMcpMusicImportTool }

constructor TMcpMusicImportTool.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary;
  const AConverter: IMcpMusicConverter);
begin
  inherited Create(AWorkspace, ALibrary);
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TMcpMusicImportTool.GetName: string;
begin
  Result := 'music_import';
end;

function TMcpMusicImportTool.GetDescription: string;
begin
  Result := SDescription;
end;

function TMcpMusicImportTool.GetInputSchema: string;
begin
  Result := SCHEMA;
end;

function TMcpMusicImportTool.Run(const AArguments: TJSONObject): TJSONObject;
var
  LName: string;
  LFormatName: string;
  LTarget: TMcpMusicFormat;
  LMusic: TMcpImportedMusic;
begin
  LName := TMcpLumpNames.Check(TMcpArguments.RequireString(AArguments, 'name'));
  LFormatName := LowerCase(TMcpArguments.OptionalString(AArguments, 'format', FORMAT_NAMES[TMcpMusicFormat.Mus]));
  if LFormatName = FORMAT_NAMES[TMcpMusicFormat.Mus] then
    LTarget := TMcpMusicFormat.Mus
  else if LFormatName = FORMAT_NAMES[TMcpMusicFormat.Midi] then
    LTarget := TMcpMusicFormat.Midi
  else
    raise EMcpToolException.CreateFmt(SBadFormat, [LFormatName]);
  LMusic := FConverter.Convert(ReadInput(AArguments), LTarget,
    TMcpArguments.OptionalInteger(AArguments, 'track', 0, 0, MaxInt));
  Result := TJSONObject.Create;
  try
    PutLump(AArguments, LName, LMusic.Lump, TMcpLumpNamespace.None, Result);
    Result.AddPair('sourceFormat', FORMAT_NAMES[LMusic.SourceFormat]);
    Result.AddPair('format', FORMAT_NAMES[LMusic.LumpFormat]);
  except
    Result.Free;
    raise;
  end;
end;

end.
