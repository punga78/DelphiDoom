{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - what the New Battle screen asks of the      }
{  program: the battle it has set up, the equipment of the craft and where     }
{  its choices are kept Derived from OpenXcom (the OpenXcom Developers),       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.NewBattleStore.Intf;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.Ufo,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomSave.AlienBase;

type
  /// <summary>battle.cfg of the user folder of the master mod: the choices of the last New Battle and its base</summary>
  IXcomNewBattleStore = interface
    ['{B2A74E19-6C05-4D83-9E1F-176000000302}']
    /// <summary>The document of the file; nil when there is none or it cannot be read</summary>
    function Load: IYamlNode;
    /// <summary>Saves the new battle settings.</summary>
    procedure Save(const ADocument: IYamlNode);
  end;

implementation

end.
