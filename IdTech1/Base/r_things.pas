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
//  Rendering of moving objects, sprites.
//  Refresh of things, i.e. objects represented by sprites.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_things;

interface

uses
  d_delphi,
  doomdef,
  p_mobj_h,
  m_fixed,
  r_defs,
  DelphiDoom.Renderer.Intf;

const
  MINZ = FRACUNIT * 4;
  BASEYCENTER = 100;

{$IFNDEF OPENGL}
const
  SPRITECACHESIZE = 8192 * 1024;
  SPRITECACHESIZESAFELIMIT = SPRITECACHESIZE - 256 * 1024;

const
  CACHE_OP_THICK = 1;
  CACHE_OP_MASKED = 2;
  CACHE_OP_THICK_AND_MASKED = 3;
  CACHE_OP_SIL1 = 4;
  CACHE_OP_SIL2 = 5;
  CACHE_OP_SIL3 = 6;

type
  visspritecacheitem_t = record
    ds: Pdrawseg_t;
    r1, r2: integer;
    operation: integer;
  end;
  Pvisspritecacheitem_t = ^visspritecacheitem_t;

  visspritecache_t = record
    fds_p: integer;
    fdrawsegs: Pdrawsegsbuffer_t;
    cachesize: integer;
    cache: array[0..0] of visspritecacheitem_t;
  end;
  Pvisspritecache_t = ^visspritecache_t;

{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererThings = class sealed
  public
    class var
      // JVAL Note about visprites
      // Now visprites allocated dynamically using Zone memory
      // (Original MAXVISSPRITES was 128)
      maxvissprite: integer;
      pspritescale: fixed_t;
      pspriteiscale: fixed_t;
      pspritescalep: fixed_t;
      pspriteiscalep: fixed_t;
      pspriteyscale: fixed_t;
      mfloorclip: PSmallIntArray;
      mceilingclip: PSmallIntArray;
      spryscale: fixed_t;
      sprtopscreen: fixed_t;
      // constant arrays
      //  used for psprite clipping and initializing clipping
      negonearray: packed array[0..MAXWIDTH - 1] of smallint;
      screenheightarray: packed array[0..MAXWIDTH - 1] of smallint;
      // variables used to look up
      //  and range check thing_t sprites patches
      sprites: Pspritedef_tArray;
      numspritespresent: integer;
      spritelights: PBytePArray;
      clipbot: packed array[0..MAXWIDTH - 1] of smallint;
      cliptop: packed array[0..MAXWIDTH - 1] of smallint;
      vissprites: visspritebuffer_p;
      vissprite_p: integer;
      visspritessize: Integer;
      domaskedzbuffer: boolean;
{$IFNDEF OPENGL}
      spritecache: array[0..SPRITECACHESIZE - 1] of Byte;
      spritecachepos: integer;
      maskedpreparesignal: boolean;
{$ENDIF}
  public
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_DrawMaskedColumn
    //
    //==============================================================================
    /// <summary>
    ///   Draws a masked column (sprites and masked mid textures made of posts) in the software renderer: for each
    ///   post computes the screen range from sprtopscreen and spryscale, clips it with the floor and ceiling clip
    ///   arrays and baseclip, sets dc_source and dc_texturemid and calls the current colfunc, going through the depth
    ///   buffer check when it is active and writing the z buffer when needed. dc_texturemid is restored at the end.
    /// </summary>
    class procedure R_DrawMaskedColumn(column: Pcolumn_t; const depthscale: fixed_t; const mo: Pmobj_t = nil;
      baseclip: integer = -1; const renderflags: Cardinal = 0); static;
    //==============================================================================
    //
    // R_DrawMaskedColumn2
    //
    //==============================================================================
    /// <summary>
    ///   Draws one wall column from a 32 bit source (dc_source32) of height mc2h, used for walls only: computes the
    ///   screen range from sprtopscreen and spryscale, clips it with the floor and ceiling clip arrays, and calls
    ///   colfunc (with a depth buffer write check if active) and the masked z buffer routine.
    /// </summary>
    class procedure R_DrawMaskedColumn2(const mc2h: integer; const depthscale: fixed_t); static;
{$ENDIF}
    //==============================================================================
    //
    // R_AddSprites
    //
    //==============================================================================
    /// <summary>
    ///   Called during the BSP walk for each sector once per frame (validcount): chooses the sprite light table from
    ///   the sector light level, extra light and fog, also the second table of a 3D floor sector, then calls
    ///   R_ProjectSprite for each thing in the sector thing list so that vissprites are generated.
    /// </summary>
    class procedure R_AddSprites(sec: Psector_t); static;
    //==============================================================================
    //
    // R_InitSprites
    //
    //==============================================================================
    /// <summary>
    ///   Called once at start: makes sure the negone array covers the screen width, creates the lists of odd sprite
    ///   names, builds the sprite definitions for the lump names in namelist (zero terminated) and, in the software
    ///   renderer, prepares the sprite sort.
    /// </summary>
    class procedure R_InitSprites(namelist: PIntegerArray); static;
    //==============================================================================
    //
    // R_ConfigureSpriteDefs
    //
    //==============================================================================
    /// <summary>
    ///   Receives from the composition root the builder of sprite definitions (IRendererSpriteDefs); R_InitSprites
    ///   stops the game with I_Error if it was not given.
    /// </summary>
    class procedure R_ConfigureSpriteDefs(const ASpriteDefs: IRendererSpriteDefs); static;
    //==============================================================================
    //
    // R_InitNegoArray
    //
    //==============================================================================
    /// <summary>
    ///   Fills negonearray with -1 up to the current screen width when the screen got wider than before; the array is
    ///   used as the clipping value for psprites.
    /// </summary>
    class procedure R_InitNegoArray; static;
    //==============================================================================
    //
    // R_ClearSprites
    //
    //==============================================================================
    /// <summary>
    ///   Called at the start of each frame to forget the vissprites by setting vissprite_p to 0; the allocated
    ///   vissprite records are reused.
    /// </summary>
    class procedure R_ClearSprites; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_DrawMasked_SingleThread
    //
    //==============================================================================
    /// <summary>
    ///   Draws the masked part of the frame (sprites, masked walls, player sprites) in the single thread renderer:
    ///   sorts the vissprites, and if lightmaps are on and dynamic lights exist, draws the solid lights, then the
    ///   masked parts, then the lights over masked; otherwise it only draws the masked part.
    /// </summary>
    class procedure R_DrawMasked_SingleThread; static;
    //==============================================================================
    //
    // R_DrawMasked_MultiThread
    //
    //==============================================================================
    /// <summary>
    ///   Same as the single thread version for the multithread renderer, but without sorting the vissprites (already
    ///   done by R_MaskedStuffMT) and with the multithread light drawing routines.
    /// </summary>
    class procedure R_DrawMasked_MultiThread; static;
    //==============================================================================
    //
    // R_PrepareMasked
    //
    //==============================================================================
    /// <summary>
    ///   Runs in the multithread renderer, from R_MaskedStuffMT: resets the sprite cache and, for each sorted
    ///   vissprite (twice for light sprites when light boost applies), precomputes with R_PrepareSprite the clip
    ///   operations that R_ExecuteSpriteCache will replay; stops at the end of the cache or when
    ///   R_SignalPrepareMasked asks.
    /// </summary>
    class procedure R_PrepareMasked; static;
    //==============================================================================
    //
    // R_SignalPrepareMasked
    //
    //==============================================================================
    /// <summary>
    ///   Sets the maskedpreparesignal flag that tells R_PrepareMasked, running in another thread, to stop preparing
    ///   sprites, as the main thread has reached the point where the masked drawing starts.
    /// </summary>
    class procedure R_SignalPrepareMasked; static;
{$ENDIF}
    //==============================================================================
    //
    // R_DrawPlayer
    //
    //==============================================================================
    /// <summary>
    ///   Draws the player weapon sprites on top of everything, only when the view is not shifted (viewangleoffset 0)
    ///   and the chase camera is off; with z axis shift it restores the centered centery while drawing them and then
    ///   puts it back.
    /// </summary>
    class procedure R_DrawPlayer; static;
    //==============================================================================
    //
    // R_ShutDownSprites
    //
    //==============================================================================
    /// <summary>
    ///   Frees the vissprites pointer array, shuts the sprite sort down (software renderer) and frees the two lists
    ///   of odd sprite names created by R_InitSprites.
    /// </summary>
    class procedure R_ShutDownSprites; static;
    //==============================================================================
    //
    // R_NewVisSprite
    //
    //==============================================================================
    /// <summary>
    ///   Returns the next vissprite of the frame: grows the pointer array by 128 entries when full and allocates a
    ///   new vissprite_t in zone memory (PU_LEVEL) the first time that index is used; later frames reuse the same
    ///   records.
    /// </summary>
    class function R_NewVisSprite: Pvissprite_t; static;
    //==============================================================================
    //
    // R_ProjectAdditionalThings
    //
    //==============================================================================
    /// <summary>
    ///   Projects the things with voxels (and with 3D models in OpenGL) whose blocks lie within MAXMODELRADIUS of the
    ///   view, scanning the blockmap blocks around the view point, because their large models can be seen even when
    ///   their sector is not walked by the BSP.
    /// </summary>
    class procedure R_ProjectAdditionalThings; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_ExecuteSpriteCache
    //
    //==============================================================================
    /// <summary>
    ///   Replays the clip operations stored in a sprite cache record, in order: renders thick sides and masked seg
    ///   ranges of the drawsegs and copies their top or bottom sprite clip arrays into cliptop and clipbot where
    ///   still unset (-2), as R_DrawSprite does without the cache.
    /// </summary>
    class procedure R_ExecuteSpriteCache(const cache: Pvisspritecache_t); static;
{$ENDIF}
  end;

implementation

uses
  DelphiDoom.Renderer.Types,
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
{$ENDIF}
  tables,
{$IFDEF HEXEN}
  d_player,
{$ENDIF}
  info_h,
  i_system,
{$IFDEF OPENGL}
  gl_render, // JVAL OPENGL
  gl_voxels,
  gl_models,
{$ENDIF}
  p_pspr,
  p_pspr_h,
  p_local,
  p_maputl,
  r_data,
  r_draw,
  r_main,
  p_setup,
{$IFNDEF OPENGL}
  r_sprite,
  r_segs,
  r_segs2,
  r_column,
  r_batchcolumn,
  r_trans8,
  r_hires,
  r_lights,
  r_bsp,
  r_voxels, // JVAL voxel support
  r_fake3d,
  r_3dfloors, // JVAL: 3d Floors
  r_depthbuffer, // JVAL: 3d Floors
  r_things_sortvissprites,
  r_dynlights,
  r_vislight,
  r_softlights,
  r_zbuffer,
{$ENDIF}
  r_camera,
  r_renderstyle,
  z_zone,
  w_sprite,
  w_wad,
  doomstat;

//
// Sprite rotation 0 is facing the viewer,
//  rotation 1 is one angle turn CLOCKWISE around the axis.
// This is not the same as the angle,
//  which increases counter clockwise (protractor).
// There was a lot of stuff grabbed wrong, so I changed it...
//

//
// INITIALIZATION FUNCTIONS
//
type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererThingsLocal = class sealed
  public
    class var
      sprite_defs: IRendererSpriteDefs;
    class var
      negosize: Integer;
      funny_rotations: TDStringList;
      wrong_frames: TDStringList;
{$IFNDEF OPENGL}
      spritefunc_mt: spritefunc_t;
      batchspritefunc_mt: spritefunc_t;
{$ENDIF}
  public
    class procedure R_InitSpriteDefs(namelist: PIntegerArray); static;
{$IFNDEF OPENGL}
    class procedure R_MaskedAdjustY(var yl: integer; const yh: integer); static;
    class procedure R_DrawMaskedColumn_Batch(column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0); static;
    class procedure R_FillSpriteInfo_MT(const parms: Pspriterenderinfo_t); static;
    class procedure R_FillSpriteInfo_BatchMT(const parms: Pspriterenderinfo_t); static;
    class procedure R_DrawMaskedColumn_BatchMT(column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0); static;
    class procedure R_DrawMaskedColumnMT(column: Pcolumn_t; const depthscale: fixed_t; mo: Pmobj_t;
      baseclip: integer = -1; const renderflags: Cardinal = 0); static;
    class procedure R_DrawVisSprite(vis: Pvissprite_t; const playerweapon: boolean = false); static;
    class procedure R_DrawVisSpriteLight(vis: Pvissprite_t; x1: integer; x2: integer); static;
{$ENDIF}
    class procedure R_ProjectSprite(thing: Pmobj_t); static;
    class procedure R_DrawPSprite(psp: Ppspdef_t); static;
    class procedure R_DrawPlayerSprites; static;
{$IFNDEF OPENGL}
    class function R_PrepareSprite(const spr: Pvissprite_t; const islight: Boolean = False): boolean; static;
    class procedure R_DrawSprite(spr: Pvissprite_t); static;
    class procedure R_DrawSpriteLight(spr: Pvissprite_t); static;
    class procedure R_MarkLights; static;
    class procedure R_DoDrawMasked; static;
{$ENDIF}
    class function RIT_ProjectAdditionalThing(mo: Pmobj_t): boolean; static;
  end;

const
  translaterotations: array[1..3] of array [0..31] of integer = (
    ( 0,  1,  2,  3,  4,  5,  6,  7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1),
    ( 0,  8,  1,  9,  2, 10,  3, 11,  4, 12,  5, 13,  6, 14,  7, 15, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1),
    ( 0, 16,  8, 17,  1, 18,  9, 19,  2, 20, 10, 21,  3, 22, 11, 23,  4, 24, 12, 25,  5, 26, 13, 27,  6, 28, 14, 29,  7, 30, 15, 31)
  );

const
  MAXMODELRADIUS = 384 * FRACUNIT;

//==============================================================================
//
// R_ConfigureSpriteDefs
// The builder of the sprite definitions of IdTech1\Renderer, given by the composition root
//
//==============================================================================
class procedure TRendererThings.R_ConfigureSpriteDefs(const ASpriteDefs: IRendererSpriteDefs);
begin
  TRendererThingsLocal.sprite_defs := ASpriteDefs;
end;

//==============================================================================
//
// R_InitSpriteDefs
// Pass a null terminated list of sprite names
//  (4 chars exactly) to be used.
// Builds the sprite rotation matrixes to account
//  for horizontally flipped sprites.
// Will report an error if the lumps are inconsistant.
// Only called at startup.
//
// Sprite lump names are 4 characters for the actor,
//  a letter for the frame and a number for the rotation.
// A sprite that is flippable will have an additional
//  letter/number appended.
// The rotation character can be 0 to signify no rotations.
//
// The frames are built by TRendererSpriteDefs; here they are copied to the
//  tables of the zone memory that the renderer reads.
//
//==============================================================================
class procedure TRendererThingsLocal.R_InitSpriteDefs(namelist: PIntegerArray);
var
  names: TArray<Integer>;
  defs: TArray<TRendererSpriteDefinition>;
  i: integer;
  j: integer;
  k: integer;
begin
  // count the number of sprite names

  TRendererThings.numspritespresent := 0;
  while namelist[TRendererThings.numspritespresent] <> 0 do
    inc(TRendererThings.numspritespresent);

  if TRendererThings.numspritespresent = 0 then
    exit;

  if not Assigned(sprite_defs) then
    I_Error('R_InitSpriteDefs(): R_ConfigureSpriteDefs() was not called');

  TRendererThings.sprites := TZoneRoutines.Z_Malloc(TRendererThings.numspritespresent * SizeOf(spritedef_t), PU_STATIC, nil);
  TDelphiRoutines.ZeroMemory(TRendererThings.sprites, TRendererThings.numspritespresent * SizeOf(spritedef_t));

  SetLength(names, TRendererThings.numspritespresent);
  for i := 0 to TRendererThings.numspritespresent - 1 do
    names[i] := namelist[i];

  try
    defs := sprite_defs.Build(names);
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;

  for i := 0 to TRendererThings.numspritespresent - 1 do
  begin
    TRendererThings.sprites[i].numframes := Length(defs[i].Frames);
    if TRendererThings.sprites[i].numframes = 0 then
      continue;

    // allocate space for the frames present and copy them to it
    TRendererThings.sprites[i].spriteframes :=
      TZoneRoutines.Z_Malloc(TRendererThings.sprites[i].numframes * SizeOf(spriteframe_t), PU_STATIC, nil);
    for j := 0 to TRendererThings.sprites[i].numframes - 1 do
    begin
      TRendererThings.sprites[i].spriteframes[j].rotate := defs[i].Frames[j].Rotate;
      for k := 0 to 31 do
      begin
        TRendererThings.sprites[i].spriteframes[j].lump[k] := defs[i].Frames[j].Lump[k];
        TRendererThings.sprites[i].spriteframes[j].flip[k] := defs[i].Frames[j].Flip[k];
      end;
    end;
  end;
end;

//==============================================================================
//
// GAME FUNCTIONS
//
// R_InitNegoArray
//
//==============================================================================
class procedure TRendererThings.R_InitNegoArray;
var
  i: integer;
begin
  if TRendererThingsLocal.negosize < TGameDefState.SCREENWIDTH then
  begin
    for i := TRendererThingsLocal.negosize to TGameDefState.SCREENWIDTH - 1 do
      negonearray[i] := -1;
    TRendererThingsLocal.negosize := TGameDefState.SCREENWIDTH;
  end;
end;

//==============================================================================
//
// R_InitSprites
// Called at program start.
//
//==============================================================================
class procedure TRendererThings.R_InitSprites(namelist: PIntegerArray);
begin
  R_InitNegoArray;

  TRendererThingsLocal.funny_rotations := TDStringList.Create;
  TRendererThingsLocal.wrong_frames := TDStringList.Create;
  TRendererThingsLocal.R_InitSpriteDefs(namelist);
{$IFNDEF OPENGL}
  TRendererSpriteSort.R_InitSpriteSort;
{$ENDIF}
end;

//==============================================================================
//
// R_ClearSprites
// Called at frame start.
//
//==============================================================================
class procedure TRendererThings.R_ClearSprites;
begin
  vissprite_p := 0;
end;

//==============================================================================
//
// R_NewVisSprite
//
// JVAL Now we allocate a new visprite dynamically
//
//==============================================================================
class function TRendererThings.R_NewVisSprite: Pvissprite_t;
begin
  if vissprite_p = visspritessize then
  begin
    TDelphiRoutines.realloc(pointer(vissprites), visspritessize * SizeOf(Pvissprite_t), (128 +
      visspritessize) * SizeOf(Pvissprite_t));
    visspritessize := visspritessize + 128;
  end;
  if vissprite_p > maxvissprite then
  begin
    maxvissprite := vissprite_p;
    vissprites[vissprite_p] := TZoneRoutines.Z_Malloc(SizeOf(vissprite_t), PU_LEVEL, nil);
  end;
  result := vissprites[vissprite_p];
  inc(vissprite_p);
end;

//==============================================================================
//
// R_ShutDownSprites
//
//==============================================================================
class procedure TRendererThings.R_ShutDownSprites;
begin
  TDelphiRoutines.realloc(pointer(vissprites), visspritessize * SizeOf(Pvissprite_t), 0);
{$IFNDEF OPENGL}
  TRendererSpriteSort.R_ShutDownSpriteSort;
{$ENDIF}
  TRendererThingsLocal.funny_rotations.Free;
  TRendererThingsLocal.wrong_frames.Free;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_MaskedAdjustY
//
//==============================================================================
class procedure TRendererThingsLocal.R_MaskedAdjustY(var yl: integer; const yh: integer);
var
  testfrac: fixed_t;
begin
  testfrac := TRendererColumnDrawers.dc_texturemid + (yl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  while true do
  begin
    if testfrac >= 0 then
      exit;
    inc(yl);
    if yl > yh then
      exit;
    testfrac := testfrac + TRendererColumnDrawers.dc_iscale;
  end;
end;

//
// R_DrawMaskedColumn
// Used for sprites and masked mid textures.
// Masked means: partly transparent, i.e. stored
//  in posts/runs of opaque pixels.
//
type
  R_DrawMaskedColumn_t = procedure (column: Pcolumn_t; const depthscale: fixed_t; const mo: Pmobj_t = nil; baseclip: integer = -1; const renderflags: Cardinal = 0);

//==============================================================================
//
// R_DrawMaskedColumn
//
//==============================================================================
class procedure TRendererThings.R_DrawMaskedColumn(column: Pcolumn_t; const depthscale: fixed_t; const mo: Pmobj_t = nil;
  baseclip: integer = -1; const renderflags: Cardinal = 0);
var
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  fc_x, cc_x: integer;
  delta, prevdelta: integer;
  tallpatch: boolean;
  dodepthbuffer: boolean;
begin
  basetexturemid := TRendererColumnDrawers.dc_texturemid;

  fc_x := mfloorclip[TRendererColumnDrawers.dc_x];
  cc_x := mceilingclip[TRendererColumnDrawers.dc_x];

  delta := 0;
  tallpatch := false;

  if baseclip = -1 then
    baseclip := TRendererDraw.viewheight - 1;

  dodepthbuffer := TRendererDepthBuffer.depthbufferactive;
  while column.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    delta := delta + column.topdelta;
    topscreen := sprtopscreen + int64(spryscale * delta);
    bottomscreen := topscreen + int64(spryscale * column.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= fc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= cc_x then
      TRendererColumnDrawers.dc_yl := cc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= fc_x then
      TRendererColumnDrawers.dc_yh := fc_x - 1;
    if TRendererColumnDrawers.dc_yh >= baseclip then
      TRendererColumnDrawers.dc_yh := baseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(column) + 3);
      TRendererColumnDrawers.dc_texturemid := basetexturemid - (delta * FRACUNIT);
      TRendererThingsLocal.R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      if dodepthbuffer then // JVAL: 3d Floors
      begin
        if renderflags and VSF_TRANSPARENCY <> 0 then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.colfunc, depthscale) // JVAL: 3d Floors
        else
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.colfunc, depthscale) // JVAL: 3d Floors
      end
      else
        TRendererMain.colfunc();

      if domaskedzbuffer then
        if renderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawMaskedColumnToZBuffer(mo, depthscale);
    end;
    if not tallpatch then
    begin
      prevdelta := column.topdelta;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
      if column.topdelta > prevdelta then
        delta := 0
      else
        tallpatch := true;
    end
    else
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
  end;
  TRendererColumnDrawers.dc_texturemid := basetexturemid;
