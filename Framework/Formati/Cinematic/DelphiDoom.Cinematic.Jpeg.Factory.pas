{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - where the JPEG decoder of RoQ is made       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.Jpeg.Factory;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Cinematic.Jpeg.Intf;

type
  /// <summary>
  ///   The only place that knows <c>TRoqJpegDecoder</c>; apart from <c>TCinematicFactory</c> so that a
  ///   program that does not play RoQ files with JPEG frames does not link <c>Framework\Formati\Jpeg</c>
  /// </summary>
  TRoqJpegFactory = class
  public
    /// <summary>
    /// Creates the JPEG decoder for RoQ frames; kept apart so that other programs do not link the JPEG
    /// library.
    /// </summary>
    class function CreateDecoder: IRoqJpegDecoder; static;
  end;

implementation

uses
  DelphiDoom.Cinematic.Jpeg.Decoder;

{ TRoqJpegFactory }

class function TRoqJpegFactory.CreateDecoder: IRoqJpegDecoder;
begin
  Result := TRoqJpegDecoder.Create;
end;

end.
