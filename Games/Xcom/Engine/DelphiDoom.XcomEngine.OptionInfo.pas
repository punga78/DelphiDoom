{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the description of an option              }
{  (OptionInfo) Derived from OpenXcom (the OpenXcom Developers), available     }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version; see Games\Xcom\Formats\README.md for the license of this     }
{  unit                                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.OptionInfo;

{$I DelphiDoom.XcomEngine.inc}

interface

type
  /// <summary>OptionType: how the value of an option is stored in options.cfg and shown in the screens</summary>
  TXcomOptionKind = (okBool, okInt, okKey, okString);

  /// <summary>
  ///   OptionInfo without the pointer to the value: the id written in options.cfg, the kind, the default, and the
  ///   language string of the description and of the category (empty for the options that no screen lists).
  ///   A key is the SDL 1.2 code of the key
  /// </summary>
  TXcomOptionInfo = record
    Id: string;
    Kind: TXcomOptionKind;
    /// <summary>The default of a bool (0 or 1), an int or a key</summary>
    DefaultValue: Integer;
    DefaultText: string;
    Description: string;
    Category: string;
  end;

implementation

end.