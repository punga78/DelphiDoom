{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - TRoqPlayerImage                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.RoqPlayerImage;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Imaging.Types, DelphiDoom.Cinematic.Types, DelphiDoom.Cinematic.Intf;

type
  /// <summary>What the player shows at a time</summary>
  TRoqPlayerImage = record
    Width: Integer;
    Height: Integer;
    /// <summary>Number of the frame shown; -1 if the file has none</summary>
    FrameIndex: Integer;
    Status: TRoqPlayerStatus;
    Pixels: TImagingPixels;
  end;

implementation

end.
