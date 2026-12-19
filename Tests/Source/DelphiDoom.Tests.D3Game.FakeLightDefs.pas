{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the light definitions of a   }
{  render world, kept in a list                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeLightDefs;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Defs.Intf;

type
  /// <summary>The light definitions of a render world in a list (a freed one stays, not live); no entities</summary>
  TD3FakeLightDefs = class(TInterfacedObject, ID3RenderDefs)
  strict private
    FLights: TList<TD3RenderLightParms>;
    FLive: TList<Boolean>;
    FUpdates: Integer;
  public
    /// <summary>No definition</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <inheritdoc/>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <inheritdoc/>
    procedure FreeEntityDef(const AHandle: Integer);
    /// <inheritdoc/>
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    /// <inheritdoc/>
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    /// <inheritdoc/>
    function NumEntityDefs: Integer;
    /// <inheritdoc/>
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    /// <inheritdoc/>
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <inheritdoc/>
    procedure FreeLightDef(const AHandle: Integer);
    /// <inheritdoc/>
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    /// <inheritdoc/>
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    /// <inheritdoc/>
    function LightArea(const AHandle: Integer): Integer;
    /// <inheritdoc/>
    function NumLightDefs: Integer;
    /// <summary>The definitions not freed</summary>
    function LiveCount: Integer;
    /// <summary>The parameters of every definition ever added, by handle</summary>
    property Lights: TList<TD3RenderLightParms> read FLights;
    /// <summary>The calls of UpdateLightDef</summary>
    property Updates: Integer read FUpdates;
  end;

implementation

constructor TD3FakeLightDefs.Create;
begin
  inherited Create;
  FLights := TList<TD3RenderLightParms>.Create;
  FLive := TList<Boolean>.Create;
end;

destructor TD3FakeLightDefs.Destroy;
begin
  FLive.Free;
  FLights.Free;
  inherited Destroy;
end;

function TD3FakeLightDefs.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := -1;
end;

procedure TD3FakeLightDefs.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  // no entities in this world
end;

procedure TD3FakeLightDefs.FreeEntityDef(const AHandle: Integer);
begin
  // no entities in this world
end;

function TD3FakeLightDefs.GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  AParms := Default(TD3RenderEntityParms);
  Result := False;
end;

function TD3FakeLightDefs.EntityAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TD3FakeLightDefs.NumEntityDefs: Integer;
begin
  Result := 0;
end;

function TD3FakeLightDefs.AddLightDef(const AParms: TD3RenderLightParms): Integer;
begin
  Result := FLights.Add(AParms);
  FLive.Add(True);
end;

procedure TD3FakeLightDefs.UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
  FLights[AHandle] := AParms;
  Inc(FUpdates);
end;

procedure TD3FakeLightDefs.FreeLightDef(const AHandle: Integer);
begin
  FLive[AHandle] := False;
end;

function TD3FakeLightDefs.GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  AParms := FLights[AHandle];
  Result := FLive[AHandle];
end;

function TD3FakeLightDefs.LightAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TD3FakeLightDefs.LightArea(const AHandle: Integer): Integer;
begin
  Result := -1;
end;

function TD3FakeLightDefs.NumLightDefs: Integer;
begin
  Result := FLights.Count;
end;

function TD3FakeLightDefs.LiveCount: Integer;
var
  LLive: Boolean;
begin
  Result := 0;
  for LLive in FLive do
    if LLive then
      Inc(Result);
end;

end.
