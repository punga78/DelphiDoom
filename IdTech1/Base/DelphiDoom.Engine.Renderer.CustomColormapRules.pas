{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - renderer rules of the games with custom colormaps      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.CustomColormapRules;

{$I Doom32.inc}

interface

uses
  // first: d_delphi declares PByteArray too, and the last unit wins
  System.SysUtils,
  d_delphi,
  d_player,
  w_wad,
  DelphiDoom.Engine.Renderer.Rules,
  DelphiDoom.Engine.Renderer.RuleSteps.Intf,
  DelphiDoom.Engine.Renderer.ColormapSteps.Intf;

type
  /// <summary>
  ///   Doom and Strife: the sides and the sectors can have a colormap of their own (Boom). Only the
  ///   projects of those games compile this unit
  /// </summary>
  TRendererCustomColormapRules = class abstract(TRendererBaseRules)
  strict private
    // the colormap of the last frame: -2 is none yet
    FLastColormap: Integer;
    FColormapSteps: IEngineRendererColormapSteps;
  public
    /// <summary>
    ///   No custom colormap chosen yet. AColormapSteps is what the renderer does when the colormap of the
    ///   view changes: EArgumentNilException if nil
    /// </summary>
    constructor Create(const ARendererSteps: IEngineRendererRuleSteps;
      const AColormapSteps: IEngineRendererColormapSteps);
    /// <summary>Copies the COLORMAP in def_colormaps</summary>
    procedure StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer); override;
    /// <summary>A custom colormap has that name</summary>
    function IsColormapName(const AName: string): Boolean; override;
    /// <summary>The name of the custom colormap -ASide - 1</summary>
    procedure ColormapSideName(const ASide: SmallInt; var AName: char8_t); override;
    /// <summary>def_colormaps</summary>
    function BaseColormaps: PByteArray; override;
    /// <summary>def_zlight</summary>
    function BaseZLight: Pointer; override;
    /// <summary>def_scalelight</summary>
    function BaseScaleLight: Pointer; override;
    /// <summary>Makes current the colormap of the water or of the ceiling of the sector of the player</summary>
    procedure SetupSectorColormap(const APlayer: Pplayer_t); override;
    /// <summary>The colormap of the custom colormap in use, or the current one</summary>
    function FixedColormapBase: PByteArray; override;
    /// <summary>R_InitCustomColormaps</summary>
    procedure InitCustomColormaps; override;
    /// <summary>R_ShutDownCustomColormaps</summary>
    procedure ShutDownCustomColormaps; override;
    /// <summary>R_RecalcColormaps</summary>
    procedure RecalcColormaps; override;
  end;

implementation

uses
  i_system,
  p_setup,
  r_colormaps,
  r_data,
  r_defs,
  r_main,
  r_hires,
  v_video,
  v_data,
  z_zone;

{ TRendererCustomColormapRules }

constructor TRendererCustomColormapRules.Create(const ARendererSteps: IEngineRendererRuleSteps;
  const AColormapSteps: IEngineRendererColormapSteps);
begin
  inherited Create(ARendererSteps);
  if not Assigned(AColormapSteps) then
    raise EArgumentNilException.Create('AColormapSteps');
  FColormapSteps := AColormapSteps;
  FLastColormap := -2;
end;

procedure TRendererCustomColormapRules.StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer);
begin
  TRendererData.def_colormaps := TZoneRoutines.Z_Malloc(ALength, PU_STATIC, nil);
  TDelphiRoutines.memcpy(TRendererData.def_colormaps, ABytes, ALength);
  TVideoRoutines.v_translation := TRendererData.def_colormaps;
end;

function TRendererCustomColormapRules.IsColormapName(const AName: string): Boolean;
begin
  Result := TRendererColormaps.R_CustomColorMapForName(AName) >= 0;
end;

procedure TRendererCustomColormapRules.ColormapSideName(const ASide: SmallInt; var AName: char8_t);
begin
  if ASide < -TRendererColormapsState.numcustomcolormaps then
    exit;
  AName := TWadRoutines.stringtochar8(TRendererColormapsState.customcolormaps[- ASide - 1].name);
end;

function TRendererCustomColormapRules.BaseColormaps: PByteArray;
begin
  Result := TRendererData.def_colormaps;
end;

function TRendererCustomColormapRules.BaseZLight: Pointer;
begin
  Result := @TRendererMain.def_zlight;
end;

function TRendererCustomColormapRules.BaseScaleLight: Pointer;
begin
  Result := @TRendererMain.def_scalelight;
end;

procedure TRendererCustomColormapRules.SetupSectorColormap(const APlayer: Pplayer_t);
var
  LSector: Psector_t;
  LColormap: Integer;
begin
  LColormap := -1;
  if Psubsector_t(APlayer.mo.subsector).sector.heightsec > -1 then
  begin
    LSector := @TSetupBaseRoutines.sectors[Psubsector_t(APlayer.mo.subsector).sector.heightsec];
    if TRendererMain.viewz < LSector.floorheight then
      LColormap := LSector.bottommap
    else if TRendererMain.viewz > LSector.ceilingheight then
      LColormap := LSector.topmap
    else
      LColormap := LSector.midmap;
  end;

  if LColormap >= 0 then
  begin
    TRendererColormapsState.customcolormap := @TRendererColormapsState.customcolormaps[LColormap];
    TRendererColormaps.R_RecalcColormaps;
    if LColormap <> FLastColormap then
    begin
      TRendererMain.zlight := @TRendererColormapsState.customcolormap.zlight;
      TRendererMain.scalelight := @TRendererColormapsState.customcolormap.scalelight;
      TRendererData.colormaps := TRendererColormapsState.customcolormap.colormap;
      FColormapSteps.ColormapChanged;
      FLastColormap := LColormap;
      TRendererHires.recalctables32needed := true;
    end;
  end
  else
  begin
    if LColormap <> FLastColormap then
    begin
      TRendererColormapsState.customcolormap := nil;
      TRendererMain.zlight := @TRendererMain.def_zlight;
      TRendererMain.scalelight := @TRendererMain.def_scalelight;
      TRendererData.colormaps := TRendererData.def_colormaps;
      FColormapSteps.ColormapChanged;
      FLastColormap := LColormap;
      TRendererHires.recalctables32needed := true;
    end;
  end;
end;

function TRendererCustomColormapRules.FixedColormapBase: PByteArray;
begin
  if Assigned(TRendererColormapsState.customcolormap) then
    Result := TRendererColormapsState.customcolormap.colormap
  else
    Result := TRendererData.colormaps;
end;

procedure TRendererCustomColormapRules.InitCustomColormaps;
begin
  TConsolePrinter.Printf('R_InitCustomColormaps'#13#10);
  TRendererColormaps.R_InitCustomColormaps;
end;

procedure TRendererCustomColormapRules.ShutDownCustomColormaps;
begin
  TConsolePrinter.Printf(#13#10 + 'R_ShutDownCustomColormaps');
  TRendererColormaps.R_ShutDownCustomColormaps;
end;

procedure TRendererCustomColormapRules.RecalcColormaps;
begin
  TRendererColormaps.R_RecalcColormaps;
end;

end.