end;

//==============================================================================
// R_DrawMaskedColumn2
//
// For Walls only
//
//==============================================================================
class procedure TRendererThings.R_DrawMaskedColumn2(const mc2h: integer; const depthscale: fixed_t); // Use dc_source32
var
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  fc_x, cc_x: integer;
begin
  basetexturemid := TRendererColumnDrawers.dc_texturemid;

  fc_x := mfloorclip[TRendererColumnDrawers.dc_x];
  cc_x := mceilingclip[TRendererColumnDrawers.dc_x];

  topscreen := sprtopscreen;
  bottomscreen := topscreen + int64(spryscale * mc2h);

  TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
  if TRendererColumnDrawers.dc_yl <= cc_x then
    TRendererColumnDrawers.dc_yl := cc_x + 1;

  TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
  if TRendererColumnDrawers.dc_yh >= fc_x then
    TRendererColumnDrawers.dc_yh := fc_x - 1;

  if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
  begin
    // Drawn by either R_DrawColumn
    //  or (SHADOW) R_DrawFuzzColumn
    //  or R_DrawColumnAverage
    //  or R_DrawTranslatedColumn
    if TRendererDepthBuffer.depthbufferactive then                   // JVAL: 3d Floors
      TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.colfunc) // JVAL: 3d Floors
    else
      TRendererMain.colfunc();

    if domaskedzbuffer then
      TRendererZBuffer.R_DrawMaskedColumnToZBuffer(nil, depthscale);
  end;

  TRendererColumnDrawers.dc_texturemid := basetexturemid;
end;

// JVAL: batch column drawing
type
  DrawMaskedColumn_Batch_t = procedure (column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0);

//==============================================================================
//
// R_DrawMaskedColumn_Batch
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumn_Batch(column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0);
var
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  fc_x, cc_x: integer;
  delta, prevdelta: integer;
  tallpatch: boolean;
