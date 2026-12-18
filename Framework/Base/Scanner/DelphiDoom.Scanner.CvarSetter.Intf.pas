{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - ICvarSetter                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.CvarSetter.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>What #CVARFORCE needs from the engine: to force the value of a console variable</summary>
  ICvarSetter = interface
    ['{7D3C95E0-1A4B-48F2-B6D9-0E58C2A7F143}']
    /// <summary>The meaning of a text as a boolean, ADefault if it is not one</summary>
    function EvaluateBoolean(const AText: string; ADefault: Boolean): Boolean;
    /// <summary>Each Try gives false if the variable is not of that type</summary>
    function TrySetBoolean(const AName: string; AValue: Boolean): Boolean;
    /// <summary>
    /// Sets an integer cvar.
    /// </summary>
    /// <returns>False if the cvar does not exist or is not an integer.</returns>
    function TrySetInteger(const AName: string; AValue: Integer): Boolean;
    /// <summary>
    /// Sets a string cvar.
    /// </summary>
    /// <returns>False if the cvar does not exist or is not a string.</returns>
    function TrySetString(const AName: string; const AValue: string): Boolean;
  end;

implementation

end.
