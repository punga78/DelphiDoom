{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the spectre effect with the OpenGL renderer            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererFuzz;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Fuzz.Intf;

type
  /// <summary>
  ///   IEngineRendererFuzz of the OpenGL renderer: the branches with OPENGL of the renderer rules of Doom,
  ///   Heretic and Hexen, that were empty
  /// </summary>
  TEngineGlRendererFuzz = class(TInterfacedObject, IEngineRendererFuzz)
  public
    /// <summary>Nothing: OpenGL has no column drawers and no table of the offsets</summary>
    procedure InitFuzzTable;
    /// <summary>Nothing: OpenGL draws the spectres with its own routines</summary>
    procedure FuzzEffectChanged;
  end;

implementation

{ TEngineGlRendererFuzz }

procedure TEngineGlRendererFuzz.InitFuzzTable;
begin
  // nothing: the branch with OPENGL of InitFuzzTable was empty
end;

procedure TEngineGlRendererFuzz.FuzzEffectChanged;
begin
  // nothing: the console command did not call R_SetRenderingFunctions in OpenGL
end;

end.
