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

unit r_things;

{$I Doom32.inc}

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
    class procedure R_DrawMaskedColumn(AColumn: Pcolumn_t; const ADepthscale: fixed_t; const AMo: Pmobj_t = nil;
      ABaseclip: integer = -1; const ARenderflags: Cardinal = 0); static;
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
    class procedure R_DrawMaskedColumn2(const AMc2h: integer; const ADepthscale: fixed_t); static;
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
    class procedure R_AddSprites(ASec: Psector_t); static;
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
    class procedure R_InitSprites(ANamelist: PIntegerArray); static;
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
    class procedure R_ExecuteSpriteCache(const ACache: Pvisspritecache_t); static;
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
    class procedure R_InitSpriteDefs(ANamelist: PIntegerArray); static;
{$IFNDEF OPENGL}
    class procedure R_MaskedAdjustY(var AYl: integer; const AYh: integer); static;
    class procedure R_DrawMaskedColumn_Batch(AColumn: Pcolumn_t; AMo: Pmobj_t; const ADepthscale: integer; ABaseclip: integer = -1; const ARenderflags: Cardinal = 0); static;
    class procedure R_FillSpriteInfo_MT(const AParms: Pspriterenderinfo_t); static;
    class procedure R_FillSpriteInfo_BatchMT(const AParms: Pspriterenderinfo_t); static;
    class procedure R_DrawMaskedColumn_BatchMT(AColumn: Pcolumn_t; AMo: Pmobj_t; const ADepthscale: integer; ABaseclip: integer = -1; const ARenderflags: Cardinal = 0); static;
    class procedure R_DrawMaskedColumnMT(AColumn: Pcolumn_t; const ADepthscale: fixed_t; AMo: Pmobj_t;
      ABaseclip: integer = -1; const ARenderflags: Cardinal = 0); static;
    class procedure R_DrawVisSprite(AVis: Pvissprite_t; const APlayerweapon: boolean = false); static;
    class procedure R_DrawVisSpriteLight(AVis: Pvissprite_t; AX1: integer; AX2: integer); static;
{$ENDIF}
    class procedure R_ProjectSprite(AThing: Pmobj_t); static;
    class procedure R_DrawPSprite(APsp: Ppspdef_t); static;
    class procedure R_DrawPlayerSprites; static;
{$IFNDEF OPENGL}
    class function R_PrepareSprite(const ASpr: Pvissprite_t; const AIslight: Boolean = False): boolean; static;
    class procedure R_DrawSprite(ASpr: Pvissprite_t); static;
    class procedure R_DrawSpriteLight(ASpr: Pvissprite_t); static;
    class procedure R_MarkLights; static;
    class procedure R_DoDrawMasked; static;
{$ENDIF}
    class function RIT_ProjectAdditionalThing(AMo: Pmobj_t): boolean; static;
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
class procedure TRendererThingsLocal.R_InitSpriteDefs(ANamelist: PIntegerArray);
var
  LNames: TArray<Integer>;
  LDefs: TArray<TRendererSpriteDefinition>;
  LI: integer;
  LJ: integer;
  LK: integer;
begin
  // count the number of sprite names

  TRendererThings.numspritespresent := 0;
  while ANamelist[TRendererThings.numspritespresent] <> 0 do
    inc(TRendererThings.numspritespresent);

  if TRendererThings.numspritespresent = 0 then
    exit;

  if not Assigned(sprite_defs) then
    I_Error('R_InitSpriteDefs(): R_ConfigureSpriteDefs() was not called');

  TRendererThings.sprites := TZoneRoutines.Z_Malloc(TRendererThings.numspritespresent * SizeOf(spritedef_t), PU_STATIC, nil);
  TDelphiRoutines.ZeroMemory(TRendererThings.sprites, TRendererThings.numspritespresent * SizeOf(spritedef_t));

  SetLength(LNames, TRendererThings.numspritespresent);
  for LI := 0 to TRendererThings.numspritespresent - 1 do
    LNames[LI] := ANamelist[LI];

  try
    LDefs := sprite_defs.Build(LNames);
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;

  for LI := 0 to TRendererThings.numspritespresent - 1 do
  begin
    TRendererThings.sprites[LI].numframes := Length(LDefs[LI].Frames);
    if TRendererThings.sprites[LI].numframes = 0 then
      continue;

    // allocate space for the frames present and copy them to it
    TRendererThings.sprites[LI].spriteframes :=
      TZoneRoutines.Z_Malloc(TRendererThings.sprites[LI].numframes * SizeOf(spriteframe_t), PU_STATIC, nil);
    for LJ := 0 to TRendererThings.sprites[LI].numframes - 1 do
    begin
      TRendererThings.sprites[LI].spriteframes[LJ].rotate := LDefs[LI].Frames[LJ].Rotate;
      for LK := 0 to 31 do
      begin
        TRendererThings.sprites[LI].spriteframes[LJ].lump[LK] := LDefs[LI].Frames[LJ].Lump[LK];
        TRendererThings.sprites[LI].spriteframes[LJ].flip[LK] := LDefs[LI].Frames[LJ].Flip[LK];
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
  LI: integer;
begin
  if TRendererThingsLocal.negosize < TGameDefState.SCREENWIDTH then
  begin
    for LI := TRendererThingsLocal.negosize to TGameDefState.SCREENWIDTH - 1 do
      negonearray[LI] := -1;
    TRendererThingsLocal.negosize := TGameDefState.SCREENWIDTH;
  end;
end;

//==============================================================================
//
// R_InitSprites
// Called at program start.
//
//==============================================================================
class procedure TRendererThings.R_InitSprites(ANamelist: PIntegerArray);
begin
  R_InitNegoArray;

  TRendererThingsLocal.funny_rotations := TDStringList.Create;
  TRendererThingsLocal.wrong_frames := TDStringList.Create;
  TRendererThingsLocal.R_InitSpriteDefs(ANamelist);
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
class procedure TRendererThingsLocal.R_MaskedAdjustY(var AYl: integer; const AYh: integer);
var
  LTestfrac: fixed_t;
begin
  LTestfrac := TRendererColumnDrawers.dc_texturemid + (AYl - TRendererMain.centery) * TRendererColumnDrawers.dc_iscale;
  while true do
  begin
    if LTestfrac >= 0 then
      exit;
    inc(AYl);
    if AYl > AYh then
      exit;
    LTestfrac := LTestfrac + TRendererColumnDrawers.dc_iscale;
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
class procedure TRendererThings.R_DrawMaskedColumn(AColumn: Pcolumn_t; const ADepthscale: fixed_t; const AMo: Pmobj_t = nil;
  ABaseclip: integer = -1; const ARenderflags: Cardinal = 0);
var
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LFc_x, LCc_x: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
  LDodepthbuffer: boolean;
begin
  LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

  LFc_x := mfloorclip[TRendererColumnDrawers.dc_x];
  LCc_x := mceilingclip[TRendererColumnDrawers.dc_x];

  LDelta := 0;
  LTallpatch := false;

  if ABaseclip = -1 then
    ABaseclip := TRendererDraw.viewheight - 1;

  LDodepthbuffer := TRendererDepthBuffer.depthbufferactive;
  while AColumn.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    LDelta := LDelta + AColumn.topdelta;
    LTopscreen := sprtopscreen + int64(spryscale * LDelta);
    LBottomscreen := LTopscreen + int64(spryscale * AColumn.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= LFc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= LCc_x then
      TRendererColumnDrawers.dc_yl := LCc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= LFc_x then
      TRendererColumnDrawers.dc_yh := LFc_x - 1;
    if TRendererColumnDrawers.dc_yh >= ABaseclip then
      TRendererColumnDrawers.dc_yh := ABaseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(AColumn) + 3);
      TRendererColumnDrawers.dc_texturemid := LBasetexturemid - (LDelta * FRACUNIT);
      TRendererThingsLocal.R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      if LDodepthbuffer then // JVAL: 3d Floors
      begin
        if ARenderflags and VSF_TRANSPARENCY <> 0 then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.colfunc, ADepthscale) // JVAL: 3d Floors
        else
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.colfunc, ADepthscale) // JVAL: 3d Floors
      end
      else
        TRendererMain.colfunc();

      if domaskedzbuffer then
        if ARenderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawMaskedColumnToZBuffer(AMo, ADepthscale);
    end;
    if not LTallpatch then
    begin
      LPrevdelta := AColumn.topdelta;
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
      if AColumn.topdelta > LPrevdelta then
        LDelta := 0
      else
        LTallpatch := true;
    end
    else
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
  end;
  TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
end;

//==============================================================================
// R_DrawMaskedColumn2
//
// For Walls only
//
//==============================================================================
class procedure TRendererThings.R_DrawMaskedColumn2(const AMc2h: integer; const ADepthscale: fixed_t); // Use dc_source32
var
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LFc_x, LCc_x: integer;
begin
  LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

  LFc_x := mfloorclip[TRendererColumnDrawers.dc_x];
  LCc_x := mceilingclip[TRendererColumnDrawers.dc_x];

  LTopscreen := sprtopscreen;
  LBottomscreen := LTopscreen + int64(spryscale * AMc2h);

  TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
  if TRendererColumnDrawers.dc_yl <= LCc_x then
    TRendererColumnDrawers.dc_yl := LCc_x + 1;

  TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
  if TRendererColumnDrawers.dc_yh >= LFc_x then
    TRendererColumnDrawers.dc_yh := LFc_x - 1;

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
      TRendererZBuffer.R_DrawMaskedColumnToZBuffer(nil, ADepthscale);
  end;

  TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
end;

// JVAL: batch column drawing
type
  DrawMaskedColumn_Batch_t = procedure (column: Pcolumn_t; mo: Pmobj_t; const depthscale: integer; baseclip: integer = -1; const renderflags: Cardinal = 0);

