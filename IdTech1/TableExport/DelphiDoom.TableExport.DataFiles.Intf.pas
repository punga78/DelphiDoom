{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the contract of the DDTABLES files        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataFiles.Intf;

{$I DelphiDoom.TableExport.inc}

interface

type
  /// <summary>The disk, for the DDTABLES tool: the files of the tables (UTF-8 text)</summary>
  IExportDataFiles = interface
    ['{6E2B9D14-3C85-4A70-B1F7-52D80A4E9C36}']
    /// <summary>True if the file is there</summary>
    function Exists(const AFileName: string): Boolean;
    /// <summary>The whole text of the file</summary>
    function ReadText(const AFileName: string): string;
    /// <summary>Writes the text to the file, replacing it</summary>
    procedure WriteText(const AFileName, AText: string);
  end;

implementation

end.
