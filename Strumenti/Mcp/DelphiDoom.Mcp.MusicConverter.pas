{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - music files to music lumps                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.MusicConverter;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.M2m.Intf,
  DelphiDoom.M2m.Client,
  DelphiDoom.Xmi.Intf,
  DelphiDoom.Xmi.Client,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.MusicConverter.Intf;

type
  /// <summary>
  ///   IMcpMusicConverter over Framework\Audio\Midi\M2m (MIDI to MUS) and Framework\Audio\Midi\Xmi
  ///   (XMI, CMF and SOP to MIDI)
  /// </summary>
  TMcpMusicConverter = class(TInterfacedObject, IMcpMusicConverter)
  strict private
    FM2m: TM2mClient;
    FXmi: TXmiClient;
  public
    /// <summary>AM2m converts MIDI to MUS, AXmi the formats of the DOS drivers to MIDI</summary>
    /// <exception cref="EArgumentNilException">A converter is nil</exception>
    constructor Create(const AM2m: IM2m; const AXmi: IXmi);
    /// <summary>Frees the clients</summary>
    destructor Destroy; override;
    /// <summary>The format of the bytes</summary>
    function Detect(const AFile: TBytes): TMcpMusicFormat;
    /// <summary>The lump in the target format (see IMcpMusicConverter)</summary>
    function Convert(const AFile: TBytes; ATarget: TMcpMusicFormat; ATrack: Integer): TMcpImportedMusic;
  end;

implementation

uses
  DelphiDoom.Mcp.Types;

const
  MUS_SIGNATURE: array[0..3] of Byte = (Ord('M'), Ord('U'), Ord('S'), $1A);
  MIDI_SIGNATURE: array[0..3] of Byte = (Ord('M'), Ord('T'), Ord('h'), Ord('d'));

resourcestring
  SUnknownMusic = 'The data are not MUS, MIDI, XMI, CMF or SOP music';
  SBadTarget = 'A music lump is "mus" or "midi"';
  SMusToMidi = 'A MUS file stays MUS: the server does not convert MUS to MIDI';
  SBadTrack = 'The XMI has %d songs: track goes from 0 to %d';
  SConvertFailed = 'The music cannot be converted (%s)';

{ TMcpMusicConverter }

constructor TMcpMusicConverter.Create(const AM2m: IM2m; const AXmi: IXmi);
begin
  inherited Create;
  if not Assigned(AM2m) then
    raise EArgumentNilException.Create('AM2m');
  if not Assigned(AXmi) then
    raise EArgumentNilException.Create('AXmi');
  FM2m := TM2mClient.Create(AM2m);
  FXmi := TXmiClient.Create(AXmi);
end;

destructor TMcpMusicConverter.Destroy;
begin
  FXmi.Free;
  FM2m.Free;
  inherited;
end;

function TMcpMusicConverter.Detect(const AFile: TBytes): TMcpMusicFormat;

  function StartsWith(const ASignature: array of Byte): Boolean;
  var
    LIndex: Integer;
  begin
    Result := Length(AFile) >= Length(ASignature);
    for LIndex := 0 to High(ASignature) do
      if Result and (AFile[LIndex] <> ASignature[LIndex]) then
        Result := False;
  end;

begin
  if StartsWith(MUS_SIGNATURE) then
    Exit(TMcpMusicFormat.Mus);
  if StartsWith(MIDI_SIGNATURE) then
    Exit(TMcpMusicFormat.Midi);
  Result := TMcpMusicFormat.Unknown;
  if Length(AFile) = 0 then
    Exit;
  try
    if FXmi.IsXmiMusic(AFile) then
      Result := TMcpMusicFormat.Xmi;
  except
    on EXmiException do
      Result := TMcpMusicFormat.Unknown;
  end;
end;

function TMcpMusicConverter.Convert(const AFile: TBytes; ATarget: TMcpMusicFormat;
  ATrack: Integer): TMcpImportedMusic;
var
  LMidi: TBytes;
  LTracks: Cardinal;
begin
  if not (ATarget in [TMcpMusicFormat.Mus, TMcpMusicFormat.Midi]) then
    raise EMcpToolException.Create(SBadTarget);
  Result.SourceFormat := Detect(AFile);
  Result.LumpFormat := ATarget;
  try
    case Result.SourceFormat of
      TMcpMusicFormat.Mus:
        begin
          if ATarget <> TMcpMusicFormat.Mus then
            raise EMcpToolException.Create(SMusToMidi);
          Result.Lump := Copy(AFile);
          Exit;
        end;
      TMcpMusicFormat.Midi:
        LMidi := AFile;
      TMcpMusicFormat.Xmi:
        begin
          LTracks := FXmi.TrackCount(AFile);
          if (ATrack < 0) or (Cardinal(ATrack) >= LTracks) then
            raise EMcpToolException.CreateFmt(SBadTrack, [LTracks, Integer(LTracks) - 1]);
          LMidi := FXmi.ConvertToMidi(AFile, Cardinal(ATrack));
        end;
    else
      raise EMcpToolException.Create(SUnknownMusic);
    end;
    if ATarget = TMcpMusicFormat.Mus then
      Result.Lump := FM2m.ConvertMidiToMus(LMidi)
    else
      Result.Lump := Copy(LMidi);
  except
    on E: EM2mException do
      raise EMcpToolException.CreateFmt(SConvertFailed, [E.Message]);
    on E: EXmiException do
      raise EMcpToolException.CreateFmt(SConvertFailed, [E.Message]);
  end;
end;

end.
