{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the intro of mars_city1      }
{                                                                              }
{  Since the player has its box (idPhysics_Player), it touches at its first    }
{  think the trigger at the player start of mars_city1 (trigger_once_19: a     }
{  fade from black, then trigger_relay_21 starts startcamera1 1.5 s later), as  }
{  in the original: the intro cinematic runs for about 93 s with the player    }
{  frozen and hidden. The tests of the first seconds of the map that need the  }
{  player free cancel the delayed action of the relay after the first frame    }
{  (the map is spawned and the player thinks in the same frame: the trigger    }
{  cannot be disabled before).                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityIntro;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Doom3.Engine;

type
  /// <summary>The intro cinematic of mars_city1</summary>
  TD3MarsCityIntro = class sealed
  public
    /// <summary>The trigger at the player start (it removes itself when it fires)</summary>
    const TriggerName = 'trigger_once_19';
    /// <summary>The relay that starts the camera of the intro</summary>
    const RelayName = 'trigger_relay_21';
    /// <summary>
    ///   Runs the first frame (call it after <c>Init</c> with the map) and cancels the delayed action of the relay: the
    ///   camera of the intro never starts and the player stays free. What the trigger did at the first frame stays:
    ///   it removed itself, the fade to black (trigger_fade_3) and its other targets happened
    /// </summary>
    class procedure Cancel(const AEngine: TD3Engine); static;
  end;

implementation

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity;

class procedure TD3MarsCityIntro.Cancel(const AEngine: TD3Engine);
var
  LRelay: TD3Entity;
begin
  AEngine.RunFrame;
  Assert.IsNotNull(AEngine.Game, 'the game after the first frame');
  LRelay := AEngine.Game.Game.FindEntity(RelayName);
  Assert.IsNotNull(LRelay, RelayName);
  LRelay.CancelEvent(AEngine.Game.Game.GetEvents.TriggerAction);
end;

end.
