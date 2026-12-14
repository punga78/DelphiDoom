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
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Binary serializer
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit sv_hexen;

{$I Doom32.inc}

interface

uses
  p_serializer;

//==============================================================================
//
// SV_InitializeSerializers
//
//==============================================================================
procedure SV_InitializeSerializers;

//==============================================================================
//
// SV_ShutDownSerializers
//
//==============================================================================
procedure SV_ShutDownSerializers;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface. The old names stay in the interface as one line delegates.
  /// </summary>
  TWorldSerializerRoutines = class sealed
  public
    class var
      MobjSerializer206: TSerializer;
      MobjSerializer: TSerializer;
      SectorSerializer: TSerializer;
      LineSerializer: TSerializer;
      SideSerializer: TSerializer;
  strict private
    class procedure OnLoadMobjInfoType(const AStruct: Pointer); static;
  public
    /// <summary>Creates the serializers of the map objects, sectors, lines and sides.</summary>
    class procedure SV_InitializeSerializers; static;
    /// <summary>Frees the serializers.</summary>
    class procedure SV_ShutDownSerializers; static;
  end;

implementation

uses
  sv_save,
  d_delphi,
  m_fixed,
  info,
  info_h,
  p_mobj_h,
  p_udmf,
  s_sndseq,
  r_defs,
  r_renderstyle;

procedure SV_InitializeSerializers;
begin
  TWorldSerializerRoutines.SV_InitializeSerializers;
end;

procedure SV_ShutDownSerializers;
begin
  TWorldSerializerRoutines.SV_ShutDownSerializers;
end;

//==============================================================================
//
// OnLoadMobjInfoType
//
//==============================================================================
class procedure TWorldSerializerRoutines.OnLoadMobjInfoType(const AStruct: Pointer);
var
  LMobj: Pmobj_t;
  LInfo: Pmobjinfo_t;
begin
  LMobj := AStruct;
  if not TDelphiRoutines.IsIntegerInRange(LMobj._type, 0, nummobjtypes - 1) then
    exit;

  // Default values
  LInfo := @mobjinfo[LMobj._type];
  LMobj.info := LInfo;
  LMobj.painchance := LInfo.painchance;
  LMobj.spriteDX := LInfo.spriteDX;
  LMobj.spriteDY := LInfo.spriteDY;
  LMobj.infighting_group := LInfo.infighting_group;
  LMobj.projectile_group := LInfo.projectile_group;
  LMobj.splash_group := LInfo.splash_group;
  LMobj.bloodcolor := LInfo.bloodcolor;
  LMobj.translationname := LInfo.translationname;
end;

//==============================================================================
//
// SV_InitializeSerializers
//
//==============================================================================
class procedure TWorldSerializerRoutines.SV_InitializeSerializers;
var
  LMo206: Pmobj_t206;
  LMo: Pmobj_t;
  LSec: Psector_t;
  LLn: Pline_t;
  LSd: Pside_t;
