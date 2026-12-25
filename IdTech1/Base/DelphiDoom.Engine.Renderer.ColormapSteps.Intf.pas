{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the custom colormaps ask the renderer             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.ColormapSteps.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_diher;

type
  /// <summary>
  ///   The part of the custom colormaps (r_colormaps and TRendererCustomColormapRules, Doom and Strife)
  ///   that depends on the renderer of the program (issue #252, slice 5). Cold: once per custom
  ///   colormap when the WADs are loaded, and when the colormap of the view changes
  /// </summary>
  IEngineRendererColormapSteps = interface
    ['{C41E7A58-9D23-4B6F-A0E2-58B3F1D7C964}']
    /// <summary>A colormap has become the current one (TRendererData.colormaps)</summary>
    procedure ColormapChanged;
    /// <summary>
    ///   What a custom colormap keeps of its palette APalette (256 colours): the dither table
    ///   ADiherTable or the colour and the density of the fog
    /// </summary>
    procedure PrepareCustomColormap(const APalette: PLongWordArray; const ADiherTable: Pdihertable_t;
      var AFogRed, AFogGreen, AFogBlue, AFogDensity: float);
  end;

implementation

end.
