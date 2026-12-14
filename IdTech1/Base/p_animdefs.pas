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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  The animations of ANIMDEFS played at every tic (TEngineAnimDefsLoader reads the lump)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_animdefs;
{$I Doom32.inc}

interface

uses
  d_delphi;

//==============================================================================
//
// P_AnimateSurfaces
//
//==============================================================================
procedure P_AnimateSurfaces;

const
  MAX_ANIM_DEFS = 128;
  MAX_FRAME_DEFS = 512;
  ANIM_FLAT = 0;
  ANIM_TEXTURE = 1;

// TYPES -------------------------------------------------------------------

type
  frameDef_t = record // stile-ok: S05, S06 record storico del motore
    index: integer;
    tics: integer;
  end;
  PframeDef_t = ^frameDef_t;

  animDef_t = record // stile-ok: S05, S06 record storico del motore
    _type: integer;
    index: integer;
    tics: integer;
    currentFrameDef: integer;
    startFrameDef: integer;
    endFrameDef: integer;
  end;
  PanimDef_t = ^animDef_t;

// The animations of ANIMDEFS: TEngineAnimDefsLoader writes them at the start, P_AnimateSurfaces
// plays them at every tic

type
  /// <summary>
  ///   The routines of the unit p_animdefs as static methods with the names of the old free routines (issue #266): no virtual
  ///   call and no interface. The old names stay in the interface as delegates
  /// </summary>
  TAnimDefsRoutines = class sealed // stile-ok: S05 la unit tiene i record storici
  public
    class var
      animatedflatslist: TDNumberList;
      animatedtextureslist: TDNumberList;
      AnimDefs: array[0..MAX_ANIM_DEFS - 1] of animDef_t;
      FrameDefs: array[0..MAX_FRAME_DEFS - 1] of frameDef_t;
      AnimDefCount: integer;
  public
    /// <summary>Plays one tic of the animated flats and textures of ANIMDEFS</summary>
    class procedure P_AnimateSurfaces; static;
  end;

implementation

uses
  m_rnd,
  r_data;

//==========================================================================
//
// P_AnimateSurfaces
//
//==========================================================================
//
//==============================================================================
class procedure TAnimDefsRoutines.P_AnimateSurfaces;
var
  LIndex: integer;
  LAnim: PanimDef_t;
begin
  // Animate flats and textures
  for LIndex := 0 to TAnimDefsRoutines.AnimDefCount - 1 do
  begin
    LAnim := @TAnimDefsRoutines.AnimDefs[LIndex];
    dec(LAnim.tics);
    if LAnim.tics = 0 then
    begin
      if LAnim.currentFrameDef = LAnim.endFrameDef then
        LAnim.currentFrameDef := LAnim.startFrameDef
      else
        inc(LAnim.currentFrameDef);
      LAnim.tics := TAnimDefsRoutines.FrameDefs[LAnim.currentFrameDef].tics;
      if LAnim.tics > 255 then
      begin // Random tics
        LAnim.tics := TDelphiRoutines._SHR(LAnim.tics, 16) + TEngineRandomRoutines.P_Random mod TDelphiRoutines._SHR(LAnim.tics and $ff00, 8);
      end;
      if LAnim._type = ANIM_FLAT then
      begin
        TRendererData.flats[LAnim.index].translation := TAnimDefsRoutines.FrameDefs[LAnim.currentFrameDef].index; // JVAL SOS
      end
      else
      begin // Texture
        TRendererData.texturetranslation[LAnim.index] := TAnimDefsRoutines.FrameDefs[LAnim.currentFrameDef].index;
      end;
    end;
  end;

end;

procedure P_AnimateSurfaces;
begin
  TAnimDefsRoutines.P_AnimateSurfaces;
end;

end.
