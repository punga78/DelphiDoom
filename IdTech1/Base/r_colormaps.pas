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
  DelphiDoom.Engine.Palette.Intf;

const
  C_START = 'C_START';
  C_END = 'C_END';

//==============================================================================
//
// R_ConfigureCustomColormaps
// The colormap preparer and the light tables of Framework\Palette and the default
// palette, given by the composition root
//
//==============================================================================
/// <summary>Gives the unit its services (composition root only).</summary>
procedure R_ConfigureCustomColormaps(const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette; const ALightTables: ILightTableCalculator);

//==============================================================================
//
// R_InitCustomColormaps
//
//==============================================================================
/// <summary>Loads the colormaps between C_START and C_END.</summary>
procedure R_InitCustomColormaps;

//==============================================================================
//
// R_ShutDownCustomColormaps
//
//==============================================================================
/// <summary>Frees the list of the custom colormaps.</summary>
procedure R_ShutDownCustomColormaps;

//==============================================================================
//
// R_CustomColorMapForName
//
//==============================================================================
/// <summary>The index of the custom colormap of a name, -1 if there is none.</summary>
function R_CustomColorMapForName(const AName: string): integer;

//==============================================================================
//
// R_RecalcColormaps
//
//==============================================================================
/// <summary>Fills zlight (once) and scalelight (per view width) of the current custom colormap.</summary>
procedure R_RecalcColormaps;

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
{$IFDEF OPENGL}
    fog_r, fog_g, fog_b: float;
    fog_density: float;
{$ELSE}
    dihertable: dihertable_t;
{$ENDIF}
    basepal: array[0..255] of LongWord;
  end;
  // stile-ok: S06 historical name
  Pcustomcolormap_t = ^customcolormap_t;

  // stile-ok: S06 historical name
  customcolormap_tArray = array[0..$FF] of customcolormap_t;
  // stile-ok: S06 historical name
  Pcustomcolormap_tArray = ^customcolormap_tArray;

var
  customcolormap: Pcustomcolormap_t = nil;

var
  numcustomcolormaps: integer = 0;
  customcolormaps: Pcustomcolormap_tArray = nil;

implementation

uses
  doomdef,
  i_system,
  DelphiDoom.Palette.Types,
  r_data,
  r_defs,
  r_draw,
  w_wad,
  z_zone;

var
  colormap_preparer: IColormapPreparer = nil;
  default_palette: IEngineDefaultPalette = nil;
  light_tables: ILightTableCalculator = nil;

//==============================================================================
//
// R_ConfigureCustomColormaps
//
//==============================================================================
procedure R_ConfigureCustomColormaps(const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette; const ALightTables: ILightTableCalculator);
begin
  colormap_preparer := APreparer;
  default_palette := APalette;
  light_tables := ALightTables;
end;

//==============================================================================
//
// R_InitCustomColormaps
//
//==============================================================================
procedure R_InitCustomColormaps;
var
  LInColormaps: Boolean;
  LIndex: integer;
  LEntry: integer;
  LName: string;
  LLumps: TDNumberList;
  LLumpLength: integer;
  LColors: TArray<Cardinal>;
  LBytes: TArray<Byte>;
  LRowColors: TArray<Cardinal>;
  LMaps: integer;
