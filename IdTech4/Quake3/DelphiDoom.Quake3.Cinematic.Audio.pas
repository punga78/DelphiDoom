{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the sound of a cinematic                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Cinematic.Audio;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Cinematic.Intf, DelphiDoom.Quake3.Sound.Intf;

type
  /// <summary>
  ///   The audio of the RoQ decoder into the raw samples of the sound of the client (S_RawSamples of RoQInterrupt), as
  ///   the chunks are decoded
  /// </summary>
  TQ3CinematicAudio = class(TInterfacedObject, IRoqAudioSink)
  strict private
    FSound: IQ3ClientRawSound;
  public
    /// <summary>EArgumentNilException without ASound</summary>
    constructor Create(const ASound: IQ3ClientRawSound);
    /// <inheritdoc/>
    procedure AudioReceived(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
  end;

implementation

uses
  System.SysUtils;

constructor TQ3CinematicAudio.Create(const ASound: IQ3ClientRawSound);
begin
  inherited Create;
  if not Assigned(ASound) then
    raise EArgumentNilException.Create('ASound');
  FSound := ASound;
end;

procedure TQ3CinematicAudio.AudioReceived(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
begin
  FSound.RawSamples(ASamples, AChannels, ASampleRate);
end;

end.