//==============================================================================
//
// R_DrawMaskedColumn_Batch
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumn_Batch(AColumn: Pcolumn_t; AMo: Pmobj_t; const ADepthscale: integer; ABaseclip: integer = -1; const ARenderflags: Cardinal = 0);
var
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LFc_x, LCc_x: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
begin
  LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

  LFc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  LCc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  LDelta := 0;
  LTallpatch := false;

  if ABaseclip = -1 then
    ABaseclip := TRendererDraw.viewheight - 1;

  while AColumn.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    LDelta := LDelta + AColumn.topdelta;
    LTopscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * LDelta);
    LBottomscreen := LTopscreen + int64(TRendererThings.spryscale * AColumn.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= LFc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= LCc_x then
      TRendererColumnDrawers.dc_yl := LCc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= LFc_x then
      TRendererColumnDrawers.dc_yh := LFc_x - 1;
    if TRendererColumnDrawers.dc_yh >= ABaseclip then
      TRendererColumnDrawers.dc_yh := ABaseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(AColumn) + 3);
      TRendererColumnDrawers.dc_texturemid := LBasetexturemid - (LDelta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      TRendererMain.batchcolfunc();

      if TRendererThings.domaskedzbuffer then
        if ARenderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawBatchMaskedColumnToZBuffer(AMo, ADepthscale);
    end;
    if not LTallpatch then
    begin
      LPrevdelta := AColumn.topdelta;
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
      if AColumn.topdelta > LPrevdelta then
        LDelta := 0
      else
        LTallpatch := true;
    end
    else
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
end;

//==============================================================================
//
// R_FillSpriteInfo_MT
//
//==============================================================================
class procedure TRendererThingsLocal.R_FillSpriteInfo_MT(const AParms: Pspriterenderinfo_t);
begin
  AParms.dc_x := TRendererColumnDrawers.dc_x;
  AParms.dc_yh := TRendererColumnDrawers.dc_yh;
  AParms.dc_yl := TRendererColumnDrawers.dc_yl;
//  parms.dc_iscale := dc_iscale;
  AParms.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  AParms.dc_source := TRendererColumnDrawers.dc_source;
//  parms.dc_alpha := dc_alpha;
//  parms.dc_fog := dc_fog; // JVAL: Mars fog sectors
  AParms.num_batch_columns := TRendererBatchColumnDrawers.num_batch_columns;
//  parms.dc_colormap := dc_colormap;
//  parms.dc_colormap32 := dc_colormap32;
  AParms.proc := spritefunc_mt;
end;

//==============================================================================
//
// R_FillSpriteInfo_BatchMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_FillSpriteInfo_BatchMT(const AParms: Pspriterenderinfo_t);
begin
  AParms.dc_x := TRendererColumnDrawers.dc_x;
  AParms.dc_yh := TRendererColumnDrawers.dc_yh;
  AParms.dc_yl := TRendererColumnDrawers.dc_yl;
//  parms.dc_iscale := dc_iscale;
  AParms.dc_texturemid := TRendererColumnDrawers.dc_texturemid;
  AParms.dc_source := TRendererColumnDrawers.dc_source;
//  parms.dc_alpha := dc_alpha;
//  parms.dc_fog := dc_fog; // JVAL: Mars fog sectors
  AParms.num_batch_columns := TRendererBatchColumnDrawers.num_batch_columns;
//  parms.dc_colormap := dc_colormap;
//  parms.dc_colormap32 := dc_colormap32;
  AParms.proc := batchspritefunc_mt;
end;

//==============================================================================
//
// R_DrawMaskedColumn_BatchMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumn_BatchMT(AColumn: Pcolumn_t; AMo: Pmobj_t; const ADepthscale: integer; ABaseclip: integer = -1; const ARenderflags: Cardinal = 0);
var
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LFc_x, LCc_x: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
begin
  LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

  LFc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  LCc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  LDelta := 0;
  LTallpatch := false;

  if ABaseclip = -1 then
    ABaseclip := TRendererDraw.viewheight - 1;

  while AColumn.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    LDelta := LDelta + AColumn.topdelta;
    LTopscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * LDelta);
    LBottomscreen := LTopscreen + int64(TRendererThings.spryscale * AColumn.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= LFc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= LCc_x then
      TRendererColumnDrawers.dc_yl := LCc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= LFc_x then
      TRendererColumnDrawers.dc_yh := LFc_x - 1;
    if TRendererColumnDrawers.dc_yh >= ABaseclip then
      TRendererColumnDrawers.dc_yh := ABaseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(AColumn) + 3);
      TRendererColumnDrawers.dc_texturemid := LBasetexturemid - (LDelta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);

      R_FillSpriteInfo_BatchMT(TRendererSprite.R_SpriteAddMTInfo);

      if TRendererThings.domaskedzbuffer then
        if ARenderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawBatchMaskedColumnToZBuffer(AMo, ADepthscale);
    end;
    if not LTallpatch then
    begin
      LPrevdelta := AColumn.topdelta;
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
      if AColumn.topdelta > LPrevdelta then
        LDelta := 0
      else
        LTallpatch := true;
    end
    else
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
end;

//==============================================================================
//
// R_DrawMaskedColumnMT
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawMaskedColumnMT(AColumn: Pcolumn_t; const ADepthscale: fixed_t; AMo: Pmobj_t;
  ABaseclip: integer = -1; const ARenderflags: Cardinal = 0);
var
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LFc_x, LCc_x: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
  LDodepthbuffer: boolean;
begin
  LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

  LFc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
  LCc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];

  LDelta := 0;
  LTallpatch := false;

  if ABaseclip = -1 then
    ABaseclip := TRendererDraw.viewheight - 1;

  LDodepthbuffer := TRendererDepthBuffer.depthbufferactive;
  while AColumn.topdelta <> $ff do
  begin
    // calculate unclipped screen coordinates
    // for post
    LDelta := LDelta + AColumn.topdelta;
    LTopscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * LDelta);
    LBottomscreen := LTopscreen + int64(TRendererThings.spryscale * AColumn.length);

    TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
    if TRendererColumnDrawers.dc_yl >= LFc_x then
      break;
    if TRendererColumnDrawers.dc_yl <= LCc_x then
      TRendererColumnDrawers.dc_yl := LCc_x + 1;

    TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
    if TRendererColumnDrawers.dc_yh >= LFc_x then
      TRendererColumnDrawers.dc_yh := LFc_x - 1;
    if TRendererColumnDrawers.dc_yh >= ABaseclip then
      TRendererColumnDrawers.dc_yh := ABaseclip;

    if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
    begin
      TRendererColumnDrawers.dc_source := PByteArray(NativeInt(AColumn) + 3);
      TRendererColumnDrawers.dc_texturemid := LBasetexturemid - (LDelta * FRACUNIT);
      R_MaskedAdjustY(TRendererColumnDrawers.dc_yl, TRendererColumnDrawers.dc_yh);
      // Drawn by either R_DrawColumn
      //  or (SHADOW) R_DrawFuzzColumn
      //  or R_DrawColumnAverage
      //  or R_DrawTranslatedColumn
      if LDodepthbuffer then // JVAL: 3d Floors
      begin
        if ARenderflags and VSF_TRANSPARENCY <> 0 then
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.colfunc, ADepthscale) // JVAL: 3d Floors
        else
          TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckWrite(TRendererMain.colfunc, ADepthscale) // JVAL: 3d Floors
      end
      else
        R_FillSpriteInfo_MT(TRendererSprite.R_SpriteAddMTInfo);

      if TRendererThings.domaskedzbuffer then
        if ARenderflags and VSF_TRANSPARENCY = 0 then
          TRendererZBuffer.R_DrawMaskedColumnToZBuffer(AMo, ADepthscale);
    end;
    if not LTallpatch then
    begin
      LPrevdelta := AColumn.topdelta;
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
      if AColumn.topdelta > LPrevdelta then
        LDelta := 0
      else
        LTallpatch := true;
    end
    else
      AColumn := Pcolumn_t(NativeInt(AColumn) + AColumn.length + 4);
  end;

  TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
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
class procedure TRendererThingsLocal.R_DrawVisSprite(AVis: Pvissprite_t; const APlayerweapon: boolean = false);
var
  LColumn: Pcolumn_t;
  LTexturecolumn: integer;
  LCheckcolumn: integer;
  LVismo: Pmobj_t;
  LRenderflags: Cardinal;
  LFrac: fixed_t;
  LPatch: Ppatch_t;
  LXiscale: integer;
  LBaseclip: fixed_t;
  LLast_dc_x: integer;
  LLast_texturecolumn: integer;
  LLast_fc_x: smallint;
  LLast_cc_x: smallint;
  LSave_dc_x: integer;
  LDmcproc: R_DrawMaskedColumn_t;
  LDmcproc_batch: DrawMaskedColumn_Batch_t;
  LDo_mt: boolean;
  LDbscale: fixed_t;
