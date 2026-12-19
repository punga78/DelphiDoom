{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the usercmd of each frame                 }
{                                                                              }
{  Written for the repository: the part of idGameLocal::RunFrame that copies   }
{  the clientCmds of the session into gameLocal.usercmds, for the local        }
{  player.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.UsercmdRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Usercmds.Intf;

type
  /// <summary>
  ///   Gives the local player the usercmd of the tic, then runs the frame with the inner runner. The game is not owned
  ///   and must outlive the runner.
  /// </summary>
  TD3UsercmdRunner = class(TInterfacedObject, ID3GameRunner)
  strict private
    FInner: ID3GameRunner;
    FSource: ID3UsercmdSource;
    FGame: TD3GameLocal;
  public
    /// <summary>The runner of the game, the source of the commands and the game whose player reads them</summary>
    constructor Create(const AInner: ID3GameRunner; const ASource: ID3UsercmdSource; const AGame: TD3GameLocal);
    /// <summary>gameLocal.usercmds[ 0 ] = the command of the tic, then the frame</summary>
    procedure RunFrame(const ATicNumber: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

constructor TD3UsercmdRunner.Create(const AInner: ID3GameRunner; const ASource: ID3UsercmdSource;
  const AGame: TD3GameLocal);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(ASource) then
    raise EArgumentNilException.Create('ASource');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FInner := AInner;
  FSource := ASource;
  FGame := AGame;
end;

procedure TD3UsercmdRunner.RunFrame(const ATicNumber: Integer);
var
  LPlayer: TD3Entity;
begin
  LPlayer := FGame.GetLocalPlayer;
  if LPlayer is TD3Player then
    TD3Player(LPlayer).SetUsercmd(FSource.TicCmd(ATicNumber));
  FInner.RunFrame(ATicNumber);
end;

end.
