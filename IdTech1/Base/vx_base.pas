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
//  Basic Voxel Definitions
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit vx_base;

interface

uses
  DelphiDoom.Voxel.Types,
  DelphiDoom.Voxel.Intf,
  DelphiDoom.Scanner.Preprocessor.Intf,
{$IFDEF OPENGL}
  gl_defs,
  gl_voxels,
{$ELSE}
  m_fixed,
  r_voxels,
{$ENDIF}
  d_delphi;

const
  VX_FLG_CLIPPED = 1;

type
  // stile-ok: S06 historic engine type name
  voxelmanageritem_t = record
    name: string[64];
    offset:
{$IFDEF OPENGL}float
{$ELSE}fixed_t
{$ENDIF};
    scale:
{$IFDEF OPENGL}float
{$ELSE}fixed_t
{$ENDIF};
    angleoffset: integer;
    droppedspin: integer;
    placedspin: integer;
    flags: LongWord;
    voxel: TVoxelModel;
  end;

  Pvoxelmanageritem_t = ^voxelmanageritem_t;
  voxelmanageritem_tArray = array[0..$FFF] of voxelmanageritem_t;
  Pvoxelmanageritem_tArray = ^voxelmanageritem_tArray;

  // stile-ok: S05,S06 historic engine type name
  voxelmanager_t = record
    size: integer;
    items: Pvoxelmanageritem_tArray;
  end;

type
  // stile-ok: S05,S06 historic engine type name
  voxelstate_t = record
    voxelidx: integer;  // index to voxelmanager item
    frame: integer;
    state: integer;
  end;
  Pvoxelstate_t = ^voxelstate_t;
  voxelstate_tArray = array[0..$FFF] of voxelstate_t;
  Pvoxelstate_tArray = ^voxelstate_tArray;

var
  voxelmanager: voxelmanager_t;
  voxelstates: Pvoxelstate_tArray;
  numvoxelstates: integer;

//==============================================================================
//
// VX_InitVoxels
//
//==============================================================================
procedure VX_InitVoxels;

//==============================================================================
//
// VX_VoxelsDone
//
//==============================================================================
procedure VX_VoxelsDone;

//==============================================================================
//
// VX_ConfigureVoxels
// The parser of VOXELDEF, what it gives the voxels to, and the script
// preprocessor of the VOXELDEF texts: the composition root gives them
//
//==============================================================================
procedure VX_ConfigureVoxels(const AParser: IVoxelDefinitionParser; const ASink: IVoxelDefinitionSink;
  const APreprocessor: IScriptTextPreprocessor);

//==============================================================================
//
// VX_FindVoxel
// The index of the voxel with this name, -1 if it is not there
//
//==============================================================================
function VX_FindVoxel(const AName: string): integer;

//==============================================================================
//
// VX_AddVoxel
// Adds the item with its model (made by the caller after VX_FindVoxel): the
// answer is its index
//
//==============================================================================
function VX_AddVoxel(const AItem: voxelmanageritem_t): integer;

//==============================================================================
//
// VX_AddVoxelState
//
//==============================================================================
procedure VX_AddVoxelState(const AItem: voxelstate_t);

//==============================================================================
//
// VX_CheckVoxelSprite
//
//==============================================================================
procedure VX_CheckVoxelSprite(const ASprname: string; const AVoxelsrc: string);

