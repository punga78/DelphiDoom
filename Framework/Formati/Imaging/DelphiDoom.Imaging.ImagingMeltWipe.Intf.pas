{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingMeltWipe                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingMeltWipe.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>The melt of the screen of the end of a level</summary>
  IImagingMeltWipe = interface
    ['{D2417A9C-0E63-4B58-8F17-C95A3E60D482}']
    /// <summary>
    ///   Starts a melt from AStartScreen to AEndScreen (Width * Height pixels each, row after
    ///   row). ADestination is the buffer that the melt fills: it gets the start screen at once
    /// </summary>
    procedure Start(const ASettings: TImagingWipeSettings; const AStartScreen,
      AEndScreen: TImagingPixels; const ADestination: TImagingPixels);
    /// <summary>
    ///   Start on memory that the caller owns (the screen of the engine): the two screens are
    ///   Width * Height pixels, the destination DestinationPitch * Height. The caller keeps
    ///   the three buffers alive until Advance gives true. Nothing is copied at each frame
    /// </summary>
    procedure StartOnBuffers(const ASettings: TImagingWipeSettings; AStartScreen,
      AEndScreen, ADestination: PCardinal);
    /// <summary>Moves the columns for ATicks tics; true when the melt is over</summary>
    function Advance(ATicks: Integer): Boolean;
  end;

implementation

end.
