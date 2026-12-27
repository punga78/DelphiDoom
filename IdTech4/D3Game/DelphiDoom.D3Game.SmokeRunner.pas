{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the frame and the map of the smoke        }
{                                                                              }
{  Port of Doom 3 (id Software): game\SmokeParticles.cpp (the render entity    }
{  of Init and Shutdown) and game\Game_local.cpp (smokeParticles->Init in      }
{  InitFromNewMap, Shutdown in MapShutdown, FreeSmokes in RunFrame).           }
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
unit DelphiDoom.D3Game.SmokeRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.SmokeParticles,
  DelphiDoom.D3Game.SmokeRenderModel;

type
  /// <summary>
  ///   The smoke of the game around the runner and the loader: the smokes are freed before the frame (FreeSmokes at the
  ///   start of idGameLocal::RunFrame); a map that is loaded gets the smoke initialized with its render entity
  ///   (idSmokeParticles::Init: identity axis, shader parms 0 to 3 at 1, no shadow, the bounds of the whole world, the
  ///   model of TD3SmokeRenderModel), a map that goes frees it first (Shutdown).
  ///   <para>Difference: Init is after the inner loader (the original calls it in InitFromNewMap before the entities
  ///   are spawned): the presentation adds the definitions of the entities after the frame, so the handle of the
  ///   smoke still comes before theirs. The smoke and the render world are not owned.</para>
  /// </summary>
  TD3SmokeRunner = class(TInterfacedObject, ID3GameRunner, ID3MapLoader)
  strict private
    FRunner: ID3GameRunner;
    FLoader: ID3MapLoader;
    FSmoke: TD3SmokeParticles;
    FRenderWorld: ID3RenderWorld;
    FModel: TD3SmokeRenderModel;
    FModelRef: IInterface;
    FHandle: Integer;
    procedure Init;
    procedure Shutdown;
  public
    /// <summary>Over the runner and the loader of the game, its smoke and its render world</summary>
    constructor Create(const ARunner: ID3GameRunner; const ALoader: ID3MapLoader; const ASmoke: TD3SmokeParticles;
      const ARenderWorld: ID3RenderWorld);
    /// <summary>The model forgets the smoke</summary>
    destructor Destroy; override;
    /// <summary>FreeSmokes, then the frame of the inner runner</summary>
    procedure RunFrame(const ATicNumber: Integer);
    /// <summary>Shutdown, the inner loader loads the map, Init</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>Shutdown, then the inner loader unloads the map</summary>
    procedure UnloadMap;
    /// <summary>The model of the render entity of the smoke (its counts of the last view)</summary>
    property Model: TD3SmokeRenderModel read FModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Render.Types;

const
  SNilRunner = 'ARunner';
  SNilLoader = 'ALoader';
  SNilSmoke = 'ASmoke';
  SNilWorld = 'ARenderWorld';

constructor TD3SmokeRunner.Create(const ARunner: ID3GameRunner; const ALoader: ID3MapLoader;
  const ASmoke: TD3SmokeParticles; const ARenderWorld: ID3RenderWorld);
begin
  inherited Create;
  if not Assigned(ARunner) then
    raise EArgumentNilException.Create(SNilRunner);
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create(SNilLoader);
  if not Assigned(ASmoke) then
    raise EArgumentNilException.Create(SNilSmoke);
  if not Assigned(ARenderWorld) then
    raise EArgumentNilException.Create(SNilWorld);
  FRunner := ARunner;
  FLoader := ALoader;
  FSmoke := ASmoke;
  FRenderWorld := ARenderWorld;
  FModel := TD3SmokeRenderModel.Create(ASmoke);
  FModelRef := FModel;
  FHandle := -1;
end;

destructor TD3SmokeRunner.Destroy;
begin
  FModel.Detach;
  FModelRef := nil;
  inherited Destroy;
end;

procedure TD3SmokeRunner.Init;
var
  LParms: TD3RenderEntityParms;
  LIndex: Integer;
begin
  FSmoke.Init;
  LParms := Default(TD3RenderEntityParms);
  LParms.Model := FModel;
  LParms.Axis := TIdMat3.Identity;
  for LIndex := 0 to 3 do
    LParms.ShaderParms[LIndex] := 1;
  // we certainly don't want particle shadows
  LParms.NoShadow := True;
  // huge bounds, so it will be present in every world area
  LParms.Bounds := FModel.Bounds;
  LParms.HasCallback := True;
  FHandle := FRenderWorld.Defs.AddEntityDef(LParms);
end;

procedure TD3SmokeRunner.Shutdown;
begin
  // make sure the render entity is freed before the model is freed
  if FHandle <> -1 then
  begin
    FRenderWorld.Defs.FreeEntityDef(FHandle);
    FHandle := -1;
  end;
  FSmoke.Shutdown;
end;

procedure TD3SmokeRunner.RunFrame(const ATicNumber: Integer);
begin
  // free old smoke particles
  FSmoke.FreeSmokes;
  FRunner.RunFrame(ATicNumber);
end;

procedure TD3SmokeRunner.LoadMap(const AMapName: AnsiString);
begin
  Shutdown;
  FLoader.LoadMap(AMapName);
  Init;
end;

procedure TD3SmokeRunner.UnloadMap;
begin
  Shutdown;
  FLoader.UnloadMap;
end;

end.
