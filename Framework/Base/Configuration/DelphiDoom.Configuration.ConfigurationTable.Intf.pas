{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationTable                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationTable.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types, DelphiDoom.Configuration.ConfigurationItem.Intf;

type
  /// <summary>The rows of the options in the order of the file</summary>
  IConfigurationTable = interface
    /// <summary>
    /// The number of rows, groups included.
    /// </summary>
    ['{2E95A1C7-6D48-4B30-9F17-C85B3A04D2E9}']
    function Count: Integer;
    /// <summary>Raises EConfigurationException for a bad position</summary>
    function Item(AIndex: Integer): IConfigurationItem;
    /// <summary>The position of the first row with that name (any kind, case sensitive); -1</summary>
    function IndexOf(const AName: string): Integer;
    /// <summary>The first row with that name that is not a group; nil when there is none</summary>
    function FindValue(const AName: string): IConfigurationItem;
  end;

implementation

end.
