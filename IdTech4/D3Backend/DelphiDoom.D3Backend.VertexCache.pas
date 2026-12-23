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
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.VertexCacheAllocator.Intf;

type
  /// <summary>
  ///   The temporary cache of a frame (AllocFrameTemp): every allocation is a copy of the vertices, valid until
  ///   EndFrame. Handles start at 1 (0 is D3_NO_VERTEX_CACHE). The frontend side is ID3VertexCacheAllocator.
  ///   <para>As the frame memory of the original (tempBuffers, FRAME_MEMORY_BYTES) the copies of a frame follow each
  ///   other in blocks of memory that are made once, cleared, and kept between the frames, with a cleared tail after
  ///   the last copy: an array pointer that GL state leaves on an earlier surface (the texture coordinates of the
  ///   interactions after RB_StencilShadowPass) reads the vertices that follow it, or zeros, and never memory of the
  ///   heap that changes from a run to the other (slice 9).</para>
  /// </summary>
  TD3VertexCache = class(TInterfacedObject, ID3VertexCache, ID3VertexCacheAllocator)
  strict private
    FChunks: TList<TBytes>;
    FBlocks: TList<PD3DrawVert>;
    FChunk: Integer;
    FOffset: NativeInt;
    function Capacity(const AChunk: Integer): NativeInt;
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
    /// <summary>idVertexCache::EndFrame: every handle of the frame is released (the memory is kept)</summary>
    procedure EndFrame;
    /// <summary>The handles of the frame</summary>
    function Count: Integer;
  end;

implementation

uses
  System.Math,
  DelphiDoom.D3Backend.Types;

resourcestring
  SVertexCacheEmpty = 'The vertex cache has no space for no vertex';
  SVertexCacheHandle = 'The vertex cache has no handle %d';

const
  // FRAME_MEMORY_BYTES of VertexCache.cpp: the room of a block of copies
  CHUNK_BYTES = $200000;
  // the cleared memory after the room of a block: a read beyond the last copy stays in it
  TAIL_BYTES = $200000;

{ TD3VertexCache }

constructor TD3VertexCache.Create;
begin
  inherited Create;
  FChunks := TList<TBytes>.Create;
  FBlocks := TList<PD3DrawVert>.Create;
end;

destructor TD3VertexCache.Destroy;
begin
  FBlocks.Free;
  FChunks.Free;
  inherited Destroy;
end;

function TD3VertexCache.Capacity(const AChunk: Integer): NativeInt;
begin
  Result := Length(FChunks[AChunk]) - TAIL_BYTES;
end;

function TD3VertexCache.AllocFrameTemp(const AVertices: array of TD3DrawVert): Integer;
var
  LBytes: NativeInt;
  LChunk: TBytes;
begin
  if Length(AVertices) = 0 then
    raise ED3BackendException.Create(SVertexCacheEmpty);
  LBytes := NativeInt(Length(AVertices)) * SizeOf(TD3DrawVert);
  // the next block when the copy does not fit in the room of this one; a block is made once (cleared) and kept
  while (FChunk < FChunks.Count) and (FOffset + LBytes > Capacity(FChunk)) do
  begin
    Inc(FChunk);
    FOffset := 0;
  end;
  if FChunk = FChunks.Count then
  begin
    LChunk := nil;
    SetLength(LChunk, Max(NativeInt(CHUNK_BYTES), LBytes) + TAIL_BYTES);
    FillChar(LChunk[0], Length(LChunk), 0);
    FChunks.Add(LChunk);
    FOffset := 0;
  end;
  Move(AVertices[0], FChunks[FChunk][FOffset], LBytes);
  FBlocks.Add(PD3DrawVert(@FChunks[FChunk][FOffset]));
  Inc(FOffset, LBytes);
  Result := FBlocks.Count;
end;

function TD3VertexCache.Position(const AHandle: Integer): PD3DrawVert;
begin
  if (AHandle < 1) or (AHandle > FBlocks.Count) then
    raise ED3BackendException.CreateFmt(SVertexCacheHandle, [AHandle]);
  // the blocks of memory are never moved: the address stays valid until EndFrame (and after, until it is written again)
  Result := FBlocks[AHandle - 1];
end;

procedure TD3VertexCache.EndFrame;
begin
  FBlocks.Clear;
  FChunk := 0;
  FOffset := 0;
end;

function TD3VertexCache.Count: Integer;
begin
  Result := FBlocks.Count;
end;

end.
