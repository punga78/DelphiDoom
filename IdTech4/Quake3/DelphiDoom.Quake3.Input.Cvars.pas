{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the cvars of the user command               }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): the cvars of    }
{  CL_Init (cl_main.c) that cl_input.c reads.                                  }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.Cvars;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Console.Q3.CVar, DelphiDoom.Quake3.Input.Intf;

type
  /// <summary>
  ///   The variables of the mouse and of the speeds, with the names, values and flags of CL_Init (m_filter is 0, as
  ///   on every system but the Mac). A variable that a configuration file or the command line already set keeps its
  ///   value
  /// </summary>
  TQ3InputCvars = class(TInterfacedObject, IQ3MoveSettings)
  strict private
    FRun: TQ3CVar;
    FFreeLook: TQ3CVar;
    FFilter: TQ3CVar;
    FSensitivity: TQ3CVar;
    FMouseAccel: TQ3CVar;
    FMousePitch: TQ3CVar;
    FMouseYaw: TQ3CVar;
    FMouseForward: TQ3CVar;
    FMouseSide: TQ3CVar;
    FYawSpeed: TQ3CVar;
    FPitchSpeed: TQ3CVar;
    FAngleSpeedKey: TQ3CVar;
    // the variables belong to the console
    FCVars: IQ3CVarSystem;
  public
    /// <summary>Cvar_Get of every variable. EArgumentNilException if ACVars is nil</summary>
    constructor Create(const ACVars: IQ3CVarSystem);
    /// <inheritdoc/>
    function Current: TQ3MoveSettings;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.Types;

{ TQ3InputCvars }

constructor TQ3InputCvars.Create(const ACVars: IQ3CVarSystem);
begin
  inherited Create;
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FCVars := ACVars;
  // the order of CL_Init: it is the order of the lines of q3config.cfg
  FYawSpeed := ACVars.Get('cl_yawspeed', '140', Q3_CVAR_ARCHIVE);
  FPitchSpeed := ACVars.Get('cl_pitchspeed', '140', Q3_CVAR_ARCHIVE);
  FAngleSpeedKey := ACVars.Get('cl_anglespeedkey', '1.5', 0);
  FRun := ACVars.Get('cl_run', '1', Q3_CVAR_ARCHIVE);
  FSensitivity := ACVars.Get('sensitivity', '5', Q3_CVAR_ARCHIVE);
  FMouseAccel := ACVars.Get('cl_mouseAccel', '0', Q3_CVAR_ARCHIVE);
  FFreeLook := ACVars.Get('cl_freelook', '1', Q3_CVAR_ARCHIVE);
  FMousePitch := ACVars.Get('m_pitch', '0.022', Q3_CVAR_ARCHIVE);
  FMouseYaw := ACVars.Get('m_yaw', '0.022', Q3_CVAR_ARCHIVE);
  FMouseForward := ACVars.Get('m_forward', '0.25', Q3_CVAR_ARCHIVE);
  FMouseSide := ACVars.Get('m_side', '0.25', Q3_CVAR_ARCHIVE);
  FFilter := ACVars.Get('m_filter', '0', Q3_CVAR_ARCHIVE);
end;

function TQ3InputCvars.Current: TQ3MoveSettings;
begin
  Result.Run := FRun.IntegerValue;
  Result.FreeLook := FFreeLook.IntegerValue;
  Result.MouseFilter := FFilter.IntegerValue <> 0;
  Result.Sensitivity := FSensitivity.Value;
  Result.MouseAccel := FMouseAccel.Value;
  Result.MousePitch := FMousePitch.Value;
  Result.MouseYaw := FMouseYaw.Value;
  Result.MouseForward := FMouseForward.Value;
  Result.MouseSide := FMouseSide.Value;
  Result.YawSpeed := FYawSpeed.Value;
  Result.PitchSpeed := FPitchSpeed.Value;
  Result.AngleSpeedKey := FAngleSpeedKey.Value;
end;

end.
