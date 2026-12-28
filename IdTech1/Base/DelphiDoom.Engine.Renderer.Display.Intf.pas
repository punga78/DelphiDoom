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
  ///   d_main.pas (issue #252, slice 3): the blit of the frame, the drawing routines after a change
  ///   of usemultithread, the disk busy patch. Tepid: once per frame, never per column or pixel
  /// </summary>
  IEngineRendererDisplay = interface
    ['{6A2D8E14-9B73-4C05-B1F8-2E47D0A9C3B6}']
    /// <summary>The page flip or the blit of the frame (I_FinishUpdate of the renderer)</summary>
    procedure FinishUpdate;
    /// <summary>After the change of the view size, before the frame is drawn</summary>
    procedure BeforeFrame;
    /// <summary>A frame without the disk busy patch (no disk access shown)</summary>
    procedure HideDiskBusy;
  end;

implementation

end.
