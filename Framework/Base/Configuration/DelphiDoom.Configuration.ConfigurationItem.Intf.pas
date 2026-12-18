{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationItem                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationItem.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types;

type
  /// <summary>
  ///   A row of the table of the options (a default_t of m_defs): its name, kind, who can change
  ///   it, the values it starts with and its variable.
  ///   A forced row (Force*: #CVARFORCE, the scripts) keeps the forced value in the variable and
  ///   is closed: the file, the console and a reset see and change the value it had before the
  ///   force, which is kept in the row as its default (that is what the old table did by moving
  ///   its pointer to its own default)
  /// </summary>
  IConfigurationItem = interface
    /// <summary>
    /// The option name as written in the file (lower case), or the group name for a group row.
    /// </summary>
    ['{B7D24F96-1E3C-4A05-A8F2-63C91D7E05B8}']
    function Name: string;
    /// <summary>
    /// What the row holds: a string, an integer, a boolean or a group.
    /// </summary>
    function Kind: TConfigurationItemKind;
    /// <summary>CONFIGURATION_SET_* flags; CONFIGURATION_SET_NEVER after a force</summary>
    function Setable: Byte;
    /// <summary>
    /// The values the row starts with and goes back to on a reset.
    /// </summary>
    function Defaults: TConfigurationDefaults;
    /// <summary>
    /// True after the first Force* call; such a row can no longer be changed.
    /// </summary>
    function IsForced: Boolean;
    /// <summary>The value seen by the file and the console (before a force: the variable)</summary>
    function GetInteger: Integer;
    /// <summary>
    /// Sets the value seen by file and console: the variable, or the stored default when forced.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not an integer.</exception>
    procedure SetInteger(AValue: Integer);
    /// <summary>
    /// Reads the boolean seen by file and console (the variable, or the stored default when forced).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a boolean.</exception>
    function GetBoolean: Boolean;
    /// <summary>
    /// Sets the boolean seen by file and console (the variable, or the stored default when forced).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a boolean.</exception>
    procedure SetBoolean(AValue: Boolean);
    /// <summary>
    /// Reads the string seen by file and console (the variable, or the stored default when forced).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a string.</exception>
    function GetString: string;
    /// <summary>
    /// Sets the string seen by file and console (the variable, or the stored default when forced).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a string.</exception>
    procedure SetString(const AValue: string);
    /// <summary>The value of the variable itself (after a force: the forced value)</summary>
    function ActualInteger: Integer;
    /// <summary>
    /// Reads the boolean variable itself, so after a force the forced value.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a boolean.</exception>
    function ActualBoolean: Boolean;
    /// <summary>
    /// Reads the string variable itself, so after a force the forced value.
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a string.</exception>
    function ActualString: string;
    /// <summary>The value takes the default of the row; nothing for a group</summary>
    procedure ResetToDefault;
    /// <summary>
    ///   The first force closes the row and moves its value to its default; the next ones
    ///   only write the variable. Raises EConfigurationException for a row of another kind
    /// </summary>
    procedure ForceInteger(AValue: Integer);
    /// <summary>
    /// Forces the boolean variable to AValue and closes the row (Setable becomes NEVER).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a boolean.</exception>
    procedure ForceBoolean(AValue: Boolean);
    /// <summary>
    /// Forces the string variable to AValue and closes the row (Setable becomes NEVER).
    /// </summary>
    /// <exception cref="EConfigurationException">The row is not a string.</exception>
    procedure ForceString(const AValue: string);
  end;

implementation

end.
