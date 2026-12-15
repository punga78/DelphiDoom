{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom audio library - a song of the Adlib (AdlibMusic of         }
{  OpenXcom as a track of the mixer) Derived from OpenXcom (the OpenXcom       }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomAudio.AdlibTrack;

{$I DelphiDoom.XcomAudio.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomAdlib.Intf, DelphiDoom.XcomAudio.Intf;

type
  /// <summary>
  ///   AdlibMusic: the bytes of a song, the volume it is normalized to, and the player of the two chips that all the
  ///   Adlib songs share (the C++ keeps the chips in two globals). The tracks of one player never play together: the
  ///   mixer stops the old track before it starts the new one
  /// </summary>
  TXcomAdlibTrack = class(TInterfacedObject, IXcomMusicTrack)
  strict private
    FPlayer: IXcomAdlibPlayer;
    FSettings: IXcomMusicSettings;
    FSong: TBytes;
    FNormalization: Single;
    FActive: Boolean;
    FBuffer: TArray<SmallInt>;
  public
    /// <summary>A track of ASong on the shared player; nothing plays until Start</summary>
    /// <param name="ASong">The bytes with the name of the CAT entry kept (IXcomAdlibMusicSource.LoadTrackWithName)</param>
    /// <param name="ANormalization">RuleMusic::getNormalization: 0.76 for the tracks of TFTD</param>
    constructor Create(const APlayer: IXcomAdlibPlayer; const ASettings: IXcomMusicSettings; const ASong: TBytes;
      ANormalization: Single);
    /// <summary>The name of the format for the audio options: 'Adlib'</summary>
    function Format: string;
    /// <summary>AdlibMusic::play: the loop is not used (Mix_HookMusic plays until it is stopped)</summary>
    procedure Start(ALoop: Integer);
    /// <summary>Stops the player if this track started it</summary>
    procedure Stop;
    /// <summary>True while the track is started and the player has not reached the end of the song</summary>
    function IsPlaying: Boolean;
    /// <summary>AdlibMusic::player: nothing when the music volume is 0; the song starts again when it ends and musicAlwaysLoop is on</summary>
    procedure Render(ABuffer: PSmallInt; ABytes: Integer; AVolume: Single);
  end;

implementation

uses
  DelphiDoom.AudioMix.Saturation, DelphiDoom.XcomAudio.Types;

{ TXcomAdlibTrack }

constructor TXcomAdlibTrack.Create(const APlayer: IXcomAdlibPlayer; const ASettings: IXcomMusicSettings;
  const ASong: TBytes; ANormalization: Single);
begin
  inherited Create;
  FPlayer := APlayer;
  FSettings := ASettings;
  FSong := ASong;
  FNormalization := ANormalization;
end;

function TXcomAdlibTrack.Format: string;
begin
  Result := 'Adlib';
end;

procedure TXcomAdlibTrack.Start(ALoop: Integer);
begin
  FPlayer.Load(FSong);
  FPlayer.Play(FNormalization);
  FActive := True;
end;

procedure TXcomAdlibTrack.Stop;
begin
  if FActive then
    FPlayer.Stop;
  FActive := False;
end;

function TXcomAdlibTrack.IsPlaying: Boolean;
begin
  Result := FActive and FPlayer.IsPlaying;
end;

procedure TXcomAdlibTrack.Render(ABuffer: PSmallInt; ABytes: Integer; AVolume: Single);
begin
  if (not FActive) or (AVolume <= 0) then
    Exit;
  if FSettings.AlwaysLoop and not FPlayer.IsPlaying then
  begin
    Start(-1);
    Exit;
  end;
  if (ABytes <= 0) or ((ABytes and 3) <> 0) then
    raise EXcomAudioException.Create(SXcomBufferNotWhole);
  if Length(FBuffer) < ABytes div 2 then
    SetLength(FBuffer, ABytes div 2);
  FPlayer.Render(FBuffer, ABytes, AVolume);
  TPcmSaturation.AddSaturated(ABuffer, @FBuffer[0], ABytes div 2);
end;

end.
