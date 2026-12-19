{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ActorPhysics.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The motion functions of kd_play.c that the actors call</summary>
  IKeenActorPhysics = interface
    /// <summary>Clips the object against the walls of the map.</summary>
    ['{5E18B0C7-A2D4-4F93-B761-0C8D3A94F5E2}']
    procedure ClipToWalls(AObject: PKeenObject);
    /// <summary>Clips the pushing object against a solid sprite; the flag tells whether the push squishes.</summary>
    procedure ClipToSprite(APush, ASolid: PKeenObject; ASquish: Boolean);
    /// <summary>Clips the pushing object against the side of a solid sprite.</summary>
    procedure ClipToSpriteSide(APush, ASolid: PKeenObject);
    /// <summary>Switches the object to the given state.</summary>
    procedure NewState(AObject: PKeenObject; AState: Integer);
  end;

implementation

end.
