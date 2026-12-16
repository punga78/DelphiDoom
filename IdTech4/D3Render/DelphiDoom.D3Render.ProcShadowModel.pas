{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the prelight shadow of a .proc file       }
{                                                                              }
{  The name and the bounds of a shadow model "_prelight_NAME" of a .proc file, }
{  the static shadow volume dmap made for a light, as the frontend reads it.   }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ProcShadowModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Proc.ShadowModel, DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   A prelight shadow model of a .proc file: its name and the bounds of its vertices (the bounds the frontend
  ///   culls it with, in world space). It is not a model of an area and needs no portal sky. Taken when it is made:
  ///   the model of the file is not kept
  /// </summary>
  TD3ProcShadowModel = class(TInterfacedObject, ID3RenderModel)
  strict private
    FName: AnsiString;
    FBounds: TGeoBounds;
  public
    /// <summary>The shadow model of the file</summary>
    constructor Create(const AModel: TProcShadowModel);
    /// <summary>The name of the model (_prelight_NAME)</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the vertices</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
  end;

implementation

{ TD3ProcShadowModel }

constructor TD3ProcShadowModel.Create(const AModel: TProcShadowModel);
begin
  inherited Create;
  FName := AModel.Name;
  FBounds := AModel.Bounds;
end;

function TD3ProcShadowModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3ProcShadowModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ProcShadowModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3ProcShadowModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

end.
