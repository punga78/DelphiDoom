{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the mega textures                 }
{                                                                              }
{  ID3MegaTextureSettings with the defaults of MegaTexture.cpp, changed by the }
{  console or by the tests. Written for the repository.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.MegaTextureSettings.Intf;

type
  /// <summary>
  ///   The cvars of the mega textures as fields, at the defaults of the original: r_showMegaTexture 0,
  ///   r_showMegaTextureLabels 0 (modified, as every cvar when it is made), r_skipMegaTexture 0, r_terrainScale 3
  /// </summary>
  TD3MegaTextureSettings = class(TInterfacedObject, ID3MegaTextureSettings)
  strict private
    FShowMegaTexture: Boolean;
    FShowMegaTextureLabels: Boolean;
    FShowMegaTextureLabelsModified: Boolean;
    FSkipMegaTexture: Integer;
    FTerrainScale: Integer;
  public
    /// <summary>The defaults</summary>
    constructor Create;
    /// <summary>r_showMegaTexture</summary>
    function ShowMegaTexture: Boolean;
    /// <summary>r_showMegaTextureLabels</summary>
    function ShowMegaTextureLabels: Boolean;
    /// <summary>r_showMegaTextureLabels.IsModified()</summary>
    function ShowMegaTextureLabelsModified: Boolean;
    /// <summary>r_showMegaTextureLabels.ClearModified()</summary>
    procedure ClearShowMegaTextureLabelsModified;
    /// <summary>r_skipMegaTexture.GetBool()</summary>
    function SkipMegaTexture: Boolean;
    /// <summary>r_terrainScale</summary>
    function TerrainScale: Integer;
    /// <summary>Sets r_showMegaTexture</summary>
    procedure SetShowMegaTexture(const AValue: Boolean);
    /// <summary>
    ///   Sets r_showMegaTextureLabels; a different value marks it modified (idInternalCVar::Set returns early on the
    ///   same text)
    /// </summary>
    procedure SetShowMegaTextureLabels(const AValue: Boolean);
    /// <summary>Sets r_skipMegaTexture (an integer)</summary>
    procedure SetSkipMegaTexture(const AValue: Integer);
    /// <summary>Sets r_terrainScale (an integer)</summary>
    procedure SetTerrainScale(const AValue: Integer);
  end;

implementation

const
  // the default of r_terrainScale ("3")
  DEFAULT_TERRAIN_SCALE = 3;

{ TD3MegaTextureSettings }

constructor TD3MegaTextureSettings.Create;
begin
  inherited Create;
  FShowMegaTextureLabelsModified := True;
  FTerrainScale := DEFAULT_TERRAIN_SCALE;
end;

function TD3MegaTextureSettings.ShowMegaTexture: Boolean;
begin
  Result := FShowMegaTexture;
end;

function TD3MegaTextureSettings.ShowMegaTextureLabels: Boolean;
begin
  Result := FShowMegaTextureLabels;
end;

function TD3MegaTextureSettings.ShowMegaTextureLabelsModified: Boolean;
begin
  Result := FShowMegaTextureLabelsModified;
end;

procedure TD3MegaTextureSettings.ClearShowMegaTextureLabelsModified;
begin
  FShowMegaTextureLabelsModified := False;
end;

function TD3MegaTextureSettings.SkipMegaTexture: Boolean;
begin
  Result := FSkipMegaTexture <> 0;
end;

function TD3MegaTextureSettings.TerrainScale: Integer;
begin
  Result := FTerrainScale;
end;

procedure TD3MegaTextureSettings.SetShowMegaTexture(const AValue: Boolean);
begin
  FShowMegaTexture := AValue;
end;

procedure TD3MegaTextureSettings.SetShowMegaTextureLabels(const AValue: Boolean);
begin
  if AValue = FShowMegaTextureLabels then
    Exit;
  FShowMegaTextureLabels := AValue;
  FShowMegaTextureLabelsModified := True;
end;

procedure TD3MegaTextureSettings.SetSkipMegaTexture(const AValue: Integer);
begin
  FSkipMegaTexture := AValue;
end;

procedure TD3MegaTextureSettings.SetTerrainScale(const AValue: Integer);
begin
  FTerrainScale := AValue;
end;

end.
