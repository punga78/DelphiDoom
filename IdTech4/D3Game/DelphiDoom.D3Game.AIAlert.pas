{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the alert of the AIs                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (idGameLocal::AlertAI,    }
{  GetAlertEntity, lastAIAlertEntity and lastAIAlertTime, cleared by MapClear  }
{  and InitFromNewMap).                                                        }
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
unit DelphiDoom.D3Game.AIAlert;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   lastAIAlertEntity and lastAIAlertTime of idGameLocal: the game keeps one and answers ID3AIAlerts with it. The
  ///   entity is an idEntityPtr (nil once it is gone).
  /// </summary>
  TD3AIAlert = class
  strict private
    FEntity: TD3EntityPtr;
    FTime: Integer;
  public
    /// <summary>idGameLocal::AlertAI: an actor (an idActor or the player) is heard until the next frame</summary>
    procedure Alert(const AGame: ID3EntityGame; const AEntity: TD3Entity);
    /// <summary>idGameLocal::GetAlertEntity</summary>
    function AlertEntity(const AGame: ID3EntityGame): TD3Entity;
    /// <summary>lastAIAlertEntity = NULL, lastAIAlertTime = 0 (MapClear, InitFromNewMap)</summary>
    procedure Clear;
    /// <summary>IsType( idActor::Type ): an actor of the port or the player</summary>
    class function IsActor(const AEntity: TObject): Boolean; static;
    /// <summary>gameLocal.AlertAI( entity ) asked by an entity: nothing in a game without ID3AIAlerts</summary>
    class procedure Notify(const AGame: ID3EntityGame; const AEntity: TD3Entity); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.AIAlert.Intf;

procedure TD3AIAlert.Alert(const AGame: ID3EntityGame; const AEntity: TD3Entity);
begin
  if Assigned(AEntity) and IsActor(AEntity) then
  begin
    // alert them for the next frame
    FTime := AGame.GetTime + AGame.GetMsec;
    FEntity := TD3EntityPtr.Make(AGame, AEntity);
  end;
end;

function TD3AIAlert.AlertEntity(const AGame: ID3EntityGame): TD3Entity;
begin
  if FTime >= AGame.GetTime then
    Exit(FEntity.GetEntity(AGame));
  Result := nil;
end;

procedure TD3AIAlert.Clear;
begin
  FEntity := Default(TD3EntityPtr);
  FTime := 0;
end;

class procedure TD3AIAlert.Notify(const AGame: ID3EntityGame; const AEntity: TD3Entity);
var
  LAlerts: ID3AIAlerts;
begin
  if Supports(AGame, ID3AIAlerts, LAlerts) then
    LAlerts.AlertAI(AEntity);
end;

class function TD3AIAlert.IsActor(const AEntity: TObject): Boolean;
begin
  Result := (AEntity is TD3Entity) and TD3Entity(AEntity).IsActor;
end;

end.