begin
  basetexturemid := TRendererColumnDrawers.dc_texturemid;

  fc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  cc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  delta := 0;
  tallpatch := false;

  if baseclip = -1 then
    baseclip := TRendererDraw.viewheight - 1;

  while column.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    delta := delta + column.topdelta;
    topscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * delta);
    bottomscreen := topscreen + int64(TRendererThings.spryscale * column.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= fc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= cc_x then
      TRendererColumnDrawers.dc_yl := cc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= fc_x then
      TRendererColumnDrawers.dc_yh := fc_x - 1;
    if TRendererColumnDrawers.dc_yh >= baseclip then
      TRendererColumnDrawers.dc_yh := baseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(column) + 3);
      TRendererColumnDrawers.dc_texturemid := basetexturemid - (delta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      TRendererMain.batchcolfunc();

      if TRendererThings.domaskedzbuffer then
        if renderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawBatchMaskedColumnToZBuffer(mo, depthscale);
    end;
    if not tallpatch then
    begin
      prevdelta := column.topdelta;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
      if column.topdelta > prevdelta then
        delta := 0
      else
        tallpatch := true;
    end
    else
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := basetexturemid;
end;

//==============================================================================
//
// R_FillSpriteInfo_MT
//
//==============================================================================
class procedure TRendererThingsLocal.R_FillSpriteInfo_MT(const parms: Pspriterenderinfo_t);
begin
  parms.dc_x := TRendererColumnDrawers.dc_x;
  parms.dc_yh := TRendererColumnDrawers.dc_yh;
  parms.dc_yl := TRendererColumnDrawers.dc_yl;
//  parms.dc_iscale := dc_iscale;
  parms.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  parms.dc_source := TRendererColumnDrawers.dc_source;
//  parms.dc_alpha := dc_alpha;
//  parms.dc_fog := dc_fog; // JVAL: Mars fog sectors
  parms.num_batch_columns := TRendererBatchColumnDrawers.num_batch_columns;
//  parms.dc_colormap := dc_colormap;
//  parms.dc_colormap32 := dc_colormap32;
  parms.proc := spritefunc_mt;
end;

//==============================================================================
//
// R_FillSpriteInfo_BatchMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_FillSpriteInfo_BatchMT(const parms: Pspriterenderinfo_t);
begin
  parms.dc_x := TRendererColumnDrawers.dc_x;
  parms.dc_yh := TRendererColumnDrawers.dc_yh;
  parms.dc_yl := TRendererColumnDrawers.dc_yl;
//  parms.dc_iscale := dc_iscale;
  parms.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  parms.dc_source := TRendererColumnDrawers.dc_source;
//  parms.dc_alpha := dc_alpha;
//  parms.dc_fog := dc_fog; // JVAL: Mars fog sectors
  parms.num_batch_columns := TRendererBatchColumnDrawers.num_batch_columns;
//  parms.dc_colormap := dc_colormap;
//  parms.dc_colormap32 := dc_colormap32;
  parms.proc := batchspritefunc_mt;
end;

//==============================================================================
//
// R_DrawMaskedColumn_BatchMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumn_BatchMT(column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0);
var
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  fc_x, cc_x: integer;
  delta, prevdelta: integer;
  tallpatch: boolean;
begin
  basetexturemid := TRendererColumnDrawers.dc_texturemid;

  fc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  cc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  delta := 0;
  tallpatch := false;

  if baseclip = -1 then
    baseclip := TRendererDraw.viewheight - 1;

  while column.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    delta := delta + column.topdelta;
    topscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * delta);
    bottomscreen := topscreen + int64(TRendererThings.spryscale * column.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= fc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= cc_x then
      TRendererColumnDrawers.dc_yl := cc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= fc_x then
      TRendererColumnDrawers.dc_yh := fc_x - 1;
    if TRendererColumnDrawers.dc_yh >= baseclip then
      TRendererColumnDrawers.dc_yh := baseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(column) + 3);
      TRendererColumnDrawers.dc_texturemid := basetexturemid - (delta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);

      R_FillSpriteInfo_BatchMT(TRendererSprite.R_SpriteAddMTInfo);

      if TRendererThings.domaskedzbuffer then
        if renderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawBatchMaskedColumnToZBuffer(mo, depthscale);
    end;
    if not tallpatch then
    begin
      prevdelta := column.topdelta;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
      if column.topdelta > prevdelta then
        delta := 0
      else
        tallpatch := true;
    end
    else
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := basetexturemid;
end;

//==============================================================================
//
// R_DrawMaskedColumnMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumnMT(column: Pcolumn_t; const depthscale: fixed_t; mo: Pmobj_t;
  baseclip: integer = -1; const renderflags: Cardinal = 0);
var
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  fc_x, cc_x: integer;
  delta, prevdelta: integer;
  tallpatch: boolean;
  dodepthbuffer: boolean;
begin
  basetexturemid := TRendererColumnDrawers.dc_texturemid;

  fc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  cc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  delta := 0;
  tallpatch := false;

  if baseclip = -1 then
    baseclip := TRendererDraw.viewheight - 1;

  dodepthbuffer := TRendererDepthBuffer.depthbufferactive;
  while column.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    delta := delta + column.topdelta;
    topscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * delta);
    bottomscreen := topscreen + int64(TRendererThings.spryscale * column.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= fc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= cc_x then
      TRendererColumnDrawers.dc_yl := cc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= fc_x then
      TRendererColumnDrawers.dc_yh := fc_x - 1;
    if TRendererColumnDrawers.dc_yh >= baseclip then
      TRendererColumnDrawers.dc_yh := baseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(column) + 3);
      TRendererColumnDrawers.dc_texturemid := basetexturemid - (delta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      if dodepthbuffer then // JVAL: 3d Floors
      begin
        if renderflags and VSF_TRANSPARENCY <> 0 then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.colfunc, depthscale) // JVAL: 3d Floors
        else
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.colfunc, depthscale) // JVAL: 3d Floors
      end
      else
        R_FillSpriteInfo_MT(TRendererSprite.R_SpriteAddMTInfo);

      if TRendererThings.domaskedzbuffer then
        if renderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawMaskedColumnToZBuffer(mo, depthscale);
    end;
    if not tallpatch then
    begin
      prevdelta := column.topdelta;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
      if column.topdelta > prevdelta then
        delta := 0
      else
        tallpatch := true;
    end
    else
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := basetexturemid;
end;

// R_DrawVisSprite
//  mfloorclip and mceilingclip should also be set.
//
const
  MIN_SPRITE_SIZE_MT = 64;

//==============================================================================
//
// R_DrawVisSprite
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawVisSprite(vis: Pvissprite_t; const playerweapon: boolean = false);
var
  column: Pcolumn_t;
  texturecolumn: integer;
  checkcolumn: integer;
  vismo: Pmobj_t;
  renderflags: Cardinal;
  frac: fixed_t;
  patch: Ppatch_t;
  xiscale: integer;
  baseclip: fixed_t;
  last_dc_x: integer;
  last_texturecolumn: integer;
  last_fc_x: smallint;
  last_cc_x: smallint;
  save_dc_x: integer;
  dmcproc: R_DrawMaskedColumn_t;
  dmcproc_batch: DrawMaskedColumn_Batch_t;
  do_mt: boolean;
  dbscale: fixed_t;
