{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the heads-up display with the OpenGL renderer          }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererHud;

{$I Doom32.inc}

interface

uses
  m_fixed,
  DelphiDoom.Engine.Renderer.Hud.Intf;

type
  /// <summary>
  ///   IEngineRendererHud of the OpenGL renderer: the text of the branches with OPENGL of
  ///   hu_stuff.pas and of TEngineHudDrawer. The widgets are in the coordinates of the screen
  /// </summary>
  TEngineGlRendererHud = class(TInterfacedObject, IEngineRendererHud)
  public
    /// <summary>The width of the screen (V_GetScreenWidth(SCN_FG))</summary>
    function LineWidth: Integer;
    /// <summary>False: the glyphs are in the coordinates of the screen</summary>
    function ScalesGlyphs: Boolean;
    /// <summary>The height of the screen times AY divided by 200</summary>
    function ScaleY(const AY: Integer): Integer;
    /// <summary>AX times the width of the screen divided by 200</summary>
    function ScaleTitleX(const AX: Integer): Integer;
    /// <summary>Draws the frames per second at the top right of the screen; gives 9</summary>
    function DrawFramesPerSecond(const AText: string): Integer;
    /// <summary>Below the view in the 320x200 coordinates; transparent</summary>
    function PlaceDemoProgress(const AProgress: fixed_t; out AX, AY, ALength: Integer): Boolean;
  end;

implementation

uses
  d_delphi,
  doomdef,
  hu_stuff,
  r_draw,
  v_data,
  v_video;

{ TEngineGlRendererHud }

function TEngineGlRendererHud.LineWidth: Integer;
begin
  Result := TVideoRoutines.V_GetScreenWidth(SCN_FG);
end;

function TEngineGlRendererHud.ScalesGlyphs: Boolean;
begin
  Result := False;
end;

function TEngineGlRendererHud.ScaleY(const AY: Integer): Integer;
begin
  Result := TVideoRoutines.V_GetScreenHeight(SCN_FG) * AY div 200;
end;

function TEngineGlRendererHud.ScaleTitleX(const AX: Integer): Integer;
begin
  Result := AX * TVideoRoutines.V_GetScreenWidth(SCN_FG) div 200;
end;

function TEngineGlRendererHud.DrawFramesPerSecond(const AText: string): Integer;
var
  LIndex: Integer;
  LX: Integer;
  LY: Integer;
  LGlyph: Integer;
begin
  LX := TVideoRoutines.V_GetScreenWidth(SCN_FG) - 9;
  LY := 1;
  for LIndex := Length(AText) downto 1 do
  begin
    if AText[LIndex] <> ' ' then
    begin
      LGlyph := Ord(TDelphiRoutines.toupper(AText[LIndex])) - Ord(HU_FONTSTART);
      TVideoRoutines.V_DrawPatch(LX, LY, SCN_FG, THudRoutines.hu_font[LGlyph], false);
      LX := LX - 8;
    end
    else
      LX := LX - 4;
  end;
  Result := 9;
end;

function TEngineGlRendererHud.PlaceDemoProgress(const AProgress: fixed_t; out AX, AY, ALength: Integer): Boolean;
begin
  AX := TRendererDraw.viewwindowx * 320 div TGameDefState.SCREENWIDTH;
  AY := (TRendererDraw.viewwindowy + TRendererDraw.viewheight) * 200 div TGameDefState.SCREENHEIGHT;
  ALength := Round(AProgress * TRendererDraw.viewwidth / TGameDefState.SCREENWIDTH * 320 / FRACUNIT);
  Result := True;
end;

end.
