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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    External model support
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_models;

{$I Doom32.inc}

// JVAL: Support for MD2 models

interface

uses
  d_delphi,
  m_fixed,
  dglOpenGL,
  mdl_base,
  DelphiDoom.Engine.Models.Formats.Intf,
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Models.Definition.Intf,
  DelphiDoom.Models.ModelDefinitionParser.Intf, DelphiDoom.Models.ModelDefinitionSink.Intf;

type
  modeltype_t = (
    mt_md2,     // md2 (Quake2) models
    mt_ddmodel, // DelphiDoom Procedural model (source code)
    mt_dmx,     // DelphiDoom Procedural model (binary)
    mt_dll,     // External DLL
    mt_extension, // A format of the game (gld_ConfigureModelFormats)
    mt_unknown
  );

type
  TModel = class
  protected
    FModel: TBaseModel;
    FModelType: modeltype_t;
    FLastDrawFrame: integer;
  public
    /// <summary>Loads a model of any supported format</summary>
    constructor Create(const AName, AProc: string; const AXoffset, AYoffset, AZoffset,
      AXscale, AYscale, AZscale: float; const AAdditionalframes: TDStringList); virtual;
    destructor Destroy; override;
    /// <summary>Draws the model between two frames</summary>
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float);
    /// <summary>Draws one frame of the model</summary>
    procedure DrawSimple(const AFrm: integer);
    /// <summary>Format of the model</summary>
    property modeltype: modeltype_t read FModelType;
    /// <summary>Last frame in which the model was drawn</summary>
    property lastdrawframe: integer read FLastDrawFrame;
    /// <summary>The model of the format, owned by this object</summary>
    property model: TBaseModel read FModel;
  end;

//==============================================================================
//
// gld_ConfigureModelDefinitions
//
// The script preprocessor that MODELDEF goes through (given by ComposeEngine)
//
//==============================================================================
procedure gld_ConfigureModelDefinitions(const APreprocessor: IScriptTextPreprocessor;
  const AParser: IModelDefinitionParser; const ASink: IModelDefinitionSink);

//==============================================================================
//
// gld_ConfigureModelFormats
//
// The model formats of the game (the I3D models of Speed Haste); without it (nil) only the formats
// of the engine are known, as before
//
//==============================================================================
procedure gld_ConfigureModelFormats(const AFormats: IEngineModelFormats);

const
  MDSTRLEN = 64;
  MDPROCLEN = 48;

type
  // stile-ok: S05, S06 historic records of the unit, shared with the definition sink
  modelmanageritem_t = record
    name: string[MDSTRLEN];
    proc: string[MDPROCLEN]; // JVAL 20181117 - For dll models
    xoffset: float;
    yoffset: float;
    zoffset: float;
    xscale: float;
    yscale: float;
    zscale: float;
    framemerge: TDStringList;
    model: TModel;
  end;
  Pmodelmanageritem_t = ^modelmanageritem_t;
  modelmanageritem_tArray = array[0..$FFF] of modelmanageritem_t;
  Pmodelmanageritem_tArray = ^modelmanageritem_tArray;

  // stile-ok: S06 historic name
  modelmanager_t = record
    size: integer;
    items: Pmodelmanageritem_tArray;
  end;

type
  // stile-ok: S06 historic name
  texturemanagetitem_t = record
    name: string[MDSTRLEN];
    tex: GLUint;
  end;
  Ptexturemanagetitem_t = ^texturemanagetitem_t;
  texturemanagetitem_tArray = array[0..$FFF] of texturemanagetitem_t;
  Ptexturemanagetitem_tArray = ^texturemanagetitem_tArray;

  // stile-ok: S06 historic name
  modeltexturemanager_t = record
    size: integer;
    items: Ptexturemanagetitem_tArray;
  end;

