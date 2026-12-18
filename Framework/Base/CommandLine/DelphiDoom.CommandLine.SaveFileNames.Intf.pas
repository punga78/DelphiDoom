{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - ISaveFileNames                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.SaveFileNames.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

type
  /// <summary>
  ///   Where the files of the engine that are not in the folder of the program go: the same
  ///   name, or the name inside the working folder of the CD-ROM when the program runs from
  ///   a CD-ROM or with -cdrom
  /// </summary>
  ISaveFileNames = interface
    ['{C3E75B90-1A4D-4F28-9D61-0B7E5A82F1C4}']
    /// <summary>True when the files go to the working folder of the CD-ROM</summary>
    function IsCdRomMode: Boolean;
    /// <summary>The name in the working folder of the CD-ROM, or the name itself</summary>
    function ResolveName(const AFileName: string): string;
  end;

implementation

end.
