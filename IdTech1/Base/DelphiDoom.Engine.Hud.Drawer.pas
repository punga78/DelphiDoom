{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the drawing of the heads-up display                    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Hud.Drawer;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.Hud.Types,
  DelphiDoom.Hud.TextLine,
  DelphiDoom.Hud.Layout,
  DelphiDoom.Hud.View,
  DelphiDoom.Engine.Hud.Intf,
  DelphiDoom.Engine.Hud.Environment,
  DelphiDoom.Engine.Renderer.Hud.Intf;

type
  /// <summary>
  ///   HU_Drawer, HU_Erase and the drawing of the widgets (HUlib_drawTextLine and the others): reads
  ///   the model through IHudView, lets IdTech1\Hud say where each glyph goes and calls V_DrawPatch
  ///   for it. The class is sealed and has no virtual method: a frame crosses the contract of
  ///   the screen once and then only calls routines of the engine, so no glyph is drawn through an
  ///   interface
  /// </summary>
  TEngineHudDrawer = class sealed(TInterfacedObject, IHudScreen)
  strict private
    FView: IHudView;
    FEnvironment: TEngineHudEnvironment;
    FRenderer: IEngineRendererHud;
    FLayout: THudLayout;
    FWidths: THudFontWidths;
    FCrosshairs: array[0..4] of Ppatch_t;
    FHeight: Integer;
{$IFDEF STRIFE}
    FYellowWidths: THudFontWidths;
{$ENDIF}
{$IFDEF DOOM}
    FTranslationLump: Integer;
{$ENDIF}
    procedure ReadWidths(const AFont: Ppatch_tPArray; const ACount: Integer; var AWidths: THudFontWidths);
    procedure DrawTextLine(const ALine: THudTextLine; const ACursor: Boolean);
    procedure EraseTextLine(const ALine: THudTextLine);
    procedure DrawMessages;
    procedure DrawFramesPerSecond;
    procedure DrawAimingCrosshair;
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
    procedure DrawDemoProgress;
{$ENDIF}
{$IFDEF DOOM}
    procedure WriteText(const AX, AY: Integer; const AText: string; const AHighlightDigits: Boolean);
    procedure DrawAutomapStatistics;
{$ENDIF}
  public
    /// <summary>
    ///   A drawing that reads the model through AView and the player through AEnvironment and
    ///   asks ARenderer what depends on the renderer (coordinates, frames per second, demo bar)
    /// </summary>
    constructor Create(const AView: IHudView; const AEnvironment: TEngineHudEnvironment;
      const ARenderer: IEngineRendererHud);
    destructor Destroy; override;
    /// <summary>Reads the widths of the fonts and caches the crosshairs (HU_Init)</summary>
    procedure Initialize;
    /// <summary>Draws the widgets of a frame (HU_Drawer)</summary>
    procedure Draw;
    /// <summary>Erases the widgets around a reduced view (HU_Erase)</summary>
    procedure Erase;
    /// <summary>The rows of the messages and of the frames per second of the last frame (HU_Height)</summary>
    function Height: Integer;
{$IFDEF STRIFE}
    /// <summary>Writes a text with the yellow font of Strife on the screen AScreen</summary>
    procedure DrawYellowText(const AX, AY: Integer; const AText: string; const AScreen: Integer);
{$ENDIF}
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  doomstat,
  d_player,
  g_game,
  m_fixed,
  p_tick,
  p_mobj_h,
{$IFDEF DOOM}
  m_menu,
  st_stuff,
{$ENDIF}
  w_wad,
  z_zone,
  am_map,
  hu_stuff,
  r_draw,
  r_main,
  v_data,
  v_video,
{$IFDEF RADIX}
  radix_fonts,
{$ENDIF}
  DelphiDoom.Hud.ScrollingText,
  DelphiDoom.Hud.TextLayout,
  DelphiDoom.Hud.Crosshair;

const
  // glyphs of the small font that the text lines can reach: from '!' to '_' (the cursor)
  LINE_GLYPHS = Ord('_') - Ord(HU_FONTSTART) + 1;
  // the last character a text line writes with a glyph ('_', Strife stops before it)
{$IFDEF STRIFE}
  LINE_LAST_CHAR = Ord('_') - 1;
{$ELSE}
  LINE_LAST_CHAR = Ord('_');
{$ENDIF}

{ TEngineHudDrawer }

constructor TEngineHudDrawer.Create(const AView: IHudView; const AEnvironment: TEngineHudEnvironment;
  const ARenderer: IEngineRendererHud);
begin
  inherited Create;
  if not Assigned(AView) then
    raise EArgumentNilException.Create('The drawing of the heads-up display needs the view');
  if not Assigned(AEnvironment) then
    raise EArgumentNilException.Create('The drawing of the heads-up display needs the environment');
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create('The drawing of the heads-up display needs the renderer');
  FView := AView;
  FEnvironment := AEnvironment;
  FRenderer := ARenderer;
  FLayout := THudLayout.Create;
{$IFDEF DOOM}
  FTranslationLump := -2;
{$ENDIF}
end;

destructor TEngineHudDrawer.Destroy;
begin
  FLayout.Free;
  inherited Destroy;
end;

procedure TEngineHudDrawer.ReadWidths(const AFont: Ppatch_tPArray; const ACount: Integer;
  var AWidths: THudFontWidths);
var
  LIndex: Integer;
begin
  AWidths.Count := ACount;
  for LIndex := 0 to ACount - 1 do
    if Assigned(AFont[LIndex]) then
      AWidths.Width[LIndex] := AFont[LIndex].width
    else
      AWidths.Width[LIndex] := 0;
end;

procedure TEngineHudDrawer.Initialize;
var
  LIndex: Integer;
begin
  // the text lines reach the glyph of the underscore even if the font is shorter (Heretic and
  // Hexen: the old code read the pointers that follow the array, the next fonts)
  if HU_FONTSIZE > LINE_GLYPHS then
    ReadWidths(@THudRoutines.hu_font, HU_FONTSIZE, FWidths)
  else
    ReadWidths(@THudRoutines.hu_font, LINE_GLYPHS, FWidths);
{$IFDEF STRIFE}
  ReadWidths(@THudRoutines.yfont, HU_FONTSIZE, FYellowWidths);
{$ENDIF}
  for LIndex := 0 to 4 do
{$IFDEF RADIX}
    // the system WAD of Radix has no crosshairs of the engine (the cockpit draws its own)
    FCrosshairs[LIndex] := TWadRoutines.W_CacheLumpNum(TRadixFontsRoutines.RX_LumpNumOrEmpty('XCROSS' + TDelphiRoutines.itoa(LIndex)), PU_STATIC);
{$ELSE}
    FCrosshairs[LIndex] := TWadRoutines.W_CacheLumpName('XCROSS' + TDelphiRoutines.itoa(LIndex), PU_STATIC);
{$ENDIF}
end;

procedure TEngineHudDrawer.DrawTextLine(const ALine: THudTextLine; const ACursor: Boolean);
var
  LIndex: Integer;
  LGlyphs: TArray<THudGlyph>;
  LScalesGlyphs: Boolean;
begin
  THudTextLayout.Line(ALine, FWidths, FRenderer.LineWidth, LINE_LAST_CHAR, ACursor, FLayout);
  LGlyphs := FLayout.Glyphs;
  // asked once per line, not per glyph
  LScalesGlyphs := FRenderer.ScalesGlyphs;
  for LIndex := 0 to FLayout.Count - 1 do
    TVideoRoutines.V_DrawPatch(LGlyphs[LIndex].X, LGlyphs[LIndex].Y, SCN_FG,
      THudRoutines.hu_font[LGlyphs[LIndex].Index], LScalesGlyphs);
  // draw the cursor if requested
  if FLayout.CursorFits then
    TVideoRoutines.V_DrawPatch(FLayout.CursorX, FLayout.CursorY, SCN_FG,
      Ppatch_tPArray(@THudRoutines.hu_font)[Ord('_') - ALine.StartChar], true);
end;

procedure TEngineHudDrawer.EraseTextLine(const ALine: THudTextLine);
var
  LLineHeight: integer;
  LY: integer;
  LOffset: integer;
begin
  // Only erases when NOT in automap and the screen is reduced,
  // and the text must either need updating or refreshing
  // (because of a recent change back from the automap)
  if (TAutomapRoutines.amstate <> am_only) and (TRendererDraw.viewwindowx <> 0) and (ALine.NeedsUpdate <> 0) then
  begin
    LLineHeight := THudRoutines.hu_font[0].height + 1;
    LLineHeight := LLineHeight * HUD_MAX_LINE_ROWS;
    LY := TVideoRoutines.V_PreserveY(ALine.Y);
    LOffset := LY * TGameDefState.SCREENWIDTH;
    // the erase of a row of the two renderers stays a branch: R_VideoErase runs per row of the
    // screen (issue #252, slice 4 leaves it to the slice of r_draw)
    while LY < TVideoRoutines.V_PreserveY(ALine.Y) + TVideoRoutines.V_PreserveY(LLineHeight) + 1 do
    begin
      if (LY < TRendererDraw.viewwindowy) or (LY >= TRendererDraw.viewwindowy + TRendererDraw.viewheight) then
{$IFDEF OPENGL}
        TRendererDraw.R_VideoErase(TVideoRoutines.V_PreserveGLY(LOffset), TVideoDataRoutines.GLDRAWWIDTH) // erase entire line
{$ELSE}
        TRendererDraw.R_VideoErase(LOffset, TGameDefState.SCREENWIDTH) // erase entire line
{$ENDIF}
      else
      begin
        // erase left border
{$IFDEF OPENGL}
        TRendererDraw.R_VideoErase(TVideoRoutines.V_PreserveGLY(LOffset),
          TVideoRoutines.V_PreserveGLX(TRendererDraw.viewwindowx));
        // erase right border
        TRendererDraw.R_VideoErase(TVideoRoutines.V_PreserveGLY(LOffset + TRendererDraw.viewwindowx + TRendererDraw.viewwidth),
          TVideoRoutines.V_PreserveGLX(TRendererDraw.viewwindowx));
{$ELSE}
        TRendererDraw.R_VideoErase(LOffset, TRendererDraw.viewwindowx);
        // erase right border
        TRendererDraw.R_VideoErase(LOffset + TRendererDraw.viewwindowx + TRendererDraw.viewwidth, TRendererDraw.viewwindowx);
{$ENDIF}
      end;
      inc(LY);
      LOffset := LOffset + TGameDefState.SCREENWIDTH;
    end;
  end;

  ALine.ConsumePass;
end;

procedure TEngineHudDrawer.DrawMessages;
var
  LWindow: THudScrollingText;
  LLine: THudTextLine;
  LIndex: Integer;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  LRows: Integer;
  LCharIndex: Integer;
{$ENDIF}
begin
  if not FView.MessageVisible then
    Exit; // if not on, don't draw
  LWindow := FView.MessageWindow;
  // draw everything
  for LIndex := 0 to LWindow.Height - 1 do
  begin
    LLine := LWindow.LineBack(LIndex);
    DrawTextLine(LLine, false); // no cursor, please
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
    LRows := 0;
    for LCharIndex := 0 to LLine.Length - 1 do
      if LLine.CharAt(LCharIndex) = #10 then
        inc(LRows);
    if LRows * 10 > FHeight then
      FHeight := LRows * 10;
{$ENDIF}
  end;
end;

procedure TEngineHudDrawer.DrawFramesPerSecond;
begin
  // Heretic and Hexen do not count the frames per second in the height (HU_Height)
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  FRenderer.DrawFramesPerSecond(FView.FpsText);
{$ELSE}
  FHeight := FHeight + FRenderer.DrawFramesPerSecond(FView.FpsText);
{$ENDIF}
end;

procedure TEngineHudDrawer.DrawAimingCrosshair;
var
  LPlayer: Pplayer_t;
  LTarget: THudCrosshairTarget;
  LCrosshairIndex: integer;
  LOffsetX: integer;
  LPatch: Ppatch_t;
begin
  if not THudRoutines.drawcrosshair then
    exit;

  if (TAutomapRoutines.amstate = am_only) or (TAutomapRoutines.amstate = am_overlay) then
    exit;

  LPlayer := FEnvironment.Player;
  if not Assigned(LPlayer) then
    exit;

  if LPlayer.playerstate = PST_DEAD then
    exit;

{$IFDEF HEXEN}
  if LPlayer.morphTics <> 0 then
    exit;

{$ENDIF}
  if not Assigned(LPlayer.plinetarget) then
    LTarget := THudCrosshairTarget.None
{$IFDEF STRIFE}
  else if LPlayer.plinetarget.flags and MF_ALLY <> 0 then
    LTarget := THudCrosshairTarget.Friend
{$ENDIF}
  else if LPlayer.plinetarget.flags2_ex and MF2_EX_FRIEND <> 0 then
    LTarget := THudCrosshairTarget.Friend
  else
    LTarget := THudCrosshairTarget.Enemy;
  LCrosshairIndex := THudCrosshair.PatchIndex(LTarget, TTickState.LevelTime, LPlayer.pcrosstic);
  LOffsetX := THudCrosshair.OffsetX(LPlayer.lookdir2, TRendererDraw.viewwidth);

  LPatch := FCrosshairs[LCrosshairIndex];
  if TRendererMain.screenblocks > 10 then
    TVideoRoutines.V_DrawPatch(160 + LOffsetX, 100, SCN_FG, LPatch, true)
  else
    TVideoRoutines.V_DrawPatch(160 + LOffsetX, 84, SCN_FG, LPatch, true);
end;

{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}

//==============================================================================
// DrawDemoProgress
//
// 19/9/2009 JVAL: For drawing demo progress
//
//==============================================================================
procedure TEngineHudDrawer.DrawDemoProgress;
var
  LPatch: Ppatch_t;
  LLength: Integer;
  LX: Integer;
  LY: Integer;
  LTransparent: Boolean;
begin
  LPatch := TWadRoutines.W_CacheLumpName('DEMOTIME', PU_STATIC);
  LTransparent := FRenderer.PlaceDemoProgress(TGameRoutines.G_DemoProgress, LX, LY, LLength);
  while LLength > 0 do
  begin
    TVideoRoutines.V_DrawPatchTransparent(LX, LY, SCN_FG, LPatch, LTransparent);
    LLength := LLength - LPatch.width;
    LX := LX + LPatch.width;
  end;
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;
{$ENDIF}

{$IFDEF DOOM}

//==============================================================================
// WriteText
// Write a string using the hu_font, use white for numeric characters
//
//==============================================================================
procedure TEngineHudDrawer.WriteText(const AX, AY: Integer; const AText: string;
  const AHighlightDigits: Boolean);
var
  LIndex: Integer;
  LGlyphs: TArray<THudGlyph>;
  LOldTranslation: PByteArray;
  LNewTranslation: PByteArray;
begin
  if Length(AText) = 0 then
    exit;

  THudTextLayout.Highlighted(AText, AX, AY, FWidths, Ord(HU_FONTSTART), 12, 320,
    AHighlightDigits, FLayout);

  if FTranslationLump < 0 then
    FTranslationLump := TWadRoutines.W_GetNumForName('TRN_MENU');

  LOldTranslation := TVideoRoutines.v_translation;
  LNewTranslation := TWadRoutines.W_CacheLumpNum(FTranslationLump, PU_STATIC);

  LGlyphs := FLayout.Glyphs;
  for LIndex := 0 to FLayout.Count - 1 do
  begin
    if LGlyphs[LIndex].Highlighted then
      TVideoRoutines.v_translation := LNewTranslation
    else
      TVideoRoutines.v_translation := LOldTranslation;

    TVideoRoutines.V_DrawPatch(LGlyphs[LIndex].X, LGlyphs[LIndex].Y, SCN_FG,
      THudRoutines.hu_font[LGlyphs[LIndex].Index], true);
  end;

  TZoneRoutines.Z_ChangeTag(LNewTranslation, PU_CACHE);
  TVideoRoutines.v_translation := LOldTranslation;
end;

procedure TEngineHudDrawer.DrawAutomapStatistics;
const
  XOFFS = 320 - 2;
  YOFFS = ST_Y - 1;
var
  LPlayer: Pplayer_t;
  LKills: string;
  LItems: string;
  LSecrets: string;
  LX: integer;
  LY: integer;
begin
  if not THudRoutines.amdrawstats then
    exit;

  LPlayer := FEnvironment.Player;
  if not Assigned(LPlayer) then
    exit;

  TDelphiRoutines.sprintf(LKills, 'Kills: %d/%d', [LPlayer.killcount, TTickRoutines.P_World.Totals.Kills]);
  TDelphiRoutines.sprintf(LItems, 'Items: %d/%d', [LPlayer.itemcount, TTickRoutines.P_World.Totals.Items]);
  TDelphiRoutines.sprintf(LSecrets, 'Secrets: %d/%d', [LPlayer.secretcount, TTickRoutines.P_World.Totals.Secrets]);

  LX := XOFFS - TDelphiRoutines.Max3I(TMenuRoutines.M_StringWidth(LKills), TMenuRoutines.M_StringWidth(LItems),
    TMenuRoutines.M_StringWidth(LSecrets));
  LY := YOFFS - TMenuRoutines.M_StringHeight(LSecrets);
  WriteText(LX, LY, LSecrets, True);

  LY := LY - TMenuRoutines.M_StringHeight(LItems);
  WriteText(LX, LY, LItems, True);

  LY := LY - TMenuRoutines.M_StringHeight(LKills);
  WriteText(LX, LY, LKills, True);
end;
{$ENDIF}

procedure TEngineHudDrawer.Draw;
begin
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  // the rows of the messages and of the frames per second: only OpenGL reads them (HU_Height)
  FHeight := 0;
{$ENDIF}
  if THudRoutines.drawfps then
    DrawFramesPerSecond;
{$IF DEFINED(DOOM) OR DEFINED(STRIFE)}
  if TGameSession.DemoPlayback and TGameSession.showdemoplaybackprogress then
    DrawDemoProgress;

{$ENDIF}
  DrawAimingCrosshair;
  DrawMessages;
  if FView.ChatVisible then
    DrawTextLine(FView.ChatLine.Line, true); // draw the line w/ cursor
  if TAutomapRoutines.amstate = am_only then
  begin
    FView.UpdateLevelTime(TTickState.LevelTime);
    DrawTextLine(FView.LevelTime, false);
    DrawTextLine(FView.Title, false);
{$IFDEF DOOM}

    // JVAL: 20220501 - Draw automap stats (https://www.doomworld.com/forum/topic/92113-delphidoom-207734-udmf-umapinfo-mbf21-apr-28-2022/?do=findComment&comment=2488715)
    DrawAutomapStatistics;
{$ENDIF}
  end;
end;

procedure TEngineHudDrawer.Erase;
var
  LWindow: THudScrollingText;
  LIndex: Integer;
begin
  LWindow := FView.MessageWindow;
  LWindow.PrepareErase(FView.MessageVisible);
  for LIndex := 0 to LWindow.Height - 1 do
    EraseTextLine(LWindow.Lines[LIndex]);
  FView.ChatLine.PrepareErase(FView.ChatVisible);
  EraseTextLine(FView.ChatLine.Line);
  EraseTextLine(FView.Title);
end;

function TEngineHudDrawer.Height: Integer;
begin
  Result := FHeight;
end;

{$IFDEF STRIFE}
procedure TEngineHudDrawer.DrawYellowText(const AX, AY: Integer; const AText: string;
  const AScreen: Integer);
var
  LIndex: Integer;
  LGlyphs: TArray<THudGlyph>;
begin
  THudTextLayout.Wrapped(AText, AX, AY, FYellowWidths, Ord(HU_FONTSTART), 12, 320 - 20, FLayout);
  LGlyphs := FLayout.Glyphs;
  for LIndex := 0 to FLayout.Count - 1 do
    TVideoRoutines.V_DrawPatch(LGlyphs[LIndex].X, LGlyphs[LIndex].Y, AScreen, THudRoutines.yfont[LGlyphs[LIndex].Index],
      AScreen = SCN_FG);
end;
{$ENDIF}

end.
