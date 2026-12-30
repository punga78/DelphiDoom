{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what D_Display asks of the renderer of the program     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Display.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The small differences between the renderers in D_Display and D_FinishUpdate of the four
  ///   d_main.pas (issue #252, slice 3): the order of the view and of the wipe in the frame, the
  ///   blit, the drawing routines after a change of usemultithread, the disk busy patch. Tepid:
  ///   once per frame, never per column or pixel
  /// </summary>
  IEngineRendererDisplay = interface
    ['{B3C95F27-4E18-4D6A-9F02-7A61C8D4E05B}']
    /// <summary>The first call of D_Display, before anything of the frame is drawn</summary>
    procedure StartFrame;
    /// <summary>
    ///   True if the view of the player and the overlay automap are drawn right after StartFrame,
    ///   under the screens and the HUD that the renderer puts over them; false if D_Display draws
    ///   them on the same screen after the status bar. When true StartFrame has counted the frame
    ///   (HU_DoFPSStuff) and the frame is shown even with -nodraw
    /// </summary>
    function DrawsViewFirst: Boolean;
    /// <summary>
    ///   True if StartFrame and FinishUpdate make the screen wipe (and keep wipegamestate in Doom);
    ///   false if D_Display makes it
    /// </summary>
    function WipesInUpdate: Boolean;
    /// <summary>The page flip or the blit of the frame (I_FinishUpdate of the renderer)</summary>
    procedure FinishUpdate;
    /// <summary>After the change of the view size, before the frame is drawn</summary>
    procedure BeforeFrame;
    /// <summary>A frame without the disk busy patch (no disk access shown)</summary>
    procedure HideDiskBusy;
  end;

implementation

end.
