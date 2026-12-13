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

//==============================================================================
//
// R_SortVisSprites
//
//==============================================================================
procedure R_SortVisSprites;

//==============================================================================
//
// R_SortVisSpritesMT
//
//==============================================================================
procedure R_SortVisSpritesMT;

//==============================================================================
//
// R_InitSpriteSort
//
//==============================================================================
procedure R_InitSpriteSort;

//==============================================================================
//
// R_ShutDownSpriteSort
//
//==============================================================================
procedure R_ShutDownSpriteSort;

//==============================================================================
//
// R_ConfigureSpriteSort
// The chooser of the sorting of the sprites of IdTech1\Renderer, given by the composition root
//
//==============================================================================
procedure R_ConfigureSpriteSort(const APolicy: IRendererSpriteSortPolicy);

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

var
  sort_policy: IRendererSpriteSortPolicy = nil;
  // the sprites with their keys, for the sorters (it grows, it is not allocated for a frame)
  sort_items: TArray<TRendererSortItem>;

procedure R_SortVisSprites;
begin
  TRendererSpriteSort.R_SortVisSprites;
end;

procedure R_SortVisSpritesMT;
begin
  TRendererSpriteSort.R_SortVisSpritesMT;
end;

procedure R_InitSpriteSort;
begin
  TRendererSpriteSort.R_InitSpriteSort;
end;

procedure R_ShutDownSpriteSort;
begin
  TRendererSpriteSort.R_ShutDownSpriteSort;
end;

procedure R_ConfigureSpriteSort(const APolicy: IRendererSpriteSortPolicy);
begin
  TRendererSpriteSort.R_ConfigureSpriteSort(APolicy);
end;

//==============================================================================
//
// R_ConfigureSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_ConfigureSpriteSort(const APolicy: IRendererSpriteSortPolicy);
begin
  sort_policy := APolicy;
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
  if vissprite_p < 2 then
    exit;

  if not Assigned(sort_policy) then
    I_Error('R_SortVisSprites(): R_ConfigureSpriteSort() was not called');

  // The order is made by the sorter that fits the number of sprites (IdTech1\Renderer): here
  //  the sprites go in with their keys and come back in order.
  LSorter := sort_policy.Select(vissprite_p);
  if Length(sort_items) < vissprite_p then
    SetLength(sort_items, vissprite_p + 128);
  if LSorter.UsesDroppedAdjustment then
    for LI := 0 to vissprite_p - 1 do
    begin
      sort_items[LI].Key := getvissortscale(vissprites[LI]);
      sort_items[LI].Item := vissprites[LI];
    end
  else
    for LI := 0 to vissprite_p - 1 do
    begin
      sort_items[LI].Key := vissprites[LI].scale;
      sort_items[LI].Item := vissprites[LI];
    end;

  LSorter.Sort(@sort_items[0], vissprite_p);

  for LI := 0 to vissprite_p - 1 do
    vissprites[LI] := Pvissprite_t(sort_items[LI].Item);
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
  if not Assigned(sort_policy) then
    I_Error('R_SortVisSpritesMT(): R_ConfigureSpriteSort() was not called');
  sort_policy.Reserve(vissprite_p);
  if Length(sort_items) < vissprite_p then
    SetLength(sort_items, vissprite_p + 128);
end;

//==============================================================================
//
// R_InitSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_InitSpriteSort;
begin
  if Assigned(sort_policy) then
    sort_policy.Release;
  sort_items := nil;
end;

//==============================================================================
//
// R_ShutDownSpriteSort
//
//==============================================================================
class procedure TRendererSpriteSort.R_ShutDownSpriteSort;
begin
  if Assigned(sort_policy) then
    sort_policy.Release;
  sort_items := nil;
end;

end.
