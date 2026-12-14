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

//==============================================================================
//
// R_ConfigureAspect
// The chooser of the screen mode of the monitor, given by the composition root
//
//==============================================================================
procedure R_ConfigureAspect(const AMonitor: IRendererMonitorAspect);

//==============================================================================
//
// R_InitAspect
//
//==============================================================================
procedure R_InitAspect;

//==============================================================================
//
// R_ForcedAspect
//
//==============================================================================
function R_ForcedAspect: Double;

var
  widescreensupport: Boolean = true;
  excludewidescreenplayersprites: Boolean = true;
  forcedaspectstr: string = '0.00';

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererAspect = class sealed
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

var
  relative_aspect: Double = 1.0;
  monitor_aspect: IRendererMonitorAspect = nil;

procedure R_ConfigureAspect(const AMonitor: IRendererMonitorAspect);
begin
  TRendererAspect.R_ConfigureAspect(AMonitor);
end;

procedure R_InitAspect;
begin
  TRendererAspect.R_InitAspect;
end;

function R_ForcedAspect: Double;
begin
  Result := TRendererAspect.R_ForcedAspect;
end;

//==============================================================================
//
// R_ConfigureAspect
//
//==============================================================================
class procedure TRendererAspect.R_ConfigureAspect(const AMonitor: IRendererMonitorAspect);
begin
  monitor_aspect := AMonitor;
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
    printf('Current setting: widescreensupport = %s.'#13#10, [truefalseStrings[widescreensupport]]);
    exit;
  end;

  LNeww := TConsoleNumbers.EvaluateBoolean(AParm, widescreensupport);
  if LNeww <> widescreensupport then
  begin
    widescreensupport := LNeww;
    setsizeneeded := true;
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
    printf('Current setting: excludewidescreenplayersprites = %s.'#13#10, [truefalseStrings[excludewidescreenplayersprites]]);
    exit;
  end;

  LNeww := TConsoleNumbers.EvaluateBoolean(AParm, excludewidescreenplayersprites);
  if LNeww <> excludewidescreenplayersprites then
  begin
    excludewidescreenplayersprites := LNeww;
    setsizeneeded := true;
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
  splitstring(forcedaspectstr, LAr, LPar, [':', '/']);
  if LPar <> '' then
  begin
    LNar := atof(strtrim(LAr));
    LNpar := atof(strtrim(LPar));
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
    result := atof(forcedaspectstr);

  if result < 1.0 then
    result := 0.0;
  forcedaspectstr := TDelphiRoutines.ftoa(result);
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
    printf('Current setting: forcedaspect = %s.'#13#10, [forcedaspectstr]);
    exit;
  end;

  forcedaspectstr := AParm;
  setsizeneeded := true;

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
  if not Assigned(monitor_aspect) then
    I_Error('R_InitAspect(): R_ConfigureAspect() was not called');

  // The biggest mode of the monitor is chosen by TRendererMonitorAspect
  LMonitor := monitor_aspect.Measure;
  LMaxwidth := LMonitor.Width;
  LMaxheight := LMonitor.Height;

  if LMaxheight > 0 then
  begin
{$IFDEF CPUX86}
    relative_aspect := LMaxwidth / LMaxheight / (4 / 3);
{$ELSE}
    // the same number as the 32 bit FPU (issue #40): every size of the view comes from it
    relative_aspect := TRendererX87.MonitorAspect(LMaxwidth, LMaxheight);
{$ENDIF}
    if relative_aspect < 1.0 then
      relative_aspect := 1.0
    else if relative_aspect > 2.0 then
      relative_aspect := 2.0;
  end;
  C_AddCmd('widescreen,widescreensupport', @R_CmdWideScreen);
  C_AddCmd('excludewidescreenplayersprites', @R_CmdExcludeWideScreenPlayerSprites);
  C_AddCmd('forcedaspect', @R_CmdForcedAspect);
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
  if widescreensupport then
  begin
    LAsp := R_ForcedAspect;
    if LAsp < 1.0 then
      result := relative_aspect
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
