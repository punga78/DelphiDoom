{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - what a driver answers (contract)               }
{                                                                              }
{  The values that the GL functions that answer give back (glGetError,         }
{  glGetIntegerv, glGetString, glGenTextures) when there is no context: the    }
{  recording device asks them here, so that a test or a parity scenario        }
{  decides them. Written for the repository.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlDriverAnswers.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The answers of a driver without a context, one call for every call of the backend (slice 4 of
  ///   docs\DOOM3_BACKEND_ARB2.md: the loading of the ARB programs and the uploads of the images)
  /// </summary>
  ID3GlDriverAnswers = interface
    ['{9D4E2A61-7B3C-4E58-A1F6-2C80B7D5E913}']
    /// <summary>The value of the next glGetError</summary>
    function NextError: Cardinal;
    /// <summary>The value of the next glGetIntegerv of the name (the backend asks one integer)</summary>
    function NextInteger(const AName: Cardinal): Integer;
    /// <summary>The text of the next glGetString of the name</summary>
    function NextString(const AName: Cardinal): AnsiString;
    /// <summary>The name that the next glGenTextures gives to a texture</summary>
    function NextTexture: Cardinal;
  end;

implementation

end.
