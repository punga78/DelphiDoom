{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the full screen pages and tiled screens    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.PageHost;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Surface.Intf,
  DelphiDoom.Engine.Texture.Intf,
  DelphiDoom.Video.TileGrid,
  DelphiDoom.Video.PageDrawer.Intf;

type
  /// <summary>
  ///   What V_PageDrawer (DelphiDoom.Video.PageDrawer) and V_TileScreen8 (DelphiDoom.Video.TileScreen) need from
  ///   the engine: the lumps (w_wad), the flats (r_data), the screens and their sizes (v_data), the temporary
  ///   screen that a big page borrows, the external textures and the overlay drawer of the scripts. The code is
  ///   the one that those two routines of v_video had, call by call. Cold: once per page
  /// </summary>
  TEngineVideoPageHost = class(TInterfacedObject, IVideoPageHost, IVideoTileHost)
  strict private
    FDrawTextures: IEngineDrawTextures;
    FSurface: IEngineRendererSurface;
    FOldScreen: Pointer;
    FOldWidth: Integer;
    FOldHeight: Integer;
  public
    /// <summary>
    ///   ADrawTextures and ASurface (the surface of the renderer of the program, 8 or 32 bit screen) are required:
    ///   EArgumentNilException when nil
    /// </summary>
    constructor Create(const ADrawTextures: IEngineDrawTextures; const ASurface: IEngineRendererSurface);
    // IVideoPageHost
    /// <summary>
    ///   Draws the external texture named AName on the 32 bit screen when the surface of the renderer is 32 bit
    ///   (always in OpenGL, with the 32 bit video mode in software) and external textures are enabled, using the draw
    ///   textures service. Returns False when the mode or the option is off or the texture is not drawn. Both are read
    ///   at call time.
    /// </summary>
    function TryDrawExternalTexture(const AName: string): Boolean;
    /// <summary>
    ///   Caches the patch lump AName with the static tag, returns its pointer and reports its width and height in
    ///   AWidth and AHeight.
    /// </summary>
    function CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
    /// <summary>
    ///   Gives APatch back to the zone by changing its tag to PU_CACHE so it can be purged.
    /// </summary>
    procedure ReleasePatch(const APatch: Pointer);
    /// <summary>
    ///   Returns the current screen width of the game, SCREENWIDTH of doomdef.
    /// </summary>
    function GetScreenWidth: Integer;
    /// <summary>
    ///   Returns the current screen height of the game, SCREENHEIGHT of doomdef.
    /// </summary>
    function GetScreenHeight: Integer;
    /// <summary>
    ///   Borrows the temporary screen SCN_TMP of v_data for a page of AWidth by AHeight: saves the old buffer and
    ///   dimensions in the host and installs a new zeroed 8 bit buffer. Must be paired with CloseTemporaryPage.
    /// </summary>
    procedure OpenTemporaryPage(const AWidth, AHeight: Integer);
    /// <summary>
    ///   Draws the patch APatch (a Ppatch_t) at 0,0 on the temporary screen with V_DrawPatch, without scaling.
    /// </summary>
    procedure DrawPatchOnTemporary(const APatch: Pointer);
    /// <summary>
    ///   Rescales the 8 bit temporary screen from AWidth by AHeight to ANewWidth by ANewHeight with V_ScaleBuffer8
    ///   and records the new dimensions for SCN_TMP.
    /// </summary>
    procedure ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
    /// <summary>
    ///   Copies the whole temporary screen to the foreground screen SCN_FG at 0,0 with V_CopyRect, using its current
    ///   dimensions.
    /// </summary>
    procedure CopyTemporaryPageToScreen;
    /// <summary>
    ///   Frees the borrowed temporary buffer and restores the buffer and dimensions that OpenTemporaryPage saved for
    ///   SCN_TMP.
    /// </summary>
    procedure CloseTemporaryPage;
    /// <summary>
    ///   Copies the 320 by 200 page held in SCN_TMP to the foreground screen with V_CopyRect.
    /// </summary>
    procedure CopyStandardPageToScreen;
    /// <summary>
    ///   Stretches the foreground screen to the full video size with V_FullScreenStretch.
    /// </summary>
    procedure StretchToScreen;
    // IVideoTileHost
    /// <summary>
    ///   Returns the lump number for AName using W_CheckNumForName, which gives a negative number when it does not
    ///   exist instead of failing.
    /// </summary>
    function CheckLump(const AName: string): Integer;
    /// <summary>
    ///   Returns the size in bytes of lump ALump using W_LumpLength.
    /// </summary>
    function LumpLength(const ALump: Integer): Integer;
    /// <summary>
    ///   Caches the flat named AName, shrinks it to a 64 by 64 tile of ASize into ADest with V_ShrinkFlatTo64x64 and
    ///   returns the result, then lets the flat go back to the cache.
    /// </summary>
    function ShrinkFlat(const AName: string; const ASize: Integer; const ADest: System.PByte): Boolean;
    /// <summary>
    ///   Tiles the 64 by 64 flat AFlat over the whole 320 by 200 buffer of screen AScreen, using
    ///   TVideoScreenOps.TileFlat64.
    /// </summary>
    procedure FillScreenWithFlat(const AFlat: System.PByte; const AScreen: Integer);
    /// <summary>
    ///   Caches patch lump ALump with the static tag (it stays cached) and reports its width, height and left and top
    ///   offsets. Returns True only when ASize is positive and the patch inspector accepts a copy of the lump as a
    ///   valid patch.
    /// </summary>
    function DescribePatch(const ALump, ASize: Integer; out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
    /// <summary>
    ///   Draws the patch AName at every position of APositions with a script overlay drawer and copies the resulting
    ///   320 by 200 overlay to the buffer of screen AScreen; the drawer is freed afterwards.
    /// </summary>
    procedure FillScreenWithPatch(const AName: string; const APositions: TArray<TVideoTilePosition>;
      const AScreen: Integer);
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  r_defs,
  r_data,
  r_hires,
  v_data,
  v_video,
  w_wad,
  z_zone,
  psi_overlay,
  DelphiDoom.ScriptHost.Overlay.Drawer,
  DelphiDoom.Texture.PatchInspector,
  DelphiDoom.Video.ScreenOps;

const
  SNilDrawTextures = 'The draw textures of the page host are nil';
  SNilSurface = 'The surface of the renderer of the page host is nil';

{ TEngineVideoPageHost }

constructor TEngineVideoPageHost.Create(const ADrawTextures: IEngineDrawTextures;
  const ASurface: IEngineRendererSurface);
begin
  inherited Create;
  if not Assigned(ADrawTextures) then
    raise EArgumentNilException.Create(SNilDrawTextures);
  if not Assigned(ASurface) then
    raise EArgumentNilException.Create(SNilSurface);
  FDrawTextures := ADrawTextures;
  FSurface := ASurface;
end;

function TEngineVideoPageHost.TryDrawExternalTexture(const AName: string): Boolean;
begin
  // the video mode and the setting are read at the time of the call (the user changes them)
  Result := False;
  if FSurface.DrawsTrueColor and TRendererHires.useexternaltextures then
    Result := FDrawTextures.Draw(AName, TVideoDataRoutines.screen32);
end;

function TEngineVideoPageHost.CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
var
  LPatch: Ppatch_t;
begin
  LPatch := TWadRoutines.W_CacheLumpName(AName, PU_STATIC);
  AWidth := LPatch.width;
  AHeight := LPatch.height;
  Result := LPatch;
end;

procedure TEngineVideoPageHost.ReleasePatch(const APatch: Pointer);
begin
  TZoneRoutines.Z_ChangeTag(APatch, PU_CACHE);
end;

function TEngineVideoPageHost.GetScreenWidth: Integer;
begin
  Result := TGameDefState.SCREENWIDTH;
end;

function TEngineVideoPageHost.GetScreenHeight: Integer;
begin
  Result := TGameDefState.SCREENHEIGHT;
end;

procedure TEngineVideoPageHost.OpenTemporaryPage(const AWidth, AHeight: Integer);
begin
  FOldScreen := TVideoDataRoutines.screens[SCN_TMP];
  FOldWidth := TVideoDataRoutines.screendimentions[SCN_TMP].width;
  FOldHeight := TVideoDataRoutines.screendimentions[SCN_TMP].height;
  TVideoDataRoutines.screendimentions[SCN_TMP].width := AWidth;
  TVideoDataRoutines.screendimentions[SCN_TMP].height := AHeight;
  TVideoDataRoutines.screens[SCN_TMP] := TDelphiRoutines.mallocz(AWidth * AHeight);
end;

procedure TEngineVideoPageHost.DrawPatchOnTemporary(const APatch: Pointer);
begin
  TVideoRoutines.V_DrawPatch(0, 0, SCN_TMP, Ppatch_t(APatch), false);
end;

procedure TEngineVideoPageHost.ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
begin
  TVideoRoutines.V_ScaleBuffer8(pointer(TVideoDataRoutines.screens[SCN_TMP]), AWidth, AHeight, ANewWidth, ANewHeight);
  TVideoDataRoutines.screendimentions[SCN_TMP].width := ANewWidth;
  TVideoDataRoutines.screendimentions[SCN_TMP].height := ANewHeight;
end;

procedure TEngineVideoPageHost.CopyTemporaryPageToScreen;
begin
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, TVideoDataRoutines.screendimentions[SCN_TMP].width, TVideoDataRoutines.screendimentions[SCN_TMP].height,
    0, 0, SCN_FG, true);
end;

procedure TEngineVideoPageHost.CloseTemporaryPage;
begin
  TDelphiRoutines.memfree(pointer(TVideoDataRoutines.screens[SCN_TMP]), TVideoDataRoutines.screendimentions[SCN_TMP].width * TVideoDataRoutines.screendimentions[SCN_TMP].height);
  TVideoDataRoutines.screens[SCN_TMP] := FOldScreen;
  TVideoDataRoutines.screendimentions[SCN_TMP].width := FOldWidth;
  TVideoDataRoutines.screendimentions[SCN_TMP].height := FOldHeight;
end;

procedure TEngineVideoPageHost.CopyStandardPageToScreen;
begin
  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);
