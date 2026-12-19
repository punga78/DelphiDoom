{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.RefreshTiming.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>
  ///   "lasttimecount = TimeCount" of kd_play.c: the game tells the refresh manager not to count as tics of the
  ///   next frame the time that went by in a window or in a fade
  /// </summary>
  IKeenRefreshTiming = interface
    /// <summary>Resets the refresh timing counters.</summary>
    ['{D5E81C3A-4F70-4B26-9A1D-8C2B0E63F7A5}']
    procedure ResetTiming;
  end;

implementation

end.