type
  // stile-ok: S06 historic name, shared with the definition sink
  modelstate_t = record
    modelidx: integer;  // index to modelmanager item
    texture: integer;   // index to modeltexturemanager item
    startframe,
    endframe: integer;
    nextframe: integer;
    state: integer;
    transparency: float;
  end;
  Pmodelstate_t = ^modelstate_t;
  modelstate_tArray = array[0..$FFF] of modelstate_t;
  Pmodelstate_tArray = ^modelstate_tArray;

const
  MODELINTERPOLATERANGE = 512 * FRACUNIT;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlModelRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      gl_drawmodels: boolean = true;
      gl_smoothmodelmovement: boolean = true;
      gl_precachemodeltextures: boolean = true;
    class var
      modelmanager: modelmanager_t;
      modeltexturemanager: modeltexturemanager_t;
      modelstates: Pmodelstate_tArray;
      nummodelstates: integer;
  strict private
    class procedure SC_ParseModelDefinition(const AIn_text: string); static;
    class procedure SC_ParseModelDefinitions; static;
    class procedure Cmd_ModelMapping; static;
  public
    /// <summary>Reads the model definitions and creates the registries</summary>
    class procedure gld_InitModels; static;
    /// <summary>Deletes the textures of the models</summary>
    class procedure gld_CleanModelTextures; static;
    /// <summary>Releases the models</summary>
    class procedure gld_ModelsDone; static;
    /// <summary>Adds a model to the registry; a name already there gives its index</summary>
    class function gld_AddModel(const AItem: modelmanageritem_t): integer; static;
    /// <summary>Links a game state to a model</summary>
    class procedure gld_AddModelState(const AItem: modelstate_t); static;
    /// <summary>Adds a texture to the registry of the model textures</summary>
    class function gld_AddModelTexture(const ATexturename: string): integer; static;
  end;


implementation

uses
  c_cmds,
  d_main,
  i_system,
  info,
  mdl_md2,
  mdl_ddmodel,
  mdl_dllmodel,
  gl_tex,
  sc_states,
  w_pak,
  w_wad;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TGlModelData = class sealed
  public
    class var
      modeldef_preprocessor: IScriptTextPreprocessor;
      modeldef_parser: IModelDefinitionParser;
      modeldef_sink: IModelDefinitionSink;
      model_formats: IEngineModelFormats;
  end;

const
  MODELDEFLUMPNAME = 'MODELDEF';


//==============================================================================
//
// gld_ConfigureModelDefinitions
//
//==============================================================================
procedure gld_ConfigureModelDefinitions(const APreprocessor: IScriptTextPreprocessor;
  const AParser: IModelDefinitionParser; const ASink: IModelDefinitionSink);
begin
  TGlModelData.modeldef_preprocessor := APreprocessor;
  TGlModelData.modeldef_parser := AParser;
  TGlModelData.modeldef_sink := ASink;
end;

//==============================================================================
//
// gld_ConfigureModelFormats
//
//==============================================================================
procedure gld_ConfigureModelFormats(const AFormats: IEngineModelFormats);
begin
  TGlModelData.model_formats := AFormats;
end;

//==============================================================================
//
// gld_AddModel
//
//==============================================================================
class function TGlModelRoutines.gld_AddModel(const AItem: modelmanageritem_t): integer;
var
  LI: integer;
  LModelinf: Pmodelmanageritem_t;
