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
//  DESCRIPTION:
//   Custom colormaps for fake flat (BOOM) or whatever else.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_colormaps;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_diher,
  r_main,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Palette.Intf,
  DelphiDoom.Engine.Renderer.ColormapSteps.Intf;

type
  // stile-ok: S06 historical name, shared with the renderer and the savegames
  customcolormap_t = record
    colormap: PByteArray;
    scalelight: scalelight_t;
    zlight: zlight_t;
    nummaps: integer;
    lump: integer;
    name: string[8];
    lastviewwidth: integer;
    // The software renderer reads the dither table, the OpenGL one the fog: both are declared in every
    // program (issue #252, slice 5). The fog comes after basepal, so the software layout does not change
    dihertable: dihertable_t;
    basepal: array[0..255] of Cardinal;
    fog_r, fog_g, fog_b: float;
    fog_density: float;
  end;
  // stile-ok: S06 historical name
  Pcustomcolormap_t = ^customcolormap_t;

  // stile-ok: S06 historical name
  customcolormap_tArray = array[0..$FF] of customcolormap_t;
  // stile-ok: S06 historical name
  Pcustomcolormap_tArray = ^customcolormap_tArray;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererColormaps = class sealed // stile-ok: S05 record storici della unit
  public
    /// <summary>
    ///   Takes the colormap services of the composition root; AColormapSteps keeps what the renderer of
    ///   the program needs of the palette of each custom colormap
    /// </summary>
    class procedure R_ConfigureCustomColormaps(const APreparer: IColormapPreparer;
      const APalette: IEngineDefaultPalette; const ALightTables: ILightTableCalculator;
      const AColormapSteps: IEngineRendererColormapSteps); static;
    /// <summary>Loads the custom colormaps of the WADs</summary>
    class procedure R_InitCustomColormaps; static;
    /// <summary>Frees the custom colormaps</summary>
    class procedure R_ShutDownCustomColormaps; static;
    /// <summary>Number of the custom colormap named AName, -1 when missing</summary>
    class function R_CustomColorMapForName(const AName: string): integer; static;
    /// <summary>Rebuilds the light tables of the custom colormaps</summary>
    class procedure R_RecalcColormaps; static;
  private // not strict: the unit reaches them outside the class too
    class procedure R_FillCustomZLight(const AColormap: Pcustomcolormap_t); static;
    class procedure R_FillCustomScaleLight(const AColormap: Pcustomcolormap_t; const AViewWidth: integer); static;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererColormapsState = class sealed
  public
    class var
      customcolormap: Pcustomcolormap_t;
      numcustomcolormaps: integer;
      customcolormaps: Pcustomcolormap_tArray;
  end;

implementation

uses
  doomdef,
  i_system,
  DelphiDoom.Palette.Types,
  DelphiDoom.Palette.CustomColormapLumps,
  r_data,
  r_defs,
  r_draw,
  w_wad,
  z_zone;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRendererColormapsData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      colormap_preparer: IColormapPreparer = nil;
      default_palette: IEngineDefaultPalette = nil;
      light_tables: ILightTableCalculator = nil;
      colormap_steps: IEngineRendererColormapSteps = nil;
  end;

//==============================================================================
//
// R_ConfigureCustomColormaps
//
//==============================================================================
class procedure TRendererColormaps.R_ConfigureCustomColormaps(const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette; const ALightTables: ILightTableCalculator;
  const AColormapSteps: IEngineRendererColormapSteps);
begin
  TRendererColormapsData.colormap_preparer := APreparer;
  TRendererColormapsData.default_palette := APalette;
  TRendererColormapsData.light_tables := ALightTables;
  TRendererColormapsData.colormap_steps := AColormapSteps;
end;

//==============================================================================
//
// R_InitCustomColormaps
//
//==============================================================================
class procedure TRendererColormaps.R_InitCustomColormaps;
var
  LIndex: integer;
  LEntry: integer;
  LNames: TArray<string>;
  LLumps: TArray<Integer>;
  LLumpLength: integer;
  LColors: TArray<Cardinal>;
  LBytes: TArray<Byte>;
  LRowColors: TArray<Cardinal>;
  LMaps: integer;
