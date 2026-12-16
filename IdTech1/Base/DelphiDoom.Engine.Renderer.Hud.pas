{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the heads-up display with the software renderer       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Hud;

{$I Doom32.inc}

interface

uses
  m_fixed,
  DelphiDoom.Engine.Renderer.Hud.Intf;

type
  /// <summary>
  ///   IEngineRendererHud of the software renderer: the text of the branches without OPENGL of
  ///   hu_stuff.pas and of TEngineHudDrawer. The widgets are in the 320x200 coordinates
  /// </summary>
  TEngineRendererHud = class(TInterfacedObject, IEngineRendererHud)
  public
    /// <summary>320</summary>
    function LineWidth: Integer;
    /// <summary>True: V_DrawPatch scales the glyphs</summary>
    function ScalesGlyphs: Boolean;
    /// <summary>AY</summary>
    function ScaleY(const AY: Integer): Integer;
    /// <summary>AX</summary>
    function ScaleTitleX(const AX: Integer): Integer;
    /// <summary>
    ///   Draws the frames per second at the top right of the view (of the screen with the full
    ///   automap); gives 0
    /// </summary>
    function DrawFramesPerSecond(const AText: string): Integer;
    /// <summary>Below the view, as long as the view times the progress; not transparent</summary>
    function PlaceDemoProgress(const AProgress: fixed_t; out AX, AY, ALength: Integer): Boolean;
  end;

implementation

uses
  d_delphi,
  doomdef,
  am_map,
  hu_stuff,
  r_draw,
  v_data,
  v_video;

{ TEngineRendererHud }

function TEngineRendererHud.LineWidth: Integer;
begin
  Result := 320;
end;

function TEngineRendererHud.ScalesGlyphs: Boolean;
begin
  Result := True;
end;

function TEngineRendererHud.ScaleY(const AY: Integer): Integer;
begin
  Result := AY;
end;

function TEngineRendererHud.ScaleTitleX(const AX: Integer): Integer;
begin
  Result := AX;
end;

function TEngineRendererHud.DrawFramesPerSecond(const AText: string): Integer;
var
  LIndex: Integer;
  LX: Integer;
  LY: Integer;
  LGlyph: Integer;
begin
  if TAutomapRoutines.amstate = am_only then
  begin
    LX := 311;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    LY := 0;
{$ELSE}
    LY := 1;
{$ENDIF}
  end
  else
  begin
    LX := (TRendererDraw.viewwindowx + TRendererDraw.viewwidth) * 320 div TGameDefState.SCREENWIDTH - 9;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    LY := TRendererDraw.viewwindowy * 200 div TGameDefState.SCREENHEIGHT;
{$ELSE}
    LY := TRendererDraw.viewwindowy * 200 div TGameDefState.SCREENHEIGHT + 1;
{$ENDIF}
  end;
  for LIndex := Length(AText) downto 1 do
  begin
    if AText[LIndex] <> ' ' then
    begin
      LGlyph := Ord(TDelphiRoutines.toupper(AText[LIndex])) - Ord(HU_FONTSTART);
      TVideoRoutines.V_DrawPatch(LX, LY, SCN_FG, THudRoutines.hu_font[LGlyph], true);
      LX := LX - 8;
    end
    else
      LX := LX - 4;
  end;
  Result := 0;
end;

function TEngineRendererHud.PlaceDemoProgress(const AProgress: fixed_t; out AX, AY, ALength: Integer): Boolean;
begin
  AX := TRendererDraw.viewwindowx;
  AY := TRendererDraw.viewwindowy + TRendererDraw.viewheight;
  ALength := AProgress * TRendererDraw.viewwidth div FRACUNIT;
  Result := False;
end;

end.
