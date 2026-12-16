{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the palette of the display with the software renderer  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Palette;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Renderer.Palette.Intf;

type
  /// <summary>
  ///   IEngineRendererPalette of the software renderer: the text of the branches without OPENGL of
  ///   the callers (i_video.pas and r_hires.pas)
  /// </summary>
  TEngineRendererPalette = class(TInterfacedObject, IEngineRendererPalette)
  public
    /// <summary>I_SetPalette of i_video</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>R_SetPalette of r_hires</summary>
    procedure SelectPalette(const AIndex: Integer);
  end;

implementation

uses
  i_video,
  r_hires;

{ TEngineRendererPalette }

procedure TEngineRendererPalette.SetPalette(const APalette: PByteArray);
begin
  TVideoOutputRoutines.I_SetPalette(APalette);
end;

procedure TEngineRendererPalette.SelectPalette(const AIndex: Integer);
begin
  TRendererHires.R_SetPalette(AIndex);
end;

end.
