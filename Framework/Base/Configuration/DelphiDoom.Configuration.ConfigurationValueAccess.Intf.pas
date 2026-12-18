{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationValueAccess               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationValueAccess.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types;

type
  /// <summary>
  ///   How a row of the table reaches the variable it describes. The library does not know
  ///   where the variable is: the composition root (or an adapter of the engine) gives this
  ///   small object. Only the methods of the kind of the row are called
  /// </summary>
  IConfigurationValueAccess = interface
    /// <summary>
    /// Reads the integer variable of the row.
    /// </summary>
    ['{4C61B0E2-93A7-4F18-8D5C-2E7A90F3B416}']
    function GetInteger: Integer;
    /// <summary>
    /// Writes the integer variable of the row.
    /// </summary>
    procedure SetInteger(AValue: Integer);
    /// <summary>
    /// Reads the boolean variable of the row.
    /// </summary>
    function GetBoolean: Boolean;
    /// <summary>
    /// Writes the boolean variable of the row.
    /// </summary>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>
    /// Reads the string variable of the row.
    /// </summary>
    function GetString: string;
    /// <summary>
    /// Writes the string variable of the row.
    /// </summary>
    procedure SetString(const AValue: string);
  end;

implementation

end.