begin
  // the records that the saved games keep whole (issue #40)
  P_DeclareSaveRecords;

  LMo206 := nil;
  TWorldSerializerRoutines.MobjSerializer206 := TSerializer.Create;
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.x, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.y, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.z, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.angle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.viewangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.sprite, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.frame, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.floorz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.ceilingz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.floorpic, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.radius, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.height, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.momx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.momy, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.momz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206._type, st_integer, -1, @TWorldSerializerRoutines.OnLoadMobjInfoType);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.tics, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.state, st_nativeint, 0);  // State translated to id
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags, st_integer, MF_SOLID);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags2, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags2_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.damage, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.special1, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.special2, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddItem(@LMo206.renderstyle, SizeOf(mobjrenderstyle_t));
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.alpha, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.bob, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.health, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.movedir, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.movecount, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.target, st_nativeint, 0);  // Target translated key
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.reactiontime, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.threshold, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.player, st_nativeint, 0); // Player translated to id
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.lastlook, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.spawnpoint.x, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.spawnpoint.y, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.spawnpoint.angle, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.spawnpoint._type, st_word, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.spawnpoint.options, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.tracer, st_nativeint, 0);  // Tracer translated key
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.fastchasetics, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.archivenum, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.tid, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.floorclip, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.friction, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.customparams, st_nativeint, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.key, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.prevx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.prevy, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.prevz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.prevangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.nextx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.nexty, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.nextz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.nextangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.intrplcnt, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.dropitem, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.scale, st_integer, FRACUNIT);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.pushfactor, st_integer, DEFPUSHFACTOR);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.gravity, st_integer, FRACUNIT);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags3_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.flags4_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.mass, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.args[0], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.args[1], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.args[2], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.args[3], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.args[4], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.special, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.master, st_nativeint, 0);  // Master translated key
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.WeaveIndexXY, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer206.AddTypedItem(@LMo206.WeaveIndexZ, st_integer, 0);

  LMo := nil;
  TWorldSerializerRoutines.MobjSerializer := TSerializer.Create;
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.x, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.y, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.z, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.angle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.viewangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.sprite, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.frame, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.floorz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.ceilingz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.floorpic, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.radius, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.height, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.momx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.momy, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.momz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo._type, st_integer, -1, @TWorldSerializerRoutines.OnLoadMobjInfoType);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tics, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.state, st_nativeint, 0);  // Hexen save system needs untranslated
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags, st_integer, MF_SOLID);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags2, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags2_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.damage, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.special1, st_nativeint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.special2, st_nativeint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddItem(@LMo.renderstyle, SizeOf(mobjrenderstyle_t));
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.alpha, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.bob, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.health, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.movedir, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.movecount, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.target, st_nativeint, 0); // Hexen save system needs untranslated
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.reactiontime, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.threshold, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.player, st_nativeint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.lastlook, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spawnpoint.x, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spawnpoint.y, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spawnpoint.angle, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spawnpoint._type, st_word, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spawnpoint.options, st_smallint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tracer, st_nativeint, 0); // Hexen save system needs untranslated
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.fastchasetics, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.archivenum, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tid, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.floorclip, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.friction, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.customparams, st_nativeint, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.key, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.prevx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.prevy, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.prevz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.prevangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.nextx, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.nexty, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.nextz, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.nextangle, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.intrplcnt, st_longword, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.dropitem, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.scale, st_integer, FRACUNIT);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.pushfactor, st_integer, DEFPUSHFACTOR);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.gravity, st_integer, FRACUNIT);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags3_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags4_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.mass, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.args[0], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.args[1], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.args[2], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.args[3], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.args[4], st_byte, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.special, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.master, st_nativeint, 0); // Hexen save system needs untranslated
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.WeaveIndexXY, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.WeaveIndexZ, st_integer, 0);
  // Version 207
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.painchance, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spriteDX, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.spriteDY, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags5_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.flags6_ex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.playerfollowtime, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tracefollowtimestamp, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tracex, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tracey, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.tracez, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.infighting_group, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.projectile_group, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.splash_group, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.strafecount, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddTypedItem(@LMo.bloodcolor, st_integer, 0);
  TWorldSerializerRoutines.MobjSerializer.AddStringItem(@LMo.translationname, '');

  LSec := nil;
  TWorldSerializerRoutines.SectorSerializer := TSerializer.Create;
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.floorheight, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.ceilingheight, st_integer, 128 * FRACUNIT);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.lightlevel, st_smallint, 160);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.special, st_smallint, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.tag, st_smallint, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.renderflags, st_longword, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.flags, st_longword, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.midsec, st_integer, -1);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.midline, st_integer, -1);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.gravity, st_integer, FRACUNIT);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.floorangle, st_longword, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.flooranglex, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.floorangley, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.ceilingangle, st_longword, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.ceilinganglex, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.ceilingangley, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.fa, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.fb, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.fd, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.fic, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.ca, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.cb, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.cd, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddFloatItem(@LSec.cic, 0.0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.num_saffectees, st_integer, 1);
  TWorldSerializerRoutines.SectorSerializer.AddItem(@LSec.moreids, SizeOf(moreids_t));
  TWorldSerializerRoutines.SectorSerializer.AddItem(@LSec.seqType, SizeOf(seqtype_t));
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.windthrust, st_integer, 0);
  TWorldSerializerRoutines.SectorSerializer.AddTypedItem(@LSec.windangle, st_longword, 0);

  LLn := nil;
  TWorldSerializerRoutines.LineSerializer := TSerializer.Create;
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.flags, st_word, 1);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.special, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.renderflags, st_longword, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.arg1, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.arg2, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.arg3, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.arg4, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddTypedItem(@LLn.arg5, st_byte, 0);
  TWorldSerializerRoutines.LineSerializer.AddItem(@LLn.moreids, SizeOf(moreids_t));

  LSd := nil;
  TWorldSerializerRoutines.SideSerializer := TSerializer.Create;
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.textureoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.rowoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.toptextureoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.bottomtextureoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.midtextureoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.toprowoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.bottomrowoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.midrowoffset, st_integer, 0);
  TWorldSerializerRoutines.SideSerializer.AddTypedItem(@LSd.flags, st_integer, 0);
end;

//==============================================================================
//
// SV_ShutDownSerializers
//
//==============================================================================
class procedure TWorldSerializerRoutines.SV_ShutDownSerializers;
begin
  TWorldSerializerRoutines.MobjSerializer206.Free;
  TWorldSerializerRoutines.MobjSerializer.Free;
  TWorldSerializerRoutines.SectorSerializer.Free;
  TWorldSerializerRoutines.LineSerializer.Free;
  TWorldSerializerRoutines.SideSerializer.Free;
end;

end.
