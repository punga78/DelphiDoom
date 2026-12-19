{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the listener of the sound world           }
{                                                                              }
{  Port of Doom 3 (id Software): the call of gameSoundWorld->PlaceListener in  }
{  idPlayerView::SingleView (game\PlayerView.cpp): the view of the player, its }
{  entity number plus one and the time of the game. The view is the one the    }
{  player calculated for the tic (first person or the camera of a cinematic);  }
{  before the first one, the eye of the player (pm_normalviewheight).          }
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
unit DelphiDoom.D3Game.SoundListenerRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   Runs a frame of the game and then places the listener of the sound world where the local player sees from,
  ///   as the view of the player does in the original after the frame: without a player nothing is placed (the
  ///   sounds then do not end, as in the original before the first view). The inner runner and the world are kept;
  ///   the game is not owned and must outlive the runner
  /// </summary>
  TD3SoundListenerRunner = class(TInterfacedObject, ID3GameRunner)
  strict private
    FInner: ID3GameRunner;
    FWorld: ID3SoundWorld;
    FGame: TD3GameLocal;
  public
    /// <summary>The runner of the game, the sound world and the game whose player listens</summary>
    constructor Create(const AInner: ID3GameRunner; const AWorld: ID3SoundWorld; const AGame: TD3GameLocal);
    /// <summary>The frame of the inner runner, then <c>PlaceListener</c></summary>
    procedure RunFrame(const ATicNumber: Integer);
    /// <summary>idPlayerView::SingleView, the sound part: the listener at the view of the local player</summary>
    procedure PlaceListener;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

const
  // pm_normalviewheight: the eye above the origin of a player who stands
  D3_NORMAL_VIEW_HEIGHT = 68;
  // the hud is not there: the name of the location is the one of the original without it
  SUndefinedArea = 'Undefined';

{ TD3SoundListenerRunner }

constructor TD3SoundListenerRunner.Create(const AInner: ID3GameRunner; const AWorld: ID3SoundWorld;
  const AGame: TD3GameLocal);
begin
  inherited Create;
  FInner := AInner;
  FWorld := AWorld;
  FGame := AGame;
end;

procedure TD3SoundListenerRunner.RunFrame(const ATicNumber: Integer);
begin
  FInner.RunFrame(ATicNumber);
  PlaceListener;
end;

procedure TD3SoundListenerRunner.PlaceListener;
var
  LEntity: TD3Entity;
  LPlayer: TD3Player;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LAngles: TIdAngles;
begin
  if not Assigned(FWorld) or not Assigned(FGame) then
    Exit;
  LEntity := FGame.GetLocalPlayer;
  if not (LEntity is TD3Player) then
    Exit;
  LPlayer := TD3Player(LEntity);
  // the view of the player calculated for this tic: the camera or the first person view (idPlayerView::SingleView)
  if LPlayer.HasRenderViewAt(FGame.Time) then
  begin
    LOrigin := LPlayer.RenderView.Origin;
    LAxis := LPlayer.RenderView.Axis;
  end
  else
  begin
    LOrigin := LPlayer.GetPhysics.GetOrigin;
    LOrigin.Z := LOrigin.Z + D3_NORMAL_VIEW_HEIGHT;
    LAngles := LPlayer.ViewAngles;
    LAxis := TIdRotationConversions.AnglesToMat(LAngles);
  end;
  FWorld.PlaceListener(LOrigin, LAxis, LPlayer.EntityNumber + 1, FGame.Time, SUndefinedArea);
end;

end.
