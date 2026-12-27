{******************************************************************************}
{                                                                              }
{  DelphiDoom: Speed library - the pictures of the 3D models of the cars       }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.CarPictures.Types;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Which axis of the model is the front, the left and the top of the car, and in which direction.
  ///   Axis 0, 1, 2 are X, Y, Z of the mesh; the sign is 1 or -1
  /// </summary>
  TSpeedModelAxes = record
    ForwardAxis: Integer;
    ForwardSign: Integer;
    LeftAxis: Integer;
    LeftSign: Integer;
    UpAxis: Integer;
    UpSign: Integer;
  end;

  /// <summary>
  ///   A picture of a car: Width x Height indexes of the palette of the game, row after row from the
  ///   top, and the pixel of the picture that sits on the point of the ground under the car
  /// </summary>
  TSpeedCarSpriteImage = record
    Width: Integer;
    Height: Integer;
    LeftOffset: Integer;
    TopOffset: Integer;
    Pixels: TBytes;
  end;

  /// <summary>A texture already in the colors of the game: indexes of the palette, row after row</summary>
  TSpeedPalettePicture = record
    Width: Integer;
    Height: Integer;
    Pixels: TBytes;
  end;

implementation

end.