begin
  LVismo := AVis.mo;
  LRenderflags := AVis.renderflags;
  if APlayerweapon then
    LPatch := TSpriteTextureRoutines.W_CacheSpriteNum(AVis.patch + TRendererData.firstspritelump, nil, PU_STATIC) // JVAL: Images as sprites
  else
    LPatch := TSpriteTextureRoutines.W_CacheSpriteNum(AVis.patch + TRendererData.firstspritelump, LVismo.translationtable, PU_STATIC); // JVAL: Images as sprites

  TRendererColumnDrawers.dc_colormap := AVis.colormap;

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

  if not Assigned(TRendererColumnDrawers.dc_colormap) then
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
  else if AVis.mobjflags and (MF_SHADOW or MF_ALTSHADOW) <> 0 then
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
  else if AVis.mobjflags and MF_SHADOW <> 0 then
  begin
    if AVis.mobjflags and MF_TRANSLATION = 0 then
    begin
      if AVis.mobjflags and MF_MVIS <> 0 then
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
        (TDelphiRoutines._SHR((AVis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
      TRendererMain.colfunc := TRendererMain.fuzztranscolfunc;
      TRendererMain.batchcolfunc := TRendererMain.batchfuzztranscolfunc;
    end;
  end
  else if AVis.mobjflags and MF_MVIS <> 0 then
  begin
    TRendererMain.colfunc := TRendererMain.fuzzcolfunc2;
    TRendererMain.batchcolfunc := TRendererMain.batchfuzzcolfunc2;
{$ENDIF}
  end
  else if AVis.mobjflags and MF_TRANSLATION <> 0 then
  begin
    TRendererMain.colfunc := TRendererMain.transcolfunc;
    TRendererMain.batchcolfunc := TRendererMain.batchtranscolfunc;
    TRendererDraw.dc_translation := PByteArray(NativeInt(TRendererDraw.translationtables) - 256 +
{$IFDEF HEXEN}AVis._class * ((MAXPLAYERS - 1) * 256) +
{$ENDIF}
      (TDelphiRoutines._SHR((AVis.mobjflags and MF_TRANSLATION), (MF_TRANSSHIFT - 8))));
  end
  else if TRendererHires.usetransparentsprites and (Assigned(LVismo)) and (LVismo.renderstyle = mrs_translucent) then
  begin
    TRendererColumnDrawers.dc_alpha := LVismo.alpha;
{$IFDEF DOOM_OR_STRIFE}
    TRendererTrans8.curtrans8table := TRendererTrans8.R_GetTransparency8table(TRendererColumnDrawers.dc_alpha);
{$ENDIF}
    TRendererMain.colfunc := TRendererMain.alphacolfunc;
    spritefunc_mt := TRendererMain.alphacolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.batchtalphacolfunc;
    batchspritefunc_mt := TRendererMain.batchtalphacolfunc_mt;
  end
  else if TRendererHires.usetransparentsprites and (Assigned(LVismo)) and (LVismo.renderstyle = mrs_add) then
  begin
    TRendererColumnDrawers.dc_alpha := LVismo.alpha;
    TRendererTrans8.curadd8table := TRendererTrans8.R_GetAdditive8table(TRendererColumnDrawers.dc_alpha);
    if AVis.scale > FRACUNIT then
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
  else if TRendererHires.usetransparentsprites and (Assigned(LVismo)) and (LVismo.renderstyle = mrs_subtract) then
  begin
    TRendererColumnDrawers.dc_alpha := LVismo.alpha;
    TRendererTrans8.cursubtract8table := TRendererTrans8.R_GetSubtractive8table(TRendererColumnDrawers.dc_alpha);
    TRendererMain.colfunc := TRendererMain.subtractcolfunc;
    spritefunc_mt := TRendererMain.subtractcolfunc_mt;
    TRendererMain.batchcolfunc := TRendererMain.batchsubtractcolfunc;
    batchspritefunc_mt := TRendererMain.batchsubtractcolfunc_mt;
  end
  else if TRendererHires.usetransparentsprites and (AVis.mobjflags_ex and MF_EX_TRANSPARENT <> 0) then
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

  TRendererColumnDrawers.dc_iscale := TEngineFixedRoutines.FixedDivEx(FRACUNIT, AVis.scale);
  if AVis.infoscale = FRACUNIT then
    LDbscale := AVis.scale
  else
{$IFDEF CPUX86}
    LDbscale := trunc((FRACUNIT / TRendererColumnDrawers.dc_iscale) * (FRACUNIT / AVis.infoscale) * FRACUNIT);
{$ELSE}
    LDbscale := TX87Double.TruncReciprocalProduct(FRACUNIT, TRendererColumnDrawers.dc_iscale, AVis.infoscale);
{$ENDIF}

  TRendererColumnDrawers.dc_fog := AVis.fog; // JVAL: Mars fog sectors

  TRendererColumnDrawers.dc_texturemid := AVis.texturemid;
  LFrac := AVis.startfrac;
  TRendererThings.spryscale := AVis.scale;
  TRendererThings.sprtopscreen := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(TRendererColumnDrawers.dc_texturemid, TRendererThings.spryscale);

  if (AVis.footclip <> 0) and not APlayerweapon then
    LBaseclip := TEngineFixedRoutines.FixedInt((TRendererThings.sprtopscreen + TEngineFixedRoutines.FixedMul(LPatch.height * FRACUNIT, TRendererThings.spryscale) - TEngineFixedRoutines.FixedMul(AVis.footclip, TRendererThings.spryscale)))
  else
    LBaseclip := TRendererDraw.viewheight - 1;

  LXiscale := AVis.xiscale;
  TRendererColumnDrawers.dc_x := AVis.x1;

  LDo_mt := TSystemRoutines.usemultithread and (AVis.x2 - AVis.x1 > MIN_SPRITE_SIZE_MT);

  if LDo_mt and Assigned(spritefunc_mt) then
    LDmcproc := @R_DrawMaskedColumnMT
  else
    LDmcproc := @TRendererThings.R_DrawMaskedColumn;

  if TRendererDepthBuffer.depthbufferactive or (LXiscale > FRACUNIT div 2) or (LXiscale < -FRACUNIT div 2) or not TRendererBatchColumnDrawers.optimizedthingsrendering or not Assigned(TRendererMain.batchcolfunc) then
  begin
    while TRendererColumnDrawers.dc_x <= AVis.x2 do
    begin
      LTexturecolumn := Cardinal(LFrac) shr FRACBITS;

      LColumn := Pcolumn_t(NativeInt(LPatch) + LPatch.columnofs[LTexturecolumn]);
      LDmcproc(LColumn, LDbscale, LVismo, LBaseclip, LRenderflags);
      LFrac := LFrac + LXiscale;
      inc(TRendererColumnDrawers.dc_x);
    end;
    TRendererSprite.R_SpriteRenderMT;
  end
  else
  begin // JVAL: batch column drawing
    if LDo_mt and Assigned(batchspritefunc_mt) then
      LDmcproc_batch := @R_DrawMaskedColumn_BatchMT
    else
      LDmcproc_batch := @R_DrawMaskedColumn_Batch;
    LLast_dc_x := TRendererColumnDrawers.dc_x;
    LLast_texturecolumn := Cardinal(LFrac) shr FRACBITS;
    LLast_fc_x := TRendererThings.mfloorclip[LLast_dc_x];
    LLast_cc_x := TRendererThings.mceilingclip[LLast_dc_x];
    while TRendererColumnDrawers.dc_x <= AVis.x2 do
    begin
      LCheckcolumn := Cardinal(LFrac) shr FRACBITS;
      if (LLast_fc_x <> TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x]) or
         (LLast_cc_x <> TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x]) or
         (LLast_texturecolumn <> LCheckcolumn) then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - LLast_dc_x;
        LTexturecolumn := LLast_texturecolumn;
        LLast_texturecolumn := LCheckcolumn;
        LLast_fc_x := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
        LLast_cc_x := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
        LSave_dc_x := LLast_dc_x;
        LLast_dc_x := TRendererColumnDrawers.dc_x;
        LColumn := Pcolumn_t(NativeInt(LPatch) + LPatch.columnofs[LTexturecolumn]);
        TRendererColumnDrawers.dc_x := LSave_dc_x;
        if TRendererBatchColumnDrawers.num_batch_columns > 1 then
          LDmcproc_batch(LColumn, LVismo, LDbscale, LBaseclip, LRenderflags)
        else
          LDmcproc(LColumn, LDbscale, LVismo, LBaseclip, LRenderflags);
        TRendererColumnDrawers.dc_x := LLast_dc_x;
      end;
      LFrac := LFrac + LXiscale;
      inc(TRendererColumnDrawers.dc_x);
    end;
    TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - LLast_dc_x;
    if TRendererBatchColumnDrawers.num_batch_columns > 0 then
    begin
      LColumn := Pcolumn_t(NativeInt(LPatch) + LPatch.columnofs[LLast_texturecolumn]);
      TRendererColumnDrawers.dc_x := LLast_dc_x;
      if TRendererBatchColumnDrawers.num_batch_columns > 1 then
        LDmcproc_batch(LColumn, LVismo, LDbscale, LBaseclip, LRenderflags)
      else
        LDmcproc(LColumn, LDbscale, LVismo, LBaseclip, LRenderflags);
    end;
    TRendererSprite.R_SpriteRenderMT;
  end;

  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;

//==============================================================================
//
// R_DrawVisSpriteLight
// Used for sprites that emit light
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawVisSpriteLight(AVis: Pvissprite_t; AX1: integer; AX2: integer);
var
  LTexturecolumn: integer;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LPatch: Ppatch_t;
  LTopscreen: int64;
  LBottomscreen: int64;
  LBasetexturemid: fixed_t;
  LLast_dc_x: integer;
  LSave_dc_x: integer;
  LLast_texturecolumn: integer;
  LLast_floorclip, LLast_ceilingclip: SmallInt;
  LCheckcolumn: integer;
  LLtopdelta: integer;
  LLlength: integer;
begin
  LPatch := TSpriteTextureRoutines.W_CacheSpriteNum(AVis.patch + TRendererData.firstspritelump, nil, PU_STATIC); // JVAL: Images as sprites

  LFrac := AVis.startfrac * LIGHTBOOSTSIZE div LPatch.width;
  LFracstep := AVis.xiscale * (LIGHTBOOSTSIZE shr 1) div LPatch.width;
  TRendererThings.spryscale := AVis.scale * LPatch.height div (LIGHTBOOSTSIZE shr 1);
  TRendererColumnDrawers.dc_iscale := TEngineFixedRoutines.FixedDivEx(FRACUNIT, TRendererThings.spryscale);
  TRendererThings.sprtopscreen := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(AVis.texturemid2, AVis.scale);

  if TRendererMain.fixedcolormapnum = INVERSECOLORMAP then
  // JVAL: if in invulnerability mode use white color
  begin
    TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
    TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
  end
  else if AVis.fog then  // JVAL: Mars fog sectors
  begin
    TRendererMain.lightcolfunc := TRendererMain.whitelightcolfunc;
    TRendererMain.batchlightcolfunc := TRendererMain.batchwhitelightcolfunc;
  end
  else if AVis.mobjflags_ex and MF_EX_LIGHT <> 0 then
  begin
    if AVis.mobjflags_ex and MF_EX_REDLIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.redlightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchredlightcolfunc;
    end
    else if AVis.mobjflags_ex and MF_EX_GREENLIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.greenlightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchgreenlightcolfunc;
    end
    else if AVis.mobjflags_ex and MF_EX_BLUELIGHT <> 0 then
    begin
      TRendererMain.lightcolfunc := TRendererMain.bluelightcolfunc;
      TRendererMain.batchlightcolfunc := TRendererMain.batchbluelightcolfunc;
    end
    else if AVis.mobjflags_ex and MF_EX_YELLOWLIGHT <> 0 then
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

  TRendererColumnDrawers.dc_x := AX1;
  if TRendererDepthBuffer.depthbufferactive or (LFracstep > FRACUNIT div 2) or not TRendererBatchColumnDrawers.optimizedthingsrendering or not Assigned(TRendererMain.batchlightcolfunc) then
  begin
    while TRendererColumnDrawers.dc_x <= AX2 do
    begin
      LTexturecolumn := Cardinal(LFrac) shr FRACBITS;
      if Cardinal(LTexturecolumn) < LIGHTBOOSTSIZE then
      begin
        LLtopdelta := TRendererLightsState.lighboostlookup[LTexturecolumn].topdelta;
        LLlength := TRendererLightsState.lighboostlookup[LTexturecolumn].length;
        TRendererColumnDrawers.dc_source32 := @TRendererLightsState.lightboost[LTexturecolumn * LIGHTBOOSTSIZE + LLtopdelta];

        LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

        LTopscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * LLtopdelta);
        LBottomscreen := LTopscreen + int64(TRendererThings.spryscale * LLlength);

        TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
        TRendererColumnDrawers.dc_texturemid := (TRendererMain.centery - TRendererColumnDrawers.dc_yl) * TRendererColumnDrawers.dc_iscale;
        if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
          TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

        TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
        if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
          TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

        if LFrac < 256 * FRACUNIT then
          if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            if TRendererDepthBuffer.depthbufferactive then                             // JVAL: 3d Floors
              TRendererDepthBuffer.R_DrawColumnWithDepthBufferCheckOnly(TRendererMain.lightcolfunc)  // JVAL: 3d Floors
            else
              TRendererMain.lightcolfunc();

        TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
      end;

      LFrac := LFrac + LFracstep;
      inc(TRendererColumnDrawers.dc_x);
    end;
  end
  else
  begin
    LLast_dc_x := TRendererColumnDrawers.dc_x;
    LLast_texturecolumn := Cardinal(LFrac) shr FRACBITS;
    LLast_floorclip := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
    LLast_ceilingclip := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
    while TRendererColumnDrawers.dc_x <= AX2 do
    begin
      LCheckcolumn := Cardinal(LFrac) shr FRACBITS;
      if (LLast_floorclip <> TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x]) or
         (LLast_ceilingclip <> TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x]) or
         (LLast_texturecolumn <> LCheckcolumn) or
         (TRendererColumnDrawers.dc_x = AX2) then
      begin
        TRendererBatchColumnDrawers.num_batch_columns := TRendererColumnDrawers.dc_x - LLast_dc_x;
        LTexturecolumn := LLast_texturecolumn;
        LLast_texturecolumn := LCheckcolumn;
        LLast_floorclip := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x];
        LLast_ceilingclip := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x];
        LSave_dc_x := LLast_dc_x;
        LLast_dc_x := TRendererColumnDrawers.dc_x;

        if Cardinal(LTexturecolumn) < LIGHTBOOSTSIZE then
        begin
          LLtopdelta := TRendererLightsState.lighboostlookup[LTexturecolumn].topdelta;
          LLlength := TRendererLightsState.lighboostlookup[LTexturecolumn].length;
          TRendererColumnDrawers.dc_source32 := @TRendererLightsState.lightboost[LTexturecolumn * LIGHTBOOSTSIZE + LLtopdelta];

          LBasetexturemid := TRendererColumnDrawers.dc_texturemid;

          LTopscreen := TRendererThings.sprtopscreen + int64(TRendererThings.spryscale * LLtopdelta);
          LBottomscreen := LTopscreen + int64(TRendererThings.spryscale * LLlength);

          TRendererColumnDrawers.dc_yl := TEngineFixedRoutines.FixedInt64(LTopscreen + (FRACUNIT - 1));
          TRendererColumnDrawers.dc_texturemid := (TRendererMain.centery - TRendererColumnDrawers.dc_yl) * TRendererColumnDrawers.dc_iscale;
          if TRendererColumnDrawers.dc_yl <= TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] then
            TRendererColumnDrawers.dc_yl := TRendererThings.mceilingclip[TRendererColumnDrawers.dc_x] + 1;

          TRendererColumnDrawers.dc_yh := TEngineFixedRoutines.FixedInt64(LBottomscreen - 1);
          if TRendererColumnDrawers.dc_yh >= TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] then
            TRendererColumnDrawers.dc_yh := TRendererThings.mfloorclip[TRendererColumnDrawers.dc_x] - 1;

          if LFrac < 256 * FRACUNIT then
            if TRendererColumnDrawers.dc_yl <= TRendererColumnDrawers.dc_yh then
            begin
              TRendererColumnDrawers.dc_x := LSave_dc_x;
              if TRendererBatchColumnDrawers.num_batch_columns > 1 then
                TRendererMain.batchlightcolfunc()
              else
                TRendererMain.lightcolfunc();
              TRendererColumnDrawers.dc_x := LLast_dc_x;
            end;

          TRendererColumnDrawers.dc_texturemid := LBasetexturemid;
        end;

      end;

      LFrac := LFrac + LFracstep;
      inc(TRendererColumnDrawers.dc_x);
    end;
  end;

  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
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
class procedure TRendererThingsLocal.R_ProjectSprite(AThing: Pmobj_t);
var
  LTr_x: fixed_t;
  LTr_y: fixed_t;
  LGxt: fixed_t;
  LGyt: fixed_t;
  LTx: fixed_t;
  LTz: fixed_t;
  LXscale: fixed_t;
  LX1: integer;
  LX2: integer;
  LSprdef: Pspritedef_t;
  LSprframe: Pspriteframe_t;
  LLump: integer;
  LRot: Cardinal;
  LFlip: boolean;
  LVis: Pvissprite_t;
  LAng: angle_t;
  LSec: Psector_t;
{$IFDEF OPENGL}
  LChecksides: boolean;
  LModelflag: integer;
{$ELSE}
  LIndex: integer;
  LIscale: fixed_t;
{$IFDEF DOOM_OR_STRIFE}
  LHeightsec: integer;
  LPlheightsec: integer;
{$ENDIF}
  LGzt: integer;
  LVoxelflag: integer;
  LVx1, LVx2: integer;
  LMid: Psector_t; // JVAL: 3d floors
  LMidn: integer;  // JVAL: 3d floors
  LSprlights: PBytePArray; // JVAL: 3d floors
  LScaledtop: fixed_t;
  LVr3: fixed_t;
{$ENDIF}
  LSoffset, LSwidth: fixed_t;
  LInfoscale: fixed_t;
  LFrm: integer;
