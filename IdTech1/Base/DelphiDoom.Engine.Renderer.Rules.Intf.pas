{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what every game has of its own in the renderer         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Rules.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi,
  d_player,
  w_wad,
  DelphiDoom.TextureDefs.Intf,
  DelphiDoom.Palette.Intf;

type
  /// <summary>
  ///   The cold rules of the renderer that name symbols of one game only: what r_data and r_main had in
  ///   their {$IFDEF DOOM}, {$IFDEF HERETIC}, {$IFDEF HEXEN} and {$IFDEF STRIFE}. One implementation for
  ///   each game, given by the composition root (TRendererData.R_ConfigureGameRules).
  ///   The data that are numbers or switches are in TRendererProfile instead
  /// </summary>
  IRendererGameRules = interface
    ['{6E6B2C5E-3C4F-4C0B-9C57-9C0B6B3F7E21}']
    /// <summary>A patch of a texture is in no lump: the warning and the lump used instead, if any</summary>
    procedure ReportMissingPatch(const APatchName: string; var APatchLump: Integer);
    /// <summary>ATeaser for the old TEXTURE1 of the Strife teaser, ADefault otherwise</summary>
    function SelectTextureLoader(const ADefault, ATeaser: ITextureDefsLoader): ITextureDefsLoader;
    /// <summary>The lump of the fog table</summary>
    function FindFogMapLump: Integer;
    /// <summary>The number of the COLORMAP lump, when it has been found</summary>
    procedure ColormapLoaded(const ALump: Integer);
    /// <summary>Copies the COLORMAP of ALength bytes in the zone memory and makes it the current one</summary>
    procedure StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer);
    /// <summary>The 32 bit colours of the inverse map (Doom)</summary>
    procedure BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
      const AColors: TArray<Cardinal>);
    /// <summary>The table of the offsets of the spectres for the width of the screen (software only)</summary>
    procedure InitFuzzTable;
    /// <summary>AName is the name of a custom colormap</summary>
    function IsColormapName(const AName: string): Boolean;
    /// <summary>The name of the custom colormap that the negative number ASide of a side stands for</summary>
    procedure ColormapSideName(const ASide: SmallInt; var AName: char8_t);
    /// <summary>The flats that are used without being in a sector (the animated ones of Hexen)</summary>
    function AnimatedFlats: TArray<Integer>;
    /// <summary>The textures that are used without being in a side: the skies and the animated ones</summary>
    function ExtraTextures: TArray<Integer>;
    /// <summary>The colormap the light tables point into</summary>
    function BaseColormaps: PByteArray;
    /// <summary>The address of the light table by distance that is filled (zlight_t of r_main)</summary>
    function BaseZLight: Pointer;
    /// <summary>The address of the light table by scale that is filled (scalelight_t of r_main)</summary>
    function BaseScaleLight: Pointer;
    /// <summary>The height of the view above the status bar, as the numbers of TRendererViewTables</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
    /// <summary>Registers the console command of the spectre effect, if the game has one</summary>
    procedure AddFuzzCommand;
    /// <summary>The console command has changed the spectre effect: what the renderer does then</summary>
    procedure FuzzEffectChanged;
    /// <summary>The chase camera was pulled in to see the player: what the renderer does with the view</summary>
    procedure BlankBehindChaseCamera;
    /// <summary>Moves the view while the earth shakes (Hexen)</summary>
    procedure ApplyQuake(const APlayer: Pplayer_t);
    /// <summary>The row of the sky texture at the top of the screen (Hexen)</summary>
    procedure SetupSkyTop(const APlayer: Pplayer_t);
    /// <summary>The custom colormap of the sector the player looks from (Doom, Strife)</summary>
    procedure SetupSectorColormap(const APlayer: Pplayer_t);
    /// <summary>The colormap the fixed colormap of the player is taken from</summary>
    function FixedColormapBase: PByteArray;
    /// <summary>Loads the custom colormaps, if the game has them</summary>
    procedure InitCustomColormaps;
    /// <summary>Frees the custom colormaps</summary>
    procedure ShutDownCustomColormaps;
    /// <summary>Rebuilds the light tables of the current custom colormap</summary>
    procedure RecalcColormaps;
  end;

implementation

end.
