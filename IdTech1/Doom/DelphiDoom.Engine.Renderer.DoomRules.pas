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
  // first: d_delphi declares PByteArray too, and the last unit wins
  System.SysUtils,
  d_delphi,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Renderer.CustomColormapRules,
  DelphiDoom.Engine.Renderer.RuleSteps.Intf,
  DelphiDoom.Engine.Renderer.ColormapSteps.Intf,
  DelphiDoom.Engine.Renderer.Fuzz.Intf;

type
  /// <summary>Doom (and Radix and Speed Haste, that are built on it)</summary>
  TDoomRendererRules = class(TRendererCustomColormapRules)
  strict private
    FFuzz: IEngineRendererFuzz;
    class procedure CmdUse32BitFuzzEffect(const AParm: string = ''); static;
  public
    /// <summary>
    ///   AFuzz is the spectre effect of the renderer of the program (issue #252): EArgumentNilException if nil
    /// </summary>
    constructor Create(const ARendererSteps: IEngineRendererRuleSteps;
      const AColormapSteps: IEngineRendererColormapSteps; const AFuzz: IEngineRendererFuzz);
    /// <summary>Fills inversecolormap32, the colours of the invulnerability</summary>
    procedure BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
      const AColors: TArray<Cardinal>); override;
    /// <summary>IEngineRendererFuzz.InitFuzzTable</summary>
    procedure InitFuzzTable; override;
    /// <summary>The view ends at ST_Y (IEngineRendererRuleSteps.ViewHeights)</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer); override;
    /// <summary>use32bitfuzzeffect</summary>
    procedure AddFuzzCommand; override;
    /// <summary>IEngineRendererFuzz.FuzzEffectChanged</summary>
    procedure FuzzEffectChanged; override;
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
  v_data,
  st_stuff;

{ TDoomRendererRules }

constructor TDoomRendererRules.Create(const ARendererSteps: IEngineRendererRuleSteps;
  const AColormapSteps: IEngineRendererColormapSteps; const AFuzz: IEngineRendererFuzz);
begin
  inherited Create(ARendererSteps, AColormapSteps);
  if not Assigned(AFuzz) then
    raise EArgumentNilException.Create('AFuzz');
  FFuzz := AFuzz;
end;

class procedure TDoomRendererRules.CmdUse32BitFuzzEffect(const AParm: string = '');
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
    // the command is a static method (C_AddCmd wants a procedure): the rules are asked through r_data
    TRendererData.R_GameRules.FuzzEffectChanged;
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
  FFuzz.InitFuzzTable;
end;

procedure TDoomRendererRules.ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer);
begin
  RendererSteps.ViewHeights(ST_Y, AFullViewHeight, ABlockBase, ABlockDivisor);
end;

procedure TDoomRendererRules.AddFuzzCommand;
begin
  TConsoleCommandRoutines.C_AddCmd('use32bitfuzzeffect', @TDoomRendererRules.CmdUse32BitFuzzEffect);
end;

procedure TDoomRendererRules.FuzzEffectChanged;
begin
  FFuzz.FuzzEffectChanged;
end;

end.
