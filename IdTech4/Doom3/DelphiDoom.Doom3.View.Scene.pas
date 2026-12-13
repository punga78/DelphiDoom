{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the geometry to draw                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Scene;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Doom3.View.Batch;

type
  /// <summary>The batches of a level, one for each material, and the box around them</summary>
  TD3ViewScene = class
  strict private
    FBatches: TObjectList<TD3ViewBatch>;
    FByName: TDictionary<string, TD3ViewBatch>;
    FMins: TGeoVec3;
    FMaxs: TGeoVec3;
    FHasBounds: Boolean;
  public
    /// <summary>An empty scene</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The batch of a material (without regard to case), nil if there is none yet</summary>
    function Find(const AName: string): TD3ViewBatch;
    /// <summary>Adds a batch, which the scene owns</summary>
    procedure Add(const ABatch: TD3ViewBatch);
    /// <summary>Grows the box with the vertices a batch got from the one of index <c>AFirst</c></summary>
    procedure Extend(const ABatch: TD3ViewBatch; const AFirst: Integer);
    /// <summary>The batches in the order to draw them: solid, cut out, blended</summary>
    function DrawOrder: TArray<TD3ViewBatch>;
    /// <summary>The triangles of all the batches</summary>
    function TriangleCount: Integer;
    /// <summary>The middle of the box; the origin when the scene is empty</summary>
    function Center: TGeoVec3;
    /// <summary>The length of the diagonal of the box</summary>
    function Diagonal: Single;
    /// <summary>The batches in the order they were added</summary>
    property Batches: TObjectList<TD3ViewBatch> read FBatches;
    /// <summary>The lowest corner of the box</summary>
    property Mins: TGeoVec3 read FMins;
    /// <summary>The highest corner of the box</summary>
    property Maxs: TGeoVec3 read FMaxs;
  end;

implementation

uses
  System.Math, DelphiDoom.Doom3.View.Types;

constructor TD3ViewScene.Create;
begin
  inherited Create;
  FBatches := TObjectList<TD3ViewBatch>.Create(True);
  FByName := TDictionary<string, TD3ViewBatch>.Create;
end;

destructor TD3ViewScene.Destroy;
begin
  FByName.Free;
  FBatches.Free;
  inherited Destroy;
end;

function TD3ViewScene.Find(const AName: string): TD3ViewBatch;
begin
  if not FByName.TryGetValue(AName.ToLower, Result) then
    Result := nil;
end;

procedure TD3ViewScene.Add(const ABatch: TD3ViewBatch);
begin
  FBatches.Add(ABatch);
  FByName.AddOrSetValue(ABatch.Name.ToLower, ABatch);
end;

procedure TD3ViewScene.Extend(const ABatch: TD3ViewBatch; const AFirst: Integer);
var
  LIndex: Integer;
  LPoint: TGeoVec3;
begin
  for LIndex := AFirst to ABatch.VertexCount - 1 do
  begin
    LPoint := ABatch.Vertices[LIndex].Position;
    if not FHasBounds then
    begin
      FMins := LPoint;
      FMaxs := LPoint;
      FHasBounds := True;
    end;
    FMins := TGeoVec3.Make(Min(FMins.X, LPoint.X), Min(FMins.Y, LPoint.Y), Min(FMins.Z, LPoint.Z));
    FMaxs := TGeoVec3.Make(Max(FMaxs.X, LPoint.X), Max(FMaxs.Y, LPoint.Y), Max(FMaxs.Z, LPoint.Z));
  end;
end;

function TD3ViewScene.DrawOrder: TArray<TD3ViewBatch>;
var
  LMode: TD3ViewDrawMode;
  LBatch: TD3ViewBatch;
  LCount: Integer;
begin
  SetLength(Result, FBatches.Count);
  LCount := 0;
  for LMode := Low(TD3ViewDrawMode) to High(TD3ViewDrawMode) do
    for LBatch in FBatches do
      if LBatch.Material.Mode = LMode then
      begin
        Result[LCount] := LBatch;
        Inc(LCount);
      end;
end;

function TD3ViewScene.TriangleCount: Integer;
var
  LBatch: TD3ViewBatch;
begin
  Result := 0;
  for LBatch in FBatches do
    Inc(Result, LBatch.IndexCount div 3);
end;

function TD3ViewScene.Center: TGeoVec3;
begin
  Result := (FMins + FMaxs) * 0.5;
end;

function TD3ViewScene.Diagonal: Single;
begin
  Result := (FMaxs - FMins).Length;
end;

end.