begin
  if (AThing.player = TRendererMain.viewplayer) and not TRendererCameras.chasecamera then
    exit;

  if AThing.rendervalidcount = TRendererMain.rendervalidcount then
    exit;

  AThing.rendervalidcount := TRendererMain.rendervalidcount;

  // Never make a vissprite when MF2_DONTDRAW is flagged.
{$IFDEF HERETIC_OR_HEXEN}
  if AThing.flags2 and MF2_DONTDRAW <> 0 then
{$ELSE}
  if AThing.flags2_ex and MF2_EX_DONTDRAW <> 0 then
{$ENDIF}
    exit;

  // transform the origin point
  LTr_x := AThing.x - TRendererMain.viewx;
  LTr_y := AThing.y - TRendererMain.viewy;

  LGxt := TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewcos);
  LGyt := -TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewsin);

  LTz := LGxt - LGyt;

{$IFNDEF OPENGL}
  // JVAL voxel support
  LVoxelflag := 0;
  if TRendererVoxels.r_drawvoxels then
    if Assigned(AThing.state.voxels) then
      LVoxelflag := 1;
{$ENDIF}

  // thing is behind view plane?
{$IFDEF OPENGL}
  if ((Assigned(AThing.state.voxels)) and TGlVoxelRoutines.gl_drawvoxels) or ((Assigned(AThing.state.models)) and TGlModelRoutines.gl_drawmodels) then
    LModelflag := 1
  else
    LModelflag := 0;
  LChecksides := (TRendererMain.absviewpitch < 35) and (AThing.state.dlights = nil) and // stile-ok: S14 with Assigned() the compiler emits more code
   (AThing.state.models = nil) and (not Assigned(AThing.state.voxels)); // stile-ok: S14 with Assigned() the compiler emits more code

  if LChecksides then
{$ENDIF}
    if LTz < MINZ - 128 * FRACUNIT *
{$IFDEF OPENGL}LModelflag
{$ELSE} LVoxelflag
{$ENDIF} then
      exit;

  LXscale := TEngineFixedRoutines.FixedDiv(TRendererMain.projection, LTz);
{$IFDEF OPENGL}
  if LModelflag = 0 then
{$ENDIF}
    if LXscale <= 0 then
      exit;

  LGxt := -TEngineFixedRoutines.FixedMul(LTr_x, TRendererMain.viewsin);
  LGyt := TEngineFixedRoutines.FixedMul(LTr_y, TRendererMain.viewcos);
  LTx := -(LGyt + LGxt);

  // too far off the side?
{$IFDEF OPENGL}
  if LChecksides then
{$ENDIF}
    if abs(LTx) > 4 * LTz then
      exit;

  // decide which patch to use for sprite relative to player
  LSprdef := @TRendererThings.sprites[AThing.sprite];

  if LSprdef.numframes <= 0 then
  begin
    LSprdef := @TRendererThings.sprites[Ord(SPR_TNT1)];
    LSprframe := @LSprdef.spriteframes[0];
  end
  else
  begin
    LFrm := AThing.frame and FF_FRAMEMASK;
    if TDelphiRoutines.IsIntegerInRange(LFrm, 0, LSprdef.numframes) then
      LSprframe := @LSprdef.spriteframes[LFrm]
    else
    begin
      if wrong_frames.IndexOf(AThing.info.name) < 0 then
      begin
        wrong_frames.Add(AThing.info.name);
        I_Warning('R_ProjectSprite(): Sprite for "%s" is missing frame ' + Chr(Ord('A') + LFrm) + '.'#13#10, [AThing.info.name]);
      end;
      LSprdef := @TRendererThings.sprites[Ord(SPR_TNT1)];
      LSprframe := @LSprdef.spriteframes[0];
    end;
  end;

  if not Assigned(LSprframe) then
  begin
    I_DevError('R_ProjectSprite(): Sprite for "%s" is NULL.'#13#10, [AThing.info.name]);
    exit;
  end;

  // JVAL: Up to 32 sprite rotations
  case LSprframe.rotate of
  0:  // 1 angle
    begin
      // use single rotation for all views
      LLump := LSprframe.lump[0];
      LFlip := LSprframe.flip[0];
    end;
  1:  // 8 angles
    begin
      // choose a different rotation based on player view
      LAng := TRendererMain.R_PointToAngle(AThing.x, AThing.y);
      LRot := (LAng - AThing.angle + Cardinal(ANG45 div 2) * 9) shr 29;
      LLump := LSprframe.lump[LRot];
      LFlip := LSprframe.flip[LRot];
    end;
  2:  // 16 angles
    begin
      // choose a different rotation based on player view
      LAng := TRendererMain.R_PointToAngle(AThing.x, AThing.y);
      LRot := translaterotations[2, (LAng - AThing.angle + Cardinal(ANG45 div 4) * 17) shr 28];
      LLump := LSprframe.lump[LRot];
      LFlip := LSprframe.flip[LRot];
    end;
  3:  // 32 angles
    begin
      // choose a different rotation based on player view
      LAng := TRendererMain.R_PointToAngle(AThing.x, AThing.y);
      LRot := translaterotations[3, (LAng - AThing.angle + Cardinal(ANG45 div 8) * 33) shr 27];
      LLump := LSprframe.lump[LRot];
      LFlip := LSprframe.flip[LRot];
    end;
  else
    if funny_rotations.IndexOf(AThing.info.name) < 0 then
    begin
      funny_rotations.Add(AThing.info.name);
      I_Warning('R_ProjectSprite(): Sprite for "%s" has funny rotations.'#13#10, [AThing.info.name]);
    end;
    // use single rotation for all views
    LLump := LSprframe.lump[0];
    LFlip := LSprframe.flip[0];
  end;

  LInfoscale := AThing.scale;
  LSoffset := TEngineFixedRoutines.FixedMul(TRendererData.spriteoffset[LLump] + AThing.spriteDX, LInfoscale);
  LTx := LTx - LSoffset;
  LX1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx, LXscale));
{$IFNDEF OPENGL}
  // JVAL: 20200528 - Approximate sqrt(2) with 3 div 2 ;-)
  LVr3 := AThing.state.voxelradius * 3;
  LVx1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx + LSoffset - LVr3 div 2, LXscale));
{$ENDIF}

  // off the right side?
{$IFDEF OPENGL}
  if LChecksides then
    if LModelflag = 0 then
{$ELSE}
  if LVoxelflag = 0 then
{$ENDIF}
    if LX1 > TRendererDraw.viewwidth then
      exit;

  LSwidth := TEngineFixedRoutines.FixedMul(TRendererData.spritewidth[LLump], LInfoscale);
  LTx := LTx + LSwidth;
  LX2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx, LXscale)) - 1;
{$IFNDEF OPENGL}
  // JVAL: 20200528 - Approximate sqrt(2) with 3 div 2 ;-)
  LVx2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TEngineFixedRoutines.FixedMul(LTx - LSwidth + LVr3, LXscale));
{$ENDIF}

  // off the left side
{$IFDEF OPENGL}
  if LChecksides then
    if LModelflag = 0 then
{$ELSE}
  if LVoxelflag = 0 then
{$ENDIF}
    if LX2 < 0 then
      exit;

