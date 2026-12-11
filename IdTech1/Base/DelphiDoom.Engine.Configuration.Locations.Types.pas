{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - types of the variables that depend on the renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Locations.Types;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>The variable of one row of the table of the options that has none in m_defs</summary>
  TEngineConfigurationLocation = record
    /// <summary>The name of the row, as written in the table defaults of m_defs</summary>
    Name: string;
    /// <summary>The variable that the row reads and writes, of the type that the row declares</summary>
    Location: Pointer;
  end;

  /// <summary>A row without a variable, or a variable without a row to take it</summary>
  EEngineConfigurationException = class(Exception);

implementation

end.
