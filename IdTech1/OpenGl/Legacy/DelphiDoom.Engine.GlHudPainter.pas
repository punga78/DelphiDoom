//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - the 2D pieces the OpenGL games draw with textures (patches, background, weapon)
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.GlHudPainter;

interface

uses
  d_delphi,
  r_defs;

type
  /// <summary>
  ///   The 2D pieces the OpenGL games draw as textured quads: a patch of the WAD at a screen position (the
  ///   automap marks), the flat behind the view window, the frame of the view window and the weapon of the
  ///   player (it was gld_DrawNumPatch, gld_DrawBackground, gld_DrawBackgroundFrame and gld_DrawWeapon of
  ///   gl_render.pas)
  /// </summary>
  /// <remarks>Static methods, no state: the texture bound and the blend are the ones of OpenGL and gl_tex</remarks>
  TEngineGlHudPainter = class sealed
  strict private
    class function ScaleX(const AX: Integer; const AFlags: Integer): float; static;
    class function ScaleY(const AY: Integer; const AFlags: Integer): float; static;
  public
    /// <summary>A patch of the WAD with its offsets, stretched to the screen, flipped or zoomed as the flags say</summary>
    class procedure DrawNumPatch(const AX, AY: Integer; const ALump: Integer; const AColorMap: Integer;
      const AFlags: Integer; const AZoomX: float = 1.0; const AZoomY: float = 1.0); static;
    /// <summary>The flat of the name over the whole screen (the part over the status bar in Doom)</summary>
    class procedure DrawBackground(const AName: string); static;
    /// <summary>The grey line around the view window, when it does not fill the screen</summary>
    class procedure DrawBackgroundFrame; static;
    /// <summary>The weapon sprite of the player lit, translucent or as a spectre as the player is</summary>
    class procedure DrawWeapon(const AWeaponLump: Integer; const AVisSprite: Pvissprite_t;
      const ALightLevel: Integer); static;
  end;

implementation

uses
  dglOpenGL,
  doomdef,
  d_player,
  doomstat,
  info_h,
  m_fixed,
  p_mobj_h,
  v_video,
  w_wad,
  r_main,
  r_draw,
  r_data,
  r_things,
  r_renderstyle,
{$IFDEF DOOM}
  st_stuff,
{$ENDIF}
  gl_types,
  gl_defs,
  gl_tex,
  gl_render;

{ TEngineGlHudPainter }

class function TEngineGlHudPainter.ScaleX(const AX: Integer; const AFlags: Integer): float;
begin
  if AFlags and VPT_STRETCH <> 0 then
    Result := AX * TGameDefState.SCREENWIDTH / 320.0
  else
    Result := AX;
end;

class function TEngineGlHudPainter.ScaleY(const AY: Integer; const AFlags: Integer): float;
begin
  if AFlags and VPT_STRETCH <> 0 then
    Result := AY * TGameDefState.SCREENHEIGHT / 200.0
  else
    Result := AY;
end;

class procedure TEngineGlHudPainter.DrawNumPatch(const AX, AY: Integer; const ALump: Integer;
  const AColorMap: Integer; const AFlags: Integer; const AZoomX: float; const AZoomY: float);
var
  LGltexture: PGLTexture;
  LFU1, LFU2, LFV1, LFV2: float;
  LWidth, LHeight: float;
  LXpos, LYpos: float;
  LDx, LDy: float;
begin
  if AFlags and VPT_TRANS <> 0 then
  begin
    LGltexture := TGlTextureRoutines.gld_RegisterPatch(ALump, AColorMap, AFlags and VPT_NOUNLOAD = 0);
    TGlTextureRoutines.gld_BindPatch(LGltexture, AColorMap);
  end
  else
  begin
    LGltexture := TGlTextureRoutines.gld_RegisterPatch(ALump, Ord(CR_DEFAULT), AFlags and VPT_NOUNLOAD = 0);
    TGlTextureRoutines.gld_BindPatch(LGltexture, Ord(CR_DEFAULT));
  end;
  if not Assigned(LGltexture) then
    exit;
  LFV1 := 0.0;
  LFV2 := LGltexture.height / LGltexture.tex_height;
  if AFlags and VPT_FLIP <> 0 then
  begin
    LFU1 := LGltexture.width / LGltexture.tex_width;
    LFU2 := 0.0;
  end
  else
  begin
    LFU1 := 0.0;
    LFU2 := LGltexture.width / LGltexture.tex_width;
  end;
  LXpos := ScaleX(AX - LGltexture.leftoffset, AFlags);
  LYpos := ScaleY(AY - LGltexture.topoffset, AFlags);
  LWidth := ScaleX(LGltexture.realtexwidth, AFlags);
  LHeight := ScaleY(LGltexture.realtexheight, AFlags);
  if (AZoomX <> 1.0) or (AZoomY <> 1.0) then
  begin
    LDx := LWidth * AZoomX - LWidth;
    LDy := LHeight * AZoomY - LHeight;
    LXpos := LXpos - LDx / 2;
    LYpos := LYpos - LDy / 2;
    LWidth := LWidth + LDx;
    LHeight := LHeight + LDy;
  end;

  glBegin(GL_TRIANGLE_STRIP);
    glTexCoord2f(LFU1, LFV1);
    glVertex2f(LXpos, LYpos);
    glTexCoord2f(LFU1, LFV2);
    glVertex2f(LXpos, LYpos + LHeight);
    glTexCoord2f(LFU2, LFV1);
    glVertex2f(LXpos + LWidth, LYpos);
    glTexCoord2f(LFU2, LFV2);
    glVertex2f(LXpos + LWidth, LYpos + LHeight);
  glEnd;
end;