begin
  LI := 0;
  while LI < TGlModelRoutines.modelmanager.size do
  begin
    if TGlModelRoutines.modelmanager.items[LI].name = AItem.name then
    begin
      result := LI;
      exit;
    end;
    inc(LI);
  end;

  TDelphiRoutines.realloc(pointer(TGlModelRoutines.modelmanager.items), TGlModelRoutines.modelmanager.size * SizeOf(modelmanageritem_t), (1 + TGlModelRoutines.modelmanager.size) * SizeOf(modelmanageritem_t));
  result := TGlModelRoutines.modelmanager.size;
  LModelinf := @TGlModelRoutines.modelmanager.items[result];
  LModelinf.name := AItem.name;
  LModelinf.proc := AItem.proc;
  LModelinf.xoffset := AItem.xoffset;
  LModelinf.yoffset := AItem.yoffset;
  LModelinf.zoffset := AItem.zoffset;
  LModelinf.xscale := AItem.xscale;
  LModelinf.yscale := AItem.yscale;
  LModelinf.zscale := AItem.zscale;
  if AItem.framemerge.Count > 0 then
  begin
    LModelinf.framemerge := TDStringList.Create;
    LModelinf.framemerge.AddStrings(AItem.framemerge);
  end
  else
    LModelinf.framemerge := nil;
  LModelinf.model := TModel.Create(string(LModelinf.name), string(LModelinf.proc),
    LModelinf.xoffset, LModelinf.yoffset, LModelinf.zoffset,
    LModelinf.xscale, LModelinf.yscale, LModelinf.zscale,
    LModelinf.framemerge);

  inc(TGlModelRoutines.modelmanager.size);
end;

//==============================================================================
//
// gld_AddModelState
//
//==============================================================================
class procedure TGlModelRoutines.gld_AddModelState(const AItem: modelstate_t);
begin
  if AItem.state < 0 then
    exit;

  TDelphiRoutines.realloc(pointer(TGlModelRoutines.modelstates), TGlModelRoutines.nummodelstates * SizeOf(modelstate_t), (1 + TGlModelRoutines.nummodelstates) * SizeOf(modelstate_t));
  TGlModelRoutines.modelstates[TGlModelRoutines.nummodelstates] := AItem;
  if not Assigned(TInfoRoutines.states[AItem.state].models) then
    TInfoRoutines.states[AItem.state].models := TDNumberList.Create;
  TInfoRoutines.states[AItem.state].models.Add(TGlModelRoutines.nummodelstates);
  inc(TGlModelRoutines.nummodelstates);
end;

//==============================================================================
//
// gld_AddModelTexture
//
//==============================================================================
class function TGlModelRoutines.gld_AddModelTexture(const ATexturename: string): integer;
var
  LI: integer;
begin
  LI := 0;
  while LI < TGlModelRoutines.modeltexturemanager.size do
  begin
    if string(TGlModelRoutines.modeltexturemanager.items[LI].name) = ATexturename then
    begin
      result := LI;
      exit;
    end;
    inc(LI);
  end;
  TDelphiRoutines.realloc(pointer(TGlModelRoutines.modeltexturemanager.items), TGlModelRoutines.modeltexturemanager.size * SizeOf(texturemanagetitem_t), (1 + TGlModelRoutines.modeltexturemanager.size) * SizeOf(texturemanagetitem_t));
  result := TGlModelRoutines.modeltexturemanager.size;
  TGlModelRoutines.modeltexturemanager.items[result].name := ShortString(ATexturename);
  if TGlModelRoutines.gl_precachemodeltextures then
    TGlModelRoutines.modeltexturemanager.items[result].tex := TGlTextureRoutines.gld_LoadExternalTexture(ATexturename, true, GL_REPEAT)
  else
    TGlModelRoutines.modeltexturemanager.items[result].tex := 0;
  inc(TGlModelRoutines.modeltexturemanager.size);
end;

//==============================================================================
//
// SC_ParseModelDefinition
//
// JVAL: Parse a MODELDEF lump. The text is read by the parser of Framework\Formati\Models
// (issue #177), the models, textures and states go to modeldef_sink.
//
//==============================================================================
class procedure TGlModelRoutines.SC_ParseModelDefinition(const AIn_text: string);
var
  LText: string;
  LSlist: TDStringList;
  LI: integer;
