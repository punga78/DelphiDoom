{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the palette of the display with the OpenGL renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererPalette;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Renderer.Palette.Intf;

type
  /// <summary>
  ///   IEngineRendererPalette of the OpenGL renderer: the text of the branches with OPENGL of the
  ///   callers (gl_main.pas and gl_render.pas)
  /// </summary>
  TEngineGlRendererPalette = class(TInterfacedObject, IEngineRendererPalette)
  public
    /// <summary>I_SetPalette of gl_main</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>gld_SetPalette of gl_render</summary>
    procedure SelectPalette(const AIndex: Integer);
  end;

implementation

uses
  gl_main,
  gl_render;

{ TEngineGlRendererPalette }

procedure TEngineGlRendererPalette.SetPalette(const APalette: PByteArray);
begin
  TGlMainRoutines.I_SetPalette(APalette);
end;

procedure TEngineGlRendererPalette.SelectPalette(const AIndex: Integer);
begin
  TGlRenderRoutines.gld_SetPalette(AIndex);
end;

end.