var
  voxelspritenames: TDStringList;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TVoxelRoutines = class sealed
  strict private
    class procedure SC_DoParseVoxelDefinition(const AInText: string); static;
    class procedure SC_ParseVoxelDefinition(const AInText: string); static;
    class procedure SC_ParseVoxelDefinitions; static;
    class procedure Cmd_VoxelMapping; static;
  public
    /// <summary>Empties the voxel manager and reads the VOXELDEF lumps and PK3 entries.</summary>
    class procedure VX_InitVoxels; static;
    /// <summary>Frees the models, the sprite names and the arrays of the voxel manager.</summary>
    class procedure VX_VoxelsDone; static;
    /// <summary>Gives the VOXELDEF parser, its sink and the script preprocessor (composition root).</summary>
    class procedure VX_ConfigureVoxels(const AParser: IVoxelDefinitionParser; const ASink: IVoxelDefinitionSink;
      const APreprocessor: IScriptTextPreprocessor); static;
    /// <summary>The index of the voxel with this name, -1 if it is not there.</summary>
    class function VX_FindVoxel(const AName: string): integer; static;
    /// <summary>Adds an item with its model and returns its index.</summary>
    class function VX_AddVoxel(const AItem: voxelmanageritem_t): integer; static;
    /// <summary>Links a voxel to a state; a negative state is ignored.</summary>
    class procedure VX_AddVoxelState(const AItem: voxelstate_t); static;
    /// <summary>Records the sprite frames drawn by a voxel (first one parsed wins).</summary>
    class procedure VX_CheckVoxelSprite(const ASprname: string; const AVoxelsrc: string); static;
  end;

implementation

uses
  d_main,
  i_system,
  info,
{$IFNDEF OPENGL}
  r_softgl,
{$ENDIF}
  c_cmds,
  w_wad,
  w_pak;

var
  vx_definitionparser: IVoxelDefinitionParser = nil;
  vx_definitionsink: IVoxelDefinitionSink = nil;
  vx_preprocessor: IScriptTextPreprocessor = nil;

const
  SPRITEFRAMECHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]';

const
  VOXELDEFLUMPNAME = 'VOXELDEF';

procedure VX_InitVoxels;
begin
  TVoxelRoutines.VX_InitVoxels;
end;

procedure VX_VoxelsDone;
begin
  TVoxelRoutines.VX_VoxelsDone;
end;

procedure VX_ConfigureVoxels(
  const AParser: IVoxelDefinitionParser; const ASink: IVoxelDefinitionSink; const APreprocessor: IScriptTextPreprocessor);
begin
  TVoxelRoutines.VX_ConfigureVoxels(AParser, ASink, APreprocessor);
end;

function VX_FindVoxel(const AName: string): integer;
begin
  Result := TVoxelRoutines.VX_FindVoxel(AName);
end;

function VX_AddVoxel(const AItem: voxelmanageritem_t): integer;
begin
  Result := TVoxelRoutines.VX_AddVoxel(AItem);
end;

procedure VX_AddVoxelState(const AItem: voxelstate_t);
begin
  TVoxelRoutines.VX_AddVoxelState(AItem);
end;

procedure VX_CheckVoxelSprite(const ASprname: string; const AVoxelsrc: string);
begin
  TVoxelRoutines.VX_CheckVoxelSprite(ASprname, AVoxelsrc);
end;

//==============================================================================
//
// VX_FindVoxel
//
//==============================================================================
class function TVoxelRoutines.VX_FindVoxel(const AName: string): integer;
var
  LCheck: string[64];
begin
  // the names are kept as string[64]: the comparison is the one of the old VX_AddVoxel
  LCheck := ShortString(AName);
  for result := 0 to voxelmanager.size - 1 do
    if voxelmanager.items[result].name = LCheck then
      exit;
  result := -1;
end;

//==============================================================================
//
// VX_AddVoxel
//
//==============================================================================
class function TVoxelRoutines.VX_AddVoxel(const AItem: voxelmanageritem_t): integer;
var
  LVoxelInfo: Pvoxelmanageritem_t;
begin
  realloc(pointer(voxelmanager.items), voxelmanager.size * SizeOf(voxelmanageritem_t), (1 + voxelmanager.size) * SizeOf(voxelmanageritem_t));
  result := voxelmanager.size;
  LVoxelInfo := @voxelmanager.items[result];
  LVoxelInfo.name := AItem.name;
  LVoxelInfo.offset := AItem.offset;
  LVoxelInfo.scale := AItem.scale;
  LVoxelInfo.angleoffset := AItem.angleoffset;
  LVoxelInfo.droppedspin := AItem.droppedspin;
  LVoxelInfo.placedspin := AItem.placedspin;
  LVoxelInfo.flags := AItem.flags;
  LVoxelInfo.voxel := AItem.voxel;

  inc(voxelmanager.size);