begin
  vismo := vis.mo;
  renderflags := vis.renderflags;
  if playerweapon then
    patch := TSpriteTextureRoutines.W_CacheSpriteNum(vis.patch + TRendererData.firstspritelump, nil, PU_STATIC) // JVAL: Images as sprites
  else
    patch := TSpriteTextureRoutines.W_CacheSpriteNum(vis.patch + TRendererData.firstspritelump, vismo.translationtable, PU_STATIC); // JVAL: Images as sprites

  TRendererColumnDrawers.dc_colormap := vis.colormap;

  spritefunc_mt := nil;
  batchspritefunc_mt := nil;

  if TRendererHires.videomode = vm32bit then
  begin
    TRendererColumnDrawers.dc_colormap32 := TRendererMain.R_GetColormap32(TRendererColumnDrawers.dc_colormap);
    if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
      TRendererColumnDrawers.dc_lightlevel := -1
    else
      TRendererColumnDrawers.dc_lightlevel := TRendererMain.R_GetColormapLightLevel(TRendererColumnDrawers.dc_colormap);
  end;

  if TRendererColumnDrawers.dc_colormap = nil then
  begin
    // NULL colormap = shadow draw
{$IFDEF DOOM_OR_HERETIC}
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc;
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc;
{$ENDIF}
{$IFDEF HEXEN}
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc;
    TRendererMain.batchcolfunc := nil;
  end
  else if vis.mobjflags and (MF_SHADOW or MF_ALTSHADOW) <> 0 then
  begin
    // NULL colormap = shadow draw
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc;
    TRendererMain.batchcolfunc := nil;
{$ENDIF}
{$IFDEF STRIFE}
    // NULL colormap = shadow draw
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc1;
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc1;
  end
  else if vis.mobjflags and MF_SHADOW <> 0 then
  begin
    if vis.mobjflags and MF_TRANSLATION = 0 then
    begin
      if vis.mobjflags and MF_MVIS <> 0 then
      begin
        TRendererMain.colfunc := TRendererMain.fuzzcolfunc2;
        TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
      end
      else
      begin
        TRendererMain.colfunc := TRendererMain.fuzzcolfunc1;
        TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc1;
      end;
    end
    else
    begin
      TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
        (TDelphiRoutines._SHR((vis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
      TRendererMain.colfunc := TRendererMain.fuzztranscolfunc;
      TRendererMain.batchcolfunc := TRendererMain.batchfuzztranscolfunc;
    end;
  end
  else if vis.mobjflags and MF_MVIS <> 0 then
  begin
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc2;
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
{$ENDIF}
  end
  else if vis.mobjflags and MF_TRANSLATION <> 0 then
  begin
    TRendererMain.colfunc := TRendererMain.transcolfunc;
    TRendererMain.batchcolfunc := TRendererMain.batchtranscolfunc;
    TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
{$IFDEF HEXEN}vis._class * ((MAXPLAYERS - 1) * 256) +
{$ENDIF}
      (TDelphiRoutines._SHR((vis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
  end
  else if TRendererHires.usetransparentsprites and (vismo <> nil) and (vismo.renderstyle = mrs_translucent) then
  begin
    TRendererColumnDrawers.dc_alpha := vismo.alpha;
{$IFDEF DOOM_OR_STRIFE}
    TRendererTrans8.curtrans8table := TRendererTrans8.R_GetTransparency8table(TRendererColumnDrawers.dc_alpha);
{$ENDIF}
    TRendererMain.colfunc := TRendererMain.alphacolfunc;
    spritefunc_mt := TRendererMain.alphacolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.batchtalphacolfunc;
    batchspritefunc_mt := TRendererMain.batchtalphacolfunc_mt;
  end
  else if TRendererHires.usetransparentsprites and (vismo <> nil) and (vismo.renderstyle = mrs_add) then
  begin
    TRendererColumnDrawers.dc_alpha := vismo.alpha;
    TRendererTrans8.curadd8table := TRendererTrans8.R_GetAdditive8table(TRendererColumnDrawers.dc_alpha);
    if vis.scale > FRACUNIT then
    begin
      TRendererMain.colfunc := TRendererMain.addcolfunc_smallstep;
      spritefunc_mt := TRendererMain.addcolfunc_smallstep_mt;
    end
    else
    begin
      TRendererMain.colfunc := TRendererMain.addcolfunc;
      spritefunc_mt := TRendererMain.addcolfunc_mt;
    end;
    TRendererMain.batchcolfunc := TRendererMain.batchaddcolfunc;
    batchspritefunc_mt := TRendererMain.batchaddcolfunc_mt;
  end
  else if TRendererHires.usetransparentsprites and (vismo <> nil) and (vismo.renderstyle = mrs_subtract) then
  begin
    TRendererColumnDrawers.dc_alpha := vismo.alpha;
    TRendererTrans8.cursubtract8table := TRendererTrans8.R_GetSubtractive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.colfunc := TRendererMain.subtractcolfunc;
    spritefunc_mt := TRendererMain.subtractcolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.batchsubtractcolfunc;
    batchspritefunc_mt := TRendererMain.batchsubtractcolfunc_mt;
  end
  else if TRendererHires.usetransparentsprites and (vis.mobjflags_ex and MF_EX_TRANSPARENT <> 0) then
  begin
    TRendererMain.colfunc := TRendererMain.averagecolfunc;
    spritefunc_mt := TRendererMain.averagecolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.batchtaveragecolfunc;
    batchspritefunc_mt := TRendererMain.batchtaveragecolfunc_mt;
  end
  else
  begin
    TRendererMain.colfunc := TRendererMain.maskedcolfunc;
    spritefunc_mt := TRendererMain.maskedcolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.basebatchcolfunc;
    batchspritefunc_mt := TRendererMain.basebatchcolfunc_mt;
  end;

  TRendererColumnDrawers.dc_iscale := TEngineFixedRoutines.FixedDivEx(FRACUNIT, vis.scale);
  if vis.infoscale = FRACUNIT then
    dbscale := vis.scale
  else
{$IFDEF CPUX86}
    dbscale := trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * (FRACUNIT / vis.infoscale) * FRACUNIT);
{$ELSE}
    dbscale := TX87Double.TruncReciprocalProduct(FRACUNIT, TRendererColumnDrawers.dc_iscale, vis.infoscale);
{$ENDIF}

  TRendererColumnDrawers.dc_fog := vis.fog; // JVAL: Mars fog sectors

  TRendererColumnDrawers.dc_texturemid := vis.texturemid;
  frac := vis.startfrac;
  TRendererThings.spryscale := vis.scale;
  TRendererThings.sprtopscreen := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, TRendererThings.spryscale);

  if (vis.footclip <> 0) and not playerweapon then
    baseclip := TEngineFixedRoutines.FixedInt((TRendererThings.sprtopscreen + TEngineFixedRoutines.FixedMul(patch.height * FRACUNIT, TRendererThings.spryscale) - TEngineFixedRoutines.FixedMul(vis.footclip, TRendererThings.spryscale)))
  else
    baseclip := TRendererDraw.viewheight - 1;

  xiscale := vis.xiscale;
  TRendererColumnDrawers.dc_x := vis.x1;

  do_mt := TSystemRoutines.usemultithread and (vis.x2 - vis.x1 > MIN_SPRITE_SIZE_MT);

  if do_mt and Assigned(spritefunc_mt) then
    dmcproc := @R_DrawMaskedColumnMT
  else
    dmcproc := @TRendererThings.R_DrawMaskedColumn;

  if TRendererDepthBuffer.depthbufferactive or (xiscale > FRACUNIT div 2) or (xiscale < -FRACUNIT div 2) or not TRendererBatchColumnDrawers.optimizedthingsrendering or not Assigned(TRendererMain.batchcolfunc) then
  begin
    while TRendererColumnDrawers.dc_x <= vis.x2 do
    begin
      texturecolumn := Cardinal(frac) shr FRACBITS;

      column := Pcolumn_t(NativeInt(patch) + patch.columnofs[texturecolumn]);
      dmcproc(column, dbscale, vismo, baseclip, renderflags);
      frac := frac + xiscale;
      inc(TRendererColumnDrawers.dc_x);
    end;
    TRendererSprite.R_SpriteRenderMT;
  end
  else
  begin // JVAL: batch column drawing
    if do_mt and Assigned(batchspritefunc_mt) then
      dmcproc_batch := @R_DrawMaskedColumn_BatchMT
    else
      dmcproc_batch := @R_DrawMaskedColumn_Batch;
    last_dc_x := TRendererColumnDrawers.dc_x;
    last_texturecolumn := Cardinal(frac) shr FRACBITS;
    last_fc_x := TRendererThings.mfloorclip[last_dc_x];
    last_cc_x := TRendererThings.mceilingclip[last_dc_x];
    while TRendererColumnDrawers.dc_x <= vis.x2 do
    begin
      checkcolumn := Cardinal(frac) shr FRACBITS;
      if (last_fc_x <> TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x]) or
         (last_cc_x <> TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x]) or
         (last_texturecolumn <> checkcolumn) then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - last_dc_x;
        texturecolumn := last_texturecolumn;
        last_texturecolumn := checkcolumn;
        last_fc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
        last_cc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
        save_dc_x := last_dc_x;
        last_dc_x := TRendererColumnDrawers.dc_x;
        column := Pcolumn_t(NativeInt(patch) + patch.columnofs[texturecolumn]);
        TRendererColumnDrawers.dc_x := save_dc_x;
        if TRendererBatchColumnDrawers.num_batch_columns > 1 then
          dmcproc_batch(column, vismo, dbscale, baseclip, renderflags)
        else
          dmcproc(column, dbscale, vismo, baseclip, renderflags);
        TRendererColumnDrawers.dc_x := last_dc_x;
      end;
      frac := frac + xiscale;
      inc(TRendererColumnDrawers.dc_x);
    end;
    TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - last_dc_x;
    if TRendererBatchColumnDrawers.num_batch_columns > 0 then
    begin
      column := Pcolumn_t(NativeInt(patch) + patch.columnofs[last_texturecolumn]);
      TRendererColumnDrawers.dc_x := last_dc_x;
      if TRendererBatchColumnDrawers.num_batch_columns > 1 then
        dmcproc_batch(column, vismo, dbscale, baseclip, renderflags)
      else
        dmcproc(column, dbscale, vismo, baseclip, renderflags);
    end;
    TRendererSprite.R_SpriteRenderMT;
  end;

  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
end;

//==============================================================================
//
// R_DrawVisSpriteLight
// Used for sprites that emit light
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawVisSpriteLight(vis: Pvissprite_t; x1: integer; x2: integer);
var
  texturecolumn: integer;
  frac: fixed_t;
  fracstep: fixed_t;
  patch: Ppatch_t;
  topscreen: int64;
  bottomscreen: int64;
  basetexturemid: fixed_t;
  last_dc_x: integer;
  save_dc_x: integer;
  last_texturecolumn: integer;
  last_floorclip, last_ceilingclip: SmallInt;
  checkcolumn: integer;
  ltopdelta: integer;
  llength: integer;
begin
  patch := TSpriteTextureRoutines.W_CacheSpriteNum(vis.patch + TRendererData.firstspritelump, nil, PU_STATIC); // JVAL: Images as sprites

  frac := vis.startfrac * LIGHTBOOSTSIZE div patch.width;
  fracstep := vis.xiscale * (LIGHTBOOSTSIZE shr 1) div patch.width;
  TRendererThings.spryscale := vis.scale * patch.height div (LIGHTBOOSTSIZE shr 1);
  TRendererColumnDrawers.dc_iscale := TEngineFixedRoutines.FixedDivEx(FRACUNIT, TRendererThings.spryscale);
  TRendererThings.sprtopscreen := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(vis.texturemid2, vis.scale);

  if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
  // JVAL: if in invulnerability mode use white color
  begin
    TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
    TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
  end
  else if vis.fog then  // JVAL: Mars fog sectors
  begin
    TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
    TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
  end
  else if vis.mobjflags_ex and MF_EX_LIGHT <> 0 then
  begin
    if vis.mobjflags_ex and MF_EX_REDLIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.redlightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchredlightcolfunc;
    end
    else if vis.mobjflags_ex and MF_EX_GREENLIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.greenlightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchgreenlightcolfunc;
    end
    else if vis.mobjflags_ex and MF_EX_BLUELIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.bluelightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchbluelightcolfunc;
    end
    else if vis.mobjflags_ex and MF_EX_YELLOWLIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.yellowlightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchyellowlightcolfunc;
    end
    else
    begin
      TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
    end;
  end
  else
  begin
    TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
    TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
  end;

  TRendererColumnDrawers.dc_x := x1;
  if TRendererDepthBuffer.depthbufferactive or (fracstep > FRACUNIT div 2) or not TRendererBatchColumnDrawers.optimizedthingsrendering or not Assigned(TRendererMain.batchlightcolfunc) then
  begin
    while TRendererColumnDrawers.dc_x <= x2 do
    begin
      texturecolumn := Cardinal(frac) shr FRACBITS;
      if Cardinal(texturecolumn) < LIGHTBOOSTSIZE then
      begin
        ltopdelta := TRendererLightsState.lighboostlookup[texturecolumn].topdelta;
        llength := TRendererLightsState.lighboostlookup[texturecolumn].length;
        TRendererColumnDrawers.dc_source32 := @TRendererLightsState.lightboost[texturecolumn * LIGHTBOOSTSIZE + ltopdelta];

        basetexturemid := TRendererColumnDrawers.dc_texturemid;

        topscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * ltopdelta);
        bottomscreen := topscreen + int64(TRendererThings.spryscale * llength);

        TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
        TRendererColumnDrawers.dc_texturemid := (TRendererMain.centery - TRendererColumnDrawers.dc_yl) * TRendererColumnDrawers.dc_iscale;
        if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
          TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

        TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
        if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
          TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

        if frac < 256 * FRACUNIT then
          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            if TRendererDepthBuffer.depthbufferactive then                             // JVAL: 3d Floors
              TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.lightcolfunc)  // JVAL: 3d Floors
            else
              TRendererMain.lightcolfunc();

        TRendererColumnDrawers.dc_texturemid := basetexturemid;
      end;

      frac := frac + fracstep;
      inc(TRendererColumnDrawers.dc_x);
    end;
  end
  else
  begin
    last_dc_x := TRendererColumnDrawers.dc_x;
    last_texturecolumn := Cardinal(frac) shr FRACBITS;
    last_floorclip := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
    last_ceilingclip := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
    while TRendererColumnDrawers.dc_x <= x2 do
    begin
      checkcolumn := Cardinal(frac) shr FRACBITS;
      if (last_floorclip <> TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x]) or
         (last_ceilingclip <> TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x]) or
         (last_texturecolumn <> checkcolumn) or
         (TRendererColumnDrawers.dc_x = x2) then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - last_dc_x;
        texturecolumn := last_texturecolumn;
        last_texturecolumn := checkcolumn;
        last_floorclip := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
        last_ceilingclip := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
        save_dc_x := last_dc_x;
        last_dc_x := TRendererColumnDrawers.dc_x;

        if Cardinal(texturecolumn) < LIGHTBOOSTSIZE then
        begin
          ltopdelta := TRendererLightsState.lighboostlookup[texturecolumn].topdelta;
          llength := TRendererLightsState.lighboostlookup[texturecolumn].length;
          TRendererColumnDrawers.dc_source32 := @TRendererLightsState.lightboost[texturecolumn * LIGHTBOOSTSIZE + ltopdelta];

          basetexturemid := TRendererColumnDrawers.dc_texturemid;

          topscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * ltopdelta);
          bottomscreen := topscreen + int64(TRendererThings.spryscale * llength);

          TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(topscreen + (FRACUNIT - 1));
          TRendererColumnDrawers.dc_texturemid := (TRendererMain.centery - TRendererColumnDrawers.dc_yl) * TRendererColumnDrawers.dc_iscale;
          if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
            TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

          TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(bottomscreen - 1);
          if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
            TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

          if frac < 256 * FRACUNIT then
            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              TRendererColumnDrawers.dc_x := save_dc_x;
              if TRendererBatchColumnDrawers.num_batch_columns > 1 then
                TRendererMain.batchlightcolfunc()
              else
                TRendererMain.lightcolfunc();
              TRendererColumnDrawers.dc_x := last_dc_x;
            end;

          TRendererColumnDrawers.dc_texturemid := basetexturemid;
        end;

      end;

      frac := frac + fracstep;
      inc(TRendererColumnDrawers.dc_x);
    end;
  end;

  TZoneRoutines.Z_ChangeTag(patch, PU_CACHE);
end;
{$ENDIF}

// JVAL: Up to 32 sprite rotations
//==============================================================================
//
// R_ProjectSprite
// Generates a vissprite for a thing
//  if it might be visible.
//
//==============================================================================
class procedure TRendererThingsLocal.R_ProjectSprite(thing: Pmobj_t);
var
  tr_x: fixed_t;
  tr_y: fixed_t;
  gxt: fixed_t;
  gyt: fixed_t;
  tx: fixed_t;
  tz: fixed_t;
  xscale: fixed_t;
  x1: integer;
  x2: integer;
  sprdef: Pspritedef_t;
  sprframe: Pspriteframe_t;
  lump: integer;
  rot: Cardinal;
  flip: boolean;
  vis: Pvissprite_t;
  ang: angle_t;
  sec: Psector_t;
{$IFDEF OPENGL}
  checksides: boolean;
  modelflag: integer;
{$ELSE}
  index: integer;
  iscale: fixed_t;
{$IFDEF DOOM_OR_STRIFE}
  heightsec: integer;
  plheightsec: integer;
{$ENDIF}
  gzt: integer;
  voxelflag: integer;
  vx1, vx2: integer;
  mid: Psector_t; // JVAL: 3d floors
  midn: integer;  // JVAL: 3d floors
  sprlights: PBytePArray; // JVAL: 3d floors
  scaledtop: fixed_t;
  vr3: fixed_t;
{$ENDIF}
  soffset, swidth: fixed_t;
  infoscale: fixed_t;
  frm: integer;
