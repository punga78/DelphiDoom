{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the periodic movers                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.cpp (CLASS_DECLARATION lines).     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Mover.Periodic.Classes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.GravityCVar.Intf;

type
  /// <summary>The declaration of the periodic movers</summary>
  TD3MoverPeriodicClasses = class
  public
    /// <summary>
    ///   Declares <c>idMover_Periodic</c>, <c>idRotater</c>, <c>idBobber</c>, <c>idPendulum</c> and <c>idRiser</c>.
    ///   They are not in <c>TD3WorldClasses</c>, so that the numbers of the types of the golden files stay: call it
    ///   after that and before <c>TD3ClassSystem.Init</c>. <c>AGravity</c> may be nil.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Mover.Periodic,
  DelphiDoom.D3Game.Mover.Rotater, DelphiDoom.D3Game.Mover.Bobber, DelphiDoom.D3Game.Mover.Pendulum,
  DelphiDoom.D3Game.Mover.Riser;

const
  SPeriodicClass = 'idMover_Periodic';

class procedure TD3MoverPeriodicClasses.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal; const AGravity: ID3GravityCVar);
var
  LGame: TD3GameLocal;
  LGravity: ID3GravityCVar;
begin
  LGame := AGame;
  LGravity := AGravity;
  TD3MoverPeriodic.DeclareEvents(AClasses.Declare(SPeriodicClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3MoverPeriodic.Create(LGame, LGame);
    end, TD3MoverPeriodic.SpawnClass), ARegistry);

  TD3Rotater.DeclareEvents(AClasses.Declare('idRotater', SPeriodicClass,
    function: TD3Class
    begin
      Result := TD3Rotater.Create(LGame, LGame);
    end, TD3Rotater.SpawnClass), AEvents);
  AClasses.Declare('idBobber', SPeriodicClass,
    function: TD3Class
    begin
      Result := TD3Bobber.Create(LGame, LGame);
    end, TD3Bobber.SpawnClass);
  AClasses.Declare('idPendulum', SPeriodicClass,
    function: TD3Class
    begin
      Result := TD3Pendulum.Create(LGame, LGame, LGravity);
    end, TD3Pendulum.SpawnClass);
  TD3Riser.DeclareEvents(AClasses.Declare('idRiser', SPeriodicClass,
    function: TD3Class
    begin
      Result := TD3Riser.Create(LGame, LGame);
    end, TD3Riser.SpawnClass), AEvents);
end;

end.
