{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the hud drawn after every frame            }
{                                                                              }
{  Port of Doom 3 (id Software): idGameLocal::Draw (game\Game_local.cpp) as    }
{  the session calls it after a frame (idSessionLocal::UpdateScreen): the view }
{  of the local player and its hud (idPlayerView::RenderPlayerView, the        }
{  DrawHUD of SingleView). There is no scene to render: only the hud is drawn. }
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
unit DelphiDoom.D3Game.PlayerHudRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   Runs a frame of the game and then draws the hud of the local player, as the screen update of the session does
  ///   in the original after each frame (here one draw for each frame of the game). A player without a hud draws
  ///   nothing. The inner runner is kept; the game is not owned and must outlive the runner
  /// </summary>
  TD3PlayerHudRunner = class(TInterfacedObject, ID3GameRunner)
  strict private
    FInner: ID3GameRunner;
    FGame: TD3GameLocal;
  public
    /// <summary>EArgumentNilException when the runner or the game are nil</summary>
    constructor Create(const AInner: ID3GameRunner; const AGame: TD3GameLocal);
    /// <summary>The frame of the inner runner, then idGameLocal::Draw of the local player</summary>
    procedure RunFrame(const ATicNumber: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

{ TD3PlayerHudRunner }

constructor TD3PlayerHudRunner.Create(const AInner: ID3GameRunner; const AGame: TD3GameLocal);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FInner := AInner;
  FGame := AGame;
end;

procedure TD3PlayerHudRunner.RunFrame(const ATicNumber: Integer);
var
  LEntity: TD3Entity;
begin
  FInner.RunFrame(ATicNumber);
  // idGameLocal::Draw: nothing without a player
  LEntity := FGame.GetLocalPlayer;
  if LEntity is TD3Player then
    TD3Player(LEntity).DrawHud;
end;

end.
