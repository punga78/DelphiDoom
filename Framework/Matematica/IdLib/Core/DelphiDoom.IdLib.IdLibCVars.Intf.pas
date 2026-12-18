{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib core - IIdLibCVars                                        }
{                                                                              }
{  Replaces the singletons idLib::common and idLib::fileSystem of Doom 3       }
{  (idlib\Lib.h): a class that needs them gets them from its constructor.      }
{  Port of idLib (id Software, Doom 3, GPL v3), see README.md of Framework\Matematica\IdLib. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later; the      }
{  parts derived from Doom 3 are GPL v3 with the additional terms of id.       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.IdLib.IdLibCVars.Intf;

{$I DelphiDoom.IdLib.Core.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The console variables, as far as idLib needs them (idCVarSystem::GetCVarString)</summary>
  IIdLibCVars = interface
    /// <summary>
    /// Returns the string value of a console variable, as idCVarSystem::GetCVarString does.
    /// </summary>
    /// <param name="AName">The variable name.</param>
    /// <returns>The current value, or an empty string when the variable is unknown.</returns>
    ['{0B6E6A1C-5C0F-4F5B-9E58-2A3D6E7C1F03}']
    function GetCVarString(const AName: AnsiString): AnsiString;
  end;

implementation

end.
