{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules of Heretic                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.HereticRules;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.PlainColormapRules;

type
  /// <summary>Heretic</summary>
  THereticRendererRules = class(TRendererPlainColormapRules)
  strict private
    class procedure CmdUse32BitFuzzEffect(const AParm: string = ''); static;
  public
    /// <summary>TRendererColFzDrawers.R_InitFuzzTable</summary>
    procedure InitFuzzTable; override;
    /// <summary>use32bitfuzzeffect</summary>
    procedure AddFuzzCommand; override;
  end;

implementation

uses
  d_delphi,
  DelphiDoom.Console.Numbers,
  c_cmds,
  m_misc,
{$IFNDEF OPENGL}
  r_col_fz,
{$ENDIF}
  r_main;

{ THereticRendererRules }

class procedure THereticRendererRules.CmdUse32BitFuzzEffect(const AParm: string = '');
var
  LUse: Boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: use32bitfuzzeffect = %s.'#13#10, [TMiscState.truefalseStrings[TRendererMain.use32bitfuzzeffect]]);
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

procedure THereticRendererRules.InitFuzzTable;
begin
{$IFNDEF OPENGL}
  TRendererColFzDrawers.R_InitFuzzTable;
{$ENDIF}
end;

procedure THereticRendererRules.AddFuzzCommand;
begin
  TConsoleCommandRoutines.C_AddCmd('use32bitfuzzeffect', @THereticRendererRules.CmdUse32BitFuzzEffect);
end;

end.
