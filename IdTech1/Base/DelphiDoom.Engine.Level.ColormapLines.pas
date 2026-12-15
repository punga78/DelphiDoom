{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the colormaps named by the sides (special 242)         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Level.ColormapLines;

interface

uses
  doomdata,
  r_defs;

type
  /// <summary>
  ///   The colormaps of BOOM (Doom and Strife): a texture of a side that is not a texture may be
  ///   the name of a colormap, kept as a negative number until the lines are grouped; the
  ///   special 242 gives the colormaps of its front side to the sector, then every negative
  ///   texture becomes 0
  /// </summary>
  TLevelColormapLines = class
  public
    /// <summary>The textures of a side, or -1 minus the number of the colormap that it names</summary>
    class procedure ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t); static;
    /// <summary>The colormaps of the lines with the special 242 in their sectors</summary>
    class procedure ApplyToSectors; static;
  end;

implementation

uses
  r_data,
  r_colormaps,
  p_setup;

const
  COLORMAP_LINE_SPECIAL = 242;

{ TLevelColormapLines }

class procedure TLevelColormapLines.ReadSideTextures(AMapSide: Pmapsidedef_t; ASide: Pside_t);
begin
  ASide.toptexture := TRendererData.R_SafeTextureNumForName(string(AMapSide.toptexture));
  if ASide.toptexture = 0 then
    ASide.toptexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(AMapSide.toptexture));

  ASide.bottomtexture := TRendererData.R_SafeTextureNumForName(string(AMapSide.bottomtexture));
  if ASide.bottomtexture = 0 then
    ASide.bottomtexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(AMapSide.bottomtexture));

  ASide.midtexture := TRendererData.R_SafeTextureNumForName(string(AMapSide.midtexture));
  if ASide.midtexture = 0 then
    ASide.midtexture := -1 - TRendererColormaps.R_CustomColorMapForName(string(AMapSide.midtexture));
end;

class procedure TLevelColormapLines.ApplyToSectors;
var
  LIndex: Integer;
  LSide: Pside_t;
begin
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
    if TSetupBaseRoutines.lines[LIndex].special = COLORMAP_LINE_SPECIAL then
    begin
      LSide := @TSetupBaseRoutines.sides[TSetupBaseRoutines.lines[LIndex].sidenum[0]];
      if LSide.toptexture < 0 then
        LSide.sector.topmap := -LSide.toptexture - 1;
      if LSide.bottomtexture < 0 then
        LSide.sector.bottommap := -LSide.bottomtexture - 1;
      if LSide.midtexture < 0 then
        LSide.sector.midmap := -LSide.midtexture - 1;
    end;

  for LIndex := 0 to TSetupBaseRoutines.numsides - 1 do
  begin
    if TSetupBaseRoutines.sides[LIndex].toptexture < 0 then
      TSetupBaseRoutines.sides[LIndex].toptexture := 0;
    if TSetupBaseRoutines.sides[LIndex].bottomtexture < 0 then
      TSetupBaseRoutines.sides[LIndex].bottomtexture := 0;
    if TSetupBaseRoutines.sides[LIndex].midtexture < 0 then
      TSetupBaseRoutines.sides[LIndex].midtexture := 0;
  end;
end;

end.
