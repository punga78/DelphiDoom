{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the blanking of the view before it is drawn            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.ViewBlank.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The HOM detection and -blancbeforerender of the four d_main.pas (issue #252, slice 3): only
  ///   the software renderer can leave parts of the view undrawn. At most one call per frame
  /// </summary>
  IEngineRendererViewBlank = interface
    ['{8C1E5A72-3D9B-4F06-A4C8-2B7E6D51F930}']
    /// <summary>Reads -blancbeforerender (D_DoomMain)</summary>
    procedure ReadParameters;
    /// <summary>Adds the console command of the HOM detection, tnthom or hom (D_DoomMain)</summary>
    procedure AddCommands;
    /// <summary>
    ///   Blanks the view before D_RenderPlayerView draws it: black and red in turn with the HOM
    ///   detection, black with -blancbeforerender
    /// </summary>
    procedure BeforePlayerView;
  end;

implementation

end.
