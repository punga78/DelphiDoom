//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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

unit p_anim;
{$I Doom32.inc}

interface

uses
  d_delphi,
  r_defs;

//==============================================================================
//
// P_ForceLightning
//
//==============================================================================
procedure P_ForceLightning(const ATics: integer = 0);

//==============================================================================
//
// P_InitFTAnims
//
//==============================================================================
procedure P_InitFTAnims;

//==============================================================================
//
// P_AnimateSurfaces
//
//==============================================================================
procedure P_AnimateSurfaces;

//==============================================================================
//
// P_InitLightning
//
//==============================================================================
procedure P_InitLightning;

const
  MAXLINEANIMS = 1024; // JVAL original was 64

type
  /// <summary>
  ///   The animations and the lightning of Hexen as static methods with the names of the old free routines (issue #266):
  ///   no virtual call and no interface. The old names stay in the interface as delegates
  /// </summary>
  THexenAnimationRoutines = class sealed
  public
    class var
      numlinespecials: smallint;
      linespeciallist: array[0..MAXLINEANIMS - 1] of Pline_t;
      animatedflatslist: TDNumberList;
      animatedtextureslist: TDNumberList;
  strict private
    /// <summary>Plays one tic of a lightning flash</summary>
    class procedure P_LightningFlash; static;
  public
    /// <summary>Plays one tic of the animations, scrollers, skies and lightning</summary>
    class procedure P_AnimateSurfaces; static;
    /// <summary>Makes the next lightning flash happen after ATics tics</summary>
    class procedure P_ForceLightning(const ATics: integer = 0); static;
    /// <summary>Prepares the lightning of the level</summary>
    class procedure P_InitLightning; static;
    /// <summary>Reads the flat and texture animations of ANIMDEFS</summary>
    class procedure P_InitFTAnims; static;
    /// <summary>Creates the lists of the animated pictures</summary>
    class procedure P_InitAnimations; static;
    /// <summary>Frees the lists of the animated pictures</summary>
    class procedure P_ShutDownAnimations; static;
  end;

implementation

uses
  g_game,
  i_system,
  m_fixed,
  m_rnd,
  p_mapinfo,
  p_setup,
  p_tick,
  r_data,
  r_sky,
  s_sound,
  sounddata,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Scanner.Text,
  DelphiDoom.Engine.Scanner.Log,
  doomdef,
  w_wad,
  z_zone;

const
  ANIM_SCRIPT_NAME = 'ANIMDEFS';
  MAX_ANIM_DEFS = 20;
  MAX_FRAME_DEFS = 96;
  ANIM_FLAT = 0;
  ANIM_TEXTURE = 1;
  SCI_FLAT = 'flat';
  SCI_TEXTURE = 'texture';
  SCI_PIC = 'pic';
  SCI_TICS = 'tics';
  SCI_RAND = 'rand';

  LIGHTNING_SPECIAL = 198;
  LIGHTNING_SPECIAL2 = 199;
  SKYCHANGE_SPECIAL = 200;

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

// PRIVATE DATA DEFINITIONS ------------------------------------------------
type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  THexenAnimData = class sealed
  public
    class var
      AnimDefs: array[0..MAX_ANIM_DEFS - 1] of animDef_t;
      FrameDefs: array[0..MAX_FRAME_DEFS - 1] of frameDef_t;
      AnimDefCount: integer;
      LevelHasLightning: boolean;
      NextLightningFlash: integer;
      LightningFlash: integer;
      LightningLightLevels: PIntegerArray;
  end;

// CODE --------------------------------------------------------------------

//==============================================================================
//
// P_LightningFlash
//
//==============================================================================
class procedure THexenAnimationRoutines.P_LightningFlash;
var
  LIndex: integer;
  LSector: Psector_t;
  LLight: PInteger;
  LFound: boolean;
  LFlashLight: integer;