begin
  if not Assigned(TRendererColormapsData.colormap_preparer) or not Assigned(TRendererColormapsData.default_palette) or
    not Assigned(TRendererColormapsData.light_tables) or not Assigned(TRendererColormapsData.colormap_steps) then
    I_Error('R_InitCustomColormaps(): the colormap services are not configured (ComposeEngine was not called)');

  SetLength(LNames, TWadRoutines.W_NumLumps);
  for LIndex := 0 to High(LNames) do
    LNames[LIndex] := TDelphiRoutines.strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)));
  LLumps := TCustomColormapLumps.Select(LNames);

  TRendererColormapsState.numcustomcolormaps := Length(LLumps);
  if TRendererColormapsState.numcustomcolormaps > 0 then
  begin
    TRendererDiher.R_InitNonUniformDiherFactor;

    // JVAL: Read default palette
    SetLength(LColors, 256);
    for LEntry := 0 to 255 do
      LColors[LEntry] := TRendererColormapsData.default_palette.Colors^[LEntry];

    TRendererColormapsState.customcolormaps := TDelphiRoutines.mallocz(TRendererColormapsState.numcustomcolormaps * SizeOf(customcolormap_t));
    for LIndex := 0 to TRendererColormapsState.numcustomcolormaps - 1 do
    begin
      LLumpLength := TWadRoutines.W_LumpLength(LLumps[LIndex]);
      SetLength(LBytes, LLumpLength);
      TWadRoutines.W_ReadLump(LLumps[LIndex], @LBytes[0]);
      // the colors 0 are the nearest to black, a colormap of less than the
      // number of colormaps of the game gets the last one repeated
      LBytes := TRendererColormapsData.colormap_preparer.ReplaceZeros(LBytes, TRendererData.aprox_black);
      LBytes := TRendererColormapsData.colormap_preparer.ExpandRows(LBytes, NUMCOLORMAPS, LMaps);
      TRendererColormapsState.customcolormaps[LIndex].colormap := TZoneRoutines.Z_Malloc(Length(LBytes), PU_STATIC, nil);
      TDelphiRoutines.memcpy(TRendererColormapsState.customcolormaps[LIndex].colormap, @LBytes[0], Length(LBytes));
      TRendererColormapsState.customcolormaps[LIndex].lump := LLumps[LIndex];
      TRendererColormapsState.customcolormaps[LIndex].name := ShortString(LNames[LLumps[LIndex]]);
      TRendererColormapsState.customcolormaps[LIndex].nummaps := LMaps;

      // JVAL: Create default colormap palette
      LRowColors := TRendererColormapsData.colormap_preparer.RowColors(LBytes, 0, LColors);
      for LEntry := 0 to 255 do
        TRendererColormapsState.customcolormaps[LIndex].basepal[LEntry] := LRowColors[LEntry];
      // the dither table (software) or the fog (OpenGL) of the palette of the colormap
      TRendererColormapsData.colormap_steps.PrepareCustomColormap(@TRendererColormapsState.customcolormaps[LIndex].basepal,
        @TRendererColormapsState.customcolormaps[LIndex].dihertable, TRendererColormapsState.customcolormaps[LIndex].fog_r,
        TRendererColormapsState.customcolormaps[LIndex].fog_g, TRendererColormapsState.customcolormaps[LIndex].fog_b,
        TRendererColormapsState.customcolormaps[LIndex].fog_density);
    end;
  end;
end;

//==============================================================================
//
// R_ShutDownCustomColormaps
//
//==============================================================================
class procedure TRendererColormaps.R_ShutDownCustomColormaps;
begin
  if TRendererColormapsState.numcustomcolormaps > 0 then
  begin
    TDelphiRoutines.memfree(Pointer(TRendererColormapsState.customcolormaps), TRendererColormapsState.numcustomcolormaps * SizeOf(customcolormap_t));
    TRendererColormapsState.numcustomcolormaps := 0;
  end;
end;

//==============================================================================
//
// R_CustomColorMapForName
//
//==============================================================================
class function TRendererColormaps.R_CustomColorMapForName(const AName: string): integer;
var
  LIndex: integer;
  LName: string;
begin
  LName := TDelphiRoutines.strupper(AName);
  for LIndex := 0 to TRendererColormapsState.numcustomcolormaps - 1 do
    if TRendererColormapsState.customcolormaps[LIndex].name = LName then
    begin
      Result := LIndex;
      Exit;
    end;

  Result := -1;
end;

//==============================================================================
//
// R_FillCustomZLight
// The rows of each light level and distance are chosen as for the default colormaps
// (ILightTableCalculator, as R_InitLightTables)
//
//==============================================================================
class procedure TRendererColormaps.R_FillCustomZLight(const AColormap: Pcustomcolormap_t);
var
  LLevel: integer;
  LStep: integer;
  LRows: TArray<Integer>;
begin
  LRows := TRendererColormapsData.light_tables.ZLight(TLightTableConfig.Default);
  for LLevel := 0 to LIGHTLEVELS - 1 do
    for LStep := 0 to MAXLIGHTZ - 1 do
      AColormap.zlight[LLevel][LStep] :=
        PByteArray(NativeInt(AColormap.colormap) + LRows[LLevel * MAXLIGHTZ + LStep] * 256);
end;

//==============================================================================
//
// R_FillCustomScaleLight
// As the scalelight of R_ExecuteSetViewSize
//
//==============================================================================
class procedure TRendererColormaps.R_FillCustomScaleLight(const AColormap: Pcustomcolormap_t; const AViewWidth: integer);
var
  LLevel: integer;
  LStep: integer;
  LRows: TArray<Integer>;
begin
  LRows := TRendererColormapsData.light_tables.ScaleLight(TLightTableConfig.Default, AViewWidth, TGameDefState.SCREENWIDTH);
  for LLevel := 0 to LIGHTLEVELS - 1 do
    for LStep := 0 to MAXLIGHTSCALE - 1 do
      AColormap.scalelight[LLevel][LStep] :=
        PByteArray(NativeInt(AColormap.colormap) + LRows[LLevel * MAXLIGHTSCALE + LStep] * 256);
end;

//==============================================================================
//
// R_RecalcColormaps
// Called every frame while a custom colormap is in view: the tables are filled only
// when needed, by the two routines above (their arrays do not cost this one a frame
// of finalization)
//
//==============================================================================
class procedure TRendererColormaps.R_RecalcColormaps;
begin
  if not Assigned(TRendererColormapsState.customcolormap) then
    Exit;

  if TRendererColormapsState.customcolormap.lastviewwidth = 0 then
    R_FillCustomZLight(TRendererColormapsState.customcolormap);

  if TRendererColormapsState.customcolormap.lastviewwidth <> TRendererDraw.viewwidth then
  begin
    TRendererColormapsState.customcolormap.lastviewwidth := TRendererDraw.viewwidth;
    R_FillCustomScaleLight(TRendererColormapsState.customcolormap, TRendererDraw.viewwidth);
  end;
end;

end.
