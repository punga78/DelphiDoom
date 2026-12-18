{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationWriter                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationWriter.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types;

type
  /// <summary>Collects the lines of a configuration file to write</summary>
  IConfigurationWriter = interface
    ['{F2B96E40-5D13-4A87-9C0E-1A3D75B8C264}']
    /// <summary>A blank line and "[AName]"</summary>
    procedure AddGroup(const AName: string);
    /// <summary>"AName=AValue"</summary>
    procedure AddValue(const AName, AValue: string);
    /// <summary>The header and what was added, one string per line</summary>
    function Lines: TArray<string>;
  end;

implementation

end.
