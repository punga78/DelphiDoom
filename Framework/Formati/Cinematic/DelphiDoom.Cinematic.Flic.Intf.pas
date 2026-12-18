{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - FLIC animations: the contracts (issue #199) }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.Flic.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Cinematic.Flic.Types;

type
  TFlicPlayerStatus = (fpsPlaying, fpsEnded);

  /// <summary>What the player shows at a time</summary>
  TFlicPlayerImage = record
    Width: Integer;
    Height: Integer;
    /// <summary>Number of the frame shown, from 0</summary>
    FrameIndex: Integer;
    Status: TFlicPlayerStatus;
    Pixels: TImagingPixels;
  end;

implementation

end.
