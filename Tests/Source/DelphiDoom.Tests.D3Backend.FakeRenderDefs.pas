{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the definitions of a world        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeRenderDefs;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Defs.Intf;

type
  /// <summary>ID3RenderDefs for the tests: entities and lights by handle, set by the test; nothing is linked</summary>
  TTestD3BackendRenderDefs = class(TInterfacedObject, ID3RenderDefs)
  strict private
    FEntities: TDictionary<Integer, TD3RenderEntityParms>;
    FLights: TDictionary<Integer, TD3RenderLightParms>;
  public
    /// <summary>No entity, no light</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Sets the entity of the handle</summary>
    procedure SetEntity(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>Sets the light of the handle</summary>
    procedure SetLight(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <summary>Not used: 0</summary>
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    /// <summary>SetEntity</summary>
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    /// <summary>Removes the entity</summary>
    procedure FreeEntityDef(const AHandle: Integer);
    /// <summary>The entity set</summary>
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    /// <summary>None</summary>
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    /// <summary>The entities set</summary>
    function NumEntityDefs: Integer;
    /// <summary>Not used: 0</summary>
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    /// <summary>SetLight</summary>
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <summary>Removes the light</summary>
    procedure FreeLightDef(const AHandle: Integer);
    /// <summary>The light set</summary>
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    /// <summary>None</summary>
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    /// <summary>-1</summary>
    function LightArea(const AHandle: Integer): Integer;
    /// <summary>The lights set</summary>
    function NumLightDefs: Integer;
  end;

implementation

{ TTestD3BackendRenderDefs }

constructor TTestD3BackendRenderDefs.Create;
begin
  inherited Create;
  FEntities := TDictionary<Integer, TD3RenderEntityParms>.Create;
  FLights := TDictionary<Integer, TD3RenderLightParms>.Create;
end;

destructor TTestD3BackendRenderDefs.Destroy;
begin
  FLights.Free;
  FEntities.Free;
  inherited Destroy;
end;

procedure TTestD3BackendRenderDefs.SetEntity(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  FEntities.AddOrSetValue(AHandle, AParms);
end;

procedure TTestD3BackendRenderDefs.SetLight(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
  FLights.AddOrSetValue(AHandle, AParms);
end;

function TTestD3BackendRenderDefs.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := 0;
end;

procedure TTestD3BackendRenderDefs.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
  SetEntity(AHandle, AParms);
end;

procedure TTestD3BackendRenderDefs.FreeEntityDef(const AHandle: Integer);
begin
  FEntities.Remove(AHandle);
end;

function TTestD3BackendRenderDefs.GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  Result := FEntities.TryGetValue(AHandle, AParms);
end;

function TTestD3BackendRenderDefs.EntityAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TTestD3BackendRenderDefs.NumEntityDefs: Integer;
begin
  Result := FEntities.Count;
end;

function TTestD3BackendRenderDefs.AddLightDef(const AParms: TD3RenderLightParms): Integer;
begin
  Result := 0;
end;

procedure TTestD3BackendRenderDefs.UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
  SetLight(AHandle, AParms);
end;

procedure TTestD3BackendRenderDefs.FreeLightDef(const AHandle: Integer);
begin
  FLights.Remove(AHandle);
end;

function TTestD3BackendRenderDefs.GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  Result := FLights.TryGetValue(AHandle, AParms);
end;

function TTestD3BackendRenderDefs.LightAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TTestD3BackendRenderDefs.LightArea(const AHandle: Integer): Integer;
begin
  Result := -1;
end;

function TTestD3BackendRenderDefs.NumLightDefs: Integer;
begin
  Result := FLights.Count;
end;

end.
