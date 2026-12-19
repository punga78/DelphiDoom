{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptConstantTable                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptConstantTable.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>Where a provider writes the constants that every script can read</summary>
  IScriptConstantTable = interface
    ['{A4C7E2B9-6D13-4F58-9B0A-1E85D3C672F4}']
    /// <summary>A constant of the script type integer</summary>
    procedure AddInteger(const AName: string; const AValue: Integer);
    /// <summary>A constant of the script type longword</summary>
    procedure AddLongWord(const AName: string; const AValue: Cardinal);
    /// <summary>
    ///   A constant of the script type extended. The value is an Extended: a Double would round
    ///   the constants of the tables (D_PI) and the compiled scripts would change
    /// </summary>
    procedure AddExtended(const AName: string; const AValue: Extended);
  end;

implementation

end.
