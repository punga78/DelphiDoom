{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - a model in its own coordinates              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Model;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.MapFile.Proc.Surface;

type
  /// <summary>The surfaces of a model and, for a skeleton, where its joints are in the reference pose</summary>
  TD3ViewModel = class
  strict private
    FSurfaces: TObjectList<TProcSurface>;
    FJoints: TDictionary<string, TGeoVec3>;
  public
    /// <summary>A model without surfaces</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds a joint; its name is compared without regard to case</summary>
    procedure AddJoint(const AName: string; const APosition: TGeoVec3);
    /// <summary>False when the model has no joint of this name</summary>
    function TryGetJoint(const AName: string; out APosition: TGeoVec3): Boolean;
    /// <summary>The surfaces, owned by the model</summary>
    property Surfaces: TObjectList<TProcSurface> read FSurfaces;
  end;

implementation

uses
  System.SysUtils;

constructor TD3ViewModel.Create;
begin
  inherited Create;
  FSurfaces := TObjectList<TProcSurface>.Create(True);
  FJoints := TDictionary<string, TGeoVec3>.Create;
end;

destructor TD3ViewModel.Destroy;
begin
  FJoints.Free;
  FSurfaces.Free;
  inherited Destroy;
end;

procedure TD3ViewModel.AddJoint(const AName: string; const APosition: TGeoVec3);
begin
  FJoints.AddOrSetValue(AName.ToLower, APosition);
end;

function TD3ViewModel.TryGetJoint(const AName: string; out APosition: TGeoVec3): Boolean;
begin
  Result := FJoints.TryGetValue(AName.ToLower, APosition);
end;

end.
