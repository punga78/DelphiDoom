{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the spectre effect with the software renderer          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Fuzz;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Fuzz.Intf;

type
  /// <summary>
  ///   IEngineRendererFuzz of the software renderer: the text of the branches without OPENGL of the renderer
  ///   rules of Doom, Heretic and Hexen. Only the projects of those games compile this unit (r_col_fz of
  ///   Strife has no R_InitFuzzTable)
  /// </summary>
  TEngineRendererFuzz = class(TInterfacedObject, IEngineRendererFuzz)
  public
    /// <summary>TRendererColFzDrawers.R_InitFuzzTable</summary>
    procedure InitFuzzTable;
    /// <summary>TRendererMain.R_SetRenderingFunctions</summary>
    procedure FuzzEffectChanged;
  end;

implementation

uses
  r_col_fz,
  r_main;

{ TEngineRendererFuzz }

procedure TEngineRendererFuzz.InitFuzzTable;
begin
  TRendererColFzDrawers.R_InitFuzzTable;
end;

procedure TEngineRendererFuzz.FuzzEffectChanged;
begin
  TRendererMain.R_SetRenderingFunctions;
end;

end.
