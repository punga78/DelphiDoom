{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationTableStore                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationTableStore.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types, DelphiDoom.Configuration.ConfigurationWriter.Intf,
  DelphiDoom.Configuration.ConfigurationResetSink.Intf,
  DelphiDoom.Configuration.ConfigurationDocument.Intf;

type
  /// <summary>
  ///   What M_LoadDefaults, M_SaveDefaults and M_ForceDefault* did with the table: the steps
  ///   that do not depend on the engine (the file on disk, the command line, the messages and
  ///   the console stay with the caller)
  /// </summary>
  IConfigurationTableStore = interface
    ['{93F0C5D8-2A61-4E7B-B4C9-1D08E6A57F32}']
    /// <summary>Every row takes its default (the first step of M_LoadDefaults)</summary>
    procedure ResetAll;
    /// <summary>
    ///   Every line of the document whose name is a row (the first row with that name) gives
    ///   the row its value; lines with an unknown name and rows that are groups are skipped
    /// </summary>
    procedure Apply(const ADocument: IConfigurationDocument);
    /// <summary>Every row to the writer, in order: a group as a group, the others as values</summary>
    procedure Write(const AWriter: IConfigurationWriter);
    /// <summary>
    ///   Forces every row with that name (in lower case) and that kind; False if there is none
    /// </summary>
    function ForceInteger(const AName: string; AValue: Integer): Boolean;
    /// <summary>
    /// Forces every boolean row named AName (lower case).
    /// </summary>
    /// <returns>False when no boolean row has that name.</returns>
    function ForceBoolean(const AName: string; AValue: Boolean): Boolean;
    /// <summary>
    /// Forces every string row named AName (lower case).
    /// </summary>
    /// <returns>False when no string row has that name.</returns>
    function ForceString(const AName: string; const AValue: string): Boolean;
    /// <summary>The names of the rows that are not groups, in order</summary>
    function Names: TArray<string>;
    /// <summary>
    ///   M_SetDefault for one name (no mask): every row with the name in lower case that
    ///   ASetFlags allows to change takes its default (ASink.ValueReset); one that can not be
    ///   changed but has a command goes to ASink.CommandReset. A group with the name stops the
    ///   loop, as in the old code
    /// </summary>
    procedure Reset(const AName: string; ASetFlags: Byte; const ASink: IConfigurationResetSink);
  end;

implementation

end.