begin
  if THexenAnimData.LightningFlash <> 0 then
  begin
    dec(THexenAnimData.LightningFlash);
    if THexenAnimData.LightningFlash <> 0 then
    begin
      LLight := @THexenAnimData.LightningLightLevels[0];
      LSector := @TSetupBaseRoutines.sectors[0];
      for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
      begin
        if (LSector.ceilingpic = TRendererSky.skyflatnum) or
           (LSector.special = LIGHTNING_SPECIAL) or
           (LSector.special = LIGHTNING_SPECIAL2) then
        begin
          if LLight^ < LSector.lightlevel - 4 then
            LSector.lightlevel := LSector.lightlevel - 4;
          inc(LLight);
        end;
        inc(LSector);
      end;
    end
    else
    begin // remove the alternate lightning flash special
      LLight := @THexenAnimData.LightningLightLevels[0];
      LSector := @TSetupBaseRoutines.sectors[0];
      for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
      begin
        if (LSector.ceilingpic = TRendererSky.skyflatnum) or
           (LSector.special = LIGHTNING_SPECIAL) or
           (LSector.special = LIGHTNING_SPECIAL2) then
        begin
          LSector.lightlevel := LLight^;
          inc(LLight);
        end;
        inc(LSector);
      end;
      TRendererSky.SkyTexture := TMapInfoRoutines.P_GetMapSky1Texture(TGameSession.GameMap);
    end;
    exit;
  end;
  THexenAnimData.LightningFlash := (TEngineRandomRoutines.P_Random and 7) + 8;
  LFlashLight := 200 + (TEngineRandomRoutines.P_Random and 31);
  LSector := @TSetupBaseRoutines.sectors[0];
  LLight := @THexenAnimData.LightningLightLevels[0];
  LFound := false;
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    if (LSector.ceilingpic = TRendererSky.skyflatnum) or
       (LSector.special = LIGHTNING_SPECIAL) or
       (LSector.special = LIGHTNING_SPECIAL2) then
    begin
      LLight^ := LSector.lightlevel;
      if LSector.special = LIGHTNING_SPECIAL then
      begin
        LSector.lightlevel := LSector.lightlevel + 64;
        if LSector.lightlevel > LFlashLight then
          LSector.lightlevel := LFlashLight;
      end
      else if LSector.special = LIGHTNING_SPECIAL2 then
      begin
        LSector.lightlevel := LSector.lightlevel + 32;
        if LSector.lightlevel > LFlashLight then
          LSector.lightlevel := LFlashLight;
      end
      else
        LSector.lightlevel := LFlashLight;
      if LSector.lightlevel < LLight^ then
      begin
        LSector.lightlevel := LLight^;
      end;
      inc(LLight);
      LFound := true;
    end;
    inc(LSector);
  end;
  if LFound then
  begin
    TRendererSky.SkyTexture := TMapInfoRoutines.P_GetMapSky2Texture(TGameSession.GameMap); // set alternate sky
    TSoundRoutines.S_StartSound(nil, Ord(SFX_THUNDER_CRASH));
  end;
  // Calculate the next lighting flash
  if THexenAnimData.NextLightningFlash = 0 then
  begin
    if TEngineRandomRoutines.P_Random < 50 then
    begin // Immediate Quick flash
      THexenAnimData.NextLightningFlash := (TEngineRandomRoutines.P_Random and 15) + 16;
    end
    else
    begin
      if (TEngineRandomRoutines.P_Random < 128) and (TTickState.LevelTime and 32 = 0) then
        THexenAnimData.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 7) + 2) * TICRATE
      else
        THexenAnimData.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 15) + 5) * TICRATE;
    end;
  end;
end;

//==============================================================================
//
// P_AnimateSurfaces
//
//==============================================================================
class procedure THexenAnimationRoutines.P_AnimateSurfaces;
var
  LIndex: integer;
  LAnim: PanimDef_t;
  LLine: Pline_t;
