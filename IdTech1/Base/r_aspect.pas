//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_aspect;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererAspect = class sealed
  public
    // issue #277: the former unit variables, writable typed constants ({$J+} of Doom32.inc)
    const
      widescreensupport: Boolean = true;
      excludewidescreenplayersprites: Boolean = true;
      forcedaspectstr: string = '0.00';
  public
    /// <summary>Takes the source of the display modes of the composition root</summary>
    class procedure R_ConfigureAspect(const AMonitor: IRendererMonitorAspect); static;
    /// <summary>Registers the console commands of the aspect and reads the monitor</summary>
    class procedure R_InitAspect; static;
    //==============================================================================
    //
    // R_GetRelativeAspect
    //
    //==============================================================================
    /// <summary>Aspect of the view relative to 4/3</summary>
    class function R_GetRelativeAspect: double; static;
    /// <summary>The aspect ratio forced by the settings, or zero</summary>
    class function R_ForcedAspect: Double; static;
  private // not strict: the unit reaches them outside the class too
    class procedure R_CmdWideScreen(const AParm: string); static;
    class procedure R_CmdExcludeWideScreenPlayerSprites(const AParm: string); static;
    class procedure R_CmdForcedAspect(const AParm: string); static;
  end;

implementation

uses
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.X87,
{$ENDIF}
  DelphiDoom.Console.Numbers,
  DelphiDoom.Renderer.Types,
  d_delphi,
  i_system,
  m_misc,
  c_cmds,
  r_main;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRendererAspectData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      relative_aspect: Double = 1.0;
      monitor_aspect: IRendererMonitorAspect = nil;
  end;

//==============================================================================
//
// R_ConfigureAspect
//
//==============================================================================
class procedure TRendererAspect.R_ConfigureAspect(const AMonitor: IRendererMonitorAspect);
begin
  TRendererAspectData.monitor_aspect := AMonitor;
end;

//==============================================================================
//
// R_CmdWideScreen
//
//==============================================================================
class procedure TRendererAspect.R_CmdWideScreen(const AParm: string);
var
  LNeww: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: widescreensupport = %s.'#13#10, [TMiscState.truefalseStrings[TRendererAspect.widescreensupport]]);
    exit;
  end;

  LNeww := TConsoleNumbers.EvaluateBoolean(AParm, TRendererAspect.widescreensupport);
  if LNeww <> TRendererAspect.widescreensupport then
  begin
    TRendererAspect.widescreensupport := LNeww;
    TRendererMain.setsizeneeded := true;
  end;

  R_CmdWideScreen('');
end;

//==============================================================================
//
// R_CmdExcludeWideScreenPlayerSprites
//
//==============================================================================
class procedure TRendererAspect.R_CmdExcludeWideScreenPlayerSprites(const AParm: string);
var
  LNeww: boolean;
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: excludewidescreenplayersprites = %s.'#13#10, [TMiscState.truefalseStrings[TRendererAspect.excludewidescreenplayersprites]]);
    exit;
  end;

  LNeww := TConsoleNumbers.EvaluateBoolean(AParm, TRendererAspect.excludewidescreenplayersprites);
  if LNeww <> TRendererAspect.excludewidescreenplayersprites then
  begin
    TRendererAspect.excludewidescreenplayersprites := LNeww;
    TRendererMain.setsizeneeded := true;
  end;

  R_CmdExcludeWideScreenPlayerSprites('');
end;

//==============================================================================
//
// R_ForcedAspect
//
//==============================================================================
class function TRendererAspect.R_ForcedAspect: Double;
var
  LAr, LPar: string;
  LNar, LNpar: float;
begin
  TDelphiRoutines.splitstring(TRendererAspect.forcedaspectstr, LAr, LPar, [':', '/']);
  if LPar <> '' then
  begin
    LNar := TDelphiRoutines.atof(TDelphiRoutines.strtrim(LAr));
    LNpar := TDelphiRoutines.atof(TDelphiRoutines.strtrim(LPar));
    if LNpar > 0 then
{$IFDEF CPUX86}
      result := LNar / LNpar
{$ELSE}
      result := TX87Double.Divide(LNar, LNpar)
{$ENDIF}
    else
      result := 0.0;
  end
  else
    result := TDelphiRoutines.atof(TRendererAspect.forcedaspectstr);

  if result < 1.0 then
    result := 0.0;
  TRendererAspect.forcedaspectstr := TDelphiRoutines.ftoa(result);
end;

//==============================================================================
//
// R_CmdForcedAspect
//
//==============================================================================
class procedure TRendererAspect.R_CmdForcedAspect(const AParm: string);
begin
  if AParm = '' then
  begin
    TConsolePrinter.Printf('Current setting: forcedaspect = %s.'#13#10, [TRendererAspect.forcedaspectstr]);
    exit;
  end;

  TRendererAspect.forcedaspectstr := AParm;
  TRendererMain.setsizeneeded := true;

  R_CmdForcedAspect('');
end;

//==============================================================================
//
// R_InitAspect
//
//==============================================================================
class procedure TRendererAspect.R_InitAspect;
var
  LMonitor: TRendererMonitorSize;
  LMaxwidth, LMaxheight: integer;
begin
  if not Assigned(TRendererAspectData.monitor_aspect) then
    I_Error('R_InitAspect(): R_ConfigureAspect() was not called');

  // The biggest mode of the monitor is chosen by TRendererMonitorAspect
  LMonitor := TRendererAspectData.monitor_aspect.Measure;
  LMaxwidth := LMonitor.Width;
  LMaxheight := LMonitor.Height;

  if LMaxheight > 0 then
  begin
{$IFDEF CPUX86}
    TRendererAspectData.relative_aspect := LMaxwidth / LMaxheight / (4 / 3);
{$ELSE}
    // the same number as the 32 bit FPU (issue #40): every size of the view comes from it
    TRendererAspectData.relative_aspect := TRendererX87.MonitorAspect(LMaxwidth, LMaxheight);
{$ENDIF}
    if TRendererAspectData.relative_aspect < 1.0 then
      TRendererAspectData.relative_aspect := 1.0
    else if TRendererAspectData.relative_aspect > 2.0 then
      TRendererAspectData.relative_aspect := 2.0;
  end;
  TConsoleCommandRoutines.C_AddCmd('widescreen,widescreensupport', @R_CmdWideScreen);
  TConsoleCommandRoutines.C_AddCmd('excludewidescreenplayersprites', @R_CmdExcludeWideScreenPlayerSprites);
  TConsoleCommandRoutines.C_AddCmd('forcedaspect', @R_CmdForcedAspect);
end;

//==============================================================================
//
// R_GetRelativeAspect
//
//==============================================================================
class function TRendererAspect.R_GetRelativeAspect: double;
var
  LAsp: Double;
begin
  if TRendererAspect.widescreensupport then
  begin
    LAsp := R_ForcedAspect;
    if LAsp < 1.0 then
      result := TRendererAspectData.relative_aspect
    else
{$IFDEF CPUX86}
      result := LAsp / (4 / 3);
{$ELSE}
      result := TRendererX87.AspectOverFourThirds(LAsp);
{$ENDIF}
    if result < 1.0 then
      result := 1.0
    else if result > 2.0 then
      result := 2.0;
  end
  else
    result := 1.0;
end;

end.
