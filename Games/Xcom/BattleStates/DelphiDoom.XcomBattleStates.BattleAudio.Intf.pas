{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - the screens that the          }
{  battlescape opens (the "new XState(...)" of BattlescapeState and of         }
{  BattlescapeGame) and the sounds of the battle Derived from OpenXcom (the    }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.BattleAudio.Intf;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  DelphiDoom.XcomEngine.State, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.Action;

type
  /// <summary>
  ///   The sounds of the battle (Mod::getSoundByDepth()->play(-1, Map::getSoundAngle(position))). The program gives
  ///   the mixer; nil plays nothing
  /// </summary>
  IXcomBattleAudio = interface
    ['{3C71D9A4-5E20-4B86-9F13-176000000404}']
    /// <summary>Plays a sound of the battle on a free channel, panned by the angle (280 left, 360 middle, 440 right)</summary>
    procedure PlaySound(ADepth, ASound, AAngle: Integer);
    /// <summary>Sound::loop: the ambience of the battle on the reserved channel, until StopAmbience</summary>
    procedure LoopAmbience(ADepth, ASound: Integer);
    /// <summary>Sound::stopLoop</summary>
    procedure StopAmbience;
  end;

implementation

end.
