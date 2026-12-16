{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the contract of the DDTABLES tool         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataTool.Intf;

{$I DelphiDoom.TableExport.inc}

interface

type
  /// <summary>
  ///   Writes the tables of the engine as a DDTABLES file and checks them against one (issue #272,
  ///   slice 2 of docs\TABELLE_INFO.md)
  /// </summary>
  IExportDataTool = interface
    ['{A4F1C7E8-92D3-4B56-8E0A-17B3D6C25F49}']
    /// <summary>Writes the tables to the file; the answer says what was written</summary>
    function SaveTables(const AFileName: string): string;
    /// <summary>
    ///   True if the tables are what the file says and every state with an action gives the name
    ///   of the action; otherwise ADifference names the first difference (a missing or invalid file
    ///   is a difference too)
    /// </summary>
    function CheckTables(const AFileName: string; out ADifference: string): Boolean;
  end;

implementation

end.
