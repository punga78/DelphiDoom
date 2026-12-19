{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptFunctionRegistry                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptFunctionRegistry.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  ps_compiler, ps_runtime, DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf;

type
  /// <summary>
  ///   The functions that scripts can call, by unit of script. The compiler of the scripts reads
  ///   the declarations and the interpreter gets the routines. The units are kept in the
  ///   alphabetical order of their names, as the scripts have always seen them
  /// </summary>
  IScriptFunctionRegistry = interface
    ['{7D90A5E2-1C48-4B3F-8E6A-A3F5C1280D97}']
    /// <summary>Asks the group for its functions and keeps them; the name of a unit can be registered once</summary>
    procedure AddGroup(const AGroup: IScriptFunctionGroup);
    /// <summary>Forgets a unit; nothing happens if it is not there</summary>
    procedure RemoveGroup(const AUnitName: string);
    /// <summary>True if the unit is registered (the case of the name does not matter)</summary>
    function Contains(const AUnitName: string): Boolean;
    /// <summary>The names of the units, in alphabetical order</summary>
    function UnitNames: TArray<string>;
    /// <summary>The units that "uses all" loads: every one but SYSTEM, in alphabetical order</summary>
    function CompilerUnitNames: TArray<string>;
    /// <summary>The declarations of a unit, one for each line (CR LF), empty for an unknown unit</summary>
    function Declarations(const AUnitName: string): string;
    /// <summary>
    ///   Marks every function as not yet registered by the compiler: only the units that a script
    ///   uses are given to the interpreter (the compiler marks them again)
    /// </summary>
    procedure Reset;
    /// <summary>Gives the declarations of a unit to the compiler; false if the unit is not registered</summary>
    function RegisterCompiler(const AUnitName: string; const ACompiler: TPSPascalCompiler): Boolean;
    /// <summary>
    ///   Gives the routines of a unit to the interpreter, those that the compiler has registered
    ///   in the last compilation; false if the unit is not registered
    /// </summary>
    function RegisterExecutor(const AUnitName: string; const AExecutor: TPSExec): Boolean;
    /// <summary>The same as RegisterExecutor for every unit, SYSTEM included (the unit "all")</summary>
    procedure RegisterExecutorForAll(const AExecutor: TPSExec);
  end;

implementation

end.