begin
  if (thing.player = TRendererMain.viewplayer) and not TRendererCameras.chasecamera then
    exit;

  if thing.rendervalidcount = TRendererMain.rendervalidcount then
    exit;

  thing.rendervalidcount := TRendererMain.rendervalidcount;

  // Never make a vissprite when MF2_DONTDRAW is flagged.
{$IFDEF HERETIC_OR_HEXEN}
  if thing.flags2 and MF2_DONTDRAW <> 0 then
{$ELSE}
  if thing.flags2_ex and MF2_EX_DONTDRAW <> 0 then
{$ENDIF}
    exit;

  // transform the origin point
  tr_x := thing.x - TRendererMain.viewx;
  tr_y := thing.y - TRendererMain.viewy;

  gxt := TEngineFixedRoutines.FixedMul(tr_x, TRendererMain.viewcos);
  gyt := -TEngineFixedRoutines.FixedMul(tr_y, TRendererMain.viewsin);

  tz := gxt - gyt;

{$IFNDEF OPENGL}
  // JVAL voxel support
  voxelflag := 0;
  if TRendererVoxels.r_drawvoxels then
    if thing.state.voxels <> nil then
      voxelflag := 1;
{$ENDIF}

  // thing is behind view plane?
{$IFDEF OPENGL}
  if ((thing.state.voxels <> nil) and TGlVoxelRoutines.gl_drawvoxels) or ((thing.state.models <> nil) and TGlModelRoutines.gl_drawmodels) then
    modelflag := 1
  else
    modelflag := 0;
  checksides := (TRendererMain.absviewpitch < 35) and (thing.state.dlights = nil) and
   (thing.state.models = nil) and (thing.state.voxels = nil);

  if checksides then
{$ENDIF}
    if tz < MINZ - 128 * FRACUNIT *
{$IFDEF OPENGL}modelflag
{$ELSE} voxelflag
{$ENDIF} then
      exit;

  xscale := TEngineFixedRoutines.FixedDiv(TRendererMain.projection, tz);
{$IFDEF OPENGL}
  if modelflag = 0 then
{$ENDIF}
    if xscale <= 0 then
      exit;

  gxt := -TEngineFixedRoutines.FixedMul(tr_x, TRendererMain.viewsin);
  gyt := TEngineFixedRoutines.FixedMul(tr_y, TRendererMain.viewcos);
  tx := -(gyt + gxt);

  // too far off the side?
{$IFDEF OPENGL}
  if checksides then
{$ENDIF}
    if abs(tx) > 4 * tz then
      exit;

  // decide which patch to use for sprite relative to player
  sprdef := @TRendererThings.sprites[thing.sprite];

  if sprdef.numframes <= 0 then
  begin
    sprdef := @TRendererThings.sprites[Ord(SPR_TNT1)];
    sprframe := @sprdef.spriteframes[0];
  end
  else
  begin
    frm := thing.frame and FF_FRAMEMASK;
    if TDelphiRoutines.IsIntegerInRange(frm, 0, sprdef.numframes) then
      sprframe := @sprdef.spriteframes[frm]
    else
    begin
      if wrong_frames.IndexOf(thing.info.name) < 0 then
      begin
        wrong_frames.Add(thing.info.name);
        I_Warning('R_ProjectSprite(): Sprite for "%s" is missing frame ' + Chr(Ord('A') + frm) + '.'#13#10, [thing.info.name]);
      end;
      sprdef := @TRendererThings.sprites[Ord(SPR_TNT1)];
      sprframe := @sprdef.spriteframes[0];
    end;
  end;

  if sprframe = nil then
  begin
    I_DevError('R_ProjectSprite(): Sprite for "%s" is NULL.'#13#10, [thing.info.name]);
    exit;
  end;

  // JVAL: Up to 32 sprite rotations
  case sprframe.rotate of
  0:  // 1 angle
    begin
      // use single rotation for all views
      lump := sprframe.lump[0];
      flip := sprframe.flip[0];
    end;
  1:  // 8 angles
    begin
      // choose a different rotation based on player view
      ang := TRendererMain.R_PointToAngle(thing.x, thing.y);
      rot := (ang - thing.angle + Cardinal(ANG45 div 2) * 9) shr 29;
      lump := sprframe.lump[rot];
      flip := sprframe.flip[rot];
    end;
  2:  // 16 angles
    begin
      // choose a different rotation based on player view
      ang := TRendererMain.R_PointToAngle(thing.x, thing.y);
      rot := translaterotations[2, (ang - thing.angle + Cardinal(ANG45 div 4) * 17) shr 28];
      lump := sprframe.lump[rot];
      flip := sprframe.flip[rot];
    end;
  3:  // 32 angles
    begin
      // choose a different rotation based on player view
      ang := TRendererMain.R_PointToAngle(thing.x, thing.y);
      rot := translaterotations[3, (ang - thing.angle + Cardinal(ANG45 div 8) * 33) shr 27];
      lump := sprframe.lump[rot];
      flip := sprframe.flip[rot];
    end;
  else
    if funny_rotations.IndexOf(thing.info.name) < 0 then
    begin
      funny_rotations.Add(thing.info.name);
      I_Warning('R_ProjectSprite(): Sprite for "%s" has funny rotations.'#13#10, [thing.info.name]);
    end;
    // use single rotation for all views
    lump := sprframe.lump[0];
    flip := sprframe.flip[0];
  end;

  infoscale := thing.scale;
  soffset := TEngineFixedRoutines.FixedMul(TRendererData.spriteoffset[lump] + thing.spriteDX, infoscale);
  tx := tx - soffset;
  x1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(tx, xscale));
{$IFNDEF OPENGL}
  // JVAL: 20200528 - Approximate sqrt(2) with 3 div 2 ;-)
  vr3 := thing.state.voxelradius * 3;
  vx1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(tx + soffset - vr3 div 2, xscale));
{$ENDIF}

  // off the right side?
{$IFDEF OPENGL}
  if checksides then
    if modelflag = 0 then
{$ELSE}
  if voxelflag = 0 then
{$ENDIF}
    if x1 > TRendererDraw.viewwidth then
      exit;

  swidth := TEngineFixedRoutines.FixedMul(TRendererData.spritewidth[lump], infoscale);
  tx := tx + swidth;
  x2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(tx, xscale)) - 1;
{$IFNDEF OPENGL}
  // JVAL: 20200528 - Approximate sqrt(2) with 3 div 2 ;-)
  vx2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(tx - swidth + vr3, xscale));
{$ENDIF}

  // off the left side
{$IFDEF OPENGL}
  if checksides then
    if modelflag = 0 then
{$ELSE}
  if voxelflag = 0 then
{$ENDIF}
    if x2 < 0 then
      exit;

{$IFDEF OPENGL}
  if modelflag = 0 then
{$ENDIF}
  if x2 < x1 then
    exit; // SOS
  sec := Psubsector_t(thing.subsector).sector;
{$IFNDEF OPENGL}
  scaledtop := TEngineFixedRoutines.FixedMul(TRendererData.spritetopoffset[lump] + thing.spriteDY, infoscale);
  gzt := thing.z + scaledtop;
{$IFDEF DOOM_OR_STRIFE}
  heightsec := sec.heightsec;

  if heightsec <> -1 then   // only clip things which are in special sectors
  begin
    plheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    if plheightsec <> -1 then
    begin
      if TRendererMain.viewz < TSetupBaseRoutines.sectors[plheightsec].floorheight then
      begin
        if thing.z >= TSetupBaseRoutines.sectors[heightsec].floorheight then
          Exit;
      end
      else
      begin
        if gzt < TSetupBaseRoutines.sectors[heightsec].floorheight then
          Exit;
      end;

      if TRendererMain.viewz > TSetupBaseRoutines.sectors[plheightsec].ceilingheight then
      begin
        if (gzt < TSetupBaseRoutines.sectors[heightsec].ceilingheight) and
           (TRendererMain.viewz >= TSetupBaseRoutines.sectors[heightsec].ceilingheight) then
           Exit;
      end
      else
      begin
        if thing.z >= TSetupBaseRoutines.sectors[heightsec].ceilingheight then
           Exit;
      end;
    end;
  end;
{$ENDIF}
{$ENDIF}

  // store information in a vissprite
  vis := TRendererThings.R_NewVisSprite;
  vis.mobjflags := thing.flags;
  vis.mobjflags_ex := thing.flags_ex or (thing.state.flags_ex and MF_EX_STATE_MASK); // JVAL: extended flags passed to vis
  vis.mo := thing;
  vis.scale := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, tz); // JVAL For correct aspect
  vis.infoscale := infoscale;
{$IFDEF HEXEN}
  if thing.flags and MF_TRANSLATION <> 0 then
  begin
    if thing.player <> nil then
      vis._class := Ord(Pplayer_t(thing.player)._class)
    else
      vis._class := thing.special1;
    if vis._class > 2 then
      vis._class := 0
    else if vis._class < 0 then
      vis._class := 0;
  end
  else
    vis._class := 0;
{$ENDIF}
{$IFNDEF OPENGL}
  vis.cache := nil;
  vis.lightcache := nil;
{$IFDEF DOOM_OR_STRIFE}
  vis.heightsec := heightsec;
{$ENDIF}
  if voxelflag <> 0 then
    vis.renderflags := VSF_VOXEL  // JVAL voxel support
  else
    vis.renderflags := 0;
  vis.gx := thing.x;
  vis.gy := thing.y;
  vis.gz := thing.z;
  vis.gzt := gzt;
  // foot clipping
{$IFDEF HERETIC}
  if (thing.flags2 and MF2_FEETARECLIPPED <> 0) and (thing.z <= sec.floorheight) then
    vis.footclip := 10 * FRACUNIT
  else
    vis.footclip := 0;
{$ELSE}
  vis.footclip := thing.floorclip;
{$ENDIF}
  vis.texturemid := TEngineFixedRoutines.FixedDiv(thing.z - TRendererMain.viewz - vis.footclip, infoscale) + TRendererData.spritetopoffset[lump] + thing.spriteDY;
  vis.texturemid2 := vis.texturemid + TRendererData.spritetopoffset[lump] + thing.spriteDY;
  if x1 <= 0 then
    vis.x1 := 0
  else
    vis.x1 := x1;
  if x2 >= TRendererDraw.viewwidth then
    vis.x2 := TRendererDraw.viewwidth - 1
  else
    vis.x2 := x2;
  if vx1 <= 0 then
    vis.vx1 := 0
  else
    vis.vx1 := vx1;
  if vx2 >= TRendererDraw.viewwidth then
    vis.vx2 := TRendererDraw.viewwidth - 1
  else
    vis.vx2 := vx2;

  // JVAL: 20200528
  if vis.vx1 > vis.x1 then
    vis.vx1 := vis.x1;
  if vis.vx2 < vis.x2 then
    vis.vx2 := vis.x2;

  iscale := TEngineFixedRoutines.FixedDiv(FRACUNIT, xscale);

  // JVAL: 3d Floors
  sprlights := TRendererThings.spritelights;
  if TRenderer3dFloors.hasExtrafloors then
  begin
    if scaledtop < 60 * FRACUNIT then
      vis.ceilingz := vis.gz + 60 * FRACUNIT
    else
      vis.ceilingz := vis.gzt;

    if thing.ceilingz < vis.ceilingz then
      vis.ceilingz := thing.ceilingz;

    midn := sec.midsec;
    if midn >= 0 then
    begin
      mid := @TSetupBaseRoutines.sectors[midn];
      if vis.gz < mid.floorheight then
        sprlights := TRenderer3dFloors.spritelights2;
    end;
  end;

  if flip <> (thing.flags3_ex and MF3_EX_FLIPSPRITE <> 0) then
  begin
    vis.startfrac := TRendererData.spritewidth[lump] - 1;
    vis.xiscale := -iscale;
  end
  else
  begin
    vis.startfrac := 0;
    vis.xiscale := iscale;
  end;
{$ENDIF}
{$IFDEF OPENGL}
  vis.flip := flip <> (thing.flags3_ex and MF3_EX_FLIPSPRITE <> 0);
{$ENDIF}

{$IFNDEF OPENGL}
  if vis.x1 > x1 then
    vis.startfrac := vis.startfrac + TEngineFixedRoutines.FixedDiv(vis.xiscale, infoscale) * (vis.x1 - x1);
{$ENDIF}
  vis.patch := lump;

  vis.fog := sec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors

