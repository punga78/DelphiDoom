{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the classes of the world that a save     }
{  game can hold                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WorldSaveClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.SaveClassTable;

type
  /// <summary>
  ///   The Save and Restore of the classes of the world that are ported so far (T16, slices 2a and 2b): idEntity,
  ///   idWorldspawn, idStaticEntity, the periodic movers (idMover_Periodic, idRotater, idBobber, idPendulum), idPlayer
  ///   and idPlayerStart. Every other class of the game is not registered: a save of a map that has one of them is an
  ///   error that names it.
  /// </summary>
  TD3WorldSaveClasses = class sealed
  public
    /// <summary>
    ///   Registers the classes in the table; a class that is not declared in its class system is skipped (a game may
    ///   leave a family of classes out)
    /// </summary>
    class procedure RegisterClasses(const ATable: TD3SaveClassTable); static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.StaticEntity,
  DelphiDoom.D3Game.Mover.Periodic, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.PlayerStart;

class procedure TD3WorldSaveClasses.RegisterClasses(const ATable: TD3SaveClassTable);

  procedure RegisterIfDeclared(const AClassName: AnsiString; const ASave: TD3SaveProc;
    const ARestore: TD3RestoreProc);
  begin
    if ATable.IsDeclared(AClassName) then
      ATable.RegisterClass(AClassName, ASave, ARestore);
  end;

begin
  RegisterIfDeclared('idEntity', TD3Entity.SaveClass, TD3Entity.RestoreClass);
  RegisterIfDeclared('idWorldspawn', nil, nil);
  RegisterIfDeclared('idStaticEntity', TD3StaticEntity.SaveClass, TD3StaticEntity.RestoreClass);
  RegisterIfDeclared('idMover_Periodic', TD3MoverPeriodic.SaveClass, TD3MoverPeriodic.RestoreClass);
  // the curves of these three are in the physics of idMover_Periodic: nothing of their own
  RegisterIfDeclared('idRotater', nil, nil);
  RegisterIfDeclared('idBobber', nil, nil);
  RegisterIfDeclared('idPendulum', nil, nil);
  // the player and where it starts (T23, slice 2b)
  RegisterIfDeclared('idPlayer', TD3Player.SaveClass, TD3Player.RestoreClass);
  RegisterIfDeclared('idPlayerStart', TD3PlayerStart.SaveClass, TD3PlayerStart.RestoreClass);
end;

end.
