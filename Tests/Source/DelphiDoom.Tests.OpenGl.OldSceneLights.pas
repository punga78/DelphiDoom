{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL scene - the old text of the dynamic lights  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldSceneLights;

// The text of gld_DrawDLight, gld_SortDlights and gld_DrawDLights of gl_render.pas as it was before
// TEngineGlSceneLightSorter and TEngineGlSceneLightPainter (commit 107c7c4b4, Libs\OpenGl\Legacy\gl_render.pas),
// copied as it was: only the names, and inv_yaw that was a global of gl_render and here is a parameter.

interface

uses
  d_delphi,
  r_dynlights;

procedure OldSortDlights;

procedure OldDrawDLights(const AInverseYaw: float);

implementation

uses
  dglOpenGL,
  r_lights;

const
  COS16TABLE: array[0..16] of float = (
    1.0000000000,
    0.9238795042,
    0.7071067691,
    0.3826834261,
   -0.0000000000,
   -0.3826834261,
   -0.7071067691,
   -0.9238795042,
   -1.0000000000,
   -0.9238795042,
   -0.7071067691,
   -0.3826834261,
    0.0000000000,
    0.3826834261,
    0.7071067691,
    0.9238795042,
    1.0000000000
   );

  SIN16TABLE: array[0..16] of float = (
    0.0000000000,
    0.3826834261,
    0.7071067691,
    0.9238795042,
    1.0000000000,
    0.9238795042,
    0.7071067691,
    0.3826834261,
   -0.0000000000,
   -0.3826834261,
   -0.7071067691,
   -0.9238795042,
   -1.0000000000,
   -0.9238795042,
   -0.7071067691,
   -0.3826834261,
    0.0000000000
   );

procedure gld_DrawDLight(const APdls: Pdlsortitem_t; const AInv_yaw: float);
var
  LI: integer;
  LSz: float;
begin
  glPushMatrix;
  glTranslatef(APdls.x, APdls.y, APdls.z);
  glRotatef(AInv_yaw, 0.0, 1.0, 0.0);

  LSz := APdls.l.radius;
//  if GL_CheckVisibility(pdls.x, pdls.y, pdls.z, 2 * sz) then
  begin
    glBegin(GL_TRIANGLE_FAN);
      glColor4f(APdls.l.r * 0.2, APdls.l.g * 0.2, APdls.l.b * 0.2, 0.1);
      glVertex3f(0.0, 0.0, 0.05);
      glColor4f(0.0, 0.0, 0.0, 0.1);
      for LI := 0 to 16 do
        glVertex3f(LSz * COS16TABLE[LI], LSz * SIN16TABLE[LI], 0.05);
    glEnd;
  end;

  glPopMatrix;
end;

procedure OldSortDlights;

  procedure qsort(AL, AR: Integer);
  var
    LI, LJ: Integer;
    LTmp: dlsortitem_t;
    LSquaredist: float;
  begin
    repeat
      LI := AL;
      LJ := AR;
      LSquaredist := TRendererDynLights.dlbuffer[(AL + AR) shr 1].squaredist;
      repeat
        while TRendererDynLights.dlbuffer[LI].squaredist < LSquaredist do
          inc(LI);
        while TRendererDynLights.dlbuffer[LJ].squaredist > LSquaredist do
          dec(LJ);
        if LI <= LJ then
        begin
          LTmp := TRendererDynLights.dlbuffer[LI];
          TRendererDynLights.dlbuffer[LI] := TRendererDynLights.dlbuffer[LJ];
          TRendererDynLights.dlbuffer[LJ] := LTmp;
          inc(LI);
          dec(LJ);
        end;
      until LI > LJ;
      if AL < LJ then
        qsort(AL, LJ);
      AL := LI;
    until LI >= AR;
  end;

begin
  if TRendererDynLights.numdlitems > 0 then
    qsort(0, TRendererDynLights.numdlitems - 1);
end;

procedure OldDrawDLights(const AInverseYaw: float);
var
  LPdls: Pdlsortitem_t;
  LLastitem: dlsortitem_t;
begin
  if not TRendererLights.uselightboost then
    exit;

  if TRendererDynLights.numdlitems = 0 then
    exit;

  glMatrixMode(GL_MODELVIEW);
  glDepthMask(False);
  glDisable(GL_TEXTURE_2D);
  glDisable(GL_ALPHA_TEST);
  glBlendFunc(GL_ONE, GL_ONE);

  FillChar(LLastitem, SizeOf(dlsortitem_t), 0);
  // Draw each light in order
  LPdls := @TRendererDynLights.dlbuffer[TRendererDynLights.numdlitems];
  while NativeInt(LPdls) <> NativeInt(TRendererDynLights.dlbuffer) do
  begin
    dec(LPdls);
    if (LPdls.l <> LLastitem.l) or
       (LPdls.x <> LLastitem.x) or
       (LPdls.y <> LLastitem.y) or
       (LPdls.z <> LLastitem.z) then
    begin
      gld_DrawDLight(LPdls, AInverseYaw);
      LLastitem := LPdls^;
    end;
  end;

  glDepthMask(True);
  glEnable(GL_TEXTURE_2D);
  glEnable(GL_ALPHA_TEST);
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

end;

end.
