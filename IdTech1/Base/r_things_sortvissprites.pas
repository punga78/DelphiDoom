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
//  Vissprite sort (Selection sort, Quick sort & Radix sort variant)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_things_sortvissprites;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererSpriteSort = class sealed
  public
    /// <summary>Sorts the sprites of the frame by scale</summary>
    class procedure R_SortVisSprites; static;
    /// <summary>As R_SortVisSprites with the worker threads</summary>
    class procedure R_SortVisSpritesMT; static;
    /// <summary>Creates the worker threads of the sprite sort</summary>
    class procedure R_InitSpriteSort; static;
    /// <summary>Frees the worker threads of the sprite sort</summary>
    class procedure R_ShutDownSpriteSort; static;
    /// <summary>Takes the sorting strategy of the sprites</summary>
    class procedure R_ConfigureSpriteSort(const APolicy: IRendererSpriteSortPolicy); static;
  private // not strict: the unit reaches them outside the class too
    class function getvissortscale(const AVis: Pvissprite_t): integer; static;
  end;

implementation

uses
  d_delphi,
  i_system,
  p_mobj_h,
  r_things,
  DelphiDoom.Renderer.Types;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRendererSpriteSortData = class sealed
  public
    class var
      // the sprites with their keys, for the sorters (it grows, it is not allocated for a frame)
      sort_items: TArray<TRendererSortItem>;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      sort_policy: IRendererSpriteSortPolicy = nil;
  end;

//==============================================================================
//
// R_ConfigureSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_ConfigureSpriteSort(const APolicy: IRendererSpriteSortPolicy);
begin
  TRendererSpriteSortData.sort_policy := APolicy;
end;

//==============================================================================
// getvissortscale
//
// R_SortVisSprites
//
//==============================================================================
class function TRendererSpriteSort.getvissortscale(const AVis: Pvissprite_t): integer;
begin
  result := AVis.scale;
{$IFDEF HEXEN}
  if AVis.mo.flags2 and MF2_DROPPED <> 0 then
{$ELSE}
  if AVis.mobjflags and MF_DROPPED <> 0 then
{$ENDIF}
    inc(result);
end;

//==============================================================================
//
// R_SortVisSprites
//
//==============================================================================
class procedure TRendererSpriteSort.R_SortVisSprites;
var
  LI: integer;
  LSorter: IRendererSpriteSorter;
begin
  if TRendererThings.vissprite_p < 2 then
    exit;

  if not Assigned(TRendererSpriteSortData.sort_policy) then
    I_Error('R_SortVisSprites(): R_ConfigureSpriteSort() was not called');

  // The order is made by the sorter that fits the number of sprites (IdTech1\Renderer): here
  //  the sprites go in with their keys and come back in order.
  LSorter := TRendererSpriteSortData.sort_policy.Select(TRendererThings.vissprite_p);
  if Length(TRendererSpriteSortData.sort_items) < TRendererThings.vissprite_p then
    SetLength(TRendererSpriteSortData.sort_items, TRendererThings.vissprite_p + 128);
  if LSorter.UsesDroppedAdjustment then
    for LI := 0 to TRendererThings.vissprite_p - 1 do
    begin
      TRendererSpriteSortData.sort_items[LI].Key := getvissortscale(TRendererThings.vissprites[LI]);
      TRendererSpriteSortData.sort_items[LI].Item := TRendererThings.vissprites[LI];
    end
  else
    for LI := 0 to TRendererThings.vissprite_p - 1 do
    begin
      TRendererSpriteSortData.sort_items[LI].Key := TRendererThings.vissprites[LI].scale;
      TRendererSpriteSortData.sort_items[LI].Item := TRendererThings.vissprites[LI];
    end;

  LSorter.Sort(@TRendererSpriteSortData.sort_items[0], TRendererThings.vissprite_p);

  for LI := 0 to TRendererThings.vissprite_p - 1 do
    TRendererThings.vissprites[LI] := Pvissprite_t(TRendererSpriteSortData.sort_items[LI].Item);
end;

//
// Sorting while the engine does other things, using a separate thread (idea by zokum)
// https://www.doomworld.com/forum/topic/102482-potential-for-improvement-in-vissprites-sorting/?do=findComment&comment=1920806
//

//==============================================================================
//
// R_SortVisSpritesMT
//
//==============================================================================
class procedure TRendererSpriteSort.R_SortVisSpritesMT;
begin
  // Allocating temp space before activating the thread.
  // This is to speed up FastMM memory manager, since we don't have to
  // set the 'ismultithread' flag to true.
  if not Assigned(TRendererSpriteSortData.sort_policy) then
    I_Error('R_SortVisSpritesMT(): R_ConfigureSpriteSort() was not called');
  TRendererSpriteSortData.sort_policy.Reserve(TRendererThings.vissprite_p);
  if Length(TRendererSpriteSortData.sort_items) < TRendererThings.vissprite_p then
    SetLength(TRendererSpriteSortData.sort_items, TRendererThings.vissprite_p + 128);
end;

//==============================================================================
//
// R_InitSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_InitSpriteSort;
begin
  if Assigned(TRendererSpriteSortData.sort_policy) then
    TRendererSpriteSortData.sort_policy.Release;
  TRendererSpriteSortData.sort_items := nil;
end;

//==============================================================================
//
// R_ShutDownSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_ShutDownSpriteSort;
begin
  if Assigned(TRendererSpriteSortData.sort_policy) then
    TRendererSpriteSortData.sort_policy.Release;
  TRendererSpriteSortData.sort_items := nil;
end;

end.