end;

//==============================================================================
//
// VX_AddVoxelState
//
//==============================================================================
class procedure TVoxelRoutines.VX_AddVoxelState(const AItem: voxelstate_t);
begin
  if AItem.state < 0 then
    exit;

  realloc(pointer(voxelstates), numvoxelstates * SizeOf(voxelstate_t), (1 + numvoxelstates) * SizeOf(voxelstate_t));
  voxelstates[numvoxelstates] := AItem;
  if not Assigned(states[AItem.state].voxels) then
    states[AItem.state].voxels := TDNumberList.Create;
  states[AItem.state].voxels.Add(numvoxelstates);
  inc(numvoxelstates);
end;

//==============================================================================
//
// VX_CheckVoxelSprite
// JVAL 20191204
//    Add the sprname and the it's voxel source
//    Only one voxel (first parsed) per sprite though
//
//==============================================================================
class procedure TVoxelRoutines.VX_CheckVoxelSprite(const ASprname: string; const AVoxelsrc: string);
var
  LBaseName, LExtension, LCheck: string;
  LI: integer;
begin
  splitstring_ch(fname(ASprname), LBaseName, LExtension, '.');
  LCheck := strupper(LBaseName);
  if Length(LCheck) = 4 then
  begin
    for LI := 1 to Length(SPRITEFRAMECHARS) do
      if voxelspritenames.IndexOfName(LCheck + SPRITEFRAMECHARS[LI]) < 0 then
        voxelspritenames.Add(LCheck + SPRITEFRAMECHARS[LI] + '0' + '=' + strupper(AVoxelsrc));
  end
  else if Length(LCheck) = 5 then
  begin
    if voxelspritenames.IndexOfName(LCheck) < 0 then
      voxelspritenames.Add(LCheck + '0' + '=' + strupper(AVoxelsrc));
  end
  else if Length(LCheck) = 6 then
  begin
    if LCheck[6] = '0' then
      if voxelspritenames.IndexOfName(LCheck) < 0 then
        voxelspritenames.Add(LCheck + '=' + strupper(AVoxelsrc));
  end;
end;

//==============================================================================
// SC_DoParseVoxelDefinition
//
// SC_ParseVoxelDefinition
// JVAL: Parse VOXELDEF LUMP
//
//==============================================================================
class procedure TVoxelRoutines.SC_DoParseVoxelDefinition(const AInText: string);
var
  LLines: TDStringList;
  LI: integer;
