{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationResetSink                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationResetSink.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types, DelphiDoom.Configuration.ConfigurationItem.Intf;

type
  /// <summary>
  ///   What the caller of IConfigurationTableStore.Reset does when a row is reset: the messages
  ///   and the console stay in the engine
  /// </summary>
  IConfigurationResetSink = interface
    ['{6A0E3B57-C819-4D2F-9E64-B13F70A82DC5}']
    /// <summary>The row took its default (the caller shows the new value)</summary>
    procedure ValueReset(const AName, ALowerName: string);
    /// <summary>True when the console has a command with that name</summary>
    function HasCommand(const ALowerName: string): Boolean;
    /// <summary>
    ///   The row can not be changed but has a command: the caller runs the command with the
    ///   default of the row
    /// </summary>
    procedure CommandReset(const AName, ALowerName: string; const AItem: IConfigurationItem);
  end;

implementation

end.
