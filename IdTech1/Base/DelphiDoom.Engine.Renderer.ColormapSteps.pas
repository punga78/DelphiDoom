{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the custom colormaps with the software renderer        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.ColormapSteps;

{$I Doom32.inc}

interface

uses
  d_delphi,
  r_diher,
  DelphiDoom.Engine.Renderer.ColormapSteps.Intf;

type
  /// <summary>
  ///   IEngineRendererColormapSteps of the software renderer: the text of the branches without OPENGL
  ///   of r_colormaps and TRendererCustomColormapRules. Only the projects of Doom and Strife compile
  ///   this unit (V_CalcColorMapPalette)
  /// </summary>
  TEngineRendererColormapSteps = class(TInterfacedObject, IEngineRendererColormapSteps)
  public
    /// <summary>V_CalcColorMapPalette</summary>
    procedure ColormapChanged;
    /// <summary>R_CreateDiherTable: the fog is not touched</summary>
    procedure PrepareCustomColormap(const APalette: PLongWordArray; const ADiherTable: Pdihertable_t;
      var AFogRed, AFogGreen, AFogBlue, AFogDensity: float);
  end;

implementation

uses
  v_video;

{ TEngineRendererColormapSteps }

procedure TEngineRendererColormapSteps.ColormapChanged;
begin
  TVideoRoutines.V_CalcColorMapPalette;
end;

procedure TEngineRendererColormapSteps.PrepareCustomColormap(const APalette: PLongWordArray;
  const ADiherTable: Pdihertable_t; var AFogRed, AFogGreen, AFogBlue, AFogDensity: float);
begin
  TRendererDiher.R_CreateDiherTable(ADiherTable, APalette);
end;

end.
