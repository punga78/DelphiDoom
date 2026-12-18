{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - contracts                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.Intf;

{$I DelphiDoom.Configuration.inc}

interface

uses
  DelphiDoom.Configuration.Types, DelphiDoom.Configuration.ConfigurationWriter.Intf,
  DelphiDoom.Configuration.ConfigurationDocument.Intf;

type
  /// <summary>
  ///   How the engine writes and reads its configuration file: the header with the version,
  ///   which versions are accepted, and the values of the lines
  /// </summary>
  IConfigurationFormat = interface
    ['{19E3C8A2-6B74-4D05-8F91-C0A5B2D7E683}']
    /// <summary>'[Delphi Doom ver 2.07]' for ('Delphi Doom', 207)</summary>
    function FormatHeader(const AApplicationTitle: string; AVersionNumber: Integer): string;
    /// <summary>
    ///   True when the header says a version of the engine up to the next one after
    ///   ACurrentVersion (a configuration written by a newer build is still read) and no older than 1.10
    /// </summary>
    function AcceptsHeader(const AHeader: string; ACurrentVersion: Integer): Boolean;
    /// <summary>
    /// Wraps the lines of a file, the first being the header, in a document.
    /// </summary>
    /// <param name="ALines">The whole file, one string per line.</param>
    function Parse(const ALines: TArray<string>): IConfigurationDocument;
    /// <summary>
    /// Creates a writer whose first line is AHeader.
    /// </summary>
    function CreateWriter(const AHeader: string): IConfigurationWriter;
    /// <summary>
    ///   The number of a value: decimal, hexadecimal (0x, $) or with #; a character in quotes
    ///   ('a' or "a") or a lone character that is not a digit gives its code; else 0
    /// </summary>
    function ParseInteger(const AText: string): Integer;
    /// <summary>
    /// True when the text parses to a non-zero number; unreadable text is False.
    /// </summary>
    function ParseBoolean(const AText: string): Boolean;
    /// <summary>
    /// Writes AValue in plain decimal.
    /// </summary>
    function FormatInteger(AValue: Integer): string;
    /// <summary>
    /// Writes AValue as "1" or "0".
    /// </summary>
    function FormatBoolean(AValue: Boolean): string;
  end;

implementation

end.
