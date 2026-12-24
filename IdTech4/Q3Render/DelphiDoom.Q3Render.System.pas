{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL (phase R0) - the tables       }
{                                                                              }
{  Written for the repository (licence GPL v2 or later).                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.System;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Models.Q3Player.Skin.Intf,
  DelphiDoom.Models.Q3SkinRegistry.Intf, DelphiDoom.Q3Render.Intf;

type
  /// <summary>Holds the tables so that they live as long as the one that uses them</summary>
  TQ3RenderSystem = class(TInterfacedObject, IQ3RenderSystem)
  strict private
    FImages: IQ3ImageCatalog;
    FShaders: IQ3ShaderRegistry;
    FModels: IQ3ModelRegistry;
    FWorldLoader: IQ3WorldLoader;
    FSkins: IQ3SkinRegistry;
    FFiles: IQ3RenderFiles;
  public
    /// <summary>The tables of the system; without ASkins the skins are not loaded, without AFiles the fonts</summary>
    constructor Create(const AImages: IQ3ImageCatalog; const AShaders: IQ3ShaderRegistry;
      const AModels: IQ3ModelRegistry; const AWorldLoader: IQ3WorldLoader; const ASkins: IQ3SkinRegistry = nil;
      const AFiles: IQ3RenderFiles = nil);
    /// <inheritdoc/>
    function GetImages: IQ3ImageCatalog;
    /// <inheritdoc/>
    function GetShaders: IQ3ShaderRegistry;
    /// <inheritdoc/>
    function GetModels: IQ3ModelRegistry;
    /// <inheritdoc/>
    function GetWorldLoader: IQ3WorldLoader;
    /// <inheritdoc/>
    function GetSkins: IQ3SkinRegistry;
    /// <inheritdoc/>
    function GetFiles: IQ3RenderFiles;
  end;

implementation

constructor TQ3RenderSystem.Create(const AImages: IQ3ImageCatalog; const AShaders: IQ3ShaderRegistry;
  const AModels: IQ3ModelRegistry; const AWorldLoader: IQ3WorldLoader; const ASkins: IQ3SkinRegistry;
  const AFiles: IQ3RenderFiles);
begin
  inherited Create;
  FImages := AImages;
  FShaders := AShaders;
  FModels := AModels;
  FWorldLoader := AWorldLoader;
  FSkins := ASkins;
  FFiles := AFiles;
end;

function TQ3RenderSystem.GetFiles: IQ3RenderFiles;
begin
  Result := FFiles;
end;

function TQ3RenderSystem.GetSkins: IQ3SkinRegistry;
begin
  Result := FSkins;
end;

function TQ3RenderSystem.GetImages: IQ3ImageCatalog;
begin
  Result := FImages;
end;

function TQ3RenderSystem.GetShaders: IQ3ShaderRegistry;
begin
  Result := FShaders;
end;

function TQ3RenderSystem.GetModels: IQ3ModelRegistry;
begin
  Result := FModels;
end;

function TQ3RenderSystem.GetWorldLoader: IQ3WorldLoader;
begin
  Result := FWorldLoader;
end;

end.