{$IFDEF OPENGL}
  if LModelflag = 0 then
{$ENDIF}
  if LX2 < LX1 then
    exit; // SOS
  LSec := Psubsector_t(AThing.subsector).sector;
{$IFNDEF OPENGL}
  LScaledtop := TEngineFixedRoutines.FixedMul(TRendererData.spritetopoffset[LLump] + AThing.spriteDY, LInfoscale);
  LGzt := AThing.z + LScaledtop;
{$IFDEF DOOM_OR_STRIFE}
  LHeightsec := LSec.heightsec;

  if LHeightsec <> -1 then   // only clip things which are in special sectors
  begin
    LPlheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    if LPlheightsec <> -1 then
    begin
      if TRendererMain.viewz < TSetupBaseRoutines.sectors[LPlheightsec].floorheight then
      begin
        if AThing.z >= TSetupBaseRoutines.sectors[LHeightsec].floorheight then
          Exit;
      end
      else
      begin
        if LGzt < TSetupBaseRoutines.sectors[LHeightsec].floorheight then
          Exit;
      end;

      if TRendererMain.viewz > TSetupBaseRoutines.sectors[LPlheightsec].ceilingheight then
      begin
        if (LGzt < TSetupBaseRoutines.sectors[LHeightsec].ceilingheight) and
           (TRendererMain.viewz >= TSetupBaseRoutines.sectors[LHeightsec].ceilingheight) then
           Exit;
      end
      else
      begin
        if AThing.z >= TSetupBaseRoutines.sectors[LHeightsec].ceilingheight then
           Exit;
      end;
    end;
  end;
{$ENDIF}
{$ENDIF}

  // store information in a vissprite
  LVis := TRendererThings.R_NewVisSprite;
  LVis.mobjflags := AThing.flags;
  LVis.mobjflags_ex := AThing.flags_ex or (AThing.state.flags_ex and MF_EX_STATE_MASK); // JVAL: extended flags passed to vis
  LVis.mo := AThing;
  LVis.scale := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LTz); // JVAL For correct aspect
  LVis.infoscale := LInfoscale;
{$IFDEF HEXEN}
  if AThing.flags and MF_TRANSLATION <> 0 then
  begin
    if Assigned(AThing.player) then
      LVis._class := Ord(Pplayer_t(AThing.player)._class)
    else
      LVis._class := AThing.special1;
    if LVis._class > 2 then
      LVis._class := 0
    else if LVis._class < 0 then
      LVis._class := 0;
  end
  else
    LVis._class := 0;
{$ENDIF}
{$IFNDEF OPENGL}
  LVis.cache := nil;
  LVis.lightcache := nil;
{$IFDEF DOOM_OR_STRIFE}
  LVis.heightsec := LHeightsec;
{$ENDIF}
  if LVoxelflag <> 0 then
    LVis.renderflags := VSF_VOXEL  // JVAL voxel support
  else
    LVis.renderflags := 0;
  LVis.gx := AThing.x;
  LVis.gy := AThing.y;
  LVis.gz := AThing.z;
  LVis.gzt := LGzt;
  // foot clipping
{$IFDEF HERETIC}
  if (AThing.flags2 and MF2_FEETARECLIPPED <> 0) and (AThing.z <= LSec.floorheight) then
    LVis.footclip := 10 * FRACUNIT
  else
    LVis.footclip := 0;
{$ELSE}
  LVis.footclip := AThing.floorclip;
{$ENDIF}
  LVis.texturemid := TEngineFixedRoutines.FixedDiv(AThing.z - TRendererMain.viewz - LVis.footclip, LInfoscale) + TRendererData.spritetopoffset[LLump] + AThing.spriteDY;
  LVis.texturemid2 := LVis.texturemid + TRendererData.spritetopoffset[LLump] + AThing.spriteDY;
  if LX1 <= 0 then
    LVis.x1 := 0
  else
    LVis.x1 := LX1;
  if LX2 >= TRendererDraw.viewwidth then
    LVis.x2 := TRendererDraw.viewwidth - 1
  else
    LVis.x2 := LX2;
  if LVx1 <= 0 then
    LVis.vx1 := 0
  else
    LVis.vx1 := LVx1;
  if LVx2 >= TRendererDraw.viewwidth then
    LVis.vx2 := TRendererDraw.viewwidth - 1
  else
    LVis.vx2 := LVx2;

  // JVAL: 20200528
  if LVis.vx1 > LVis.x1 then
    LVis.vx1 := LVis.x1;
  if LVis.vx2 < LVis.x2 then
    LVis.vx2 := LVis.x2;

  LIscale := TEngineFixedRoutines.FixedDiv(FRACUNIT, LXscale);

  // JVAL: 3d Floors
  LSprlights := TRendererThings.spritelights;
  if TRenderer3dFloors.hasExtrafloors then
  begin
    if LScaledtop < 60 * FRACUNIT then
      LVis.ceilingz := LVis.gz + 60 * FRACUNIT
    else
      LVis.ceilingz := LVis.gzt;

    if AThing.ceilingz < LVis.ceilingz then
      LVis.ceilingz := AThing.ceilingz;

    LMidn := LSec.midsec;
    if LMidn >= 0 then
    begin
      LMid := @TSetupBaseRoutines.sectors[LMidn];
      if LVis.gz < LMid.floorheight then
        LSprlights := TRenderer3dFloors.spritelights2;
    end;
  end;

  if LFlip <> (AThing.flags3_ex and MF3_EX_FLIPSPRITE <> 0) then
  begin
    LVis.startfrac := TRendererData.spritewidth[LLump] - 1;
    LVis.xiscale := -LIscale;
  end
  else
  begin
    LVis.startfrac := 0;
    LVis.xiscale := LIscale;
  end;
{$ENDIF}
{$IFDEF OPENGL}
  LVis.flip := LFlip <> (AThing.flags3_ex and MF3_EX_FLIPSPRITE <> 0);
{$ENDIF}

{$IFNDEF OPENGL}
  if LVis.x1 > LX1 then
    LVis.startfrac := LVis.startfrac + TEngineFixedRoutines.FixedDiv(LVis.xiscale, LInfoscale) * (LVis.x1 - LX1);
{$ENDIF}
  LVis.patch := LLump;

  LVis.fog := LSec.renderflags and SRF_FOG <> 0; // JVAL: Mars fog sectors

{$IFNDEF OPENGL}  // JVAL: 3d Floors
  // get light level
{$IFDEF DOOM_OR_HERETIC}
  if AThing.flags and MF_SHADOW <> 0 then
  begin
    // shadow draw
    LVis.colormap := nil;
  end
  else
{$ENDIF} if Assigned(TRendererMain.fixedcolormap) then
  begin
    // fixed map
    LVis.colormap := TRendererMain.fixedcolormap;
  end
  else if AThing.frame and FF_FULLBRIGHT <> 0 then
  begin
    // full bright
    if LVis.fog then // JVAL: Mars fog sectors
      LVis.colormap := TRendererData.fog_colormaps
    else
      LVis.colormap := TRendererData.colormaps;
  end
  else
  begin
    // diminished light
    LIndex := TDelphiRoutines._SHR(LXscale, LIGHTSCALESHIFT);

    if LIndex >= MAXLIGHTSCALE then
      LIndex := MAXLIGHTSCALE - 1
    else if LIndex < 0 then
      LIndex := 0;

    LVis.colormap := LSprlights[LIndex]; // JVAL: 3d Floors
  end;

  if (LVis.colormap = nil) or // stile-ok: S14 with Assigned() the compiler emits more code
{$IFDEF HEXEN}(LVis.mobjflags and (MF_SHADOW or MF_ALTSHADOW) <> 0) or
{$ENDIF}
{$IFDEF STRIFE}(LVis.mobjflags and MF_SHADOW <> 0) or
{$ENDIF}
     (TRendererHires.usetransparentsprites and (Assigned(LVis.mo)) and (LVis.mo.renderstyle in [mrs_translucent, mrs_add, mrs_subtract])) or
     (TRendererHires.usetransparentsprites and (LVis.mobjflags_ex and MF_EX_TRANSPARENT <> 0)) then
    LVis.renderflags := LVis.renderflags or VSF_TRANSPARENCY;
{$ENDIF}

{$IFDEF OPENGL}
  TGlRenderRoutines.gld_AddSprite(LVis); // JVAL: OPENGL
{$ENDIF}
end;

//==============================================================================
//
// R_AddSprites
// During BSP traversal, this adds sprites by sector.
//
//==============================================================================
class procedure TRendererThings.R_AddSprites(ASec: Psector_t);
var
  LThing: Pmobj_t;
  LLightnum: integer;
{$IFNDEF OPENGL}
  LLightnum2: integer;
{$ENDIF}
begin
  // BSP is traversed by subsector.
  // A sector might have been split into several
  // subsectors during BSP building.
  // Thus we check whether its already added.
  if ASec.validcount = TRendererMain.validcount then
    exit;

  // Well, now it will be done.
  ASec.validcount := TRendererMain.validcount;