{$IFNDEF OPENGL}  // JVAL: 3d Floors
  // get light level
{$IFDEF DOOM_OR_HERETIC}
  if thing.flags and MF_SHADOW <> 0 then
  begin
    // shadow draw
    vis.colormap := nil;
  end
  else
{$ENDIF} if TRendererMain.fixedcolormap <> nil then
  begin
    // fixed map
    vis.colormap := TRendererMain.fixedcolormap;
  end
  else if thing.frame and FF_FULLBRIGHT <> 0 then
  begin
    // full bright
    if vis.fog then // JVAL: Mars fog sectors
      vis.colormap := TRendererData.fog_colormaps
    else
      vis.colormap := TRendererData.colormaps;
  end
  else
  begin
    // diminished light
    index := TDelphiRoutines._SHR(xscale, LIGHTSCALESHIFT);

    if index >= MAXLIGHTSCALE then
      index := MAXLIGHTSCALE - 1
    else if index < 0 then
      index := 0;

    vis.colormap := sprlights[index]; // JVAL: 3d Floors
  end;

  if (vis.colormap = nil) or
{$IFDEF HEXEN}(vis.mobjflags and (MF_SHADOW or MF_ALTSHADOW) <> 0) or
{$ENDIF}
{$IFDEF STRIFE}(vis.mobjflags and MF_SHADOW <> 0) or
{$ENDIF}
     (TRendererHires.usetransparentsprites and (vis.mo <> nil) and (vis.mo.renderstyle in [mrs_translucent, mrs_add, mrs_subtract])) or
     (TRendererHires.usetransparentsprites and (vis.mobjflags_ex and MF_EX_TRANSPARENT <> 0)) then
    vis.renderflags := vis.renderflags or VSF_TRANSPARENCY;
{$ENDIF}

{$IFDEF OPENGL}
  TGlRenderRoutines.gld_AddSprite(vis); // JVAL: OPENGL
{$ENDIF}
end;

//==============================================================================
//
// R_AddSprites
// During BSP traversal, this adds sprites by sector.
//
//==============================================================================
class procedure TRendererThings.R_AddSprites(sec: Psector_t);
var
  thing: Pmobj_t;
  lightnum: integer;
{$IFNDEF OPENGL}
  lightnum2: integer;
{$ENDIF}
begin
  // BSP is traversed by subsector.
  // A sector might have been split into several
  // subsectors during BSP building.
  // Thus we check whether its already added.
  if sec.validcount = TRendererMain.validcount then
    exit;

  // Well, now it will be done.
  sec.validcount := TRendererMain.validcount;

{$IFNDEF OPENGL}
  TRenderer3dFloors.hasExtraFloors := TRenderer3dFloors.hasExtraFloors or (sec.midsec >= 0);  // JVAL: 3d Floors
{$ENDIF}

  lightnum := TDelphiRoutines._SHR(sec.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if sec.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
{$IFNDEF OPENGL}
    TRendererColumnDrawers.dc_fog := true;
{$ENDIF}
    if lightnum <= 0 then
      spritelights := @TRendererMain.fog_scalelight[0]
    else if lightnum >= LIGHTLEVELS then
      spritelights := @TRendererMain.fog_scalelight[LIGHTLEVELS - 1]
    else
      spritelights := @TRendererMain.fog_scalelight[lightnum];
  end
  else
  begin
{$IFNDEF OPENGL}
    TRendererColumnDrawers.dc_fog := false;
{$ENDIF}
    if lightnum <= 0 then
      spritelights := @TRendererMain.scalelight[0]
    else if lightnum >= LIGHTLEVELS then
      spritelights := @TRendererMain.scalelight[LIGHTLEVELS - 1]
    else
      spritelights := @TRendererMain.scalelight[lightnum];
  end;

  // JVAL: 3d Floors
{$IFNDEF OPENGL}
  if sec.midsec >= 0 then
  begin
    lightnum2 := TDelphiRoutines._SHR(TSetupBaseRoutines.sectors[sec.midsec].lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
    if TSetupBaseRoutines.sectors[sec.midsec].renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
    begin
      if lightnum2 <= 0 then
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[0]
      else if lightnum2 >= LIGHTLEVELS then
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[LIGHTLEVELS - 1]
      else
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[lightnum2];
    end
    else
    begin
      if lightnum2 <= 0 then
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[0]
      else if lightnum2 >= LIGHTLEVELS then
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[LIGHTLEVELS - 1]
      else
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[lightnum2];
    end;
  end;
{$ENDIF}

  // Handle all things in sector.
  thing := sec.thinglist;
  while thing <> nil do
  begin
    TRendererThingsLocal.R_ProjectSprite(thing);
    thing := thing.snext;
  end;
end;

//
// R_DrawPSprite
//
{$IFDEF HERETIC}
const
  PSpriteSY: array[0..Ord(NUMWEAPONS) - 1] of fixed_t = (
    0, // staff
    5 * FRACUNIT, // goldwand
    15 * FRACUNIT, // crossbow
    15 * FRACUNIT, // blaster
    15 * FRACUNIT, // skullrod
    15 * FRACUNIT, // phoenix rod
    15 * FRACUNIT, // mace
    15 * FRACUNIT, // gauntlets
    15 * FRACUNIT // beak
    );
{$ENDIF}
{$IFDEF HEXEN}
// Y-adjustment values for full screen (4 weapons)
const
  FPSpriteSY: array[0..Ord(NUMCLASSES) - 1, 0..Ord(NUMWEAPONS) - 1] of fixed_t = (
    (-10 * FRACUNIT,              0,  20 * FRACUNIT, 10 * FRACUNIT),  // Fighter
    (             0,  10 * FRACUNIT,  10 * FRACUNIT,             0),  // Cleric
    (  9 * FRACUNIT,  20 * FRACUNIT,  20 * FRACUNIT, 20 * FRACUNIT),  // Mage
    ( 10 * FRACUNIT,  10 * FRACUNIT,  10 * FRACUNIT, 10 * FRACUNIT)   // Pig
  );
{$ENDIF}

//==============================================================================
//
// R_DrawPSprite
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawPSprite(psp: Ppspdef_t);
var
  tx: fixed_t;
  x1: integer;
  x2: integer;
  sprdef: Pspritedef_t;
  sprframe: Pspriteframe_t;
  lump: integer;
{$IFNDEF OPENGL}
  flip: boolean;
{$ENDIF}
  vis: Pvissprite_t;
  avis: vissprite_t;
{$IFDEF OPENGL}
  lightlevel: integer; // JVAL OPENGL
{$ENDIF}
begin
  // decide which patch to use

  sprdef := @TRendererThings.sprites[Ord(psp.state.sprite)];

{$IFDEF SPEED}
  // Speed Haste still has the weapons of the tables of Doom and none of their sprites (the car
  // has no weapon): a sprite without frames is not drawn, as R_ProjectSprite does for the things
  if (psp.state.frame and FF_FRAMEMASK) >= sprdef.numframes then
    exit;
{$ENDIF}

  sprframe := @sprdef.spriteframes[psp.state.frame and FF_FRAMEMASK];

  lump := sprframe.lump[0];
{$IFNDEF OPENGL}
  flip := sprframe.flip[0];
{$ENDIF}

  // calculate edges of the shape
  tx := psp.sx - 160 * FRACUNIT;

  tx := tx - TRendererData.spriteoffset[lump];
  if TRendererMain.viewplayer.mo <> nil then
    tx := tx - TRendererMain.viewplayer.mo.spriteDX;
  x1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TRendererMain.centerxshift + TEngineFixedRoutines.FixedMul(tx, TRendererThings.pspritescalep));

  // off the right side
  if x1 > TRendererDraw.viewwidth then
    exit;

  tx := tx + TRendererData.spritewidth[lump];
  x2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TRendererMain.centerxshift + TEngineFixedRoutines.FixedMul(tx, TRendererThings.pspritescalep)) - 1;

  // off the left side
  if x2 < 0 then
    exit;

  // store information in a vissprite
  vis := @avis;
  TDelphiRoutines.ZeroMemory(vis, SizeOf(vissprite_t));
  vis.mo := TRendererMain.viewplayer.mo;
  vis.texturemid := (BASEYCENTER * FRACUNIT) - (psp.sy - TRendererData.spritetopoffset[lump]);
  if TRendererMain.viewplayer.mo <> nil then
    vis.texturemid := vis.texturemid + TRendererMain.viewplayer.mo.spriteDY;

{$IFDEF HERETIC}
  if TRendererMain.screenblocks > 10 then
    vis.texturemid := vis.texturemid - PSpriteSY[Ord(TRendererMain.viewplayer.readyweapon)];
{$ENDIF}
{$IFDEF HEXEN}
  if TRendererMain.screenblocks > 10 then
    vis.texturemid := vis.texturemid - FPSpriteSY[Ord(TRendererMain.viewplayer._class), Ord(TRendererMain.viewplayer.readyweapon)];
  vis._class := 0;
{$ENDIF}
  if x1 < 0 then
    vis.x1 := 0
  else
    vis.x1 := x1;
  if x2 >= TRendererDraw.viewwidth then
    vis.x2 := TRendererDraw.viewwidth - 1
  else
    vis.x2 := x2;

  vis.scale := TRendererThings.pspriteyscale;

{$IFNDEF OPENGL}
  if flip then
  begin
    vis.xiscale := -TRendererThings.pspriteiscalep;
    vis.startfrac := TRendererData.spritewidth[lump] - 1;
  end
  else
  begin
    vis.xiscale := TRendererThings.pspriteiscalep;
    vis.startfrac := 0;
  end;

  if vis.x1 > x1 then
    vis.startfrac := vis.startfrac + vis.xiscale * (vis.x1 - x1);
{$ENDIF}
  vis.patch := lump;

  vis.fog := false; // JVAL: Mars fog sectors

{$IFNDEF OPENGL}
{$IFDEF DOOM_OR_HERETIC}
  if (TRendererMain.viewplayer.powers[Ord(pw_invisibility)] > 4 * 32) or
     (TRendererMain.viewplayer.powers[Ord(pw_invisibility)] and 8 <> 0) then
  begin
    // shadow draw
    vis.colormap := nil;
  end
  else
{$ENDIF}
{$ENDIF}if TRendererMain.fixedcolormap <> nil then
  begin
    // fixed color
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    vis.colormap := TRendererMain.fixedcolormap;
{$ENDIF}
{$IFDEF OPENGL}
    lightlevel := 255;
{$ENDIF}
  end
  else if psp.state.frame and FF_FULLBRIGHT <> 0 then
  begin
    // full bright
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    vis.colormap := TRendererData.colormaps;
{$ENDIF}
{$IFDEF OPENGL}
    lightlevel := 255;
{$ENDIF}
  end
  else
  begin
    // local light
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    vis.colormap := TRendererThings.spritelights[MAXLIGHTSCALE - 1];
{$ENDIF}
{$IFDEF OPENGL}
    lightlevel := Psubsector_t(vis.mo.subsector).sector.lightlevel + TRendererMain.extralight shl LIGHTSEGSHIFT
{$ENDIF}
  end;

  vis.infoscale := FRACUNIT;
{$IFDEF OPENGL}
  TGlRenderRoutines.gld_DrawWeapon(lump, vis, lightlevel); // JVAL OPENGL
{$ELSE}
  R_DrawVisSprite(vis, true); // JVAL OPENGL
{$ENDIF}
end;

//==============================================================================
//
// R_DrawPlayerSprites
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawPlayerSprites;
var
  i: integer;
  lightnum: integer;
  playerlightlevel: integer;  // JVAL: 3d Floors
  s: Psector_t; // JVAL: 3d Floors
