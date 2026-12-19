{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the vertex cache in client memory              }
{                                                                              }
{  idVertexCache without vertex buffer objects (r_useVertexBuffers 0): the     }
{  vertices of a surface are copied for the frame and the passes give their    }
{  address to glVertexPointer. Written for the repository; the C++ class it    }
{  stands for is VertexCache.cpp of the Doom 3 GPL Source Code.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.VertexCache;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.VertexCacheAllocator.Intf;

type
  /// <summary>
  ///   The temporary cache of a frame (AllocFrameTemp): every allocation is a copy of the vertices, valid until
  ///   EndFrame. Handles start at 1 (0 is D3_NO_VERTEX_CACHE). The frontend side is ID3VertexCacheAllocator
  /// </summary>
  TD3VertexCache = class(TInterfacedObject, ID3VertexCache, ID3VertexCacheAllocator)
  strict private
    FBlocks: TList<TArray<TD3DrawVert>>;
  public
    /// <summary>An empty cache</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   idVertexCache::AllocFrameTemp: a copy of the vertices for the frame and its handle; ED3BackendException for no
    ///   vertex (the original gives no cache to an empty surface)
    /// </summary>
    function AllocFrameTemp(const AVertices: array of TD3DrawVert): Integer;
    /// <summary>The first vertex of the handle; ED3BackendException for an unknown handle</summary>
    function Position(const AHandle: Integer): PD3DrawVert;
    /// <summary>idVertexCache::EndFrame: every handle of the frame is released</summary>
    procedure EndFrame;
    /// <summary>The handles of the frame</summary>
    function Count: Integer;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

resourcestring
  SVertexCacheEmpty = 'The vertex cache has no space for no vertex';
  SVertexCacheHandle = 'The vertex cache has no handle %d';

{ TD3VertexCache }

constructor TD3VertexCache.Create;
begin
  inherited Create;
  FBlocks := TList<TArray<TD3DrawVert>>.Create;
end;

destructor TD3VertexCache.Destroy;
begin
  FBlocks.Free;
  inherited Destroy;
end;

function TD3VertexCache.AllocFrameTemp(const AVertices: array of TD3DrawVert): Integer;
var
  LBlock: TArray<TD3DrawVert>;
  LIndex: Integer;
begin
  if Length(AVertices) = 0 then
    raise ED3BackendException.Create(SVertexCacheEmpty);
  SetLength(LBlock, Length(AVertices));
  for LIndex := 0 to High(AVertices) do
    LBlock[LIndex] := AVertices[LIndex];
  FBlocks.Add(LBlock);
  Result := FBlocks.Count;
end;

function TD3VertexCache.Position(const AHandle: Integer): PD3DrawVert;
var
  LBlock: TArray<TD3DrawVert>;
begin
  if (AHandle < 1) or (AHandle > FBlocks.Count) then
    raise ED3BackendException.CreateFmt(SVertexCacheHandle, [AHandle]);
  // the list keeps a reference to the same block: the address stays valid until EndFrame
  LBlock := FBlocks[AHandle - 1];
  Result := @LBlock[0];
end;

procedure TD3VertexCache.EndFrame;
begin
  FBlocks.Clear;
end;

function TD3VertexCache.Count: Integer;
begin
  Result := FBlocks.Count;
end;

end.