begin
  // Animate flats and textures
  for LIndex := 0 to THexenAnimData.AnimDefCount - 1 do
  begin
    LAnim := @THexenAnimData.AnimDefs[LIndex];
    dec(LAnim.tics);
    if LAnim.tics = 0 then
    begin
      if LAnim.currentFrameDef = LAnim.endFrameDef then
        LAnim.currentFrameDef := LAnim.startFrameDef
      else
        inc(LAnim.currentFrameDef);
      LAnim.tics := THexenAnimData.FrameDefs[LAnim.currentFrameDef].tics;
      if LAnim.tics > 255 then
      begin // Random tics
        LAnim.tics := TDelphiRoutines._SHR(LAnim.tics, 16) + TEngineRandomRoutines.P_Random mod TDelphiRoutines._SHR(LAnim.tics and $ff00, 8);
      end;
      if LAnim._type = ANIM_FLAT then
      begin
        TRendererData.flats[LAnim.index].translation := THexenAnimData.FrameDefs[LAnim.currentFrameDef].index; // JVAL SOS
      end
      else
      begin // Texture
        TRendererData.texturetranslation[LAnim.index] := THexenAnimData.FrameDefs[LAnim.currentFrameDef].index;
      end;
    end;
  end;

  // Update scrolling textures
  for LIndex := 0 to THexenAnimationRoutines.numlinespecials - 1 do
  begin
    LLine := THexenAnimationRoutines.linespeciallist[LIndex];

    case LLine.special of

      100: // Scroll_Texture_Left
        TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset + TDelphiRoutines._SHL(LLine.arg1, 10);

      101: // Scroll_Texture_Right
        TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].textureoffset - TDelphiRoutines._SHL(LLine.arg1, 10);

      102: // Scroll_Texture_Up
        TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset + TDelphiRoutines._SHL(LLine.arg1, 10);

      103: // Scroll_Texture_Down
        TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset := TSetupBaseRoutines.sides[LLine.sidenum[0]].rowoffset - TDelphiRoutines._SHL(LLine.arg1, 10);

    end;

  end;

  // Update sky column offsets
  TRendererSky.Sky1ColumnOffset := TRendererSky.Sky1ColumnOffset + TRendererSky.Sky1ScrollDelta;
  TRendererSky.Sky2ColumnOffset := TRendererSky.Sky2ColumnOffset + TRendererSky.Sky2ScrollDelta;

  if THexenAnimData.LevelHasLightning then
  begin
    if (THexenAnimData.NextLightningFlash = 0) or (THexenAnimData.LightningFlash <> 0) then
      P_LightningFlash
    else
      dec(THexenAnimData.NextLightningFlash);
  end;
end;

//==============================================================================
//
// P_ForceLightning
//
//==============================================================================
class procedure THexenAnimationRoutines.P_ForceLightning(const ATics: integer = 0);
begin
  THexenAnimData.NextLightningFlash := ATics;
end;

//==============================================================================
//
// P_InitLightning
//
//==============================================================================
class procedure THexenAnimationRoutines.P_InitLightning;
var
  LIndex: integer;
  LSectorCount: integer;
begin
  if not TMapInfoRoutines.P_GetMapLightning(TGameSession.GameMap) then
  begin
    THexenAnimData.LevelHasLightning := false;
    THexenAnimData.LightningFlash := 0;
    exit;
  end;

  THexenAnimData.LightningFlash := 0;
  LSectorCount := 0;
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
    if (TSetupBaseRoutines.sectors[LIndex].ceilingpic = TRendererSky.skyflatnum) or
       (TSetupBaseRoutines.sectors[LIndex].special = LIGHTNING_SPECIAL) or
       (TSetupBaseRoutines.sectors[LIndex].special = LIGHTNING_SPECIAL2) then
      inc(LSectorCount);

  if LSectorCount > 0 then
    THexenAnimData.LevelHasLightning := true
  else
  begin
    THexenAnimData.LevelHasLightning := false;
    exit;
  end;

  THexenAnimData.LightningLightLevels := TZoneRoutines.Z_Malloc(LSectorCount * SizeOf(integer), PU_LEVEL, nil);
  THexenAnimData.NextLightningFlash := ((TEngineRandomRoutines.P_Random and 15) + 5) * TICRATE; // don't flash at level start
end;

//==============================================================================
//
// P_InitFTAnims
//
// Initialize flat and texture animation lists.
//
//==============================================================================
class procedure THexenAnimationRoutines.P_InitFTAnims;
var
  LBase: integer;
  LRange: integer;
  LFrameCount: integer;
  LAnim: PanimDef_t;
  LIgnore: boolean;
  LDone: boolean;
  LScanner: TScriptScanner;
