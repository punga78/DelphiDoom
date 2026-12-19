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
unit DelphiDoom.Greed.SettingsStore.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Save.Intf, DelphiDoom.Greed.Save.Types,
  DelphiDoom.Greed.Settings.Intf;

type
  /// <summary>Where the file of the settings is: loaded at the start and saved when the game closes</summary>
  IGreedSettingsStore = interface
    ['{F83A2C61-5E94-4B07-A1D5-C0792B6E48F3}']
    /// <summary>
    ///   M_LoadDefaults: the defaults, then the file if it exists. True if the file had lines. The command line
    ///   game (0 for none) is applied after the episode of the file
    /// </summary>
    function Load(const ASettings: IGreedSettings; ACommandLineGame: Integer): Boolean;
    /// <summary>M_SaveDefaults</summary>
    procedure Save(const ASettings: IGreedSettings);
  end;

implementation

end.
