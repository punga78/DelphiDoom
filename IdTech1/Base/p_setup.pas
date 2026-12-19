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
//   The structures of the level (TLevelLoader of DelphiDoom.Engine.Level.Loader loads them)
//   Do all the WAD I/O, get map description,
//   set up initial state and misc. LUTs.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_setup;

{$I Doom32.inc}

interface

uses
  d_delphi,
  doomdef,
  doomdata,
  m_fixed,
  p_mobj_h,
  p_udmf,
  r_defs;

{$IFDEF STRIFE}
const
  MAXRIFTSPOTS = 16;

{$ENDIF}
//==============================================================================
//
// P_GetMapName
//
//==============================================================================
{$IF DEFINED(DOOM)}
{$ELSEIF DEFINED(HERETIC)}

{$ELSE}
{$ENDIF}

//
// MAP related Lookup tables.
// Store VERTEXES, LINEDEFS, SIDEDEFS, etc.
//

// for thing chains
type
  // stile-ok: S06 historic record name of the engine
  blocklinkitem_t = record
    size: integer;
    realsize: integer;
    links: Pmobj_tPArray;
  end;
  Pblocklinkitem_t = ^blocklinkitem_t;
  blocklinkarray_t = array[0..$FFFF] of blocklinkitem_t;
  Pblocklinkarray_t = ^blocklinkarray_t;

const
// Maintain single and multi player starting spots.
{$IFDEF HEXEN}
  MAX_DEATHMATCH_STARTS = 16;
  MAX_PLAYER_STARTS = 8;
{$ELSE}
  MAX_DEATHMATCH_STARTS = 10;
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSetupBaseRoutines = class sealed
  public
{$IFDEF DOOM}
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      hidedoublicatedbarrels: boolean = true;
{$ENDIF}
    class var
      // issue #277: first, where the unit variable was (same address)
      useglnodesifavailable: boolean;
{$IFDEF STRIFE}
      // haleyjd 08/24/10: [STRIFE] rift spots for player spawning
      riftSpots: array[0..MAXRIFTSPOTS - 1] of mapthing_t;
{$ENDIF}
      // origin of block map
      bmaporgx: fixed_t;
      bmaporgy: fixed_t;
      numvertexes: integer;
      vertexes: Pvertex_tArray;
      numsegs: integer;
      segs: Pseg_tArray;
      numsectors: integer;
      sectors: Psector_tArray;
      numsubsectors: integer;
      subsectors: Psubsector_tArray;
      numnodes: integer;
      nodes: Pnode_tArray;
      numlines: integer;
      lines: Pline_tArray;
      numsides: integer;
      sides: Pside_tArray;
{$IFDEF DOOM}
      // Vanilla nodes
      numvanillasegs: integer;
      vanillasegs: Pvanillaseg_tArray;
      numvanillasubsectors: integer;
      vanillasubsectors: Pvanillasubsector_tArray;
      numvanillanodes: integer;
      vanillanodes: Pvanillanode_tArray;
      hasvanillanodes: boolean;
{$ENDIF}
      // BLOCKMAP
      // Created from axis aligned bounding box
      // of the map, a rectangular array of
      // blocks of size ...
      // Used to speed up collision detection
      // by spatial subdivision in 2D.
      //
      // Blockmap size.
      bmapwidth: integer;
      bmapheight: integer; // size in mapblocks
      bmapsize: integer;
      blockmap: PIntegerArray; // int for larger maps
      // offsets in blockmap are from here
      blockmaplump: PIntegerArray;
      blockmapxneg: integer;
      blockmapyneg: integer;
      internalblockmapformat: boolean;
      blocklinks: Pblocklinkarray_t;
{$IFDEF DOOM}
      // for thing chains
      vanillablocklinks: Pmobj_tPArray;
{$ENDIF}
      // REJECT
      // For fast sight rejection.
      // Speeds up enemy AI by skipping detailed
      //  LineOf Sight calculation.
      // Without special effect, this could be
      //  used as a PVS lookup as well.
      //
      rejectmatrix: PByteArray;
      rejectmatrixsize: integer;
      p_justspawned: boolean;
      deathmatchstarts: array[0..MAX_DEATHMATCH_STARTS - 1] of mapthing_t;
      udeathmatchstarts: array[0..MAX_DEATHMATCH_STARTS - 1] of extrathing_t;
      deathmatch_p: integer;
{$IF DEFINED(HEXEN)}
      playerstarts: array[0..MAX_PLAYER_STARTS - 1, 0..MAXPLAYERS - 1] of mapthing_t;
      uplayerstarts: array[0..MAX_PLAYER_STARTS - 1, 0..MAXPLAYERS - 1] of extrathing_t;
{$ENDIF}
{$IF DEFINED(HEXEN)}
{$ELSEIF DEFINED(STRIFE)}
      playerstarts: array[0..MAXPLAYERS - 1] of mapthing_t;
      uplayerstarts: array[0..MAXPLAYERS - 1] of extrathing_t;
{$ENDIF}
{$IF DEFINED(HEXEN)}
{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
      playerstarts: array[0..MAXPLAYERS - 1] of mapthing_t;
{$ENDIF}
      largemap: boolean;
  public
{$IF DEFINED(DOOM)}
    /// <summary>The name of the lump of a map</summary>
    class function P_GetMapName(const AEpisode, AMap: integer): string; static;
{$ELSEIF DEFINED(HERETIC)}
    /// <summary>The name of the lump of a map</summary>
    class function P_GetMapName(const AEpisode, AMap: integer): string; static;
    /// <summary>The title of a map</summary>
    class function P_GetMapTitle(const AEp, AMap: integer): string; static;
{$ELSE}
    /// <summary>The name of the lump of a map</summary>
    class function P_GetMapName(const AMap: integer): string; static;
{$ENDIF}
    /// <summary>True when the thing type exists in the current game</summary>
    class function P_GameValidThing(const ADoomdnum: integer): boolean; static;
  end;

implementation

uses
  doomtype,
  g_game,
  info,
{$IF DEFINED(HERETIC)}
  info_h,
  hu_stuff,
  p_umapinfo,
{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
  info_h,
{$ENDIF}
  p_easyslope,
  doomstat;

// The level itself is loaded by TLevelLoader (DelphiDoom.Engine.Level.Loader), that the
// composition root gives to g_game and d_main: this unit keeps the structures of the level

//==============================================================================
//
// P_GameValidThing
//
//==============================================================================
class function TSetupBaseRoutines.P_GameValidThing(const ADoomdnum: integer): boolean;
begin
  // Don't spawn DoomBuilder 3D Editing mode camera
  if ADoomdnum = 32000 then
  begin
    result := false;
    exit;
  end;
  if TEasySlopeRoutines.P_IsEasySlopeItem(ADoomdnum) then
  begin
    result := false;
    exit;
  end;
{$IF DEFINED(HERETIC)}
  // Do not registered monsters if shareware
  if TGameStatState.gamemode = shareware then
  begin
    if (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_WSKULLROD)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_WPHOENIXROD)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMSKRDWIMPY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMSKRDHEFTY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMPHRDWIMPY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMPHRDHEFTY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMMACEWIMPY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_AMMACEHEFTY)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_ARTISUPERHEAL)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_ARTITELEPORT)].doomednum) or
       (ADoomdnum = TInfoRoutines.mobjinfo[Ord(MT_ITEMSHIELD2)].doomednum) then
    begin
      result := false;
      exit;
    end;
    // Enemies
    case ADoomdnum of
       7, // MTSORCERER1
       9, // MT_MINOTAUR
      70, // MT_BEAST
      90, // MT_CLINK
      92: // MT_SNAKE
        begin
          result := false;
          exit;
        end;
      end;
  end;

