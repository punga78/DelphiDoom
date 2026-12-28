{******************************************************************************}
{                                                                              }
{  DelphiDoom: OpenGL context - how much of the 2D overlay a frame uploads     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.GlContext.OverlayUpload;

{$I DelphiDoom.GlContext.inc}

interface

type
  /// <summary>
  ///   The choice of the first part of FinishOverlay of TEngineGlFrameEnder: in a level, with the automap closed
  ///   and no menu, Doom uploads only the rows of the console and of the messages at the top and the rows of the
  ///   status bar at the bottom, and the rest of the overlay texture keeps what an earlier whole upload left. A
  ///   display of the game drawn over the view in place of the status bar (ST_ConfigureReplacement: the rev
  ///   gauge of Speed Haste, whose needle turns above the first row of the status bar of Doom, the lap, the
  ///   position and the time) changes every frame between those rows, so it is uploaded whole
  /// </summary>
  TGlOverlayUpload = class sealed
  public
    /// <summary>
    ///   True: the whole overlay; False: the rows of Doom. AInLevel: GS_LEVEL; AAutomapClosed: am_inactive;
    ///   AMenuActive: a menu is open; AOwnDisplay: the game draws its own display over the view
    /// </summary>
    class function UploadsWhole(const AInLevel, AAutomapClosed, AMenuActive, AOwnDisplay: Boolean): Boolean;
      static;
  end;

implementation

{ TGlOverlayUpload }

class function TGlOverlayUpload.UploadsWhole(const AInLevel, AAutomapClosed, AMenuActive,
  AOwnDisplay: Boolean): Boolean;
begin
  Result := not (AInLevel and AAutomapClosed and not AMenuActive) or AOwnDisplay;
end;

end.
