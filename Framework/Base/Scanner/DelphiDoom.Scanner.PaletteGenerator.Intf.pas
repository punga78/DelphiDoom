{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IPaletteGenerator                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.PaletteGenerator.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>What #CREATEPALETTE needs from the engine</summary>
  IPaletteGenerator = interface
    /// <summary>
    /// Makes the palettes asked by a #CREATEPALETTE line.
    /// </summary>
    /// <param name="AArgument">The text after the keyword.</param>
    ['{B58E0A73-92D1-4C6F-8F34-D7A1C60E5B28}']
    procedure Generate(const AArgument: string);
  end;

implementation

end.