begin
  // get light level
  s := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector;
  if s.midsec >= 0 then
  begin
    if TRendererMain.viewplayer.mo.z > TSetupBaseRoutines.sectors[s.midsec].floorheight then
      playerlightlevel := s.lightlevel
    else
      playerlightlevel := TSetupBaseRoutines.sectors[s.midsec].lightlevel;
  end
  else
    playerlightlevel := s.lightlevel;

  lightnum :=
    TDelphiRoutines._SHR(playerlightlevel, LIGHTSEGSHIFT) + // JVAL: 3d Floors
    TRendererMain.extralight;

  if lightnum <= 0 then
    TRendererThings.spritelights := @TRendererMain.scalelight[0]
  else if lightnum >= LIGHTLEVELS then
    TRendererThings.spritelights := @TRendererMain.scalelight[LIGHTLEVELS - 1]
  else
    TRendererThings.spritelights := @TRendererMain.scalelight[lightnum];

  // clip to screen bounds
  TRendererThings.mfloorclip := @TRendererThings.screenheightarray;
  TRendererThings.mceilingclip := @TRendererThings.negonearray;

  // add all active psprites
  if TRendererMain.shiftangle < 128 then
    TRendererMain.centerxshift := TRendererMain.shiftangle * FRACUNIT div 40 * TRendererDraw.viewwidth
  else
    TRendererMain.centerxshift := - (255 - TRendererMain.shiftangle) * FRACUNIT div 40 * TRendererDraw.viewwidth;
  for i := 0 to Ord(NUMPSPRITES) - 1 do
  begin
    if TRendererMain.viewplayer.psprites[i].state <> nil then
      R_DrawPSprite(@TRendererMain.viewplayer.psprites[i]);
  end;
end;

{$IFNDEF OPENGL}
//==============================================================================
//
// R_SignalPrepareMasked;
//
//==============================================================================
class procedure TRendererThings.R_SignalPrepareMasked;
begin
  maskedpreparesignal := true;
end;

//==============================================================================
//
// R_PrepareSprite
//
//==============================================================================
class function TRendererThingsLocal.R_PrepareSprite(const spr: Pvissprite_t; const islight: Boolean = False): boolean;
var
  sx1: integer;
  sx2: integer;
  x: integer;
  cache: Pvisspritecache_t;
  item: Pvisspritecacheitem_t;
  ds: Pdrawseg_t;
  scale: fixed_t;
  lowscale: fixed_t;
  silhouette: integer;
begin
  if TRendererThings.spritecachepos + SizeOf(visspritecache_t) > SPRITECACHESIZESAFELIMIT then
  begin
    Result := false;
    exit;
  end;

  cache := @TRendererThings.spritecache[TRendererThings.spritecachepos];
  if islight then
    spr.lightcache := cache
  else
    spr.cache := cache;

  cache.cachesize := 0;

  if islight then
  begin
    x := (spr.x2 - spr.x1) div 2;
    sx1 := spr.x1 - x;
    sx2 := spr.x2 + x;
    if sx1 < 0 then
      sx1 := 0;
    if sx2 >= TRendererDraw.viewwidth then
      sx2 := TRendererDraw.viewwidth - 1;

    if sx2 < sx1 then
    begin
      Result := True;
      exit; // SOS
    end;
  end
  else if spr.renderflags and VSF_VOXEL <> 0 then
  begin
    sx1 := spr.vx1;
    sx2 := spr.vx2;
  end
  else
  begin
    sx1 := spr.x1;
    sx2 := spr.x2;
  end;

  TRendererSegs2.R_GetDrawsegsForRange(sx1, sx2, cache.fdrawsegs, cache.fds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  while cache.fds_p > 0 do
  begin
    dec(cache.fds_p);
    ds := cache.fdrawsegs[cache.fds_p];
    // determine if the drawseg obscures the sprite
    if (ds.x1 > sx2) or (ds.x2 < sx1) or ds.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    item := @cache.cache[cache.cachesize];
    item.ds := ds;

    if ds.scale1 > ds.scale2 then
    begin
      lowscale := ds.scale2;
      scale := ds.scale1;
    end
    else
    begin
      lowscale := ds.scale1;
      scale := ds.scale2;
    end;

    if (scale < spr.scale) or
       ((lowscale < spr.scale) and not TRendererMain.R_PointOnSegSide(spr.gx, spr.gy, ds.curline)) then
    begin
      if ds.x1 < sx1 then
        item.r1 := sx1
      else
        item.r1 := ds.x1;
      if ds.x2 > sx2 then
        item.r2 := sx2
      else
        item.r2 := ds.x2;

      if (ds.thicksidecol <> nil) and (ds.maskedtexturecol <> nil) then
      begin
        item.operation := CACHE_OP_THICK_AND_MASKED;
        Inc(cache.cachesize);
        continue;
      end;
      if ds.thicksidecol <> nil then
      begin
        item.operation := CACHE_OP_THICK;
        Inc(cache.cachesize);
        continue;
      end;
      if ds.maskedtexturecol <> nil then
      begin
        item.operation := CACHE_OP_MASKED;
        Inc(cache.cachesize);
        continue;
      end;
      continue;
    end;

    if ds.x1 < sx1 then
      item.r1 := sx1
    else
      item.r1 := ds.x1;
    if ds.x2 > sx2 then
      item.r2 := sx2
    else
      item.r2 := ds.x2;

    // clip this piece of the sprite
    silhouette := ds.silhouette;

    if spr.gz >= ds.bsilheight then
      silhouette := silhouette and not SIL_BOTTOM;

    if spr.gzt <= ds.tsilheight then
      silhouette := silhouette and not SIL_TOP;

    if silhouette = 1 then
    begin
      item.operation := CACHE_OP_SIL1;
      Inc(cache.cachesize);
      continue;
    end
    else if silhouette = 2 then
    begin
      item.operation := CACHE_OP_SIL2;
      Inc(cache.cachesize);
      continue;
    end
    else if silhouette = 3 then
    begin
      item.operation := CACHE_OP_SIL3;
      Inc(cache.cachesize);
      continue;
    end;
  end;

  TRendererThings.spritecachepos := TRendererThings.spritecachepos + SizeOf(visspritecache_t) + (cache.cachesize - 1) * SizeOf(visspritecacheitem_t);
  Result := True;
end;

//==============================================================================
//
// R_ExecuteSpriteCache
//
//==============================================================================
class procedure TRendererThings.R_ExecuteSpriteCache(const cache: Pvisspritecache_t);
var
  i: integer;
  ds: Pdrawseg_t;
  x: integer;
  item: Pvisspritecacheitem_t;
begin
  for i := 0 to cache.cachesize - 1 do
  begin
    item := @cache.cache[i];
    case item.operation of
      CACHE_OP_THICK:
        begin
          TRenderer3dFloors.R_RenderThickSideRange(item.ds, item.r1, item.r2);
        end;
      CACHE_OP_MASKED:
        begin
          TRendererSegs.R_RenderMaskedSegRange(item.ds, item.r1, item.r2);
        end;
      CACHE_OP_THICK_AND_MASKED:
        begin
          TRenderer3dFloors.R_RenderThickSideRange(item.ds, item.r1, item.r2);
          TRendererSegs.R_RenderMaskedSegRange(item.ds, item.r1, item.r2);
        end;
      CACHE_OP_SIL1:
        begin
          ds := item.ds;
          for x := item.r1 to item.r2 do
            if clipbot[x] = -2 then
              clipbot[x] := ds.sprbottomclip[x];
        end;
      CACHE_OP_SIL2:
        begin
          ds := item.ds;
          for x := item.r1 to item.r2 do
            if cliptop[x] = -2 then
              cliptop[x] := ds.sprtopclip[x];
        end;
      CACHE_OP_SIL3:
        begin
          ds := item.ds;
          for x := item.r1 to item.r2 do
          begin
            if clipbot[x] = -2 then
              clipbot[x] := ds.sprbottomclip[x];
            if cliptop[x] = -2 then
              cliptop[x] := ds.sprtopclip[x];
          end;
        end;
    end;
  end;
end;

//==============================================================================
//
// R_PrepareMaked
//
//==============================================================================
class procedure TRendererThings.R_PrepareMasked;
var
  i: integer;
  spr: Pvissprite_t;
  dolight: Boolean;
begin
  spritecachepos := 0;
  maskedpreparesignal := false;
  dolight := (TRendererLights.uselightboost and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum <> INVERSECOLORMAP)) or
       (TRendererLights.uselightboostgodmode and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum = INVERSECOLORMAP));
  for i := 0 to vissprite_p - 1 do
  begin
    spr := vissprites[i];
    if dolight then
      if spr.mobjflags_ex and MF_EX_LIGHT <> 0 then
        if not TRendererThingsLocal.R_PrepareSprite(spr, True) then
          Break;
    if not TRendererThingsLocal.R_PrepareSprite(spr) then
      Break;
    if maskedpreparesignal then
      Break;
  end;
end;

//==============================================================================
//
// R_DrawSprite
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawSprite(spr: Pvissprite_t);
var
  ds: Pdrawseg_t;
  x: integer;
  sx1: integer;
  sx2: integer;
  r1: integer;
  r2: integer;
  scale: fixed_t;
  lowscale: fixed_t;
  silhouette: integer;
  i: integer;
  cache: Pvisspritecache_t;
  size: integer;
{$IFDEF DOOM_OR_STRIFE}
  h, mh: fixed_t;
  plheightsec: integer;
{$ENDIF}
  fds_p: integer;
  fdrawsegs: Pdrawsegsbuffer_t;