class procedure TEngineGlHudPainter.DrawBackground(const AName: string);
var
  LGltexture: PGLTexture;
  LFU1, LFU2, LFV1, LFV2: float;
  LWidth, LHeight: float;
{$IFDEF DOOM}
  LSbar: Integer;
{$ENDIF}
begin
  LGltexture := TGlTextureRoutines.gld_RegisterFlat(TWadRoutines.W_GetNumForName(AName), false, -1);
  TGlTextureRoutines.gld_BindFlat(LGltexture, -1);
  if not Assigned(LGltexture) then
    exit;
  LFU1 := 0;
  LFV1 := 0;
  LFU2 := 320 / LGltexture.realtexwidth;
{$IFDEF DOOM}
  if TVideoRoutines.statusbarstretch then
    LSbar := 0
  else
    LSbar := ST_HEIGHT;
{$ENDIF}
  LFV2 := (200
{$IFDEF DOOM} - LSbar
{$ENDIF}) / LGltexture.realtexheight;
  LWidth := TGameDefState.SCREENWIDTH;
  LHeight := TGameDefState.SCREENHEIGHT
{$IFDEF DOOM} - LSbar * TGameDefState.SCREENHEIGHT / 200
{$ENDIF};

  glBegin(GL_TRIANGLE_STRIP);
    glTexCoord2f(LFU1, LFV1);
    glVertex2f(0.0, 0.0);
    glTexCoord2f(LFU1, LFV2);
    glVertex2f(0.0, LHeight);
    glTexCoord2f(LFU2, LFV1);
    glVertex2f(LWidth, 0);
    glTexCoord2f(LFU2, LFV2);
    glVertex2f(LWidth, LHeight);
  glEnd;
end;

class procedure TEngineGlHudPainter.DrawBackgroundFrame;
var
  LX1, LX2, LY1, LY2: integer;
begin
  if (TRendererDraw.viewwindowx <= 0) and (TRendererDraw.viewwindowy <= 0) then
    Exit;

  LX1 := TRendererDraw.viewwindowx - 1;
  LX2 := LX1 + TRendererDraw.viewwidth + 2;
  LY1 := TRendererDraw.viewwindowy - 1;
  LY2 := LY1 + TRendererDraw.viewheight + 2;

  glDisable(GL_TEXTURE_2D);

  glColor4f(0.5, 0.5, 0.5, 1.0);
  glBegin(GL_LINE_STRIP);
    glVertex2i(LX1, LY1);
    glVertex2i(LX2, LY1);
    glVertex2i(LX2, LY2);
    glVertex2i(LX1, LY2);
    glVertex2i(LX1, LY1);
  glEnd;

  glEnable(GL_TEXTURE_2D);
end;

class procedure TEngineGlHudPainter.DrawWeapon(const AWeaponLump: Integer; const AVisSprite: Pvissprite_t;
  const ALightLevel: Integer);
var
  LGltexture: PGLTexture;
  LFU1, LFU2, LFV1, LFV2: float;
  LX1, LY1, LX2, LY2: integer;
  LScale: float;
  LLight: float;
  LRestoreblend: boolean;
begin
  LGltexture := TGlTextureRoutines.gld_RegisterPatch(TRendererData.firstspritelump + AWeaponLump, Ord(CR_DEFAULT));
  if not Assigned(LGltexture) then
    exit;
  TGlTextureRoutines.gld_BindPatch(LGltexture, Ord(CR_DEFAULT));
  LFU1 := 0.0;
  LFV1 := 0.0;
  LFU2 := LGltexture.width / LGltexture.tex_width;
  LFV2 := LGltexture.height / LGltexture.tex_height;
  LX1 := TRendererDraw.viewwindowx + AVisSprite.x1;
  LX2 := TRendererDraw.viewwindowx + AVisSprite.x2;
  LScale := AVisSprite.scale / FRACUNIT;
  LY1 := TRendererDraw.viewwindowy + TRendererMain.centery - round((AVisSprite.texturemid / FRACUNIT) * LScale);
  LY2 := LY1 + round(LGltexture.realtexheight * LScale) + 1;
  LLight := TGlRenderRoutines.gld_CalcLightLevel(ALightLevel);

// JVAL??  viewplayer.mo.renderstyle = mrs_translucent
  if TRendererMain.viewplayer.mo.flags and MF_SHADOW <> 0 then
  begin
    glBlendFunc(GL_DST_COLOR, GL_ONE_MINUS_SRC_ALPHA);
    glAlphaFunc(GL_GEQUAL, 0.1);
    glColor4f(0.2, 0.2, 0.2, 0.33);
    LRestoreblend := true;
  end
  else
  begin
    if (TRendererMain.viewplayer.mo.flags_ex and MF_EX_TRANSPARENT <> 0) or
       (TRendererMain.viewplayer.mo.renderstyle = mrs_translucent) then
    begin
      TGlRenderRoutines.gld_StaticLightAlpha(LLight, TGlDefsState.tran_filter_pct / 100.0);
      LRestoreblend := true;
    end
    else
    begin
      TGlRenderRoutines.gld_StaticLight(LLight);
      LRestoreblend := false;
    end;
  end;
  glBegin(GL_TRIANGLE_STRIP);
    glTexCoord2f(LFU1, LFV1);
    glVertex2f(LX1, LY1);
    glTexCoord2f(LFU1, LFV2);
    glVertex2f(LX1, LY2);
    glTexCoord2f(LFU2, LFV1);
    glVertex2f(LX2, LY1);
    glTexCoord2f(LFU2, LFV2);
    glVertex2f(LX2, LY2);
  glEnd;
  if LRestoreblend then
  begin
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
    glAlphaFunc(GL_GEQUAL, 0.5);
  end;
  glColor3f(1.0, 1.0, 1.0);
end;

end.
