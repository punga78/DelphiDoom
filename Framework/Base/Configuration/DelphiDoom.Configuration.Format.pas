{******************************************************************************}
{                                                                              }
{  DelphiDoom: configuration library - the format of the file                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Configuration.Format;

{$I DelphiDoom.Configuration.inc}

interface

uses
  System.SysUtils, DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationWriter.Intf, DelphiDoom.Configuration.ConfigurationDocument.Intf;

type
  /// <summary>The format of the configuration file of the engine</summary>
  TConfigurationFormat = class(TInterfacedObject, IConfigurationFormat)
  private
    function VersionText(AVersionNumber: Integer): string;
  public
    /// <summary>
    /// Builds the header line, e.g. "[Delphi Doom ver 2.07]" for ('Delphi Doom', 207).
    /// </summary>
    function FormatHeader(const AApplicationTitle: string; AVersionNumber: Integer): string;
    /// <summary>
    /// True when AHeader contains "ver M.NN" for any version from the oldest supported (1.10)
    /// up to ACurrentVersion + 1, so a file written by the next build is still read.
    /// </summary>
    function AcceptsHeader(const AHeader: string; ACurrentVersion: Integer): Boolean;
    /// <summary>
    /// Wraps the lines of a file (first line is the header) in a document.
    /// </summary>
    function Parse(const ALines: TArray<string>): IConfigurationDocument;
    /// <summary>
    /// Creates a writer whose first line is AHeader.
    /// </summary>
    function CreateWriter(const AHeader: string): IConfigurationWriter;
    /// <summary>
    /// Parses a value as an integer; see IConfigurationFormat.ParseInteger for the accepted syntaxes.
    /// Text that is not a number gives 0.
    /// </summary>
    function ParseInteger(const AText: string): Integer;
    /// <summary>
    /// True when the value parses to a non-zero number; anything unreadable is False.
    /// </summary>
    function ParseBoolean(const AText: string): Boolean;
    /// <summary>
    /// Writes an integer in plain decimal.
    /// </summary>
    function FormatInteger(AValue: Integer): string;
    /// <summary>
    /// Writes a boolean as "1" or "0".
    /// </summary>
    function FormatBoolean(AValue: Boolean): string;
  end;

implementation

uses
  DelphiDoom.Configuration.Types, DelphiDoom.Configuration.Document,
  DelphiDoom.Configuration.Writer, DelphiDoom.Configuration.Values;

{ TConfigurationFormat }

function TConfigurationFormat.VersionText(AVersionNumber: Integer): string;
begin
  Result := Format('ver %d.%.2d', [AVersionNumber div 100, AVersionNumber mod 100]);
end;

function TConfigurationFormat.FormatHeader(const AApplicationTitle: string;
  AVersionNumber: Integer): string;
begin
  Result := '[' + AApplicationTitle + ' ' + VersionText(AVersionNumber) + ']';
end;

function TConfigurationFormat.AcceptsHeader(const AHeader: string; ACurrentVersion: Integer): Boolean;
var
  LVersion: Integer;
begin
  // a file written by the next build of the engine is read too
  for LVersion := ACurrentVersion + 1 downto CONFIGURATION_OLDEST_VERSION do
    if Pos(VersionText(LVersion), AHeader) > 0 then
      Exit(True);
  Result := False;
end;

function TConfigurationFormat.Parse(const ALines: TArray<string>): IConfigurationDocument;
begin
  Result := TConfigurationDocument.Create(ALines);
end;

function TConfigurationFormat.CreateWriter(const AHeader: string): IConfigurationWriter;
begin
  Result := TConfigurationWriter.Create(AHeader);
end;

function TConfigurationFormat.ParseInteger(const AText: string): Integer;
begin
  Result := TConfigurationValues.ParseInteger(AText);
end;

function TConfigurationFormat.ParseBoolean(const AText: string): Boolean;
begin
  Result := TConfigurationValues.ParseBoolean(AText);
end;

function TConfigurationFormat.FormatInteger(AValue: Integer): string;
begin
  Result := TConfigurationValues.FormatInteger(AValue);
end;

function TConfigurationFormat.FormatBoolean(AValue: Boolean): string;
begin
  Result := TConfigurationValues.FormatBoolean(AValue);
end;

end.
