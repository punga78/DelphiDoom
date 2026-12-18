{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib core - the services idLib asks of the engine              }
{                                                                              }
{  Replaces the singletons idLib::common and idLib::fileSystem of Doom 3       }
{  (idlib\Lib.h): a class that needs them gets them from its constructor.      }
{  Port of idLib (id Software, Doom 3, GPL v3), see README.md of Framework\Matematica\IdLib. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later; the      }
{  parts derived from Doom 3 are GPL v3 with the additional terms of id.       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.IdLib.Core.Intf;

{$I DelphiDoom.IdLib.Core.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Where idLib writes what <c>common->Printf</c>, <c>Warning</c> and <c>DWarning</c> printed.
  ///   Errors are not here: <c>common->Error</c> is an exception (EIdLibException). A class
  ///   that gets a nil log stays silent.
  /// </summary>
  IIdLibLog = interface
    /// <summary>
    /// Receives one line that idLib would have sent to common->Printf.
    /// Implementations decide where it goes (console, file, test buffer).
    /// </summary>
    /// <param name="AMessage">The text to print, without a trailing newline convention imposed by idLib.</param>
    ['{0B6E6A1C-5C0F-4F5B-9E58-2A3D6E7C1F01}']
    procedure Printf(const AMessage: string);
    /// <summary>
    /// Receives one warning that idLib would have sent to common->Warning.
    /// </summary>
    /// <param name="AMessage">The warning text.</param>
    procedure Warning(const AMessage: string);
  end;

implementation

end.