begin
  if devparm then
  begin
    printf('--------'#13#10);
    printf('SC_ParseVoxelDefinition(): Parsing %s lump:'#13#10, [VOXELDEFLUMPNAME]);

    LLines := TDStringList.Create;
    try
      LLines.Text := AInText;
      for LI := 0 to LLines.Count - 1 do
        printf('%s: %s'#13#10, [IntToStrZFill(6, LI + 1), LLines[LI]]);
    finally
      LLines.Free;
    end;

    printf('--------'#13#10);
  end;

  if not Assigned(vx_definitionparser) or not Assigned(vx_definitionsink) then
    I_Error('SC_ParseVoxelDefinition(): The VOXELDEF parser is not configured');

  vx_definitionparser.Parse(AInText, vx_definitionsink);
end;

//==============================================================================
//
// VX_ConfigureVoxels
//
//==============================================================================
class procedure TVoxelRoutines.VX_ConfigureVoxels(const AParser: IVoxelDefinitionParser; const ASink: IVoxelDefinitionSink;
  const APreprocessor: IScriptTextPreprocessor);
begin
  vx_definitionparser := AParser;
  vx_definitionsink := ASink;
  vx_preprocessor := APreprocessor;
end;

//==============================================================================
//
// SC_ParseVoxelDefinition
//
//==============================================================================
class procedure TVoxelRoutines.SC_ParseVoxelDefinition(const AInText: string);
begin
  if not Assigned(vx_preprocessor) then
    I_Error('SC_ParseVoxelDefinition(): the preprocessor of VOXELDEF is not configured (ComposeEngine was not called)');
  SC_DoParseVoxelDefinition(vx_preprocessor.Preprocess(AInText, false));
end;

//==============================================================================
//
// SC_ParseVoxelDefinitions
// JVAL: Parse all VOXELDEF lumps
//
//==============================================================================
class procedure TVoxelRoutines.SC_ParseVoxelDefinitions;
var
  LI: integer;
{$IFNDEF OPENGL}
  LJ: integer;
  LRadius: integer;
{$ENDIF}
begin
// Retrive voxeldef lumps
  for LI := 0 to TWadRoutines.W_NumLumps - 1 do
    if TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LI)) = VOXELDEFLUMPNAME then
      SC_ParseVoxelDefinition(TWadRoutines.W_TextLumpNum(LI));

  TPakRoutines.PAK_StringIterator(VOXELDEFLUMPNAME, SC_ParseVoxelDefinition);
  TPakRoutines.PAK_StringIterator(VOXELDEFLUMPNAME + '.txt', SC_ParseVoxelDefinition);

{$IFNDEF OPENGL}
  for LI := 0 to numstates - 1 do
  begin
    LRadius := 0;
    if Assigned(states[LI].voxels) then
      for LJ := 0 to states[LI].voxels.Count - 1 do
        if voxelmanager.items[voxelstates[states[LI].voxels.Numbers[LJ]].voxelidx].voxel.radius > LRadius then
          LRadius := voxelmanager.items[voxelstates[states[LI].voxels.Numbers[LJ]].voxelidx].voxel.radius;
    states[LI].voxelradius := 2 * LRadius;
  end;
{$ENDIF}
end;

//==============================================================================
//
// Cmd_VoxelMapping
//
//==============================================================================
class procedure TVoxelRoutines.Cmd_VoxelMapping;
var
  LI: integer;
  LMapped: boolean;
begin
  for LI := 0 to nummobjtypes - 1 do
  begin
    LMapped := false;
    if mobjinfo[LI].spawnstate > 0 then
      if Assigned(states[mobjinfo[LI].spawnstate].voxels) then
        if states[mobjinfo[LI].spawnstate].voxels.Count > 0 then
          LMapped := True;
    if LMapped then
      printf('%s -> voxel mapped'#13#10, [mobjinfo[LI].name])
    else
      printf('%s -> voxel unmapped'#13#10, [mobjinfo[LI].name]);
  end;
end;

//==============================================================================
//
// VX_InitVoxels
//
//==============================================================================
class procedure TVoxelRoutines.VX_InitVoxels;
begin
  voxelmanager.size := 0;
  voxelmanager.items := nil;
  numvoxelstates := 0;
  voxelstates := nil;
  voxelspritenames := TDStringList.Create;
  printf('SC_ParseVoxelDefinitions: Parsing VOXELDEF lumps.'#13#10);
  TVoxelRoutines.SC_ParseVoxelDefinitions;
  C_AddCmd('voxelmapping', @TVoxelRoutines.Cmd_VoxelMapping);
end;

//==============================================================================
//
// VX_VoxelsDone
//
//==============================================================================
class procedure TVoxelRoutines.VX_VoxelsDone;
var
  LI: integer;
begin
  for LI := 0 to voxelmanager.size - 1 do
  begin
    if Assigned(voxelmanager.items[LI].voxel) then
    begin
      voxelmanager.items[LI].voxel.Free;
      voxelmanager.items[LI].voxel := nil;
    end;
  end;

  memfree(pointer(voxelmanager.items), voxelmanager.size * SizeOf(voxelmanageritem_t));
  voxelmanager.size := 0;

  if numvoxelstates > 0 then
  begin
    memfree(pointer(voxelstates), numvoxelstates * SizeOf(voxelstate_t));
    numvoxelstates := 0;
  end;

  voxelspritenames.Free;
end;

end.

