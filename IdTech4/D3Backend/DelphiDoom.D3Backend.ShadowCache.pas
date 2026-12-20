{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shadow cache of a frame                    }
{                                                                              }
{  Port of R_CreatePrivateShadowCache and R_CreateVertexProgramShadowCache     }
{  (tr_light.cpp, with idSIMD_Generic::CreateVertexProgramShadowCache) of the  }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a          }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3 }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity, }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShadowCache;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Render.Geometry.Types,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.ShadowCache.Intf,
  DelphiDoom.D3Backend.ShadowCacheAllocator.Intf;

type
  /// <summary>
  ///   The shadow vertices of a frame in client memory: every allocation is a copy, valid until EndFrame. Handles
  ///   start at 1 (0 is D3_NO_SHADOW_CACHE). The passes read it (ID3ShadowCache), the shadows of the scene adapter
  ///   write it (ID3ShadowCacheAllocator, 2026-12-20)
  /// </summary>
  TD3ShadowCache = class(TInterfacedObject, ID3ShadowCache, ID3ShadowCacheAllocator)
  strict private
    FBlocks: TList<TArray<TD3ShadowCacheVertex>>;
    function Add(const ABlock: TArray<TD3ShadowCacheVertex>): Integer;
  public
    /// <summary>An empty cache</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   R_CreateVertexProgramShadowCache: every vertex twice, with W 1 (on the surface) and W 0 (projected by the
    ///   vertex program), the handle the turbo shadows of the surface share. D3_NO_SHADOW_CACHE for no vertex (the
    ///   original returns without a cache when the surface has no vertexes)
    /// </summary>
    function CreateVertexProgramShadowCache(const APositions: array of TGeoVec3): Integer;
    /// <summary>
    ///   R_CreatePrivateShadowCache: the shadow vertexes of a volume as they are (static and prelight shadows, CPU
    ///   turbo shadows). D3_NO_SHADOW_CACHE for no vertex
    /// </summary>
    function CreatePrivateShadowCache(const AVertexes: array of TD3ShadowVertex): Integer;
    /// <summary>The first vertex of the handle; ED3BackendException for an unknown handle</summary>
    function Position(const AHandle: Integer): PD3ShadowCacheVertex;
    /// <summary>The end of the frame: every handle is released</summary>
    procedure EndFrame;
    /// <summary>The handles of the frame</summary>
    function Count: Integer;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

resourcestring
  SShadowCacheHandle = 'The shadow cache has no handle %d';

{ TD3ShadowCache }

constructor TD3ShadowCache.Create;
begin
  inherited Create;
  FBlocks := TList<TArray<TD3ShadowCacheVertex>>.Create;
end;

destructor TD3ShadowCache.Destroy;
begin
  FBlocks.Free;
  inherited Destroy;
end;

function TD3ShadowCache.Add(const ABlock: TArray<TD3ShadowCacheVertex>): Integer;
begin
  FBlocks.Add(ABlock);
  Result := FBlocks.Count;
end;

function TD3ShadowCache.CreateVertexProgramShadowCache(const APositions: array of TGeoVec3): Integer;
var
  LBlock: TArray<TD3ShadowCacheVertex>;
  LIndex: Integer;
begin
  // tri->verts == NULL
  if Length(APositions) = 0 then
    Exit(D3_NO_SHADOW_CACHE);
  SetLength(LBlock, Length(APositions) * 2);
  for LIndex := 0 to High(APositions) do
  begin
    LBlock[LIndex * 2].X := APositions[LIndex].X;
    LBlock[LIndex * 2 + 1].X := APositions[LIndex].X;
    LBlock[LIndex * 2].Y := APositions[LIndex].Y;
    LBlock[LIndex * 2 + 1].Y := APositions[LIndex].Y;
    LBlock[LIndex * 2].Z := APositions[LIndex].Z;
    LBlock[LIndex * 2 + 1].Z := APositions[LIndex].Z;
    // on the model surface
    LBlock[LIndex * 2].W := 1;
    // will be projected to infinity
    LBlock[LIndex * 2 + 1].W := 0;
  end;
  Result := Add(LBlock);
end;

function TD3ShadowCache.CreatePrivateShadowCache(const AVertexes: array of TD3ShadowVertex): Integer;
var
  LBlock: TArray<TD3ShadowCacheVertex>;
  LIndex: Integer;
begin
  // tri->shadowVertexes == NULL
  if Length(AVertexes) = 0 then
    Exit(D3_NO_SHADOW_CACHE);
  SetLength(LBlock, Length(AVertexes));
  for LIndex := 0 to High(AVertexes) do
  begin
    LBlock[LIndex].X := AVertexes[LIndex].X;
    LBlock[LIndex].Y := AVertexes[LIndex].Y;
    LBlock[LIndex].Z := AVertexes[LIndex].Z;
    LBlock[LIndex].W := AVertexes[LIndex].W;
  end;
  Result := Add(LBlock);
end;

function TD3ShadowCache.Position(const AHandle: Integer): PD3ShadowCacheVertex;
var
  LBlock: TArray<TD3ShadowCacheVertex>;
begin
  if (AHandle < 1) or (AHandle > FBlocks.Count) then
    raise ED3BackendException.CreateFmt(SShadowCacheHandle, [AHandle]);
  // the list keeps a reference to the same block: the address stays valid until EndFrame
  LBlock := FBlocks[AHandle - 1];
  Result := @LBlock[0];
end;

procedure TD3ShadowCache.EndFrame;
begin
  FBlocks.Clear;
end;

function TD3ShadowCache.Count: Integer;
begin
  Result := FBlocks.Count;
end;

end.
