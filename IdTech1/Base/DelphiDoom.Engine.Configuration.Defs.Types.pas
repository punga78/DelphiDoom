{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rows of the table of the options (m_defs)         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Defs.Types;

{$I Doom32.inc}

interface

const
  DFS_NEVER = 0;
  DFS_SINGLEPLAYER = 1;
  DFS_NETWORK = 2;
  DFS_ALWAYS = 3;

type
  /// <summary>The kind of a row of the table of the options</summary>
  ttype_t = (tString, tInteger, tBoolean, tGroup); // stile-ok: S06 historical name, shared with the original project

  /// <summary>
  ///   A row of the table of the options (issue #273): the variable is a typed pointer, one field for each kind,
  ///   instead of the untyped location of the old table. m_defs is compiled with {$T+}, so the compiler refuses a
  ///   variable of another type (a byte in integerlocation was the defect of usegamma, issue #266);
  ///   TEngineConfigurationRows refuses a row whose field is not the one of its kind
  /// </summary>
  /// <remarks>
  ///   A row that is not a group and has no field set takes its variable from the renderer of the program
  ///   (IEngineConfigurationLocations, issue #252)
  /// </remarks>
  default_t = record // stile-ok: S06 historical name, shared with the original project
    name: string;
    /// <summary>The variable of a row of kind tInteger</summary>
    integerlocation: PInteger;
    /// <summary>
    ///   The variable of a row of kind tInteger that is a Cardinal (lightboostfactor): read and written as an
    ///   integer of the same size, as the old table did
    /// </summary>
    cardinallocation: PCardinal;
    /// <summary>The variable of a row of kind tBoolean</summary>
    booleanlocation: PBoolean;
    /// <summary>The variable of a row of kind tString</summary>
    stringlocation: PString;
    setable: byte;
    defaultsvalue: string;
    defaultivalue: integer;
    defaultbvalue: boolean;
    _type: ttype_t;
  end;
  Pdefault_t = ^default_t; // stile-ok: S06 historical name, shared with the original project

  /// <summary>
  ///   A key that only one game has (Radix: afterburner, plasma bomb): an integer row after the rows of m_defs
  /// </summary>
  TEngineConfigurationExtraKey = record
    /// <summary>The name of the key in the file</summary>
    Name: string;
    /// <summary>The integer variable of the key</summary>
    Location: PInteger;
    /// <summary>The value it starts with</summary>
    DefaultValue: Integer;
  end;

implementation

end.
