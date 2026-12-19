{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the contracts of the settings                    }
{  Port of xGreed (Jim Valavanis): m_defs.pas                                   }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Settings.Types;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Save.Intf, DelphiDoom.Greed.Save.Types;

type
  /// <summary>The kind of a setting of the file (ttype_t): boolean settings are written as 0 and 1</summary>
  TGreedSettingKind = (gskString, gskBoolean, gskInteger);

implementation

end.
