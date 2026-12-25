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
  System.SysUtils,
  DelphiDoom.Engine.Renderer.PlainColormapRules,
  DelphiDoom.Engine.Renderer.RuleSteps.Intf,
  DelphiDoom.Engine.Renderer.Fuzz.Intf;

type
  /// <summary>Heretic</summary>
  THereticRendererRules = class(TRendererPlainColormapRules)
  strict private
    FFuzz: IEngineRendererFuzz;
    class procedure CmdUse32BitFuzzEffect(const AParm: string = ''); static;
  public
    /// <summary>
    ///   AFuzz is the spectre effect of the renderer of the program (issue #252): EArgumentNilException if nil
    /// </summary>
    constructor Create(const ARendererSteps: IEngineRendererRuleSteps; const AFuzz: IEngineRendererFuzz);
    /// <summary>IEngineRendererFuzz.InitFuzzTable</summary>
    procedure InitFuzzTable; override;
    /// <summary>use32bitfuzzeffect</summary>
    procedure AddFuzzCommand; override;
    /// <summary>IEngineRendererFuzz.FuzzEffectChanged</summary>
    procedure FuzzEffectChanged; override;
  end;

implementation

uses
  d_delphi,
  DelphiDoom.Console.Numbers,
  c_cmds,
  m_misc,
  r_data,
  r_main;

{ THereticRendererRules }

constructor THereticRendererRules.Create(const ARendererSteps: IEngineRendererRuleSteps;
  const AFuzz: IEngineRendererFuzz);
begin
  inherited Create(ARendererSteps);
  if not Assigned(AFuzz) then
    raise EArgumentNilException.Create('AFuzz');
  FFuzz := AFuzz;
end;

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
    // the command is a static method (C_AddCmd wants a procedure): the rules are asked through r_data
    TRendererData.R_GameRules.FuzzEffectChanged;
  end;
  CmdUse32BitFuzzEffect;
end;

procedure THereticRendererRules.InitFuzzTable;
begin
  FFuzz.InitFuzzTable;
end;

procedure THereticRendererRules.AddFuzzCommand;
begin
  TConsoleCommandRoutines.C_AddCmd('use32bitfuzzeffect', @THereticRendererRules.CmdUse32BitFuzzEffect);
end;

procedure THereticRendererRules.FuzzEffectChanged;
begin
  FFuzz.FuzzEffectChanged;
end;

end.
