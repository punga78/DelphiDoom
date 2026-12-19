{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of r_main for the per-game OpenGL scene tests         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Base\r_main.pas in DelphiDoom.Tests.OpenGl.<Game> only: the player of the view, the camera of the frame and the options of the view.
unit r_main;

interface

uses
  d_player,
  m_fixed,
  tables;

var
  zaxisshift: boolean = true;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererMain = class sealed
  public
    // writable typed constants: initialized data, as the former variables
{$WRITEABLECONST ON}
    const
      monitor_relative_aspect: Double = 1.0;
      // issue #277: a class member as in the real unit (the shim keeps its default 10)
      screenblocks: integer = 10;
{$WRITEABLECONST OFF}
    class var
      viewplayer: Pplayer_t;
      centery: integer;
      viewx: fixed_t;
      viewy: fixed_t;
      viewz: fixed_t;
      viewangle: angle_t;
  end;

implementation

end.