{$ELSEIF DEFINED(HEXEN)}
  // Do not registered monsters if shareware
  if TGameStatState.gamemode = shareware then
  begin
    case ADoomdnum of
      34,     // MT_WRAITG
      114,    // MT_BISHOP
      254,    // MT_DRAGON
      8101,   // MT_ZSHRUB1
      8080,   // MT_DEMON2
      8102,   // MT_ZSHRUB2
      10080,  // MT_SORCBOSS
      10200:  // MT_KORAX
        begin
          result := false;
          exit;
        end;
    end;
  end;

{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
  // Do not spawn cool, new monsters if !commercial
  if TGameStatState.gamemode <> commercial then
  begin
    case ADoomdnum of
      68, // Arachnotron
      64, // Archvile
      88, // Boss Brain
      89, // Boss Shooter
      69, // Hell Knight
      67, // Mancubus
      71, // Pain Elemental
      65, // Former Human Commando
      66, // Revenant
      84: // Wolf SS
        begin
          result := false;
          exit;
        end;
    end;
  end;

{$ENDIF}
  result := true;
end;

//==============================================================================
//
// P_GetMapName
//
//==============================================================================
{$IF DEFINED(HEXEN) OR DEFINED(STRIFE)}
class function TSetupBaseRoutines.P_GetMapName(const AMap: integer): string;
{$ELSE}
class function TSetupBaseRoutines.P_GetMapName(const AEpisode, AMap: integer): string;
{$ENDIF}
begin
  // find map name
{$IF DEFINED(HERETIC)}
  TDelphiRoutines.sprintf(result, 'E%dM%d', [AEpisode, AMap]);
{$ELSEIF DEFINED(HEXEN)}
  if AMap < 10 then
    TDelphiRoutines.sprintf(result,'MAP0%d', [AMap])
  else
    TDelphiRoutines.sprintf(result,'MAP%d', [AMap]);
{$ELSEIF DEFINED(STRIFE)}
  if AMap < 10 then
    TDelphiRoutines.sprintf(result,'map0%d', [AMap])
  else
    TDelphiRoutines.sprintf(result,'map%d', [AMap]);
{$ELSE}
  if TGameStatState.gamemode = commercial then
  begin
    if AMap < 10 then
      TDelphiRoutines.sprintf(result,'map0%d', [AMap])
    else
      TDelphiRoutines.sprintf(result,'map%d', [AMap]);
  end
  else
    TDelphiRoutines.sprintf(result, 'E%dM%d', [AEpisode, AMap]);
{$ENDIF}
end;

{$IFDEF HERETIC}
//==============================================================================
//
// P_GetMapTitle
//
//==============================================================================
class function TSetupBaseRoutines.P_GetMapTitle(const AEp, AMap: integer): string;
var
  LEntry: Pmapentry_t;
  LIdx: integer;
begin
  LEntry := TGameRoutines.G_LookupMapinfo(AEp, AMap);
  if (Assigned(LEntry)) and (LEntry.levelname <> '') and (LEntry.levelname <> '-') then
  begin
    result := LEntry.levelname
  end
  else
  begin
    LIdx := (AEp - 1) * 9 + AMap - 1;
    if TDelphiRoutines.IsIntegerInRange(LIdx, 0, 44) then
      result := THudRoutines.mapnames[LIdx]
    else
      result := P_GetMapName(AEp, AMap);
  end;
end;
{$ENDIF}

end.
