{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - the console variables the windows read and write  }
{                                                                              }
{  The part of cvarSystem and idCVar that ui\*.cpp of Doom 3 (id Software,     }
{  GPL v3) uses: find a variable by name, read and write its value as a        }
{  string, an integer, a float or a boolean.                                   }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Cvars.Intf;

interface

type
  /// <summary>
  ///   The console variables of the engine as the windows see them. A name that does not exist reads as
  ///   an empty string, 0 and false (what an <c>idCVar</c> that is not found would be, were it asked).
  /// </summary>
  IGuiCvars = interface
    ['{4C8E2B71-9D35-4F0A-B6E4-71A3D05C8F31}']
    /// <summary>cvarSystem->Find(name) &lt;&gt; NULL</summary>
    function Exists(const AName: AnsiString): Boolean;
    /// <summary>The value of the variable as text; an empty string if the variable does not exist.</summary>
    function GetString(const AName: AnsiString): AnsiString;
    /// <summary>idCVar::GetInteger: atoi of the value</summary>
    function GetInteger(const AName: AnsiString): Integer;
    /// <summary>idCVar::GetFloat: atof of the value, as a float</summary>
    function GetFloat(const AName: AnsiString): Single;
    /// <summary>idCVar::GetBool: the integer value is not zero</summary>
    function GetBool(const AName: AnsiString): Boolean;
    /// <summary>
    ///   Sets the value of the variable from text; the behaviour for a name that does not exist is left to
    ///   the implementation.
    /// </summary>
    procedure SetString(const AName, AValue: AnsiString);
    /// <summary>Sets the value of the variable from an integer.</summary>
    procedure SetInteger(const AName: AnsiString; const AValue: Integer);
    /// <summary>Sets the value of the variable from a float.</summary>
    procedure SetFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>Sets the value of the variable from a boolean (idCVar stores it as 0 or 1).</summary>
    procedure SetBool(const AName: AnsiString; const AValue: Boolean);
  end;

implementation

end.