end;

procedure TEngineVideoPageHost.StretchToScreen;
begin
  TVideoRoutines.V_FullScreenStretch;
end;

function TEngineVideoPageHost.CheckLump(const AName: string): Integer;
begin
  Result := TWadRoutines.W_CheckNumForName(AName);
end;

function TEngineVideoPageHost.LumpLength(const ALump: Integer): Integer;
begin
  Result := TWadRoutines.W_LumpLength(ALump);
end;

function TEngineVideoPageHost.ShrinkFlat(const AName: string; const ASize: Integer; const ADest: System.PByte): Boolean;
var
  LFlat: Pointer;
begin
  LFlat := TWadRoutines.W_CacheLumpNum(TRendererData.R_GetLumpForFlat(TRendererData.R_FlatNumForName(AName)), PU_STATIC);
  Result := TVideoRoutines.V_ShrinkFlatTo64x64(LFlat, ASize, ADest);
  TZoneRoutines.Z_ChangeTag(LFlat, PU_CACHE);
end;

procedure TEngineVideoPageHost.FillScreenWithFlat(const AFlat: System.PByte; const AScreen: Integer);
begin
  // the rows of the flat repeated on the 320x200 screen are TVideoScreenOps (Framework\Sistema\Video)
  TVideoScreenOps.TileFlat64(AFlat, System.PByte(@TVideoDataRoutines.screens[AScreen, 0]), 320, 200);
