{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the menus of the renderers against the old m_menu      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.Golden;

{$I Doom32.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Engine.Menu.Types,
  DelphiDoom.Engine.Renderer.MenuPages.Intf,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuTables.Intf,
  DelphiDoom.Tests.RendererMenu.FakeMenu;

type
  /// <summary>
  ///   The tables that the four m_menu.pas had under the define OPENGL (issue #252), read from the commit before the
  ///   change by Tools\Verifica\252\Estrai-Menu.ps1 into Tests\Data\RendererMenu, against those that
  ///   TEngineRendererMenuTables writes: names, order, console variables, hot keys, links, commands. For the OpenGL
  ///   programs, that the tests do not start, this is the proof that the menus are the same
  /// </summary>
  [TestFixture]
  [Category('renderermenu')]
  TTestRendererMenuGolden = class(TObject)
  strict private
    FGolden: TStringList;
    FFlags: TDictionary<Pointer, string>;
    FMenu: TFakeDisplayMenu;
    FTables: IEngineRendererMenuTables;
    FAdvanced: array[0..31] of TEngineMenuItem;
    procedure RegisterFlags;
    procedure Load(const AGame, ARenderer, AConfig: string);
    function CreatePages(const AGame, ARenderer, AConfig: string): IEngineRendererMenuPages;
    function GoldenRows(const AKind, APage: string): TArray<TArray<string>>;
    function RendererPageNames: TArray<string>;
    function PageOfRoutine(const ARoutine: string): string;
    procedure WriteAdvancedItems(const AGame, AConfig: string);
    procedure CheckItem(const ARow: TArray<string>; const AItem: PEngineMenuItem);
    procedure CheckPage(const AName: string; const AMenu: PEngineMenu);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('Doom software', 'Doom,soft,release')]
    [TestCase('Doom software debug', 'Doom,soft,debug')]
    [TestCase('Doom OpenGL', 'Doom,gl,release')]
    [TestCase('Doom OpenGL debug', 'Doom,gl,debug')]
    [TestCase('Heretic software', 'Heretic,soft,release')]
    [TestCase('Heretic software debug', 'Heretic,soft,debug')]
    [TestCase('Heretic OpenGL', 'Heretic,gl,release')]
    [TestCase('Heretic OpenGL debug', 'Heretic,gl,debug')]
    [TestCase('Hexen software', 'Hexen,soft,release')]
    [TestCase('Hexen software debug', 'Hexen,soft,debug')]
    [TestCase('Hexen OpenGL', 'Hexen,gl,release')]
    [TestCase('Hexen OpenGL debug', 'Hexen,gl,debug')]
    [TestCase('Strife software', 'Strife,soft,release')]
    [TestCase('Strife software debug', 'Strife,soft,debug')]
    [TestCase('Strife OpenGL', 'Strife,gl,release')]
    [TestCase('Strife OpenGL debug', 'Strife,gl,debug')]
    procedure DovrebbeScrivereLeTabelleDiPrima(const AGame, ARenderer, AConfig: string);
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  d_main,
  gl_defs,
  gl_lightmaps,
  gl_main,
  gl_models,
  gl_shadows,
  gl_voxels,
  i_video,
  p_setup,
  r_batchcolumn,
  r_fake3d,
  r_hires,
  r_main,
  r_scale,
  r_segs,
  r_slopes,
  r_softlights,
  r_voxels,
  DelphiDoom.Engine.GlRendererMenuPages,
  DelphiDoom.Engine.Renderer.MenuPages,
  DelphiDoom.Engine.Renderer.MenuProfiles,
  DelphiDoom.Engine.Renderer.MenuTables,
  DelphiDoom.Tests.Shared.Files;

const
  // the columns of Estrai-Menu.ps1
  PAGE_COUNT = 2;
  PAGE_PREVIOUS = 3;
  PAGE_LEFT = 4;
  PAGE_RIGHT = 5;
  PAGE_X = 6;
  PAGE_Y = 7;
  PAGE_ROW_HEIGHT = 8;
  PAGE_TEXTURE = 9;
  ITEM_STATUS = 3;
  ITEM_NAME = 4;
  ITEM_COMMAND = 5;
  ITEM_ROUTINE = 6;
  ITEM_FLAG = 7;
  ITEM_KEY = 8;
  // stands for LINEHEIGHT2, different in Strife
  ROW_HEIGHT = 13;

{ TTestRendererMenuGolden }

procedure TTestRendererMenuGolden.Setup;
begin
  FGolden := TStringList.Create;
  FFlags := TDictionary<Pointer, string>.Create;
  FMenu := TFakeDisplayMenu.Create;
  FillChar(FAdvanced, SizeOf(FAdvanced), 0);
  RegisterFlags;
end;

procedure TTestRendererMenuGolden.TearDown;
begin
  FTables := nil;
  FMenu.Free;
  FFlags.Free;
  FGolden.Free;
end;

procedure TTestRendererMenuGolden.RegisterFlags;
begin
  FFlags.Add(@TGlDefsState.gl_drawsky, 'TGlDefsState.gl_drawsky');
  FFlags.Add(@TGlDefsState.gl_stencilsky, 'TGlDefsState.gl_stencilsky');
  FFlags.Add(@TGlDefsState.gl_renderwireframe, 'TGlDefsState.gl_renderwireframe');
  FFlags.Add(@TGlDefsState.gl_add_all_lines, 'TGlDefsState.gl_add_all_lines');
  FFlags.Add(@TGlDefsState.gl_screensync, 'TGlDefsState.gl_screensync');
  FFlags.Add(@TGlDefsState.gl_texture_filter_anisotropic, 'TGlDefsState.gl_texture_filter_anisotropic');
  FFlags.Add(@TGlDefsState.gl_linear_hud, 'TGlDefsState.gl_linear_hud');
  FFlags.Add(@TGlDefsState.use_fog, 'TGlDefsState.use_fog');
  FFlags.Add(@TGlDefsState.use_white_fog, 'TGlDefsState.use_white_fog');
  FFlags.Add(@TGlLightmapRoutines.gl_uselightmaps, 'TGlLightmapRoutines.gl_uselightmaps');
  FFlags.Add(@TGlShadowRoutines.gl_drawshadows, 'TGlShadowRoutines.gl_drawshadows');
  FFlags.Add(@TGlModelRoutines.gl_drawmodels, 'TGlModelRoutines.gl_drawmodels');
  FFlags.Add(@TGlModelRoutines.gl_smoothmodelmovement, 'TGlModelRoutines.gl_smoothmodelmovement');
  FFlags.Add(@TGlModelRoutines.gl_precachemodeltextures, 'TGlModelRoutines.gl_precachemodeltextures');
  FFlags.Add(@TGlVoxelRoutines.gl_drawvoxels, 'TGlVoxelRoutines.gl_drawvoxels');
  FFlags.Add(@TGlVoxelRoutines.gl_generatespritesfromvoxels, 'TGlVoxelRoutines.gl_generatespritesfromvoxels');
  FFlags.Add(@TGlMainRoutines.soft_fixstallhack, 'TGlMainRoutines.soft_fixstallhack');
  FFlags.Add(@TSetupBaseRoutines.useglnodesifavailable, 'TSetupBaseRoutines.useglnodesifavailable');
  FFlags.Add(@TMainRoutines.autoloadgwafiles, 'TMainRoutines.autoloadgwafiles');
  FFlags.Add(@TRendererSoftLights.r_uselightmaps, 'TRendererSoftLights.r_uselightmaps');
  FFlags.Add(@TRendererSoftLights.r_lightmaponmasked, 'TRendererSoftLights.r_lightmaponmasked');
  FFlags.Add(@TRendererSoftLights.r_lightmaponemitters, 'TRendererSoftLights.r_lightmaponemitters');
  FFlags.Add(@TRendererMain.diher8bittransparency, 'TRendererMain.diher8bittransparency');
  FFlags.Add(@TRendererFake3D.usefake3d, 'TRendererFake3D.usefake3d');
  FFlags.Add(@TRendererHires.optimizedcolumnrendering, 'TRendererHires.optimizedcolumnrendering');
  FFlags.Add(@TRendererBatchColumnDrawers.optimizedthingsrendering,
    'TRendererBatchColumnDrawers.optimizedthingsrendering');
  FFlags.Add(@TRendererScales.precisescalefromglobalangle, 'TRendererScales.precisescalefromglobalangle');
  FFlags.Add(@TRendererSlopes.preciseslopedrawing, 'TRendererSlopes.preciseslopedrawing');
  FFlags.Add(@TRendererSegs.r_fakecontrast, 'TRendererSegs.r_fakecontrast');
  FFlags.Add(@TVideoOutputRoutines.fixstallhack, 'TVideoOutputRoutines.fixstallhack');
end;

procedure TTestRendererMenuGolden.Load(const AGame, ARenderer, AConfig: string);
begin
  FGolden.LoadFromFile(TTestFiles.DataFile('RendererMenu', Format('%s.%s.%s.txt', [AGame, ARenderer, AConfig])));
end;

function TTestRendererMenuGolden.CreatePages(const AGame, ARenderer, AConfig: string): IEngineRendererMenuPages;
var
  LProfile: TRendererMenuProfile;
begin
  case IndexStr(AGame, ['Doom', 'Heretic', 'Hexen']) of
    0:
      LProfile := TRendererMenuProfiles.Doom;
    1:
      LProfile := TRendererMenuProfiles.Heretic;
    2:
      LProfile := TRendererMenuProfiles.Hexen;
  else
    LProfile := TRendererMenuProfiles.Strife;
  end;
  if ARenderer = 'gl' then
    Result := TEngineGlRendererMenuPages.Create(LProfile, AConfig = 'debug')
  else
    Result := TEngineRendererMenuPages.Create(LProfile);
end;

function TTestRendererMenuGolden.GoldenRows(const AKind, APage: string): TArray<TArray<string>>;
var
  LLine: string;
  LFields: TArray<string>;
begin
  Result := nil;
  for LLine in FGolden do
  begin
    LFields := LLine.Split(['|']);
    if (Length(LFields) > 1) and (LFields[0] = AKind) and ((APage = '') or (LFields[1] = APage)) then
      Result := Result + [LFields];
  end;
end;

function TTestRendererMenuGolden.RendererPageNames: TArray<string>;
var
  LRow: TArray<string>;
begin
  Result := nil;
  for LRow in GoldenRows('PAGE', '') do
    if LRow[1].StartsWith('OptionsDisplayOpenGL') or (LRow[1] = 'OptionsLightmapDef') then
      Result := Result + [LRow[1]];
end;

function TTestRendererMenuGolden.PageOfRoutine(const ARoutine: string): string;
begin
  Result := '';
  if ARoutine = 'M_OptionsDisplayLightmap' then
    Result := 'OptionsLightmapDef'
  else if ARoutine.StartsWith('M_OptionsDisplayOpenGL') then
    Result := ARoutine.Substring(2) + 'Def';
end;

procedure TTestRendererMenuGolden.CheckItem(const ARow: TArray<string>; const AItem: PEngineMenuItem);
var
  LWhere: string;
  LRoutine: string;
  LFlag: string;
  LKey: string;
begin
  LWhere := ARow[1] + ' ' + ARow[2];
  Assert.AreEqual(StrToInt(ARow[ITEM_STATUS]), Integer(AItem.status), LWhere);
  Assert.AreEqual(ARow[ITEM_NAME], AItem.name, LWhere);
  Assert.AreEqual(ARow[ITEM_COMMAND], AItem.cmd, LWhere);
  LFlag := '';
  if Assigned(AItem.pBoolVal) and not FFlags.TryGetValue(AItem.pBoolVal, LFlag) then
    LFlag := '?';
  Assert.AreEqual(ARow[ITEM_FLAG], LFlag, LWhere);
  LKey := '';
  if AItem.alphaKey <> #0 then
    LKey := AItem.alphaKey;
  Assert.AreEqual(ARow[ITEM_KEY], LKey, LWhere);
  LRoutine := TFakeDisplayMenu.RoutineName(AItem.routine);
  if ARow[ITEM_ROUTINE] = '' then
    Assert.AreEqual('', LRoutine, LWhere)
  else if ARow[ITEM_ROUTINE] = 'M_BoolCmd' then
    Assert.AreEqual('Switch', LRoutine, LWhere)
  else if ARow[ITEM_ROUTINE] = 'M_SetVideoMode' then
    Assert.AreEqual('VideoMode', LRoutine, LWhere)
  else if PageOfRoutine(ARow[ITEM_ROUTINE]) <> '' then
  begin
    Assert.AreEqual('OpenPage', LRoutine, LWhere);
    Assert.AreEqual(PageOfRoutine(ARow[ITEM_ROUTINE]), FMenu.NameOf(FTables.TargetOf(AItem)), LWhere);
  end
  else
    Assert.AreEqual('Change', LRoutine, LWhere);
end;

procedure TTestRendererMenuGolden.CheckPage(const AName: string; const AMenu: PEngineMenu);
var
  LRow: TArray<string>;
  LItems: TArray<TArray<string>>;
  LIndex: Integer;
begin
  LRow := GoldenRows('PAGE', AName)[0];
  Assert.AreEqual(StrToInt(LRow[PAGE_COUNT]), Integer(AMenu.numitems), AName);
  Assert.AreEqual(LRow[PAGE_PREVIOUS], FMenu.NameOf(AMenu.prevMenu), AName);
  Assert.AreEqual(LRow[PAGE_LEFT], FMenu.NameOf(AMenu.leftMenu), AName);
  Assert.AreEqual(LRow[PAGE_RIGHT], FMenu.NameOf(AMenu.rightMenu), AName);
  Assert.AreEqual(StrToInt(LRow[PAGE_X]), Integer(AMenu.x), AName);
  Assert.AreEqual(StrToInt(LRow[PAGE_Y]), Integer(AMenu.y), AName);
  Assert.AreEqual('LINEHEIGHT2', LRow[PAGE_ROW_HEIGHT], AName);
  Assert.AreEqual(ROW_HEIGHT, AMenu.itemheight, AName);
  Assert.AreEqual(LRow[PAGE_TEXTURE] = 'true', AMenu.texturebk, AName);
  Assert.IsFalse(AMenu.runonselect, AName);
  Assert.AreEqual(0, Integer(AMenu.lastOn), AName);
  Assert.IsTrue(Assigned(AMenu.drawproc), AName);
  LItems := GoldenRows('ITEM', AName);
  for LIndex := 0 to High(LItems) do
    CheckItem(LItems[LIndex], @AMenu.menuitems[LIndex]);
end;

procedure TTestRendererMenuGolden.WriteAdvancedItems(const AGame, AConfig: string);
var
  LCommon: TArray<TArray<string>>;
  LRow: TArray<string>;
  LLast: PEngineMenuItem;
begin
  // m_menu writes the items that the two renderers share, which are all those of the OpenGL program, and asks for the
  // others after the camera, after the uncapped framerate (in Doom after the transparent sprites) and at the end
  Load(AGame, 'gl', AConfig);
  LCommon := GoldenRows('ITEM', 'OptionsDisplayAdvancedDef');
  LLast := @FAdvanced[0];
  for LRow in LCommon do
  begin
    if LRow[2] <> '0' then
      Inc(LLast);
    LLast.status := StrToInt(LRow[ITEM_STATUS]);
    LLast.name := LRow[ITEM_NAME];
    LLast.cmd := LRow[ITEM_COMMAND];
    LLast.alphaKey := LRow[ITEM_KEY][1];
    if LLast.cmd = 'fixstallhack' then
      LLast.pBoolVal := FTables.FixStallHack;
    if LLast.name = '!Camera...' then
      LLast := FTables.AddAdvancedItems(LLast, rmgAfterCamera)
    else if LLast.name = IfThen(AGame = 'Doom', '!Transparent sprites', '!Uncapped framerate...') then
      LLast := FTables.AddAdvancedItems(LLast, rmgBeforeCommon);
  end;
  LLast := FTables.AddAdvancedItems(LLast, rmgLast);
  FMenu.Advanced.numitems := (NativeUInt(LLast) - NativeUInt(@FAdvanced[0])) div SizeOf(TEngineMenuItem) + 1;
  Assert.IsTrue(FMenu.Advanced.numitems - Length(LCommon) <= MAX_RENDERER_ADVANCED_ITEMS, 'too many items');
end;

procedure TTestRendererMenuGolden.DovrebbeScrivereLeTabelleDiPrima(const AGame, ARenderer, AConfig: string);
var
  LMainItem: TEngineMenuItem;
  LRow: TArray<string>;
  LNames: TArray<string>;
  LPages: TArray<PEngineMenu>;
  LIndex: Integer;
  LFlag: string;
begin
  FTables := TEngineRendererMenuTables.Create(CreatePages(AGame, ARenderer, AConfig));
  FTables.Build(TFakeDisplayMenu.Routines(ROW_HEIGHT));
  LMainItem := Default(TEngineMenuItem);
  FTables.WriteMainItem(@LMainItem, TFakeDisplayMenu.OpenMain);
  WriteAdvancedItems(AGame, AConfig);
  FTables.Link(FMenu.Links);
  Load(AGame, ARenderer, AConfig);

  LNames := RendererPageNames;
  // the pages in the order of the old tables, reached from the menu as the player does
  if ARenderer = 'gl' then
    LPages := [FTables.MainMenu, FTables.TargetOf(@FTables.MainMenu.menuitems[1]),
      FTables.TargetOf(@FTables.MainMenu.menuitems[2]), FTables.TargetOf(@FTables.MainMenu.menuitems[3]),
      FTables.TargetOf(@FTables.MainMenu.menuitems[4])]
  else
    LPages := [FTables.TargetOf(@FAdvanced[2])];
  Assert.AreEqual(Length(LPages), Length(LNames));
  for LIndex := 0 to High(LPages) do
    FMenu.AddName(LPages[LIndex], LNames[LIndex]);
  for LIndex := 0 to High(LPages) do
    CheckPage(LNames[LIndex], LPages[LIndex]);

  // the first item of the display options and the console command open the main page
  LRow := GoldenRows('ITEM', 'OptionsDisplayDef')[0];
  Assert.AreEqual(LRow[ITEM_STATUS], IntToStr(LMainItem.status));
  Assert.AreEqual(LRow[ITEM_NAME], LMainItem.name);
  Assert.AreEqual(LRow[ITEM_COMMAND], LMainItem.cmd);
  Assert.AreEqual(LRow[ITEM_KEY], string(LMainItem.alphaKey));
  Assert.AreEqual('OpenMain', TFakeDisplayMenu.RoutineName(LMainItem.routine));
  Assert.IsNull(LMainItem.pBoolVal);
  Assert.AreEqual(LRow[ITEM_ROUTINE].Substring(2) + 'Def', FMenu.NameOf(FTables.MainMenu));
  LRow := GoldenRows('COMMAND', FTables.MainMenuCommands)[0];
  Assert.IsTrue(LRow[2].Contains(FMenu.NameOf(FTables.MainMenu).Replace('Def', '')), LRow[2]);

  // the links of the pages of the menu
  Assert.AreEqual(GoldenRows('PAGE', 'OptionsDisplayVideoModeDef')[0][PAGE_PREVIOUS],
    FMenu.NameOf(FMenu.VideoMode.prevMenu));
  Assert.AreEqual(GoldenRows('PAGE', 'OptionsDisplayVideoModeDef')[0][PAGE_LEFT],
    FMenu.NameOf(FMenu.VideoMode.leftMenu));
  Assert.AreEqual(GoldenRows('PAGE', 'OptionsDisplayAutomapDef')[0][PAGE_LEFT], FMenu.NameOf(FMenu.Automap.leftMenu));
  Assert.AreEqual(GoldenRows('PAGE', 'OptionsDisplay32bitDef')[0][PAGE_RIGHT], FMenu.NameOf(FMenu.TrueColor.rightMenu));

  // the advanced options: the items of the renderer whole, those of the menu in their place
  Assert.AreEqual(GoldenRows('PAGE', 'OptionsDisplayAdvancedDef')[0][PAGE_COUNT],
    IntToStr(FMenu.Advanced.numitems));
  for LRow in GoldenRows('ITEM', 'OptionsDisplayAdvancedDef') do
  begin
    LIndex := StrToInt(LRow[2]);
    Assert.AreEqual(LRow[ITEM_NAME], FAdvanced[LIndex].name);
    if LRow[ITEM_COMMAND] = 'fixstallhack' then
    begin
      Assert.IsTrue(FFlags.TryGetValue(FAdvanced[LIndex].pBoolVal, LFlag));
      Assert.AreEqual(LRow[ITEM_FLAG], LFlag);
    end
    else if Assigned(FAdvanced[LIndex].routine) then
      CheckItem(LRow, @FAdvanced[LIndex])
    else
      // written by the menu: not one of the variables of a renderer
      Assert.IsFalse(FFlags.ContainsValue(LRow[ITEM_FLAG]), LRow[ITEM_NAME]);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererMenuGolden);

end.