{$IFNDEF OPENGL}
  TRenderer3dFloors.hasExtraFloors := TRenderer3dFloors.hasExtraFloors or (ASec.midsec >= 0);  // JVAL: 3d Floors
{$ENDIF}

  LLightnum := TDelphiRoutines._SHR(ASec.lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;

  if ASec.renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
  begin
{$IFNDEF OPENGL}
    TRendererColumnDrawers.dc_fog := true;
{$ENDIF}
    if LLightnum <= 0 then
      spritelights := @TRendererMain.fog_scalelight[0]
    else if LLightnum >= LIGHTLEVELS then
      spritelights := @TRendererMain.fog_scalelight[LIGHTLEVELS - 1]
    else
      spritelights := @TRendererMain.fog_scalelight[LLightnum];
  end
  else
  begin
{$IFNDEF OPENGL}
    TRendererColumnDrawers.dc_fog := false;
{$ENDIF}
    if LLightnum <= 0 then
      spritelights := @TRendererMain.scalelight[0]
    else if LLightnum >= LIGHTLEVELS then
      spritelights := @TRendererMain.scalelight[LIGHTLEVELS - 1]
    else
      spritelights := @TRendererMain.scalelight[LLightnum];
  end;

  // JVAL: 3d Floors
{$IFNDEF OPENGL}
  if ASec.midsec >= 0 then
  begin
    LLightnum2 := TDelphiRoutines._SHR(TSetupBaseRoutines.sectors[ASec.midsec].lightlevel, LIGHTSEGSHIFT) + TRendererMain.extralight;
    if TSetupBaseRoutines.sectors[ASec.midsec].renderflags and SRF_FOG <> 0 then // JVAL: Mars fog sectors
    begin
      if LLightnum2 <= 0 then
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[0]
      else if LLightnum2 >= LIGHTLEVELS then
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[LIGHTLEVELS - 1]
      else
        TRenderer3dFloors.spritelights2 := @TRendererMain.fog_scalelight[LLightnum2];
    end
    else
    begin
      if LLightnum2 <= 0 then
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[0]
      else if LLightnum2 >= LIGHTLEVELS then
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[LIGHTLEVELS - 1]
      else
        TRenderer3dFloors.spritelights2 := @TRendererMain.scalelight[LLightnum2];
    end;
  end;
{$ENDIF}

  // Handle all things in sector.
  LThing := ASec.thinglist;
  while Assigned(LThing) do
  begin
    TRendererThingsLocal.R_ProjectSprite(LThing);
    LThing := LThing.snext;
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
class procedure TRendererThingsLocal.R_DrawPSprite(APsp: Ppspdef_t);
var
  LTx: fixed_t;
  LX1: integer;
  LX2: integer;
  LSprdef: Pspritedef_t;
  LSprframe: Pspriteframe_t;
  LLump: integer;
{$IFNDEF OPENGL}
  LFlip: boolean;
{$ENDIF}
  LVis: Pvissprite_t;
  LAvis: vissprite_t;
{$IFDEF OPENGL}
  LLightlevel: integer; // JVAL OPENGL
{$ENDIF}
begin
  // decide which patch to use

  LSprdef := @TRendererThings.sprites[Ord(APsp.state.sprite)];

{$IFDEF SPEED}
  // Speed Haste still has the weapons of the tables of Doom and none of their sprites (the car
  // has no weapon): a sprite without frames is not drawn, as R_ProjectSprite does for the things
  if (APsp.state.frame and FF_FRAMEMASK) >= LSprdef.numframes then
    exit;
{$ENDIF}

  LSprframe := @LSprdef.spriteframes[APsp.state.frame and FF_FRAMEMASK];

  LLump := LSprframe.lump[0];
{$IFNDEF OPENGL}
  LFlip := LSprframe.flip[0];
{$ENDIF}

  // calculate edges of the shape
  LTx := APsp.sx - 160 * FRACUNIT;

  LTx := LTx - TRendererData.spriteoffset[LLump];
  if Assigned(TRendererMain.viewplayer.mo) then
    LTx := LTx - TRendererMain.viewplayer.mo.spriteDX;
  LX1 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TRendererMain.centerxshift + TEngineFixedRoutines.FixedMul(LTx, TRendererThings.pspritescalep));

  // off the right side
  if LX1 > TRendererDraw.viewwidth then
    exit;

  LTx := LTx + TRendererData.spritewidth[LLump];
  LX2 := TEngineFixedRoutines.FixedInt(TRendererMain.centerxfrac + TRendererMain.centerxshift + TEngineFixedRoutines.FixedMul(LTx, TRendererThings.pspritescalep)) - 1;

  // off the left side
  if LX2 < 0 then
    exit;

  // store information in a vissprite
  LVis := @LAvis;
  TDelphiRoutines.ZeroMemory(LVis, SizeOf(vissprite_t));
  LVis.mo := TRendererMain.viewplayer.mo;
  LVis.texturemid := (BASEYCENTER * FRACUNIT) - (APsp.sy - TRendererData.spritetopoffset[LLump]);
  if Assigned(TRendererMain.viewplayer.mo) then
    LVis.texturemid := LVis.texturemid + TRendererMain.viewplayer.mo.spriteDY;

{$IFDEF HERETIC}
  if TRendererMain.screenblocks > 10 then
    LVis.texturemid := LVis.texturemid - PSpriteSY[Ord(TRendererMain.viewplayer.readyweapon)];
{$ENDIF}
{$IFDEF HEXEN}
  if TRendererMain.screenblocks > 10 then
    LVis.texturemid := LVis.texturemid - FPSpriteSY[Ord(TRendererMain.viewplayer._class), Ord(TRendererMain.viewplayer.readyweapon)];
  LVis._class := 0;
{$ENDIF}
  if LX1 < 0 then
    LVis.x1 := 0
  else
    LVis.x1 := LX1;
  if LX2 >= TRendererDraw.viewwidth then
    LVis.x2 := TRendererDraw.viewwidth - 1
  else
    LVis.x2 := LX2;

  LVis.scale := TRendererThings.pspriteyscale;

{$IFNDEF OPENGL}
  if LFlip then
  begin
    LVis.xiscale := -TRendererThings.pspriteiscalep;
    LVis.startfrac := TRendererData.spritewidth[LLump] - 1;
  end
  else
  begin
    LVis.xiscale := TRendererThings.pspriteiscalep;
    LVis.startfrac := 0;
  end;

  if LVis.x1 > LX1 then
    LVis.startfrac := LVis.startfrac + LVis.xiscale * (LVis.x1 - LX1);
{$ENDIF}
  LVis.patch := LLump;

  LVis.fog := false; // JVAL: Mars fog sectors

{$IFNDEF OPENGL}
{$IFDEF DOOM_OR_HERETIC}
  if (TRendererMain.viewplayer.powers[Ord(pw_invisibility)] > 4 * 32) or
     (TRendererMain.viewplayer.powers[Ord(pw_invisibility)] and 8 <> 0) then
  begin
    // shadow draw
    LVis.colormap := nil;
  end
  else
{$ENDIF}
{$ENDIF}if Assigned(TRendererMain.fixedcolormap) then
  begin
    // fixed color
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    LVis.colormap := TRendererMain.fixedcolormap;
{$ENDIF}
{$IFDEF OPENGL}
    LLightlevel := 255;
{$ENDIF}
  end
  else if APsp.state.frame and FF_FULLBRIGHT <> 0 then
  begin
    // full bright
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    LVis.colormap := TRendererData.colormaps;
{$ENDIF}
{$IFDEF OPENGL}
    LLightlevel := 255;
{$ENDIF}
  end
  else
  begin
    // local light
{$IFNDEF OPENGL}  // JVAL: 3d Floors
    LVis.colormap := TRendererThings.spritelights[MAXLIGHTSCALE - 1];
{$ENDIF}
{$IFDEF OPENGL}
    LLightlevel := Psubsector_t(LVis.mo.subsector).sector.lightlevel + TRendererMain.extralight shl LIGHTSEGSHIFT
{$ENDIF}
  end;

  LVis.infoscale := FRACUNIT;
{$IFDEF OPENGL}
  TGlRenderRoutines.gld_DrawWeapon(LLump, LVis, LLightlevel); // JVAL OPENGL
{$ELSE}
  R_DrawVisSprite(LVis, true); // JVAL OPENGL
{$ENDIF}
end;

//==============================================================================
//
// R_DrawPlayerSprites
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawPlayerSprites;
var
  LI: integer;
  LLightnum: integer;
  LPlayerlightlevel: integer;  // JVAL: 3d Floors
  LS: Psector_t; // JVAL: 3d Floors
begin
  // get light level
  LS := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector;
  if LS.midsec >= 0 then
  begin
    if TRendererMain.viewplayer.mo.z > TSetupBaseRoutines.sectors[LS.midsec].floorheight then
      LPlayerlightlevel := LS.lightlevel
    else
      LPlayerlightlevel := TSetupBaseRoutines.sectors[LS.midsec].lightlevel;
  end
  else
    LPlayerlightlevel := LS.lightlevel;

  LLightnum :=
    TDelphiRoutines._SHR(LPlayerlightlevel, LIGHTSEGSHIFT) + // JVAL: 3d Floors
    TRendererMain.extralight;

  if LLightnum <= 0 then
    TRendererThings.spritelights := @TRendererMain.scalelight[0]
  else if LLightnum >= LIGHTLEVELS then
    TRendererThings.spritelights := @TRendererMain.scalelight[LIGHTLEVELS - 1]
  else
    TRendererThings.spritelights := @TRendererMain.scalelight[LLightnum];

  // clip to screen bounds
  TRendererThings.mfloorclip := @TRendererThings.screenheightarray;
  TRendererThings.mceilingclip := @TRendererThings.negonearray;

  // add all active psprites
  if TRendererMain.shiftangle < 128 then
    TRendererMain.centerxshift := TRendererMain.shiftangle * FRACUNIT div 40 * TRendererDraw.viewwidth
  else
    TRendererMain.centerxshift := - (255 - TRendererMain.shiftangle) * FRACUNIT div 40 * TRendererDraw.viewwidth;
  for LI := 0 to Ord(NUMPSPRITES) - 1 do
  begin
    if Assigned(TRendererMain.viewplayer.psprites[LI].state) then
      R_DrawPSprite(@TRendererMain.viewplayer.psprites[LI]);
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
class function TRendererThingsLocal.R_PrepareSprite(const ASpr: Pvissprite_t; const AIslight: Boolean = False): boolean;
var
  LSx1: integer;
  LSx2: integer;
  LX: integer;
  LCache: Pvisspritecache_t;
  LItem: Pvisspritecacheitem_t;
  LDs: Pdrawseg_t;
  LScale: fixed_t;
  LLowscale: fixed_t;
  LSilhouette: integer;