end;

function TEngineVideoPageHost.DescribePatch(const ALump, ASize: Integer;
  out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
var
  LPatch: Ppatch_t;
  LBytes: TArray<Byte>;
begin
  // the lump stays in the cache with the static tag, as the old code left it
  LPatch := TWadRoutines.W_CacheLumpNum(ALump, PU_STATIC);
  AWidth := LPatch.width;
  AHeight := LPatch.height;
  ALeftOffset := LPatch.leftoffset;
  ATopOffset := LPatch.topoffset;
  // the inspector of Framework\Formati\Texture reads a copy of the lump
  SetLength(LBytes, ASize);
  if ASize > 0 then
    Move(LPatch^, LBytes[0], ASize);
  Result := (ASize > 0) and TTexturePatchInspector.IsValid(LBytes, ASize);
end;

procedure TEngineVideoPageHost.FillScreenWithPatch(const AName: string;
  const APositions: TArray<TVideoTilePosition>; const AScreen: Integer);
var
  LOverlay: TOverlayDrawer;
  LTile: TVideoTilePosition;
begin
  LOverlay := TScriptOverlayImports.PS_CreateOverlayDrawer;
  for LTile in APositions do
    LOverlay.AddPatch($FF, AName, LTile.X, LTile.Y);
  LOverlay.DrawDrawers;
  TDelphiRoutines.memcpy(@TVideoDataRoutines.screens[AScreen, 0], LOverlay.overlayscreen, 320 * 200);
  LOverlay.Free;
end;

end.
