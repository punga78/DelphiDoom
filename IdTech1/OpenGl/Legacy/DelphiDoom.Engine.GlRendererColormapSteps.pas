{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the custom colormaps with the OpenGL renderer          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererColormapSteps;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_diher,
  DelphiDoom.Engine.Renderer.ColormapSteps.Intf;

type
  /// <summary>
  ///   IEngineRendererColormapSteps of the OpenGL renderer: the text of the branches with OPENGL of
  ///   r_colormaps and TRendererCustomColormapRules. A custom colormap keeps the colour of its fog;
  ///   only the projects of Doom and Strife compile this unit
  /// </summary>
  TEngineGlRendererColormapSteps = class(TInterfacedObject, IEngineRendererColormapSteps)
  public
    /// <summary>Nothing: OpenGL has no palette of the colormap</summary>
    procedure ColormapChanged;
    /// <summary>R_GetColormapFogColors: the dither table is not touched</summary>
    procedure PrepareCustomColormap(const APalette: PLongWordArray; const ADiherTable: Pdihertable_t;
      var AFogRed, AFogGreen, AFogBlue, AFogDensity: float);
  end;

implementation

{ TEngineGlRendererColormapSteps }

procedure TEngineGlRendererColormapSteps.ColormapChanged;
begin
end;

procedure TEngineGlRendererColormapSteps.PrepareCustomColormap(const APalette: PLongWordArray;
  const ADiherTable: Pdihertable_t; var AFogRed, AFogGreen, AFogBlue, AFogDensity: float);
begin
  TRendererDiher.R_GetColormapFogColors(AFogRed, AFogGreen, AFogBlue, AFogDensity, APalette);
end;

end.
