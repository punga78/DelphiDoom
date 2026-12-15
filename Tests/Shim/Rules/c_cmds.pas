{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of c_cmds for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real c_cmds in DelphiDoom.Tests.Rules only: the call that p_inter makes to run a console command (the real unit is the console).
{$I Doom32.inc}
unit c_cmds;

interface

type
  /// <summary>
  ///   The console commands of the real c_cmds that the rules call (issue #273: no free delegate any more).
  /// </summary>
  TConsoleCommandRoutines = class sealed
  public
    /// <summary>
    ///   Does nothing: the rule tests do not run console commands.
    /// </summary>
    class function C_ExecuteCmd(const AName: string): boolean; static;
  end;

implementation

class function TConsoleCommandRoutines.C_ExecuteCmd(const AName: string): boolean;
begin
  Result := False;
end;

end.