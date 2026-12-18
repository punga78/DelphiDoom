{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - IConfigurationDocument                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.ConfigurationDocument.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types;

type
  /// <summary>
  ///   A configuration file that was read: the first line (the header with the version of the
  ///   engine that wrote it) and the lines after it, each "name=value", "[group]" or empty
  /// </summary>
  IConfigurationDocument = interface
    /// <summary>
    /// Returns the header line (the first line of the file).
    /// </summary>
    ['{8A5D1C37-0E92-4B6F-B3A8-7C4F29E1D058}']
    function GetHeader: string;
    /// <summary>
    /// Returns the number of lines after the header.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// The first line of the file, e.g. "[Delphi Doom ver 2.07]"; empty for an empty file.
    /// </summary>
    property Header: string read GetHeader;
    /// <summary>The lines after the header</summary>
    property Count: Integer read GetCount;
    /// <summary>
    ///   The name of the line AIndex in lower case; empty for a line with no "="
    ///   (a group, a blank line, a comment). Raises EConfigurationException for a bad position
    /// </summary>
    function NameAt(AIndex: Integer): string;
    /// <summary>
    ///   The value of the first line with that name (case insensitive); empty when there is none.
    ///   Like the old reader: when a name repeats, every repeat gets the first value
    /// </summary>
    function ValueOf(const AName: string): string;
  end;

implementation

end.
