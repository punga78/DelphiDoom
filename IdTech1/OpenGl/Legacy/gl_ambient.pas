//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_ambient;

{$I Doom32.inc}

interface

//==============================================================================
//
// gld_AmbientExecute
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlAmbientRoutines = class sealed
  public
    /// <summary>Loads the ambient light texture</summary>
    class procedure gld_InitAmbient; static;
    /// <summary>Releases the ambient light texture</summary>
    class procedure gld_AmbientDone; static;
  end;


implementation

uses
  d_delphi,
  dglOpenGL,
  doomdef,
  gl_tex,
  DelphiDoom.Engine.Texture.Item;

const
  AMBIENTPRECISION = 8;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TGlAmbientData = class sealed
  public
    class var
      xstep, ystep: float;
      ambient_tex: PTexture;
      tex: GLUint;
  end;

//==============================================================================
//
// gld_InitAmbient
//
//==============================================================================
class procedure TGlAmbientRoutines.gld_InitAmbient;
begin
  TGlAmbientData.xstep := TGameDefState.SCREENWIDTH / (AMBIENTPRECISION - 1);
  TGlAmbientData.ystep := TGameDefState.SCREENHEIGHT / (AMBIENTPRECISION - 1);
  TGlAmbientData.ambient_tex := new(PTexture, Create);
  TGlAmbientData.ambient_tex.ScaleTo(AMBIENTPRECISION, AMBIENTPRECISION);
  TGlAmbientData.ambient_tex.ConvertTo32bit;
  TGlAmbientData.tex := TGlTextureRoutines.gld_LoadExternalTexture(TGlAmbientData.ambient_tex, True, GL_CLAMP);
end;

//==============================================================================
//
// gld_AmbientDone
//
//==============================================================================
class procedure TGlAmbientRoutines.gld_AmbientDone;
begin
  glDeleteTextures(1, @TGlAmbientData.tex);
  if Assigned(TGlAmbientData.ambient_tex) then
    Dispose(TGlAmbientData.ambient_tex, destroy);
end;

end.
