{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render models of the effects          }
{                                                                              }
{  ID3FxRenderModels over the render world of the game. Written for this       }
{  repository; licensed under the GNU General Public License, version 2 or     }
{  later.                                                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.FxRenderModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.FxRenderModels.Intf,
  DelphiDoom.D3Game.FxRenderModelStats.Intf;

type
  /// <summary>
  ///   The models and the entity definitions of the actions of the effects in the render world of the game: a model
  ///   is <c>ID3RenderScenes.FindProcModel</c> (the models of the .proc and those of the resolvers of the world:
  ///   particle systems, static files), the definitions are those of <c>Defs</c>; it counts what it did. The world
  ///   is not owned by the game here: it is kept by reference
  /// </summary>
  TD3FxRenderModels = class(TInterfacedObject, ID3FxRenderModels, ID3FxRenderModelStats)
  strict private
    FWorld: ID3RenderWorld;
    FAdded: Integer;
    FUpdated: Integer;
    FFreed: Integer;
    FMissing: Integer;
  public
    /// <summary>Over the render world of the game; EArgumentNilException when nil</summary>
    constructor Create(const AWorld: ID3RenderWorld);
    /// <summary>The model of the name; nil (counted as missing) when the world has none</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
    /// <summary>A new entity definition</summary>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>Changes an entity definition</summary>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>Frees an entity definition</summary>
    procedure FreeEntityDef(const AHandle: Integer);
    /// <summary>The definitions added</summary>
    function GetAdded: Integer;
    /// <summary>The definitions updated</summary>
    function GetUpdated: Integer;
    /// <summary>The definitions freed</summary>
    function GetFreed: Integer;
    /// <summary>The names with no model</summary>
    function GetMissing: Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Scenes.Intf;

const
  SNilWorld = 'AWorld';

{ TD3FxRenderModels }

constructor TD3FxRenderModels.Create(const AWorld: ID3RenderWorld);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create(SNilWorld);
  FWorld := AWorld;
end;

function TD3FxRenderModels.FindModel(const AName: AnsiString): ID3RenderModel;
var
  LScenes: ID3RenderScenes;
begin
  Result := nil;
  if Supports(FWorld, ID3RenderScenes, LScenes) then
    Result := LScenes.FindProcModel(AName);
  if not Assigned(Result) then
    Inc(FMissing);
end;

function TD3FxRenderModels.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := FWorld.Defs.AddEntityDef(AParms);
  Inc(FAdded);
end;

procedure TD3FxRenderModels.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  FWorld.Defs.UpdateEntityDef(AHandle, AParms);
  Inc(FUpdated);
end;

procedure TD3FxRenderModels.FreeEntityDef(const AHandle: Integer);
begin
  FWorld.Defs.FreeEntityDef(AHandle);
  Inc(FFreed);
end;

function TD3FxRenderModels.GetAdded: Integer;
begin
  Result := FAdded;
end;

function TD3FxRenderModels.GetUpdated: Integer;
begin
  Result := FUpdated;
end;

function TD3FxRenderModels.GetFreed: Integer;
begin
  Result := FFreed;
end;

function TD3FxRenderModels.GetMissing: Integer;
begin
  Result := FMissing;
end;

end.