begin
  if TRendererThings.spritecachepos + SizeOf(visspritecache_t) > SPRITECACHESIZESAFELIMIT then
  begin
    Result := false;
    exit;
  end;

  LCache := @TRendererThings.spritecache[TRendererThings.spritecachepos];
  if AIslight then
    ASpr.lightcache := LCache
  else
    ASpr.cache := LCache;

  LCache.cachesize := 0;

  if AIslight then
  begin
    LX := (ASpr.x2 - ASpr.x1) div 2;
    LSx1 := ASpr.x1 - LX;
    LSx2 := ASpr.x2 + LX;
    if LSx1 < 0 then
      LSx1 := 0;
    if LSx2 >= TRendererDraw.viewwidth then
      LSx2 := TRendererDraw.viewwidth - 1;

    if LSx2 < LSx1 then
    begin
      Result := True;
      exit; // SOS
    end;
  end
  else if ASpr.renderflags and VSF_VOXEL <> 0 then
  begin
    LSx1 := ASpr.vx1;
    LSx2 := ASpr.vx2;
  end
  else
  begin
    LSx1 := ASpr.x1;
    LSx2 := ASpr.x2;
  end;

  TRendererSegs2.R_GetDrawsegsForRange(LSx1, LSx2, LCache.fdrawsegs, LCache.fds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  while LCache.fds_p > 0 do
  begin
    dec(LCache.fds_p);
    LDs := LCache.fdrawsegs[LCache.fds_p];
    // determine if the drawseg obscures the sprite
    if (LDs.x1 > LSx2) or (LDs.x2 < LSx1) or LDs.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    LItem := @LCache.cache[LCache.cachesize];
    LItem.ds := LDs;

    if LDs.scale1 > LDs.scale2 then
    begin
      LLowscale := LDs.scale2;
      LScale := LDs.scale1;
    end
    else
    begin
      LLowscale := LDs.scale1;
      LScale := LDs.scale2;
    end;

    if (LScale < ASpr.scale) or
       ((LLowscale < ASpr.scale) and not TRendererMain.R_PointOnSegSide(ASpr.gx, ASpr.gy, LDs.curline)) then
    begin
      if LDs.x1 < LSx1 then
        LItem.r1 := LSx1
      else
        LItem.r1 := LDs.x1;
      if LDs.x2 > LSx2 then
        LItem.r2 := LSx2
      else
        LItem.r2 := LDs.x2;

      if (Assigned(LDs.thicksidecol)) and (Assigned(LDs.maskedtexturecol)) then
      begin
        LItem.operation := CACHE_OP_THICK_AND_MASKED;
        Inc(LCache.cachesize);
        continue;
      end;
      if Assigned(LDs.thicksidecol) then
      begin
        LItem.operation := CACHE_OP_THICK;
        Inc(LCache.cachesize);
        continue;
      end;
      if Assigned(LDs.maskedtexturecol) then
      begin
        LItem.operation := CACHE_OP_MASKED;
        Inc(LCache.cachesize);
        continue;
      end;
      continue;
    end;

    if LDs.x1 < LSx1 then
      LItem.r1 := LSx1
    else
      LItem.r1 := LDs.x1;
    if LDs.x2 > LSx2 then
      LItem.r2 := LSx2
    else
      LItem.r2 := LDs.x2;

    // clip this piece of the sprite
    LSilhouette := LDs.silhouette;

    if ASpr.gz >= LDs.bsilheight then
      LSilhouette := LSilhouette and not SIL_BOTTOM;

    if ASpr.gzt <= LDs.tsilheight then
      LSilhouette := LSilhouette and not SIL_TOP;

    if LSilhouette = 1 then
    begin
      LItem.operation := CACHE_OP_SIL1;
      Inc(LCache.cachesize);
      continue;
    end
    else if LSilhouette = 2 then
    begin
      LItem.operation := CACHE_OP_SIL2;
      Inc(LCache.cachesize);
      continue;
    end
    else if LSilhouette = 3 then
    begin
      LItem.operation := CACHE_OP_SIL3;
      Inc(LCache.cachesize);
      continue;
    end;
  end;

  TRendererThings.spritecachepos := TRendererThings.spritecachepos + SizeOf(visspritecache_t) + (LCache.cachesize - 1) * SizeOf(visspritecacheitem_t);
  Result := True;
end;

//==============================================================================
//
// R_ExecuteSpriteCache
//
//==============================================================================
class procedure TRendererThings.R_ExecuteSpriteCache(const ACache: Pvisspritecache_t);
var
  LI: integer;
  LDs: Pdrawseg_t;
  LX: integer;
  LItem: Pvisspritecacheitem_t;
begin
  for LI := 0 to ACache.cachesize - 1 do
  begin
    LItem := @ACache.cache[LI];
    case LItem.operation of
      CACHE_OP_THICK:
        begin
          TRenderer3dFloors.R_RenderThickSideRange(LItem.ds, LItem.r1, LItem.r2);
        end;
      CACHE_OP_MASKED:
        begin
          TRendererSegs.R_RenderMaskedSegRange(LItem.ds, LItem.r1, LItem.r2);
        end;
      CACHE_OP_THICK_AND_MASKED:
        begin
          TRenderer3dFloors.R_RenderThickSideRange(LItem.ds, LItem.r1, LItem.r2);
          TRendererSegs.R_RenderMaskedSegRange(LItem.ds, LItem.r1, LItem.r2);
        end;
      CACHE_OP_SIL1:
        begin
          LDs := LItem.ds;
          for LX := LItem.r1 to LItem.r2 do
            if clipbot[LX] = -2 then
              clipbot[LX] := LDs.sprbottomclip[LX];
        end;
      CACHE_OP_SIL2:
        begin
          LDs := LItem.ds;
          for LX := LItem.r1 to LItem.r2 do
            if cliptop[LX] = -2 then
              cliptop[LX] := LDs.sprtopclip[LX];
        end;
      CACHE_OP_SIL3:
        begin
          LDs := LItem.ds;
          for LX := LItem.r1 to LItem.r2 do
          begin
            if clipbot[LX] = -2 then
              clipbot[LX] := LDs.sprbottomclip[LX];
            if cliptop[LX] = -2 then
              cliptop[LX] := LDs.sprtopclip[LX];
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
  LI: integer;
  LSpr: Pvissprite_t;
  LDolight: Boolean;
begin
  spritecachepos := 0;
  maskedpreparesignal := false;
  LDolight := (TRendererLights.uselightboost and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum <> INVERSECOLORMAP)) or
       (TRendererLights.uselightboostgodmode and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum = INVERSECOLORMAP));
  for LI := 0 to vissprite_p - 1 do
  begin
    LSpr := vissprites[LI];
    if LDolight then
      if LSpr.mobjflags_ex and MF_EX_LIGHT <> 0 then
        if not TRendererThingsLocal.R_PrepareSprite(LSpr, True) then
          Break;
    if not TRendererThingsLocal.R_PrepareSprite(LSpr) then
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
class procedure TRendererThingsLocal.R_DrawSprite(ASpr: Pvissprite_t);
var
  LDs: Pdrawseg_t;
  LX: integer;
  LSx1: integer;
  LSx2: integer;
  LR1: integer;
  LR2: integer;
  LScale: fixed_t;
  LLowscale: fixed_t;
  LSilhouette: integer;
  LI: integer;
  LCache: Pvisspritecache_t;
  LSize: integer;
{$IFDEF DOOM_OR_STRIFE}
  LH, LMh: fixed_t;
  LPlheightsec: integer;
{$ENDIF}
  LFds_p: integer;
  LFdrawsegs: Pdrawsegsbuffer_t;
