{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of gl_tex for the per-game OpenGL scene tests          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\gl_tex.pas in DelphiDoom.Tests.OpenGl.<Game> only: the sizes the
// driver gives, the texture filter (a variable the test reads) and the calls the initializer makes, as
// lines of EventLog.
unit gl_tex;

{$I Doom32.inc}

interface

uses
  gl_defs;

var
  /// <summary>The filter gld_GetCurrTexFiltering gives</summary>
  ShimTexFilter: gl_filter_t = FLT_LINEAR;

/// <summary>The texture gld_RegisterPatch and gld_RegisterFlat give (nil: the lump has no texture)</summary>
  ShimTexture: PGLTexture = nil;

procedure gld_InitPalettedTextures;
function gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean = true): PGLTexture;
procedure gld_BindPatch(AGltexture: PGLTexture; ACm: integer);
function gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture;
procedure gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer);
function gld_GetCurrTexFiltering: gl_filter_t;
procedure gld_SetCurrTexFiltering(const AFlt: gl_filter_t);

type
  /// <summary>The class of the real unit: its methods call the free routines of the shim</summary>
  TGlTextureRoutines = class sealed
  public
    // writable typed constants: initialized data, as the former variables
{$WRITEABLECONST ON}
    const
      last_cm: integer = -1;
{$WRITEABLECONST OFF}
    class var
      gld_max_texturesize: integer;
      gld_max_texturesize3d: integer;
      last_gltexture: PGLTexture;
  public
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_InitPalettedTextures; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class function gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean = true): PGLTexture; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_BindPatch(AGltexture: PGLTexture; ACm: integer); static;
    /// <summary>Calls the shim routine of the same name</summary>
    class function gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer); static;
    /// <summary>Calls the shim routine of the same name</summary>
    class function gld_GetCurrTexFiltering: gl_filter_t; static;
    /// <summary>Calls the shim routine of the same name</summary>
    class procedure gld_SetCurrTexFiltering(const AFlt: gl_filter_t); static;
  end;

implementation

uses
  System.SysUtils,
  d_delphi;

function gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean): PGLTexture;
begin
  ShimEvent('gld_RegisterPatch ' + IntToStr(ALump) + ' ' + IntToStr(ACm) + ' ' + BoolToStr(AUnload, True));
  Result := ShimTexture;
end;

procedure gld_BindPatch(AGltexture: PGLTexture; ACm: integer);
begin
  ShimEvent('gld_BindPatch ' + BoolToStr(Assigned(AGltexture), True) + ' ' + IntToStr(ACm));
end;

function gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture;
begin
  ShimEvent('gld_RegisterFlat ' + IntToStr(ALump) + ' ' + BoolToStr(AMipmap, True) + ' ' + IntToStr(AFlat));
  Result := ShimTexture;
end;

procedure gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer);
begin
  ShimEvent('gld_BindFlat ' + BoolToStr(Assigned(AGltexture), True) + ' ' + IntToStr(ARipple));
end;

procedure gld_InitPalettedTextures;
begin
  ShimEvent('gld_InitPalettedTextures');
end;

function gld_GetCurrTexFiltering: gl_filter_t;
begin
  ShimEvent('gld_GetCurrTexFiltering');
  Result := ShimTexFilter;
end;

procedure gld_SetCurrTexFiltering(const AFlt: gl_filter_t);
begin
  ShimEvent('gld_SetCurrTexFiltering ' + gl_tex_filters[Ord(AFlt)]);
end;

class procedure TGlTextureRoutines.gld_InitPalettedTextures;
begin
  gl_tex.gld_InitPalettedTextures;
end;

class function TGlTextureRoutines.gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean): PGLTexture;
begin
  Result := gl_tex.gld_RegisterPatch(ALump, ACm, AUnload);
end;

class procedure TGlTextureRoutines.gld_BindPatch(AGltexture: PGLTexture; ACm: integer);
begin
  gl_tex.gld_BindPatch(AGltexture, ACm);
end;

class function TGlTextureRoutines.gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture;
begin
  Result := gl_tex.gld_RegisterFlat(ALump, AMipmap, AFlat);
end;

class procedure TGlTextureRoutines.gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer);
begin
  gl_tex.gld_BindFlat(AGltexture, ARipple);
end;

class function TGlTextureRoutines.gld_GetCurrTexFiltering: gl_filter_t;
begin
  Result := gl_tex.gld_GetCurrTexFiltering;
end;

class procedure TGlTextureRoutines.gld_SetCurrTexFiltering(const AFlt: gl_filter_t);
begin
  gl_tex.gld_SetCurrTexFiltering(AFlt);
end;

end.