begin
  if not Assigned(colormap_preparer) or not Assigned(default_palette) or not Assigned(light_tables) then
    I_Error('R_InitCustomColormaps(): the colormap services are not configured (ComposeEngine was not called)');

  LInColormaps := False;
  LLumps := TDNumberList.Create;
  try
    for LIndex := 0 to TWadRoutines.W_NumLumps - 1 do
    begin
      LName := strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)));
      if LName = C_START then
      begin
        LInColormaps := True;
        Continue;
      end;
      if LName = C_END then
      begin
        LInColormaps := False;
        Continue;
      end;
      if LInColormaps then
      begin
        for LEntry := LLumps.Count - 1 downto 0 do
          if strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LLumps.Numbers[LEntry]))) = LName then
            LLumps.Delete(LEntry);
        LLumps.Add(LIndex);
      end;
    end;

    numcustomcolormaps := LLumps.Count;
    if numcustomcolormaps > 0 then
    begin
      R_InitNonUniformDiherFactor;

      // JVAL: Read default palette
      SetLength(LColors, 256);
      for LEntry := 0 to 255 do
        LColors[LEntry] := default_palette.Colors^[LEntry];

      customcolormaps := mallocz(numcustomcolormaps * SizeOf(customcolormap_t));
      for LIndex := 0 to numcustomcolormaps - 1 do
      begin
        LLumpLength := TWadRoutines.W_LumpLength(LLumps.Numbers[LIndex]);
        SetLength(LBytes, LLumpLength);
        TWadRoutines.W_ReadLump(LLumps.Numbers[LIndex], @LBytes[0]);
        // the colors 0 are the nearest to black, a colormap of less than the
        // number of colormaps of the game gets the last one repeated
        LBytes := colormap_preparer.ReplaceZeros(LBytes, aprox_black);
        LBytes := colormap_preparer.ExpandRows(LBytes, NUMCOLORMAPS, LMaps);
        customcolormaps[LIndex].colormap := Z_Malloc(Length(LBytes), PU_STATIC, nil);
        memcpy(customcolormaps[LIndex].colormap, @LBytes[0], Length(LBytes));
        customcolormaps[LIndex].lump := LLumps.Numbers[LIndex];
        customcolormaps[LIndex].name :=
          ShortString(strupper(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LLumps.Numbers[LIndex]))));
        customcolormaps[LIndex].nummaps := LMaps;

        // JVAL: Create default colormap palette
        LRowColors := colormap_preparer.RowColors(LBytes, 0, LColors);
        for LEntry := 0 to 255 do
          customcolormaps[LIndex].basepal[LEntry] := LRowColors[LEntry];
{$IFDEF OPENGL}
        R_GetColormapFogColors(customcolormaps[LIndex].fog_r,
                               customcolormaps[LIndex].fog_g,
                               customcolormaps[LIndex].fog_b,
                               customcolormaps[LIndex].fog_density,
                               @customcolormaps[LIndex].basepal);
{$ELSE}
        R_CreateDiherTable(@customcolormaps[LIndex].dihertable, @customcolormaps[LIndex].basepal);
{$ENDIF}
      end;
    end;
  finally
    LLumps.Free;
  end;
end;

//==============================================================================
//
// R_ShutDownCustomColormaps
//
//==============================================================================
procedure R_ShutDownCustomColormaps;
begin
  if numcustomcolormaps > 0 then
  begin
    memfree(Pointer(customcolormaps), numcustomcolormaps * SizeOf(customcolormap_t));
    numcustomcolormaps := 0;
  end;
end;

//==============================================================================
//
// R_CustomColorMapForName
//
//==============================================================================
function R_CustomColorMapForName(const AName: string): integer;
var
  LIndex: integer;
  LName: string;
begin
  LName := strupper(AName);
  for LIndex := 0 to numcustomcolormaps - 1 do
    if customcolormaps[LIndex].name = LName then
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
procedure R_FillCustomZLight(const AColormap: Pcustomcolormap_t);
var
  LLevel: integer;
  LStep: integer;
  LRows: TArray<Integer>;
begin
  LRows := light_tables.ZLight(TLightTableConfig.Default);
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
procedure R_FillCustomScaleLight(const AColormap: Pcustomcolormap_t; const AViewWidth: integer);
var
  LLevel: integer;
  LStep: integer;
  LRows: TArray<Integer>;
begin
  LRows := light_tables.ScaleLight(TLightTableConfig.Default, AViewWidth, SCREENWIDTH);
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
procedure R_RecalcColormaps;
begin
  if not Assigned(customcolormap) then
    Exit;

  if customcolormap.lastviewwidth = 0 then
    R_FillCustomZLight(customcolormap);

  if customcolormap.lastviewwidth <> viewwidth then
  begin
    customcolormap.lastviewwidth := viewwidth;
    R_FillCustomScaleLight(customcolormap, viewwidth);
  end;
end;

end.