begin
  if (not Assigned(TGlModelData.modeldef_preprocessor)) or (not Assigned(TGlModelData.modeldef_parser)) or (not Assigned(TGlModelData.modeldef_sink)) then
    I_Error('SC_ParseModelDefinition(): the parser is not configured (ComposeEngine was not called)');
  LText := TGlModelData.modeldef_preprocessor.Preprocess(AIn_text, false);

  if TMainRoutines.devparm then
  begin
    TConsolePrinter.Printf('--------'#13#10);
    TConsolePrinter.Printf('SC_ParseModelDefinition(): Parsing %s lump:'#13#10, [MODELDEFLUMPNAME]);

    LSlist := TDStringList.Create;
    try
      LSlist.Text := LText;
      for LI := 0 to LSlist.Count - 1 do
        TConsolePrinter.Printf('%s: %s'#13#10, [TDelphiRoutines.IntToStrZfill(6, LI + 1), LSlist[LI]]);
    finally
      LSlist.Free;
    end;

    TConsolePrinter.Printf('--------'#13#10);
  end;

  TGlModelData.modeldef_parser.Parse(LText, TGlModelData.modeldef_sink);
end;

//==============================================================================
//
// SC_ParseModelDefinitions
// JVAL: Parse all MODELDEF lumps
//
//==============================================================================
class procedure TGlModelRoutines.SC_ParseModelDefinitions;
var
  LI: integer;
begin
// Retrive modeldef lumps
  for LI := 0 to TWadRoutines.W_NumLumps - 1 do
    if TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LI)) = MODELDEFLUMPNAME then
      SC_ParseModelDefinition(TWadRoutines.W_TextLumpNum(LI));

  TPakRoutines.PAK_StringIterator(MODELDEFLUMPNAME, SC_ParseModelDefinition);
  TPakRoutines.PAK_StringIterator(MODELDEFLUMPNAME + '.txt', SC_ParseModelDefinition);
end;

//==============================================================================
//
// Cmd_ModelMapping
//
//==============================================================================
class procedure TGlModelRoutines.Cmd_ModelMapping;
var
  LI: integer;
  LMapped: boolean;
begin
  for LI := 0 to TInfoRoutines.nummobjtypes - 1 do
  begin
    LMapped := false;
    if TInfoRoutines.mobjinfo[LI].spawnstate > 0 then
      if Assigned(TInfoRoutines.states[TInfoRoutines.mobjinfo[LI].spawnstate].models) then
        if TInfoRoutines.states[TInfoRoutines.mobjinfo[LI].spawnstate].models.Count > 0 then
          LMapped := True;
    if LMapped then
      TConsolePrinter.Printf('%s -> model mapped'#13#10, [TInfoRoutines.mobjinfo[LI].name])
    else
      TConsolePrinter.Printf('%s -> model unmapped'#13#10, [TInfoRoutines.mobjinfo[LI].name]);
  end;
end;

//==============================================================================
//
// gld_InitModels
//
//==============================================================================
class procedure TGlModelRoutines.gld_InitModels;
begin
  TGlModelRoutines.modelmanager.size := 0;
  TGlModelRoutines.modelmanager.items := nil;
  TGlModelRoutines.modeltexturemanager.size := 0;
  TGlModelRoutines.modeltexturemanager.items := nil;
  TGlModelRoutines.nummodelstates := 0;
  TGlModelRoutines.modelstates := nil;
  TConsolePrinter.Printf('SC_ParseModelDefinitions: Parsing MODELDEF lumps.'#13#10);
  TGlModelRoutines.SC_ParseModelDefinitions;
  TConsoleCommandRoutines.C_AddCmd('modelmapping', @TGlModelRoutines.Cmd_ModelMapping);
end;

//==============================================================================
//
// gld_CleanModelTextures
//
//==============================================================================
class procedure TGlModelRoutines.gld_CleanModelTextures;
var
  LI: integer;
begin
  if TGlModelRoutines.gl_precachemodeltextures then
    exit;

  for LI := 0 to TGlModelRoutines.modeltexturemanager.size - 1 do
  begin
    if TGlModelRoutines.modeltexturemanager.items[LI].tex <> 0 then
    begin
      glDeleteTextures(1, @TGlModelRoutines.modeltexturemanager.items[LI].tex);
      TGlModelRoutines.modeltexturemanager.items[LI].tex := 0;
    end;
  end;
end;

//==============================================================================
//
// gld_ModelsDone
//
//==============================================================================
class procedure TGlModelRoutines.gld_ModelsDone;
var
  LI: integer;
begin
  for LI := 0 to TGlModelRoutines.modelmanager.size - 1 do
  begin
    if Assigned(TGlModelRoutines.modelmanager.items[LI].model) then
    begin
      TGlModelRoutines.modelmanager.items[LI].model.Free;
      TGlModelRoutines.modelmanager.items[LI].model := nil;
    end;
    TGlModelRoutines.modelmanager.items[LI].framemerge.Free;
  end;

  TDelphiRoutines.memfree(pointer(TGlModelRoutines.modelmanager.items), TGlModelRoutines.modelmanager.size * SizeOf(modelmanageritem_t));
  TGlModelRoutines.modelmanager.size := 0;

  for LI := 0 to TGlModelRoutines.modeltexturemanager.size - 1 do
  begin
    if TGlModelRoutines.modeltexturemanager.items[LI].tex <> 0 then
    begin
      glDeleteTextures(1, @TGlModelRoutines.modeltexturemanager.items[LI].tex);
      TGlModelRoutines.modeltexturemanager.items[LI].tex := 0;
    end;
  end;
  TDelphiRoutines.memfree(pointer(TGlModelRoutines.modeltexturemanager.items), TGlModelRoutines.modeltexturemanager.size * SizeOf(texturemanagetitem_t));
  TGlModelRoutines.modeltexturemanager.size := 0;

  if TGlModelRoutines.nummodelstates > 0 then
  begin
    TDelphiRoutines.memfree(pointer(TGlModelRoutines.modelstates), TGlModelRoutines.nummodelstates * SizeOf(modelstate_t));
    TGlModelRoutines.nummodelstates := 0;
  end;
end;

//------------------------------------------------------------------------------
//------------------------------ TModel Class ----------------------------------
//------------------------------------------------------------------------------

//==============================================================================
//
// TModel.Create
//
//==============================================================================
constructor TModel.Create(const AName, AProc: string; const AXoffset, AYoffset, AZoffset,
  AXscale, AYscale, AZscale: float; const AAdditionalframes: TDStringList);
var
  LExt: string;
begin
  FModelType := mt_unknown;
  LExt := TDelphiRoutines.strupper(TDelphiRoutines.fext(AName));
  if LExt = '.MD2' then
  begin
    FModel := TMD2Model.Create(AName, AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
    FModelType := mt_md2;
  end
  else if (LExt = '.DDMODEL') or (LExt = '.TXT') then
  begin
    FModel := TDDModel.Create(AName, AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
    FModelType := mt_ddmodel;
  end
  else if LExt = '.DMX' then
  begin
    FModel := TDDModel.Create(AName, AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
    FModelType := mt_dmx;
  end
  else if LExt = '.DLL' then
  begin
    FModel := TDLLModel.CreateWithProc(AName, AProc, AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
    FModelType := mt_dll;
  end
  else if Assigned(TGlModelData.model_formats) and TGlModelData.model_formats.TryCreate(AName,
    AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, FModel) then
    FModelType := mt_extension
  else
    I_Error('TModel.Create(): Invalid model type "%s"', [LExt]);
  FLastDrawFrame := 0;
end;

//==============================================================================
//
// TModel.Destroy
//
//==============================================================================
destructor TModel.Destroy;
begin
  FModel.Free;
end;

//==============================================================================
//
// TModel.Draw
//
//==============================================================================
procedure TModel.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
begin
  FModel.Draw(AFrm1, AFrm2, AOffset);
  FLastDrawFrame := Round(AFrm1 * (1.0 - AOffset) + AFrm2 * AOffset);
end;

//==============================================================================
//
// TModel.DrawSimple
//
//==============================================================================
procedure TModel.DrawSimple(const AFrm: integer);
begin
  FModel.DrawSimple(AFrm);
  FLastDrawFrame := AFrm;
end;

//------------------------------------------------------------------------------

end.
