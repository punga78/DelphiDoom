{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the host of the full screen pages and tiled screens    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Engine.Video.PageHost;

interface

uses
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
    FOldScreen: Pointer;
    FOldWidth: Integer;
    FOldHeight: Integer;
  public
    /// <summary>ADrawTextures is required: EArgumentNilException when nil</summary>
    constructor Create(const ADrawTextures: IEngineDrawTextures);
    // IVideoPageHost
    function TryDrawExternalTexture(const AName: string): Boolean;
    function CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
    procedure ReleasePatch(const APatch: Pointer);
    function GetScreenWidth: Integer;
    function GetScreenHeight: Integer;
    procedure OpenTemporaryPage(const AWidth, AHeight: Integer);
    procedure DrawPatchOnTemporary(const APatch: Pointer);
    procedure ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
    procedure CopyTemporaryPageToScreen;
    procedure CloseTemporaryPage;
    procedure CopyStandardPageToScreen;
    procedure StretchToScreen;
    // IVideoTileHost
    function CheckLump(const AName: string): Integer;
    function LumpLength(const ALump: Integer): Integer;
    function ShrinkFlat(const AName: string; const ASize: Integer; const ADest: System.PByte): Boolean;
    procedure FillScreenWithFlat(const AFlat: System.PByte; const AScreen: Integer);
    function DescribePatch(const ALump, ASize: Integer; out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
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

{ TEngineVideoPageHost }

constructor TEngineVideoPageHost.Create(const ADrawTextures: IEngineDrawTextures);
begin
  inherited Create;
  if not Assigned(ADrawTextures) then
    raise EArgumentNilException.Create(SNilDrawTextures);
  FDrawTextures := ADrawTextures;
end;

function TEngineVideoPageHost.TryDrawExternalTexture(const AName: string): Boolean;
begin
  // the video mode and the setting are read at the time of the call (the user changes them)
  Result := False;
  if
{$IFNDEF OPENGL}(TRendererHires.videomode = vm32bit) and
{$ENDIF} TRendererHires.useexternaltextures then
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
