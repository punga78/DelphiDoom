{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptSystemEnvironment                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptSystemEnvironment.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>The world that the SYSTEM functions read: the level and the trigonometric tables</summary>
  IScriptSystemEnvironment = interface
    ['{19C6D2A8-7E40-4B15-9AF3-D82B5E1C47A6}']
    /// <summary>The tics since the level started</summary>
    function LevelTime: Integer;
    /// <summary>The table of the sine of the fine angles (the angle is taken modulo the size of the table)</summary>
    function FineSine(const AAngle: Cardinal): Integer;
    /// <summary>
    /// Cosine from the fine angle table.
    /// </summary>
    /// <param name="AAngle">Fine angle; taken modulo the size of the table.</param>
    /// <returns>The cosine in fixed point 16.16, as the engine's table holds it.</returns>
    function FineCosine(const AAngle: Cardinal): Integer;
    /// <summary>
    /// Tangent from the fine tangent table.
    /// </summary>
    /// <param name="AAngle">Fine angle; taken modulo the size of the table.</param>
    /// <returns>The table value.</returns>
    function FineTangent(const AAngle: Cardinal): Integer;
  end;

implementation

end.
