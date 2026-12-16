{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the disk for the DDTABLES files                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.DataFiles;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.DataFiles.Intf;

type
  /// <summary>The DDTABLES files on disk: UTF-8 without a byte order mark</summary>
  TEngineExportDataFiles = class(TInterfacedObject, IExportDataFiles)
  public
    /// <summary>True if the file is there</summary>
    function Exists(const AFileName: string): Boolean;
    /// <summary>The whole text of the file, read as UTF-8</summary>
    function ReadText(const AFileName: string): string;
    /// <summary>Writes the text as UTF-8 without a byte order mark</summary>
    procedure WriteText(const AFileName, AText: string);
  end;

implementation

uses
  System.SysUtils,
  System.IOUtils;

{ TEngineExportDataFiles }

function TEngineExportDataFiles.Exists(const AFileName: string): Boolean;
begin
  Result := TFile.Exists(AFileName);
end;

function TEngineExportDataFiles.ReadText(const AFileName: string): string;
begin
  Result := TFile.ReadAllText(AFileName, TEncoding.UTF8);
end;

procedure TEngineExportDataFiles.WriteText(const AFileName, AText: string);
begin
  // GetBytes writes no byte order mark, WriteAllText with TEncoding.UTF8 would
  TFile.WriteAllBytes(AFileName, TEncoding.UTF8.GetBytes(AText));
end;

end.
