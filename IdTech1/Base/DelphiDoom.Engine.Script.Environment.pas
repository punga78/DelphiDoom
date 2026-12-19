{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the world that the SYSTEM functions of scripts read    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Environment;

interface

uses
  DelphiDoom.ScriptHost.System.Intf,
  DelphiDoom.ScriptHost.ScriptSystemEnvironment.Intf;

type
  /// <summary>
  ///   The time of the level and the trigonometric tables of the engine, for the scripts. The
  ///   only class of the SYSTEM group that reads these globals (they were in psi_system.pas)
  /// </summary>
  TEngineScriptEnvironment = class(TInterfacedObject, IScriptSystemEnvironment)
  public
    /// <summary>
    ///   Returns the level time in tics (TTickState.LevelTime) for the scripts.
    /// </summary>
    function LevelTime: Integer;
    /// <summary>
    ///   Returns the engine fixed point sine table value at AAngle, an angle_t index masked with FINEMASK.
    /// </summary>
    function FineSine(const AAngle: Cardinal): Integer;
    /// <summary>
    ///   Returns the fixed point cosine table value at AAngle, masked with FINEMASK.
    /// </summary>
    function FineCosine(const AAngle: Cardinal): Integer;
    /// <summary>
    ///   Returns the fixed point tangent table value at AAngle, masked with FINEMASK.
    /// </summary>
    function FineTangent(const AAngle: Cardinal): Integer;
  end;

implementation

uses
  p_tick,
  tables;

{ TEngineScriptEnvironment }

function TEngineScriptEnvironment.LevelTime: Integer;
begin
  // qualified: inside the class "leveltime" must not be read as this very method
  Result := TTickState.LevelTime;
end;

function TEngineScriptEnvironment.FineSine(const AAngle: Cardinal): Integer;
begin
  // qualified: inside the class the names of the tables are the ones of the methods
  Result := tables.TEngineTableRoutines.finesine[AAngle and FINEMASK];
end;

function TEngineScriptEnvironment.FineCosine(const AAngle: Cardinal): Integer;
begin
  Result := tables.TEngineTableRoutines.finecosine[AAngle and FINEMASK];
end;

function TEngineScriptEnvironment.FineTangent(const AAngle: Cardinal): Integer;
begin
  Result := tables.TEngineTableRoutines.finetangent[AAngle and FINEMASK];
end;

end.
