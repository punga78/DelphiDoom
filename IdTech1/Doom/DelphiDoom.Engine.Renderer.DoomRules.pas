{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules of Doom                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.DoomRules;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Renderer.CustomColormapRules;

type
  /// <summary>Doom (and Radix and Speed Haste, that are built on it)</summary>
  TDoomRendererRules = class(TRendererCustomColormapRules)
  strict private
    class procedure CmdUse32BitFuzzEffect(const AParm: string = ''); static;
  public
    /// <summary>Fills inversecolormap32, the colours of the invulnerability</summary>
    procedure BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
      const AColors: TArray<Cardinal>); override;
    /// <summary>TRendererColFzDrawers.R_InitFuzzTable</summary>
    procedure InitFuzzTable; override;
    /// <summary>The view ends at ST_Y</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer); override;
    /// <summary>use32bitfuzzeffect</summary>
    procedure AddFuzzCommand; override;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  c_cmds,
  m_misc,
  doomdef,
  r_data,
  r_defs,
  r_main,
{$IFNDEF OPENGL}
  r_col_fz,
  v_video,
{$ENDIF}
  v_data,
  st_stuff;

{ TDoomRendererRules }

class procedure TDoomRendererRules.CmdUse32BitFuzzEffect(const AParm: string = '');
var
  LUse: Boolean;
begin
  if AParm = '' then
  begin
    TDelphiRoutines.printf('Current setting: use32bitfuzzeffect = %s.'#13#10, [TMiscState.truefalseStrings[TRendererMain.use32bitfuzzeffect]]);
    exit;
  end;

  LUse := TConsoleNumbers.EvaluateBoolean(AParm, TRendererMain.use32bitfuzzeffect);
  if LUse <> TRendererMain.use32bitfuzzeffect then
  begin
    TRendererMain.use32bitfuzzeffect := LUse;
{$IFNDEF OPENGL}
    TRendererMain.R_SetRenderingFunctions;
{$ENDIF}
  end;
  CmdUse32BitFuzzEffect;
end;

procedure TDoomRendererRules.BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
  const AColors: TArray<Cardinal>);
var
  LInverse: TArray<Cardinal>;
  LIndex: Integer;
begin
  LInverse := APreparer.RowColors(AColormap, NUMCOLORMAPS, AColors);
  for LIndex := 0 to 255 do
    TRendererData.inversecolormap32[LIndex] := LInverse[LIndex];
end;

procedure TDoomRendererRules.InitFuzzTable;
begin
{$IFNDEF OPENGL}
  TRendererColFzDrawers.R_InitFuzzTable;
{$ENDIF}
end;

procedure TDoomRendererRules.ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
{$IFDEF OPENGL}
  AFullViewHeight := trunc(ST_Y * TGameDefState.SCREENHEIGHT / 200);
  ABlockBase := trunc(ST_Y * TGameDefState.SCREENHEIGHT / 2000);
  ABlockDivisor := 1;
{$ELSE}
  AFullViewHeight := TVideoRoutines.V_PreserveY(ST_Y);
  ABlockBase := TVideoRoutines.V_PreserveY(ST_Y);
  ABlockDivisor := 10;
{$ENDIF}
end;

procedure TDoomRendererRules.AddFuzzCommand;
begin
  TConsoleCommandRoutines.C_AddCmd('use32bitfuzzeffect', @TDoomRendererRules.CmdUse32BitFuzzEffect);
end;

end.