begin
  LSx1 := ASpr.x1;
  LSx2 := ASpr.x2;
  LSize := LSx2 - LSx1 + 1;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[LSx1], - 2, LSize);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[LSx1], - 2, LSize);

  if Assigned(ASpr.cache) then
  begin
    LCache := ASpr.cache;
    TRendererThings.R_ExecuteSpriteCache(LCache);
    LFdrawsegs := LCache.fdrawsegs;
    LFds_p := LCache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForVissprite(ASpr, LFdrawsegs, LFds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for LI := LFds_p - 1 downto 0 do
  begin
    LDs := LFdrawsegs[LI];
    // determine if the drawseg obscures the sprite
    if (LDs.x1 > LSx2) or (LDs.x2 < LSx1) or LDs.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if LDs.scale1 > LDs.scale2 then
    begin
      LLowscale := LDs.scale2;
      LScale := LDs.scale1;
    end
    else
    begin
      LLowscale := LDs.scale1;
      LScale := LDs.scale2;
    end;

    if (LScale < ASpr.scale) or
       ((LLowscale < ASpr.scale) and not TRendererMain.R_PointOnSegSide(ASpr.gx, ASpr.gy, LDs.curline)) then
    begin
      if LDs.x1 < LSx1 then
        LR1 := LSx1
      else
        LR1 := LDs.x1;
      if LDs.x2 > LSx2 then
        LR2 := LSx2
      else
        LR2 := LDs.x2;

      // masked mid texture?
      if Assigned(LDs.thicksidecol) then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(LDs, LR1, LR2); // JVAL: 3d Floors
      if Assigned(LDs.maskedtexturecol) then
        TRendererSegs.R_RenderMaskedSegRange(LDs, LR1, LR2);
      // seg is behind sprite
      continue;
    end;

    if LDs.x1 < LSx1 then
      LR1 := LSx1
    else
      LR1 := LDs.x1;
    if LDs.x2 > LSx2 then
      LR2 := LSx2
    else
      LR2 := LDs.x2;

    // clip this piece of the sprite
    LSilhouette := LDs.silhouette;

    if ASpr.gz >= LDs.bsilheight then
      LSilhouette := LSilhouette and not SIL_BOTTOM;

    if ASpr.gzt <= LDs.tsilheight then
      LSilhouette := LSilhouette and not SIL_TOP;

    if LSilhouette = 1 then
    begin
      // bottom sil
      for LX := LR1 to LR2 do
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
    end
    else if LSilhouette = 2 then
    begin
      // top sil
      for LX := LR1 to LR2 do
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
    end
    else if LSilhouette = 3 then
    begin
      // both
      for LX := LR1 to LR2 do
      begin
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
      end;
    end;
  end;

{$IFDEF DOOM_OR_STRIFE}
  // killough 3/27/98:
  // Clip the sprite against deep water and/or fake ceilings.
  // killough 4/9/98: optimize by adding mh
  // killough 4/11/98: improve sprite clipping for underwater/fake ceilings

  if ASpr.heightsec <> -1 then  // only things in specially marked sectors
  begin
    LPlheightsec := Psubsector_t(TRendererMain.viewplayer.mo.subsector).sector.heightsec;
    LMh := TSetupBaseRoutines.sectors[ASpr.heightsec].floorheight;
    if LMh > ASpr.gz then
    begin
      LMh := LMh - TRendererMain.viewz;
      LH := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(LMh, ASpr.scale);
      if LH >= 0 then
      begin
        LH := LH div FRACUNIT;
        if LH < TRendererDraw.viewheight then
        begin
          if (LMh <= 0) or ((LPlheightsec <> -1) and (TRendererMain.viewz > TSetupBaseRoutines.sectors[LPlheightsec].floorheight)) then
          begin
            for LX := LSx1 to LSx2 do
              if (TRendererThings.clipbot[LX] = -2) or (LH < TRendererThings.clipbot[LX]) then
                TRendererThings.clipbot[LX] := LH;
          end
          else if (LPlheightsec <> -1) and (TRendererMain.viewz <= TSetupBaseRoutines.sectors[LPlheightsec].floorheight) then
          begin
            for LX := LSx1 to LSx2 do
              if (TRendererThings.cliptop[LX] = -2) or (LH > TRendererThings.cliptop[LX]) then
                TRendererThings.cliptop[LX] := LH;
          end;
        end;
      end;
    end;

    LMh := TSetupBaseRoutines.sectors[ASpr.heightsec].ceilingheight;
    if LMh < ASpr.gzt then
    begin
      LH := TRendererMain.centeryfrac - TEngineFixedRoutines.FixedMul(LMh - TRendererMain.viewz, ASpr.scale);
      if LH >= 0 then
      begin
        LH := LH div FRACUNIT;
        if LH < TRendererDraw.viewheight then
        begin
          if (LPlheightsec <> -1) and (TRendererMain.viewz >= TSetupBaseRoutines.sectors[LPlheightsec].ceilingheight) then
          begin
            for LX := LSx1 to LSx2 do
              if (TRendererThings.clipbot[LX] = -2) or (LH < TRendererThings.clipbot[LX]) then
                TRendererThings.clipbot[LX] := LH;
          end
          else
          begin
            for LX := LSx1 to LSx2 do
              if (TRendererThings.cliptop[LX] = -2) or (LH > TRendererThings.cliptop[LX]) then
                TRendererThings.cliptop[LX] := LH;
          end;
        end;
      end;
    end;
  end;

  // killough 3/27/98: end special clipping for deep water / fake ceilings
{$ENDIF}

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for LX := LSx1 to LSx2 do
  begin
    if TRendererThings.clipbot[LX] = -2 then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[LX] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[LX] = -2 then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[LX] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  if ASpr.infoscale <> FRACUNIT then
  begin
    ASpr.scale := TEngineFixedRoutines.FixedMul(ASpr.scale, ASpr.infoscale);
    ASpr.xiscale := TEngineFixedRoutines.FixedDiv(ASpr.xiscale, ASpr.infoscale);
  end;

  R_DrawVisSprite(ASpr);
end;

//==============================================================================
//
// R_DrawSpriteLight
//
//==============================================================================
class procedure TRendererThingsLocal.R_DrawSpriteLight(ASpr: Pvissprite_t);
var
  LDs: Pdrawseg_t;
  LX: integer;
  LR1: integer;
  LR2: integer;
  LCache: Pvisspritecache_t;
  LScale: fixed_t;
  LLowscale: fixed_t;
  LSilhouette: integer;
  LI: integer;
  LX1, LX2: integer;
  LSize: integer;
  LFds_p: integer;
  LFdrawsegs: Pdrawsegsbuffer_t;
begin
  LX := (ASpr.x2 - ASpr.x1) div 2;
  LX1 := ASpr.x1 - LX;
  LX2 := ASpr.x2 + LX;

  if LX1 < 0 then
    LX1 := 0;
  if LX2 >= TRendererDraw.viewwidth then
    LX2 := TRendererDraw.viewwidth - 1;

  if LX2 < LX1 then
    exit; // sos
  LSize := LX2 - LX1 + 1;
  TDelphiRoutines.memsetsi(@TRendererThings.clipbot[LX1], - 2, LSize);
  TDelphiRoutines.memsetsi(@TRendererThings.cliptop[LX1], - 2, LSize);

  if Assigned(ASpr.lightcache) then
  begin
    LCache := ASpr.lightcache;
    TRendererThings.R_ExecuteSpriteCache(LCache);
    LFdrawsegs := LCache.fdrawsegs;
    LFds_p := LCache.fds_p;
  end
  else
    TRendererSegs2.R_GetDrawsegsForRange(LX1, LX2, LFdrawsegs, LFds_p);

  // Scan drawsegs from end to start for obscuring segs.
  // The first drawseg that has a greater scale
  //  is the clip seg.
  for LI := LFds_p - 1 downto 0 do
  begin
    LDs := LFdrawsegs[LI];
    // determine if the drawseg obscures the sprite
    if (LDs.x1 > LX2) or (LDs.x2 < LX1) or LDs.maskedquery then
    begin
      // does not cover sprite
      continue;
    end;

    if LDs.scale1 > LDs.scale2 then
    begin
      LLowscale := LDs.scale2;
      LScale := LDs.scale1;
    end
    else
    begin
      LLowscale := LDs.scale1;
      LScale := LDs.scale2;
    end;

    if (LScale < ASpr.scale) or
       ((LLowscale < ASpr.scale) and not TRendererMain.R_PointOnSegSide(ASpr.gx, ASpr.gy, LDs.curline)) then
    begin
      if LDs.x1 <= LX1 then
        LR1 := LX1
      else
        LR1 := LDs.x1;
      if LDs.x2 >= LX2 then
        LR2 := LX2
      else
        LR2 := LDs.x2;

      // masked mid texture?
      if Assigned(LDs.thicksidecol) then        // JVAL: 3d Floors
        TRenderer3dFloors.R_RenderThickSideRange(LDs, LR1, LR2); // JVAL: 3d Floors
      if Assigned(LDs.maskedtexturecol) then
        TRendererSegs.R_RenderMaskedSegRange(LDs, LR1, LR2);
      // seg is behind sprite
      continue;
    end;

    if LDs.x1 <= LX1 then
      LR1 := LX1
    else
      LR1 := LDs.x1;
    if LDs.x2 >= LX2 then
      LR2 := LX2
    else
      LR2 := LDs.x2;

    // clip this piece of the sprite
    LSilhouette := LDs.silhouette;

    if ASpr.gz >= LDs.bsilheight then
      LSilhouette := LSilhouette and not SIL_BOTTOM;

    if ASpr.gzt <= LDs.tsilheight then
      LSilhouette := LSilhouette and not SIL_TOP;

    if LSilhouette = 1 then
    begin
      // bottom sil
      for LX := LR1 to LR2 do
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
    end
    else if LSilhouette = 2 then
    begin
      // top sil
      for LX := LR1 to LR2 do
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
    end
    else if LSilhouette = 3 then
    begin
      // both
      for LX := LR1 to LR2 do
      begin
        if TRendererThings.clipbot[LX] = -2 then
          TRendererThings.clipbot[LX] := LDs.sprbottomclip[LX];
        if TRendererThings.cliptop[LX] = -2 then
          TRendererThings.cliptop[LX] := LDs.sprtopclip[LX];
      end;
    end;
  end;

  // all clipping has been performed, so draw the sprite

  // check for unclipped columns
  for LX := LX1 to LX2 do
  begin
    if TRendererThings.clipbot[LX] = -2 then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip
    else if TRendererThings.clipbot[LX] > TRendererFake3D.fake3dbottomclip then
      TRendererThings.clipbot[LX] := TRendererFake3D.fake3dbottomclip;

    if TRendererThings.cliptop[LX] = -2 then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip
    else if TRendererThings.cliptop[LX] < TRendererFake3D.fake3dtopclip then
      TRendererThings.cliptop[LX] := TRendererFake3D.fake3dtopclip;
  end;

  TRendererThings.mfloorclip := @TRendererThings.clipbot;
  TRendererThings.mceilingclip := @TRendererThings.cliptop;

  R_DrawVisSpriteLight(ASpr, LX1, LX2);
end;

//==============================================================================
//
// R_MarkLights
//
//==============================================================================
class procedure TRendererThingsLocal.R_MarkLights;
var
  LI: integer;
begin
  TRendererDynLights.numdlitems := 0;
  TRendererVisLight.vislight_p := 0;
  for LI := 0 to TRendererThings.vissprite_p - 1 do
    TRendererSoftLights.R_MarkDLights(TRendererThings.vissprites[LI].mo);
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
  LPds: Pdrawseg_t;
  LSpr: Pvissprite_t;
  LI: integer;
  LRestsprites: integer;
begin
  if TRendererThings.vissprite_p > 0 then
  begin
    // draw all vissprites back to front
    if (TRendererLights.uselightboost and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum <> INVERSECOLORMAP)) or
       (TRendererLights.uselightboostgodmode and (TRendererHires.videomode = vm32bit) and (TRendererMain.fixedcolormapnum = INVERSECOLORMAP)) then
    begin
      // 32bit color
      for LI := 0 to TRendererThings.vissprite_p - 1 do
      begin
        LSpr := TRendererThings.vissprites[LI];
        if LSpr.mobjflags_ex and MF_EX_LIGHT <> 0 then
          R_DrawSpriteLight(LSpr);
        if LSpr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(LSpr)
        else
          R_DrawSprite(LSpr);
      end;
    end
    else if TRendererDepthBuffer.depthbufferactive then
    begin
      LRestsprites := 0;
      for LI := TRendererThings.vissprite_p - 1 downto 0 do
      begin
        LSpr := TRendererThings.vissprites[LI];
        if LSpr.renderflags and VSF_TRANSPARENCY <> 0 then
        begin
          LRestsprites := LI + 1;
          Break;
        end
        else if LSpr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(LSpr)
        else
          R_DrawSprite(LSpr);
      end;

      for LI := 0 to LRestsprites - 1 do
      begin
        LSpr := TRendererThings.vissprites[LI];
        if LSpr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(LSpr)
        else
          R_DrawSprite(LSpr);
      end;
    end
    else
    begin
      for LI := 0 to TRendererThings.vissprite_p - 1 do
      begin
        LSpr := TRendererThings.vissprites[LI];
        if LSpr.renderflags and VSF_VOXEL <> 0 then
          TRendererVoxels.R_DrawVoxel(LSpr)
        else
          R_DrawSprite(LSpr);
      end;
    end;
  end;

  // render any remaining masked mid textures
  // colfunc := maskedcolfunc; // JVAL: 3d Floors
  for LI := TRendererBsp.ds_p - 1 downto 0 do
  begin
    LPds := TRendererBsp.drawsegs[LI];
    if Assigned(LPds.thicksidecol) then                 // JVAL: 3d Floors
      TRenderer3dFloors.R_RenderThickSideRange(LPds,  LPds.x1, LPds.x2); // JVAL: 3d Floors
    if Assigned(LPds.maskedtexturecol) then
      TRendererSegs.R_RenderMaskedSegRange(LPds, LPds.x1, LPds.x2);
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
class function TRendererThingsLocal.RIT_ProjectAdditionalThing(AMo: Pmobj_t): boolean;
begin
  if (Assigned(AMo.state.voxels))
{$IFDEF OPENGL} or (Assigned(AMo.state.models))
{$ENDIF} then
    R_ProjectSprite(AMo);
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
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
begin
  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) + MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) - MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) + MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) - MAXMODELRADIUS - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy + MAXMODELRADIUS - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy - MAXMODELRADIUS - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx + MAXMODELRADIUS - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx - MAXMODELRADIUS - TSetupBaseRoutines.bmaporgx);
  end;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, TRendererThingsLocal.RIT_ProjectAdditionalThing);
end;

//==============================================================================
//
// R_DrawPlayer
//
//==============================================================================
class procedure TRendererThings.R_DrawPlayer;
var
  LOld_centery: fixed_t;
  LOld_centeryfrac: fixed_t;
begin
  // draw the psprites on top of everything
  //  but does not draw on side views
  if (TRendererMain.viewangleoffset = 0) and not TRendererCameras.chasecamera then
  begin
    // Restore z-axis shift
    if TGameDefState.zaxisshift then
    begin
      LOld_centery := TRendererMain.centery;
      LOld_centeryfrac := TRendererMain.centeryfrac;
      TRendererMain.centery := TRendererDraw.viewheight div 2;
      TRendererMain.centeryfrac := TRendererMain.centery * FRACUNIT;
      TRendererThingsLocal.R_DrawPlayerSprites;
      TRendererMain.centery := LOld_centery;
      TRendererMain.centeryfrac := LOld_centeryfrac;
    end
    else
      TRendererThingsLocal.R_DrawPlayerSprites;
  end;
end;

end.
