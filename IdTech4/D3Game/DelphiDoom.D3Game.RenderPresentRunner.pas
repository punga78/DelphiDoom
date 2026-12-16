{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the frame that presents to the renderer   }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderPresentRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.FramePresenter.Intf;

type
  /// <summary>
  ///   Runs a frame of the game and then presents the entities to the render world (the presentation that happens
  ///   at the end of the think of every entity in the original); loads and unloads a map giving the definitions of
  ///   the old one back first. The inner runner, loader and presenter are kept by reference
  /// </summary>
  TD3RenderPresentRunner = class(TInterfacedObject, ID3GameRunner, ID3MapLoader)
  strict private
    FRunner: ID3GameRunner;
    FLoader: ID3MapLoader;
    FPresenter: ID3FramePresenter;
  public
    /// <summary>Over the runner and the loader of the game and the presentation of its entities</summary>
    constructor Create(const ARunner: ID3GameRunner; const ALoader: ID3MapLoader; const APresenter: ID3FramePresenter);
    /// <summary>The frame of the inner runner, then the presentation</summary>
    procedure RunFrame(const ATicNumber: Integer);
    /// <summary>The definitions of the map that is loaded go, then the inner loader loads the new map</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>The definitions go, then the inner loader unloads the map</summary>
    procedure UnloadMap;
  end;

implementation

{ TD3RenderPresentRunner }

constructor TD3RenderPresentRunner.Create(const ARunner: ID3GameRunner; const ALoader: ID3MapLoader;
  const APresenter: ID3FramePresenter);
begin
  inherited Create;
  FRunner := ARunner;
  FLoader := ALoader;
  FPresenter := APresenter;
end;

procedure TD3RenderPresentRunner.RunFrame(const ATicNumber: Integer);
begin
  FRunner.RunFrame(ATicNumber);
  FPresenter.PresentFrame;
end;

procedure TD3RenderPresentRunner.LoadMap(const AMapName: AnsiString);
begin
  FPresenter.FreeAll;
  FLoader.LoadMap(AMapName);
end;

procedure TD3RenderPresentRunner.UnloadMap;
begin
  FPresenter.FreeAll;
  FLoader.UnloadMap;
end;

end.
