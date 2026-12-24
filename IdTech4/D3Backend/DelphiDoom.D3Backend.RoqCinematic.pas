{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a cinematic of a stage on the RoQ player       }
{                                                                              }
{  idCinematic::ImageForTime of a videoMap on IRoqPlayer of                    }
{  Framework\Formati\Cinematic (slice 9 of docs\DOOM3_BACKEND_ARB2.md). The    }
{  frames are not those of the original pixel by pixel: TRoqPlayer chooses     }
{  the frame and the alpha in its own way (Framework\Formati\Cinematic\        }
{  CLAUDE.md). Written for the repository.                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.RoqCinematic;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Cinematic.RoqPlayer.Intf,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf;

type
  /// <summary>
  ///   The cinematic of a stage: the frame of the player at the time, as RGBA bytes; without a player (a file that
  ///   could not be opened, or the soundMap of idSndWindow, which is not ported) every frame has no image, as the
  ///   cinData_t of a cinematic that is not open (the stage binds _black)
  /// </summary>
  TD3RoqCinematic = class(TInterfacedObject, ID3BackendCinematic)
  strict private
    FPlayer: IRoqPlayer;
  public
    /// <summary>Over the player of the file; APlayer may be nil (no image)</summary>
    constructor Create(const APlayer: IRoqPlayer);
    /// <summary>The frame on screen at AMilliseconds; Pixels nil when there is none</summary>
    function ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Cinematic.RoqPlayerImage;

{ TD3RoqCinematic }

constructor TD3RoqCinematic.Create(const APlayer: IRoqPlayer);
begin
  inherited Create;
  FPlayer := APlayer;
end;

function TD3RoqCinematic.ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
var
  LImage: TRoqPlayerImage;
begin
  Result := Default(TD3BackendCinematicFrame);
  if not Assigned(FPlayer) then
    Exit;
  LImage := FPlayer.ImageForTime(AMilliseconds);
  if (LImage.FrameIndex < 0) or (LImage.Width <= 0) or (LImage.Height <= 0) or
    (Length(LImage.Pixels) < LImage.Width * LImage.Height) then
    Exit;
  Result.Width := LImage.Width;
  Result.Height := LImage.Height;
  // the pixels are $AABBGGRR: in memory the bytes are R, G, B, A
  SetLength(Result.Pixels, LImage.Width * LImage.Height * 4);
  Move(LImage.Pixels[0], Result.Pixels[0], Length(Result.Pixels));
end;

end.
