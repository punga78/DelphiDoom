{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - renderer rules of Heretic and Hexen                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.PlainColormapRules;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Renderer.Rules;

type
  /// <summary>
  ///   Heretic and Hexen: one colormap, no custom colormaps, the status bar of sb_bar. Only the
  ///   projects of those games compile this unit
  /// </summary>
  TRendererPlainColormapRules = class abstract(TRendererBaseRules)
  public
    /// <summary>Copies the COLORMAP in colormaps</summary>
    procedure StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer); override;
    /// <summary>colormaps</summary>
    function BaseColormaps: PByteArray; override;
    /// <summary>zlight</summary>
    function BaseZLight: Pointer; override;
    /// <summary>scalelight</summary>
    function BaseScaleLight: Pointer; override;
    /// <summary>The view ends at SB_Y</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer); override;
    /// <summary>colormaps</summary>
    function FixedColormapBase: PByteArray; override;
  end;

implementation

uses
{$IFDEF OPENGL}
  doomdef,
{$ENDIF}
  r_data,
  r_main,
  v_video,
  v_data,
  sb_bar,
  z_zone;

{ TRendererPlainColormapRules }

procedure TRendererPlainColormapRules.StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer);
begin
  TRendererData.colormaps := TZoneRoutines.Z_Malloc(ALength, PU_STATIC, nil);
  TDelphiRoutines.memcpy(TRendererData.colormaps, ABytes, ALength);
  TVideoRoutines.v_translation := TRendererData.colormaps;
end;

function TRendererPlainColormapRules.BaseColormaps: PByteArray;
begin
  Result := TRendererData.colormaps;
end;

function TRendererPlainColormapRules.BaseZLight: Pointer;
begin
  Result := @TRendererMain.zlight;
end;

function TRendererPlainColormapRules.BaseScaleLight: Pointer;
begin
  Result := @TRendererMain.scalelight;
end;

procedure TRendererPlainColormapRules.ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
{$IFDEF OPENGL}
  AFullViewHeight := trunc(SB_Y * TGameDefState.SCREENHEIGHT / 200);
  ABlockBase := trunc(SB_Y * TGameDefState.SCREENHEIGHT / 2000);
  ABlockDivisor := 1;
{$ELSE}
  AFullViewHeight := TVideoRoutines.V_PreserveY(SB_Y);
  ABlockBase := TVideoRoutines.V_PreserveY(SB_Y);
  ABlockDivisor := 10;
{$ENDIF}
end;

function TRendererPlainColormapRules.FixedColormapBase: PByteArray;
begin
  Result := TRendererData.colormaps;
end;

end.