begin
  THexenAnimationRoutines.animatedflatslist.Clear;
  THexenAnimationRoutines.animatedtextureslist.Clear;
  LFrameCount := 0;
  LAnim := @THexenAnimData.AnimDefs[0];
  THexenAnimData.AnimDefCount := 0;
  LScanner := TScriptScanner.Create(TScannerText.RemoveLineQuotes(TWadRoutines.W_TextLumpName(ANIM_SCRIPT_NAME)), TEngineScannerLog.Create);
  while LScanner.GetString do
  begin
    if THexenAnimData.AnimDefCount = MAX_ANIM_DEFS then
      I_Error('P_InitFTAnims(): too many AnimDefs (%d).', [THexenAnimData.AnimDefCount]);

    if LScanner.Compare(SCI_FLAT) then
    begin
      LAnim._type := ANIM_FLAT
    end
    else if LScanner.Compare(SCI_TEXTURE) then
    begin
      LAnim._type := ANIM_TEXTURE
    end
    else
    begin
      LScanner.Warn('P_InitFTAnims(): Unknown animation type: %s'#13#10, [LScanner.AsString]);
    end;
    LScanner.MustGetString; // Name
    LIgnore := false;
    if LAnim._type = ANIM_FLAT then
    begin
      if TWadRoutines.W_CheckNumForName(LScanner.AsString) = -1 then
      begin
        LIgnore := true;
      end
      else
      begin
        LAnim.index := R_FlatNumForName(LScanner.AsString);
        THexenAnimationRoutines.animatedflatslist.Add(LAnim.index);
      end;
    end
    else
    begin // Texture
      if TRendererData.R_CheckTextureNumForName(LScanner.AsString) = -1 then
      begin
        LIgnore := true;
      end
      else
      begin
        LAnim.index := R_TextureNumForName(LScanner.AsString);
        THexenAnimationRoutines.animatedtextureslist.Add(LAnim.index);
      end;
    end;
    LAnim.startFrameDef := LFrameCount;
    LDone := false;
    while not LDone do
    begin
      if LScanner.GetString then
      begin
        if LScanner.Compare(SCI_PIC) then
        begin
          if LFrameCount = MAX_FRAME_DEFS then
            I_Error('P_InitFTAnims(): too many FrameDefs (%d).', [LFrameCount]);

          LScanner.MustGetInteger;
          if not LIgnore then
          begin
            THexenAnimData.FrameDefs[LFrameCount].index := LAnim.index + LScanner.AsInteger - 1;
            if LAnim._type = ANIM_FLAT then
              THexenAnimationRoutines.animatedflatslist.Add(THexenAnimData.FrameDefs[LFrameCount].index)
            else
              THexenAnimationRoutines.animatedtextureslist.Add(THexenAnimData.FrameDefs[LFrameCount].index);
          end;

          LScanner.MustGetString;
          if LScanner.Compare(SCI_TICS) then
          begin
            LScanner.MustGetInteger;
            if not LIgnore then
            begin
              THexenAnimData.FrameDefs[LFrameCount].tics := LScanner.AsInteger;
              inc(LFrameCount);
            end;
          end
          else if LScanner.Compare(SCI_RAND) then
          begin
            LScanner.MustGetInteger;
            LBase := LScanner.AsInteger;
            LScanner.MustGetInteger;
            if not LIgnore then
            begin
              LRange := LScanner.AsInteger - LBase + 1;
              THexenAnimData.FrameDefs[LFrameCount].tics := (LBase * FRACUNIT) + (LRange * 256);
              inc(LFrameCount);
            end;
          end
          else
            LScanner.Warn('P_InitFTAnims(): Unknown animation type: %s'#13#10, [LScanner.AsString]);
        end
        else
        begin
          LScanner.UnGet;
          LDone := true;
        end;
      end
      else
      begin
        LDone := true;
      end;
    end;
    if not LIgnore and (LFrameCount - LAnim.startFrameDef < 2) then
      I_Error('P_InitFTAnims(): AnimDef has framecount < 2.');
    if not LIgnore then
    begin
      LAnim.endFrameDef := LFrameCount - 1;
      LAnim.currentFrameDef := LAnim.endFrameDef;
      LAnim.tics := 1; // Force 1st game tic to animate
      inc(THexenAnimData.AnimDefCount);
      inc(LAnim);
    end;
  end;
  LScanner.Free;
end;

//==============================================================================
//
// P_InitAnimations
//
//==============================================================================
class procedure THexenAnimationRoutines.P_InitAnimations;
begin
  THexenAnimationRoutines.animatedflatslist := TDNumberList.Create;
  THexenAnimationRoutines.animatedtextureslist := TDNumberList.Create;
end;

//==============================================================================
//
// P_ShutDownAnimations
//
//==============================================================================
class procedure THexenAnimationRoutines.P_ShutDownAnimations;
begin
  FreeAndNil(THexenAnimationRoutines.animatedflatslist);
  FreeAndNil(THexenAnimationRoutines.animatedtextureslist);
end;

procedure P_AnimateSurfaces;
begin
  THexenAnimationRoutines.P_AnimateSurfaces;
end;

procedure P_ForceLightning(const ATics: integer);
begin
  THexenAnimationRoutines.P_ForceLightning(ATics);
end;

procedure P_InitLightning;
begin
  THexenAnimationRoutines.P_InitLightning;
end;

procedure P_InitFTAnims;
begin
  THexenAnimationRoutines.P_InitFTAnims;
end;

end.
