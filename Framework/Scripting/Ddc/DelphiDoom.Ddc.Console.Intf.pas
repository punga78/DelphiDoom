{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the console of the command line compiler                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.Console.Intf;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

type
  /// <summary>The screen and the keyboard of the command line compiler.</summary>
  IDdcConsole = interface
    ['{C3A91F5E-2D47-4B0A-8E6C-1F7B94D2A368}']
    /// <summary>Writes a line.</summary>
    procedure WriteLine(const AText: string);
    /// <summary>Returns when a key is pressed.</summary>
    procedure WaitForKey;
  end;

implementation

end.