begin
  sx1 := spr.x1;
  sx2 := spr.x2;
  size := sx2 - sx1 + 1;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[sx1], - 2, size);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[sx1], - 2, size);

  if spr.cache <> nil then
  begin
    cache := spr.cache;
    TRendererThings.R_ExecuteSpriteCache(cache);
    fdrawsegs := cache.fdrawsegs;
    fds_p := cache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForVissprite(spr, fdrawsegs, fds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for i := fds_p - 1 downto 0 do
  begin
    ds := fdrawsegs[i];
    // determine if the drawseg obscures the sprite
    if (ds.x1 > sx2) or (ds.x2 < sx1) or ds.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if ds.scale1 > ds.scale2 then
    begin
      lowscale := ds.scale2;
      scale := ds.scale1;
    end
    else
    begin
      lowscale := ds.scale1;
      scale := ds.scale2;
    end;

    if (scale < spr.scale) or
       ((lowscale < spr.scale) and not TRendererMain.R_PointOnSegSide(spr.gx, spr.gy, ds.curline)) then
    begin
      if ds.x1 < sx1 then
        r1 := sx1
      else
        r1 := ds.x1;
      if ds.x2 > sx2 then
        r2 := sx2
      else
        r2 := ds.x2;

      // masked mid texture?
      if ds.thicksidecol <> nil then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(ds, r1, r2); // JVAL: 3d Floors
      if ds.maskedtexturecol <> nil then
        TRendererSegs.R_RenderMaskedSegRange(ds, r1, r2);
      // seg is behind sprite
      continue;
    end;

    if ds.x1 < sx1 then
      r1 := sx1
    else
      r1 := ds.x1;
    if ds.x2 > sx2 then
      r2 := sx2
    else
      r2 := ds.x2;

    // clip this piece of the sprite
    silhouette := ds.silhouette;

    if spr.gz >= ds.bsilheight then
      silhouette := silhouette and not SIL_BOTTOM;

    if spr.gzt <= ds.tsilheight then
      silhouette := silhouette and not SIL_TOP;

    if silhouette = 1 then
    begin
      // bottom sil
      for x := r1 to r2 do
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
    end
    else if silhouette = 2 then
    begin
      // top sil
      for x := r1 to r2 do
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
    end
    else if silhouette = 3 then
    begin
      // both
      for x := r1 to r2 do
      begin
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
      end;
    end;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/27/98:
  // Clip the sprite against deep water and/or fake ceilings.
  // killough 4/9/98: optimize by adding mh
  // killough 4/11/98: improve sprite clipping for underwater/fake ceilings

  if spr.heightsec <> -1 then  // only things in specially marked sectors
  begin
    plheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    mh := TSetupBaseRoutines.sectors[spr.heightsec].floorheight;
    if mh > spr.gz then
    begin
      mh := mh - TRendererMain.viewz;
      h := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(mh, spr.scale);
      if h >= 0 then
      begin
        h := h div FRACUNIT;
        if h < TRendererDraw.viewheight then
        begin
          if (mh <= 0) or ((plheightsec <> -1) and (TRendererMain.viewz > TSetupBaseRoutines.sectors[plheightsec].floorheight)) then
          begin
            for x := sx1 to sx2 do
              if (TRendererThings.clipbot[x] = -2) or (h < TRendererThings.clipbot[x]) then
                TRendererThings.clipbot[x] := h;
          end
          else if (plheightsec <> -1) and (TRendererMain.viewz <= TSetupBaseRoutines.sectors[plheightsec].floorheight) then
          begin
            for x := sx1 to sx2 do
              if (TRendererThings.cliptop[x] = -2) or (h > TRendererThings.cliptop[x]) then
                TRendererThings.cliptop[x] := h;
          end;
        end;
      end;
    end;

    mh := TSetupBaseRoutines.sectors[spr.heightsec].ceilingheight;
    if mh < spr.gzt then
    begin
      h := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(mh - TRendererMain.viewz, spr.scale);
      if h >= 0 then
      begin
        h := h div FRACUNIT;
        if h < TRendererDraw.viewheight then
        begin
          if (plheightsec <> -1) and (TRendererMain.viewz >= TSetupBaseRoutines.sectors[plheightsec].ceilingheight) then
          begin
            for x := sx1 to sx2 do
              if (TRendererThings.clipbot[x] = -2) or (h < TRendererThings.clipbot[x]) then
                TRendererThings.clipbot[x] := h;
          end
          else
          begin
            for x := sx1 to sx2 do
              if (TRendererThings.cliptop[x] = -2) or (h > TRendererThings.cliptop[x]) then
                TRendererThings.cliptop[x] := h;
          end;
        end;
      end;
    end;
  end;

  // killough 3/27/98: end special clipping for deep water / fake ceilings
{$ENDIF}

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for x := sx1 to sx2 do
  begin
    if TRendererThings.clipbot[x] = -2 then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[x] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[x] = -2 then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[x] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  if spr.infoscale <> FRACUNIT then
  begin
    spr.scale := TEngineFixedRoutines.FixedMul(spr.scale, spr.infoscale);
    spr.xiscale := TEngineFixedRoutines.FixedDiv(spr.xiscale, spr.infoscale);
  end;

  R_DrawVisSprite(spr);
end;

//==============================================================================
//
// R_DrawSpriteLight
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawSpriteLight(spr: Pvissprite_t);
var
  ds: Pdrawseg_t;
  x: integer;
  r1: integer;
  r2: integer;
  cache: Pvisspritecache_t;
  scale: fixed_t;
  lowscale: fixed_t;
  silhouette: integer;
  i: integer;
  x1, x2: integer;
  size: integer;
  fds_p: integer;
  fdrawsegs: Pdrawsegsbuffer_t;
begin
  x := (spr.x2 - spr.x1) div 2;
  x1 := spr.x1 - x;
  x2 := spr.x2 + x;

  if x1 < 0 then
    x1 := 0;
  if x2 >= TRendererDraw.viewwidth then
    x2 := TRendererDraw.viewwidth - 1;

  if x2 < x1 then
    exit; // sos
  size := x2 - x1 + 1;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[x1], - 2, size);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[x1], - 2, size);

  if spr.lightcache <> nil then
  begin
    cache := spr.lightcache;
    TRendererThings.R_ExecuteSpriteCache(cache);
    fdrawsegs := cache.fdrawsegs;
    fds_p := cache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForRange(x1, x2, fdrawsegs, fds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for i := fds_p - 1 downto 0 do
  begin
    ds := fdrawsegs[i];
    // determine if the drawseg obscures the sprite
    if (ds.x1 > x2) or (ds.x2 < x1) or ds.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if ds.scale1 > ds.scale2 then
    begin
      lowscale := ds.scale2;
      scale := ds.scale1;
    end
    else
    begin
      lowscale := ds.scale1;
      scale := ds.scale2;
    end;

    if (scale < spr.scale) or
       ((lowscale < spr.scale) and not TRendererMain.R_PointOnSegSide(spr.gx, spr.gy, ds.curline)) then
    begin
      if ds.x1 <= x1 then
        r1 := x1
      else
        r1 := ds.x1;
      if ds.x2 >= x2 then
        r2 := x2
      else
        r2 := ds.x2;

      // masked mid texture?
      if ds.thicksidecol <> nil then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(ds, r1, r2); // JVAL: 3d Floors
      if ds.maskedtexturecol <> nil then
        TRendererSegs.R_RenderMaskedSegRange(ds, r1, r2);
      // seg is behind sprite
      continue;
    end;

    if ds.x1 <= x1 then
      r1 := x1
    else
      r1 := ds.x1;
    if ds.x2 >= x2 then
      r2 := x2
    else
      r2 := ds.x2;

    // clip this piece of the sprite
    silhouette := ds.silhouette;

    if spr.gz >= ds.bsilheight then
      silhouette := silhouette and not SIL_BOTTOM;

    if spr.gzt <= ds.tsilheight then
      silhouette := silhouette and not SIL_TOP;

    if silhouette = 1 then
    begin
      // bottom sil
      for x := r1 to r2 do
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
    end
    else if silhouette = 2 then
    begin
      // top sil
      for x := r1 to r2 do
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
    end
    else if silhouette = 3 then
    begin
      // both
      for x := r1 to r2 do
      begin
        if TRendererThings.clipbot[x] = -2 then
          TRendererThings.clipbot[x] := ds.sprbottomclip[x];
        if TRendererThings.cliptop[x] = -2 then
          TRendererThings.cliptop[x] := ds.sprtopclip[x];
      end;
    end;
  end;

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for x := x1 to x2 do
  begin
    if TRendererThings.clipbot[x] = -2 then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[x] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[x] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[x] = -2 then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[x] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[x] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  R_DrawVisSpriteLight(spr, x1, x2);
end;

//==============================================================================
//
// R_MarkLights
//
//==============================================================================
class procedure TRendererThingsLocal.R_MarkLights;
var
  i: integer;
begin
  TRendererDynLights.numdlitems := 0;
  TRendererVisLight.vislight_p := 0;
  for i := 0 to TRendererThings.vissprite_p - 1 do
    TRendererSoftLights.R_MarkDLights(TRendererThings.vissprites[i].mo);
  TRendererSoftLights.R_AddAdditionalLights;
end;

//==============================================================================
// R_DoDrawMasked
//
// R_DrawMasked
//
//==============================================================================
class procedure TRendererThingsLocal.R_DoDrawMasked;
var
  pds: Pdrawseg_t;
  spr: Pvissprite_t;
  i: integer;
  restsprites: integer;
begin
  if TRendererThings.vissprite_p > 0 then
  begin
    // draw all vissprites back to front
    if (TRendererLights.uselightboost and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum <> INVERSECOLORMAP)) or
       (TRendererLights.uselightboostgodmode and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum = INVERSECOLORMAP)) then
    begin
      // 32bit color
      for i := 0 to TRendererThings.vissprite_p - 1 do
      begin
        spr := TRendererThings.vissprites[i];
        if spr.mobjflags_ex and MF_EX_LIGHT <> 0 then
          R_DrawSpriteLight(spr);
        if spr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(spr)
        else
          R_DrawSprite(spr);
      end;
    end
    else if TRendererDepthBuffer.depthbufferactive then
    begin
      restsprites := 0;
      for i := TRendererThings.vissprite_p - 1 downto 0 do
      begin
        spr := TRendererThings.vissprites[i];
        if spr.renderflags and VSF_TRANSPARENCY <> 0 then
        begin
          restsprites := i + 1;
          Break;
        end
        else if spr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(spr)
        else
          R_DrawSprite(spr);
      end;

      for i := 0 to restsprites - 1 do
      begin
        spr := TRendererThings.vissprites[i];
        if spr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(spr)
        else
          R_DrawSprite(spr);
      end;
    end
    else
    begin
      for i := 0 to TRendererThings.vissprite_p - 1 do
      begin
        spr := TRendererThings.vissprites[i];
        if spr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(spr)
        else
          R_DrawSprite(spr);
      end;
    end;
  end;

  // render any remaining masked mid textures
  // colfunc := maskedcolfunc; // JVAL: 3d Floors
  for i := TRendererBsp.ds_p - 1 downto 0 do
  begin
    pds := TRendererBsp.drawsegs[i];
    if pds.thicksidecol <> nil then                 // JVAL: 3d Floors
      TRenderer3dFloors.R_RenderThickSideRange(pds,  pds.x1, pds.x2); // JVAL: 3d Floors
    if pds.maskedtexturecol <> nil then
      TRendererSegs.R_RenderMaskedSegRange(pds, pds.x1, pds.x2);
  end;

  TRendererDepthBuffer.R_StopDepthBuffer;  // JVAL: 3d Floors
end;

//==============================================================================
//
// R_DrawMasked_SingleThread
//
//==============================================================================
class procedure TRendererThings.R_DrawMasked_SingleThread;
begin
  TRendererSpriteSort.R_SortVisSprites;
  domaskedzbuffer := false;
  if TRendererSoftLights.r_uselightmaps then
  begin
    TRendererThingsLocal.R_MarkLights;
    if TRendererDynLights.numdlitems > 0 then
    begin
      // Draw lights - First pass - only world
      TRendererSoftLights.R_DrawLightsSingleThread(lp_solid);
      domaskedzbuffer := TRendererSoftLights.r_lightmaponmasked;
      TRendererThingsLocal.R_DoDrawMasked;
      // Draw lights - Second pass - masked
      if TRendererSoftLights.r_lightmaponmasked then
        TRendererSoftLights.R_DrawLightsSingleThread(lp_masked);
    end
    else
      TRendererThingsLocal.R_DoDrawMasked;
  end
  else
    TRendererThingsLocal.R_DoDrawMasked;
end;

//==============================================================================
//
// R_DrawMasked_MultiThread
//
//==============================================================================
class procedure TRendererThings.R_DrawMasked_MultiThread;
begin
  domaskedzbuffer := false;
  if TRendererSoftLights.r_uselightmaps then
  begin
    TRendererThingsLocal.R_MarkLights;
    if TRendererDynLights.numdlitems > 0 then
    begin
      // Draw lights - First pass - only world
      TRendererSoftLights.R_DrawLightsMultiThread(lp_solid);
      domaskedzbuffer := TRendererSoftLights.r_lightmaponmasked;
      TRendererThingsLocal.R_DoDrawMasked;
      // Draw lights - Second pass - masked
      if TRendererSoftLights.r_lightmaponmasked then
        TRendererSoftLights.R_DrawLightsMultiThread(lp_masked);
    end
    else
      TRendererThingsLocal.R_DoDrawMasked;
  end
  else
    TRendererThingsLocal.R_DoDrawMasked;
end;
{$ENDIF}

//==============================================================================
//
// RIT_ProjectAdditionalThing
//
//==============================================================================
class function TRendererThingsLocal.RIT_ProjectAdditionalThing(mo: Pmobj_t): boolean;
begin
  if (mo.state.voxels <> nil)
{$IFDEF OPENGL} or (mo.state.models <> nil)
{$ENDIF} then
    R_ProjectSprite(mo);
  // keep checking
  result := true;
end;

//==============================================================================
//
// R_ProjectAdditionalThings
//
//==============================================================================
class procedure TRendererThings.R_ProjectAdditionalThings;
var
  x: integer;
  y: integer;
  xl: integer;
  xh: integer;
  yl: integer;
  yh: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    yh := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) + MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    yl := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) - MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    xh := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) + MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgx));
    xl := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) - MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    yh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy + MAXMODELRADIUS - TSetupBaseRoutines.bmaporgy);
    yl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy - MAXMODELRADIUS - TSetupBaseRoutines.bmaporgy);
    xh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx + MAXMODELRADIUS - TSetupBaseRoutines.bmaporgx);
    xl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx - MAXMODELRADIUS - TSetupBaseRoutines.bmaporgx);
  end;

  for y := yl to yh do
    for x := xl to xh do
      TMapUtilRoutines.P_BlockThingsIterator(x, y, TRendererThingsLocal.RIT_ProjectAdditionalThing);
end;

//==============================================================================
//
// R_DrawPlayer
//
//==============================================================================
class procedure TRendererThings.R_DrawPlayer;
var
  old_centery: fixed_t;
  old_centeryfrac: fixed_t;
begin
  // draw the psprites on top of everything
  //  but does not draw on side views
  if (TRendererMain.viewangleoffset = 0) and not TRendererCameras.chasecamera then
  begin
    // Restore z-axis shift
    if TGameDefState.zaxisshift then
    begin
      old_centery := TRendererMain.centery;
      old_centeryfrac := TRendererMain.centeryfrac;
      TRendererMain.centery := TRendererDraw.viewheight div 2;
      TRendererMain.centeryfrac := TRendererMain.centery * FRACUNIT;
      TRendererThingsLocal.R_DrawPlayerSprites;
      TRendererMain.centery := old_centery;
      TRendererMain.centeryfrac := old_centeryfrac;
    end
    else
      TRendererThingsLocal.R_DrawPlayerSprites;
  end;
end;

end.
